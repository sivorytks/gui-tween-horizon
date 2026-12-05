param([Parameter(Mandatory)][ValidatePattern('^[a-z0-9-]+$')][string]$Candidate,
    [ValidateRange(1, 100)][int]$Rounds = 2, [ValidateRange(1, 1000)][int]$Cycles = 12,
    [ValidatePattern('^[a-z0-9-]+$')][string]$Baseline = 'vanilla',
    [switch]$IncludeDisabled, [switch]$Profile, [long]$Seed = 574)
# CPU time per rendered frame with the inventory opened/closed repeatedly: mod build vs vanilla Horizon (no native mods).
$ErrorActionPreference = 'Stop'
$project = Split-Path $PSScriptRoot -Parent
function Read-ThreadCpu($process) {
    $snapshot = @{}
    if (!$Profile) { return $snapshot }
    foreach ($thread in $process.Threads) {
        try {
            $snapshot[[int]$thread.Id] = [pscustomobject]@{
                Sec = $thread.TotalProcessorTime.TotalSeconds
                Address = $thread.StartAddress.ToInt64()
            }
        } catch [System.ComponentModel.Win32Exception] { }
    }
    $snapshot
}

function Measure-Run([string]$name, [string]$variant, [string]$build, [bool]$vanilla, [bool]$disabled) {
    $base = Join-Path $project "target\runs\$build-$name"
    $exe = "$base\standalone\horizon-client.exe"
    $cycle = 'key e tap; sleep 0.8; key e tap; sleep 0.8'
    $ctl = "$base\standalone\horizon-ctl.exe"; $sock = ($base + '\visual\control.json').Replace('\', '/')
    try {
        & "$PSScriptRoot\run-ctl.ps1" -Candidate $build -Name $name -Fresh -Vanilla:$vanilla -DisableTween:$disabled -Seed $Seed -Commands 'sleep 5'
        $proc = Get-Process horizon-client | Where-Object Path -eq $exe | Select-Object -First 1
        $f0 = (& $ctl --socket $sock status | ConvertFrom-Json).frames
        $c0 = $proc.TotalProcessorTime.TotalSeconds
        $threads0 = Read-ThreadCpu $proc
        $cmds = (1..$Cycles | ForEach-Object { $cycle }) -join ';'
        & "$PSScriptRoot\run-ctl.ps1" -Candidate $build -Name $name -Commands $cmds
        $proc.Refresh()
        $f1 = (& $ctl --socket $sock status | ConvertFrom-Json).frames
        $cpu = $proc.TotalProcessorTime.TotalSeconds - $c0
        $threads1 = Read-ThreadCpu $proc
        $frames = $f1 - $f0
        if ($frames -le 0 -or $cpu -le 0) { throw "Invalid benchmark counters for $name." }
        $adapter = Select-String -LiteralPath "$base/visual/client.stderr" -Pattern '^Horizon renderer: .+\(.+, (IntegratedGpu|DiscreteGpu|Cpu|Other)\)$' |
            Select-Object -Last 1 -ExpandProperty Line
        if ($Profile -and $r -eq 1) {
            $profileCommands = 'profile client start --hz 101 --over 0.01 --threads all; ' +
                ((1..5 | ForEach-Object { $cycle }) -join '; ') + '; profile client stop'
            & "$PSScriptRoot\run-ctl.ps1" -Candidate $build -Name $name -Commands $profileCommands
            $capture = Get-ChildItem -LiteralPath "$base/visual/reports" -Filter '*.hzperf' -File | Select-Object -First 1
            if (!$capture) { throw "No client capture written for $name." }
            Copy-Item -LiteralPath $capture.FullName -Destination "$project/target/profile-$build-$name.hzperf"
        }
        $hotThreads = @()
        if ($Profile) {
            $modules = @($proc.Modules)
            $deltas = foreach ($tid in $threads1.Keys) {
                if (!$threads0.ContainsKey($tid)) { continue }
                $current = $threads1[$tid]
                $delta = $current.Sec - $threads0[$tid].Sec
                if ($delta -le 0) { continue }
                $image = $modules | Where-Object {
                    $lo = $_.BaseAddress.ToInt64()
                    $current.Address -ge $lo -and $current.Address -lt ($lo + $_.ModuleMemorySize)
                } | Select-Object -First 1 -ExpandProperty ModuleName
                [pscustomobject]@{ Thread = $tid; StartModule = $image; CpuSec = [math]::Round($delta, 3) }
            }
            $hotThreads = @($deltas | Sort-Object CpuSec -Descending | Select-Object -First 12)
        }
    } finally {
        Get-Process horizon-client -ErrorAction SilentlyContinue |
            Where-Object Path -eq $exe | Stop-Process -Force
    }
    $runs = (Resolve-Path -LiteralPath (Join-Path $project 'target\runs')).Path
    $resolved = (Resolve-Path -LiteralPath $base).Path
    if ($resolved -eq (Join-Path $runs "$build-$name")) {
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
    [pscustomobject]@{ Run = $name; Variant = $variant; Build = $build; Frames = $frames
        CpuSec = [math]::Round($cpu, 2); CpuMsPerFrame = [math]::Round(1000 * $cpu / $frames, 3)
        Adapter = $adapter; Threads = $hotThreads }
}
$stamp = Get-Date -Format yyyyMMdd-HHmmss
$report = Join-Path $project "target\bench-$Candidate-$stamp.jsonl"
$rows = foreach ($r in 1..$Rounds) {
    $variants = @('mod', 'base')
    if ($IncludeDisabled) { $variants += 'off' }
    if ($r % 2 -eq 0) { [array]::Reverse($variants) }
    foreach ($variant in $variants) {
        $vanilla = $variant -eq 'base' -and $Baseline -eq 'vanilla'
        $build = if ($variant -eq 'base' -and !$vanilla) { $Baseline } else { $Candidate }
        $row = Measure-Run "b$stamp-$r-$variant" $variant $build $vanilla ($variant -eq 'off')
        $row | ConvertTo-Json -Depth 4 -Compress | Add-Content -LiteralPath $report
        $row
    }
}
$rows | Format-Table Run, Variant, Build, Frames, CpuSec, CpuMsPerFrame -AutoSize | Out-String
$rows | ConvertTo-Json -Depth 4 | Set-Content (Join-Path $project 'target\bench-last.json')
"Saved measurements to $report"
