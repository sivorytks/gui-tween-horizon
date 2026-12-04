param([Parameter(Mandatory)][string]$Candidate, [int]$Rounds = 2, [int]$Cycles = 12)
# CPU time per rendered frame with the inventory opened/closed repeatedly: mod build vs vanilla Horizon (no native mods).
$ErrorActionPreference = 'Stop'
$project = Split-Path $PSScriptRoot -Parent
function Measure-Run([string]$name, [bool]$vanilla) {
    $base = Join-Path $project "target\runs\$Candidate-$name"
    $cycle = 'key e tap; sleep 0.8; key e tap; sleep 0.8'
    & "$PSScriptRoot\run-ctl.ps1" -Candidate $Candidate -Name $name -Fresh -Vanilla:$vanilla -Commands 'sleep 5'
    $proc = Get-Process horizon-client | Where-Object { $_.Path -like "$base*" } | Select-Object -First 1
    $ctl = "$base\standalone\horizon-ctl.exe"; $sock = ($base + '\visual\control.json').Replace('\', '/')
    $f0 = (& $ctl --socket $sock status | ConvertFrom-Json).frames; $c0 = $proc.CPU
    $cmds = (1..$Cycles | ForEach-Object { $cycle }) -join ';'
    & "$PSScriptRoot\run-ctl.ps1" -Candidate $Candidate -Name $name -Commands $cmds
    $proc.Refresh(); $f1 = (& $ctl --socket $sock status | ConvertFrom-Json).frames; $c1 = $proc.CPU
    $proc | Stop-Process -Force; Start-Sleep 2
    Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue
    [pscustomobject]@{ Variant = $(if ($vanilla) { 'vanilla' } else { 'gui_tween' }); Frames = $f1 - $f0; CpuSec = [math]::Round($c1 - $c0, 2); CpuMsPerFrame = [math]::Round(1000 * ($c1 - $c0) / ($f1 - $f0), 3) }
}
$stamp = Get-Date -Format HHmmss
$rows = foreach ($r in 1..$Rounds) { Measure-Run "b$stamp-$r-mod" $false; Measure-Run "b$stamp-$r-van" $true }
$rows | Format-Table -AutoSize | Out-String
$rows | ConvertTo-Json | Set-Content (Join-Path $project 'target\bench-last.json')
