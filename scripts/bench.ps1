param([Parameter(Mandatory)][ValidatePattern('^[a-z0-9-]+$')][string]$Candidate,
    [ValidateRange(1, 100)][int]$Rounds = 2, [ValidateRange(1, 1000)][int]$Cycles = 12)
# CPU time per rendered frame with the inventory opened/closed repeatedly: mod build vs vanilla Horizon (no native mods).
$ErrorActionPreference = 'Stop'
$project = Split-Path $PSScriptRoot -Parent
function Measure-Run([string]$name, [bool]$vanilla) {
    $base = Join-Path $project "target\runs\$Candidate-$name"
    $exe = "$base\standalone\horizon-client.exe"
    $cycle = 'key e tap; sleep 0.8; key e tap; sleep 0.8'
    $ctl = "$base\standalone\horizon-ctl.exe"; $sock = ($base + '\visual\control.json').Replace('\', '/')
    try {
        & "$PSScriptRoot\run-ctl.ps1" -Candidate $Candidate -Name $name -Fresh -Vanilla:$vanilla -Commands 'sleep 5'
        $proc = Get-Process horizon-client | Where-Object Path -eq $exe | Select-Object -First 1
        $f0 = (& $ctl --socket $sock status | ConvertFrom-Json).frames
        $c0 = $proc.TotalProcessorTime.TotalSeconds
        $cmds = (1..$Cycles | ForEach-Object { $cycle }) -join ';'
        & "$PSScriptRoot\run-ctl.ps1" -Candidate $Candidate -Name $name -Commands $cmds
        $proc.Refresh()
        $f1 = (& $ctl --socket $sock status | ConvertFrom-Json).frames
        $cpu = $proc.TotalProcessorTime.TotalSeconds - $c0
        $frames = $f1 - $f0
        if ($frames -le 0 -or $cpu -le 0) { throw "Invalid benchmark counters for $name." }
    } finally {
        Get-Process horizon-client -ErrorAction SilentlyContinue |
            Where-Object Path -eq $exe | Stop-Process -Force
    }
    $runs = (Resolve-Path -LiteralPath (Join-Path $project 'target\runs')).Path
    $resolved = (Resolve-Path -LiteralPath $base).Path
    if ($resolved -eq (Join-Path $runs "$Candidate-$name")) {
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
    [pscustomobject]@{ Run = $name; Variant = $(if ($vanilla) { 'vanilla' } else { 'gui_tween' }); Frames = $frames; CpuSec = [math]::Round($cpu, 2); CpuMsPerFrame = [math]::Round(1000 * $cpu / $frames, 3) }
}
$stamp = Get-Date -Format yyyyMMdd-HHmmss
$report = Join-Path $project "target\bench-$Candidate-$stamp.jsonl"
$rows = foreach ($r in 1..$Rounds) {
    foreach ($vanilla in @([bool]($r % 2 -eq 0), [bool]($r % 2 -ne 0))) {
        $variant = if ($vanilla) { 'van' } else { 'mod' }
        $row = Measure-Run "b$stamp-$r-$variant" $vanilla
        $row | ConvertTo-Json -Compress | Add-Content -LiteralPath $report
        $row
    }
}
$rows | Format-Table -AutoSize | Out-String
$rows | ConvertTo-Json | Set-Content (Join-Path $project 'target\bench-last.json')
"Saved measurements to $report"
