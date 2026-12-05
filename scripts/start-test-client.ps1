param([Parameter(Mandatory)][string]$Candidate, [string]$Name = 'run1', [switch]$Vanilla,
    [switch]$StaticSelector, [switch]$Rewind, [switch]$DisableTween, [Nullable[long]]$Seed,
    [string[]]$Setting = @(), [switch]$Probe)
# Starts a hidden standalone Horizon client with the built candidate and a control socket.
$ErrorActionPreference = 'Stop'
$project = Split-Path $PSScriptRoot -Parent
$home_ = Join-Path $project 'target\launcher-home'
if ($Candidate -notmatch '^[a-z0-9-]+$' -or $Name -notmatch '^[a-z0-9-]+$') { throw 'Use simple lowercase candidate and run names.' }
if ($Vanilla) {
    $version = 'nightly-2026-11-18-0b14f8a'
} else {
    $log = Join-Path $project "target\builds\$Candidate\launcher.log"
    $built = Select-String -LiteralPath $log -Pattern '^(native-0b14f8a-[a-f0-9]+) built and selected for its instance\.$' |
        Select-Object -Last 1
    if (!$built) { throw "No installed version recorded for $Candidate in $log." }
    $version = $built.Matches[0].Groups[1].Value
}
$base = Join-Path $project "target\runs\$Candidate-$Name"
$run = Join-Path $base 'standalone'; $visual = Join-Path $base 'visual'
if (Test-Path $base) { throw "Run already exists: $base" }
Copy-Item -LiteralPath "$home_\versions\$version" -Destination $run -Recurse
New-Item -ItemType Directory -Path $visual | Out-Null
$fixture = Join-Path $PSScriptRoot 'fixture'
Copy-Item -LiteralPath "$fixture\options.txt", "$fixture\horizon-graphics.txt" -Destination $visual
if ($StaticSelector) {
    New-Item -ItemType Directory -Path "$visual/config" -Force | Out-Null
    '{"Format":2.7,"Hotbar":{"Static Selector":true}}' |
        Set-Content -LiteralPath "$visual/config/smoothscroll.json" -Encoding utf8NoBOM
}
if ($Rewind -or $DisableTween -or $Setting) {
    $settings = "$visual/horizon-mods/.horizon-mod-data/gui_tween"
    New-Item -ItemType Directory -Path $settings -Force | Out-Null
    if ($Rewind) { [IO.File]::WriteAllText("$settings/hud_zoom_rewind", 'true') }
    if ($DisableTween) { [IO.File]::WriteAllText("$settings/enable", 'false') }
    foreach ($kv in $Setting) { $k, $val = $kv.Split('=', 2); [IO.File]::WriteAllText("$settings/$k", $val) }
}
$resources = Join-Path $home_ 'versions\nightly-2026-11-18-0b14f8a\.local\horizon-client\26.3'
$arguments = @('--resources', ('"' + $resources + '"'), '--game-dir', ('"' + $visual + '"'),
    '--home', ('"' + $visual + '"'), '--control', '--control-socket', ('"' + $visual + '/control.json"'),
    '--width', '960', '--height', '540', '--render-distance', '2',
    '--world', 'Tween-Test', '--creative', '--test-terrain')
if ($null -ne $Seed) { $arguments += @('--seed', "$Seed") }
# GUI_TWEEN_PROBE paints the animation clock into each frame (see host_native.rs draw_probe).
if ($Probe) { $env:GUI_TWEEN_PROBE = '1' } else { Remove-Item Env:GUI_TWEEN_PROBE -ErrorAction SilentlyContinue }
$proc = Start-Process -FilePath "$run\horizon-client.exe" -ArgumentList $arguments -WorkingDirectory $run -WindowStyle Hidden `
    -RedirectStandardOutput "$visual\client.stdout" -RedirectStandardError "$visual\client.stderr" -PassThru
Write-Output "Test client PID $($proc.Id); run dir $base"
