param([string]$Name = 'java-items', [ValidateSet('items','hud','overlays','motion','window')][string]$Scenario = 'items',
    [int]$Width = 854, [int]$Height = 480, [int]$GuiScale = 0, [int]$MaxFps = 0, [string[]]$Set = @(), [switch]$NoShots,
    [string]$PrismRoot = (Join-Path $env:APPDATA 'PrismLauncher'))
# Runs the cached Java reference and captures its framebuffer without taking desktop input.
$ErrorActionPreference = 'Stop'
if ($Name -notmatch '^[a-z0-9-]+$') { throw 'Use a simple lowercase run name.' }
$project = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$reference = Join-Path $PrismRoot 'instances/GUI-Tween-Reference/minecraft'
$isolated = Join-Path $project "target/java-ref/$Name"
$jdk = Join-Path $PrismRoot 'java/java-runtime-epsilon/bin'
$installer = "$PrismRoot/libraries/net/neoforged/neoforge/26.3.0.119/neoforge-26.3.0.119-installer.jar"
$original = "$PrismRoot/libraries/com/mojang/minecraft/26.3/minecraft-26.3-client.jar"
$patched = "$PrismRoot/libraries/net/neoforged/minecraft-client-patched/26.3.0.119/minecraft-client-patched-26.3.0.119.jar"
$universal = "$PrismRoot/libraries/net/neoforged/neoforge/26.3.0.119/neoforge-26.3.0.119-universal.jar"
$logs = Get-ChildItem -LiteralPath "$PrismRoot/logs" -Filter 'PrismLauncher-*.log' -File | Sort-Object LastWriteTime -Descending
$classpath = foreach ($log in $logs) {
    $line = Select-String -LiteralPath $log.FullName -Pattern ' -cp .*ForgeWrapper.*minecraft-26\.3-client\.jar .*org\.prismlauncher\.EntryPoint' |
        Select-Object -Last 1
    if ($line) {
        [regex]::Match($line.Line, ' -cp (.+) org\.prismlauncher\.EntryPoint').Groups[1].Value
        break
    }
}
if (!$classpath) { throw 'No cached Prism launch command for the NeoForge 26.3 reference.' }
$classpath = ($classpath -split ';' | Where-Object { $_ -notmatch 'NewLaunch\.jar$' }) -join ';'
$compilePath = "$patched;$universal;$classpath"
if (Test-Path -LiteralPath $isolated) { throw "Run already exists: $isolated" }
New-Item -ItemType Directory -Path "$isolated/mods","$isolated/config","$isolated/saves","$isolated/helper/META-INF" | Out-Null
Copy-Item -LiteralPath "$project/target/java-ref/mods/guitween-3.4.2-26.3+neoforge.jar" -Destination "$isolated/mods"
Copy-Item -LiteralPath "$project/target/java-ref/guitween-client.default.toml" -Destination "$isolated/config/guitween-client.toml"
if ($Scenario -eq 'hud') {
    $cfg = "$isolated/config/guitween-client.toml"
    (Get-Content -LiteralPath $cfg) -replace 'enableHoldZoomTransition = false','enableHoldZoomTransition = true' |
        Set-Content -LiteralPath $cfg -Encoding utf8NoBOM
}
foreach ($kv in $Set) {
    $k, $val = $kv.Split('=', 2)
    $cfg = "$isolated/config/guitween-client.toml"
    (Get-Content -LiteralPath $cfg) -replace "^(\s*$k\s*=).*$", "`$1 $val" | Set-Content -LiteralPath $cfg -Encoding utf8NoBOM
}
Copy-Item -LiteralPath "$reference/saves/New World" -Destination "$isolated/saves/New World" -Recurse
(Get-Content -LiteralPath "$reference/options.txt") -replace '^pauseOnLostFocus:.*$','pauseOnLostFocus:false' -replace '^renderDistance:.*$','renderDistance:3' -replace '^inactivityFpsLimit:.*$','inactivityFpsLimit:"minimized"' |
    ForEach-Object { if ($Scenario -eq 'hud') { $_ -replace '^chatVisibility:.*$','chatVisibility:2' } else { $_ } } |
    ForEach-Object { if ($GuiScale -gt 0) { $_ -replace '^guiScale:.*$',"guiScale:$GuiScale" } else { $_ } } |
    ForEach-Object { if ($MaxFps -gt 0) { $_ -replace '^maxFps:.*$',"maxFps:$MaxFps" -replace '^enableVsync:.*$','enableVsync:false' } else { $_ } } |
    Set-Content -LiteralPath "$isolated/options.txt"
@'
modLoader="javafml"
loaderVersion="[1,)"
license="MIT"
[[mods]]
modId="tween_reference_capture"
version="1.0"
displayName="GUI Tween reference capture fixture"
'@ | Set-Content -LiteralPath "$isolated/helper/META-INF/neoforge.mods.toml"
& "$jdk/javac.exe" -proc:none -cp $compilePath -d "$isolated/helper" "$PSScriptRoot/ReferenceCapture.java"
if ($LASTEXITCODE -ne 0) { throw 'Reference fixture compile failed.' }
& "$jdk/jar.exe" --create --file "$isolated/mods/tween-reference-capture.jar" -C "$isolated/helper" .
if ($LASTEXITCODE -ne 0) { throw 'Reference fixture packaging failed.' }
$arguments = @(
    '-Xmx3G', '-XX:ActiveProcessorCount=4', '-XX:ErrorFile=./jvm-error-%p.log', "-Dguitween.reference=$Scenario", "-Dguitween.noshots=$(([bool]$NoShots).ToString().ToLower())",
    '-Dorg.lwjgl.system.allocator=system', "-DlibraryDirectory=$PrismRoot/libraries",
    "-Dforgewrapper.librariesDir=$PrismRoot/libraries", "-Dforgewrapper.minecraft=$original", "-Dforgewrapper.installer=$installer",
    '-Djava.net.preferIPv6Addresses=system', '--add-opens', 'java.base/java.lang.invoke=ALL-UNNAMED',
    '--add-exports', 'jdk.naming.dns/com.sun.jndi.dns=java.naming',
    '-cp', $classpath, 'io.github.zekerzhayard.forgewrapper.installer.Main',
    '--username', 'TweenTest', '--uuid', '70b2bbd4b8c14317b1c69f40aa8b64e5',
    '--accessToken', '0', '--version', '26.3', '--gameDir', $isolated, '--assetsDir', "$PrismRoot/assets",
    '--assetIndex', '34', '--versionType', 'release', '--width', "$Width", '--height', "$Height",
    '--fml.neoForgeVersion', '26.3.0.119', '--fml.mcVersion', '26.3', '--fml.neoFormVersion', '1',
    '--quickPlaySingleplayer', 'New World'
)
$argfile = Join-Path $isolated 'java.args'
$arguments | ForEach-Object { '"' + $_.Replace('\','/') + '"' } | Set-Content -Encoding utf8NoBOM -LiteralPath $argfile
$game = Start-Process -FilePath "$jdk/javaw.exe" -ArgumentList ('"@' + $argfile + '"') -WorkingDirectory $isolated -WindowStyle Hidden `
    -RedirectStandardOutput "$isolated/client.stdout" -RedirectStandardError "$isolated/client.stderr" -PassThru
try {
    if (!$game.WaitForExit(90000)) { throw "Java reference did not finish in 90 s; see $isolated." }
    $expected = switch ($Scenario) {
        'hud' { 'select','rewind','attack','use','release','xp','armor-up','armor-down','lack' }
        'overlays' { 'chat-open','chat-close','chat-message','boss-open','boss-hurt','boss-close' }
        'motion' { 'move','same','place' }
        'window' { 'open','close','reopen','interrupt' }
        default { 'baseline','hover','pickup','drag','placed' }
    }
    if ($NoShots -and !(Test-Path "$isolated/frames/ticks.csv")) { throw "Java reference wrote no tick trace (exit code $($game.ExitCode)); see $isolated." }
    if ($NoShots) { $expected = @() }
    foreach ($phase in $expected) {
        if (!(Get-ChildItem -LiteralPath "$isolated/frames" -Filter "$phase-*.png" -File -ErrorAction SilentlyContinue)) {
            throw "Java reference did not capture $phase (exit code $($game.ExitCode)); see $isolated."
        }
    }
} finally {
    if (!$game.HasExited) { Stop-Process -Id $game.Id }
}
"Captured Java reference at $isolated/frames"
