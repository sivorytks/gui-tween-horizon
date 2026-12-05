param([Parameter(Mandatory)][string]$Candidate, [Parameter(Mandatory)][string]$Name, [Parameter(Mandatory)][string]$Scenario,
    [switch]$Fresh, [switch]$Stop, [int]$GuiScale = 2, [int]$MaxFps = 60, [int]$Frames = 14)
# Timed Horizon frame capture, named like the Java fixture: <phase>-<NN>-<ms since the input>.png.
# Each phase is: setup commands, the input command, then $Frames screenshots stamped when their reply arrives.
$ErrorActionPreference = 'Stop'
$project = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$base = Join-Path $project "target\runs\$Candidate-$Name"
$v = "$base\visual"
$out = "$v\frames"
$setup = "sleep 1; options-set guiScale $GuiScale; options-set maxFps $MaxFps; options-set enableVsync false; command gamemode survival; command clear @s"
$phases = switch ($Scenario) {
    'window' {
        $setup += '; command item replace entity @s hotbar.0 with minecraft:oak_planks 20; command item replace entity @s hotbar.1 with minecraft:chest 2; sleep 1'
        @(
            @{ name = 'open'; before = @(); input = 'open-inventory'; frames = $Frames },
            @{ name = 'close'; before = @('sleep 0.6'); input = 'key esc tap'; frames = $Frames },
            @{ name = 'reopen'; before = @('sleep 0.6'); input = 'open-inventory'; frames = 2 },
            @{ name = 'interrupt'; before = @(); input = 'key esc tap'; frames = $Frames }
        )
    }
    default { throw "Unknown scenario $Scenario" }
}
if ($Fresh) {
    & "$project\scripts\run-ctl.ps1" -Candidate $Candidate -Name $Name -Fresh -Commands $setup | Out-Null
}
New-Item -ItemType Directory -Force -Path $out | Out-Null
$ctl = "$base\standalone\horizon-ctl.exe"
$socket = $v.Replace('\', '/') + '/control.json'
foreach ($p in $phases) {
    $lines = @($p.before) + @($p.input)
    $shots = 0..($p.frames - 1) | ForEach-Object { "{0}/{1}-{2:d2}.png" -f $out.Replace('\', '/'), $p.name, $_ }
    $lines += $shots | ForEach-Object { "screenshot $_" }
    $inputIndex = @($p.before).Count
    $sw = [Diagnostics.Stopwatch]::new()
    $i = 0
    $stamps = @{}
    $lines | & $ctl --socket $socket script | ForEach-Object {
        if ($i -eq $inputIndex) { $sw.Start() }
        if ($i -gt $inputIndex) { $stamps[$i - $inputIndex - 1] = [math]::Round($sw.Elapsed.TotalMilliseconds) }
        $i++
    }
    for ($k = 0; $k -lt $p.frames; $k++) {
        $src = "{0}\{1}-{2:d2}.png" -f $out, $p.name, $k
        if (Test-Path $src) { Rename-Item $src ("{0}-{1:d2}-{2:d4}.png" -f $p.name, $k, $stamps[$k]) }
    }
}
if ($Stop) {
    Get-Process horizon-client -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$base\standalone\horizon-client.exe" } |
        Stop-Process -Force
}
"Captured Horizon frames at $out"
