param([Parameter(Mandatory)][string]$Candidate, [Parameter(Mandatory)][string]$Name, [switch]$Fresh, [switch]$Vanilla,
    [switch]$DisableTween, [int]$Runs = 5, [string]$CloseKey = 'e')
# Measures how long after the close key the player starts moving: opens the inventory, presses the close key,
# holds W at once and timestamps every `state` reply as it arrives. Reports per-run latency in milliseconds.
$ErrorActionPreference = 'Stop'
$project = Split-Path $PSScriptRoot -Parent
$base = Join-Path $project "target\runs\$Candidate-$Name"
$v = "$base\visual"
if ($Fresh) {
    & "$PSScriptRoot\run-ctl.ps1" -Candidate $Candidate -Name $Name -Fresh -Vanilla:$Vanilla -DisableTween:$DisableTween `
        -Commands 'sleep 1; command gamemode creative; command tp @s ~ ~ ~ 180 0; sleep 1' | Out-Null
}
$ctl = "$base\standalone\horizon-ctl.exe"
$socket = $v.Replace('\', '/') + '/control.json'
$results = @()
for ($r = 0; $r -lt $Runs; $r++) {
    $lines = @('command tp @s 4.3 68 -3.3 180 0', 'sleep 0.3', 'open-inventory', 'sleep 0.8', 'state', "key $CloseKey tap", 'key w down')
    $lines += 1..40 | ForEach-Object { 'state'; 'sleep 0.01' }
    $lines += @('key w up', 'sleep 0.5')
    $sw = [Diagnostics.Stopwatch]::new()
    $stamped = $lines | & $ctl --socket $socket script | ForEach-Object {
        if ($_ -match '"position"' -and !$sw.IsRunning) { $sw.Start() }
        [pscustomobject]@{ ms = $sw.Elapsed.TotalMilliseconds; line = $_ }
    }
    $states = $stamped | Where-Object { $_.line -match '"position"' } | ForEach-Object {
        $j = $_.line | ConvertFrom-Json
        [pscustomobject]@{ ms = $_.ms; screen = "$($j.screen)"; grabbed = $j.pointer_grabbed; x = $j.player.position[0]; z = $j.player.position[2] }
    }
    $origin = $states[0]
    $closed = $states | Where-Object { $_.screen -notmatch 'inventory|creative' } | Select-Object -First 1
    $grab = $states | Where-Object { $_.grabbed -eq $true } | Select-Object -First 1
    $moved = $states | Where-Object { [math]::Abs($_.x - $origin.x) + [math]::Abs($_.z - $origin.z) -gt 1e-3 } | Select-Object -First 1
    $results += [pscustomobject]@{
        run = $r
        screen_closed_ms = if ($closed) { [math]::Round($closed.ms) } else { $null }
        pointer_grabbed_ms = if ($grab) { [math]::Round($grab.ms) } else { $null }
        moving_ms = if ($moved) { [math]::Round($moved.ms) } else { $null }
    }
}
$results | Format-Table -AutoSize | Out-String
$results | ConvertTo-Json | Set-Content "$v\close-latency.json"
