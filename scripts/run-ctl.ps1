param([Parameter(Mandatory)][string]$Candidate, [Parameter(Mandatory)][string]$Name,
    [Parameter(Mandatory)][string]$Commands, [switch]$Fresh, [switch]$Stop, [switch]$Vanilla,
    [switch]$StaticSelector, [switch]$Rewind, [switch]$DisableTween, [Nullable[long]]$Seed,
    [string[]]$Setting = @(), [switch]$Probe, [string]$Resources)
# Drives a test client: -Fresh starts it and waits for the control socket; Commands is a ';'-separated ctl script.
# Screenshot paths: use {v} for the visual dir.
$ErrorActionPreference = 'Stop'
if ($Candidate -notmatch '^[a-z0-9-]+$' -or $Name -notmatch '^[a-z0-9-]+$') { throw 'Use simple lowercase candidate and run names.' }
$project = Split-Path $PSScriptRoot -Parent
$base = Join-Path $project "target\runs\$Candidate-$Name"
$v = ($base + '\visual')
try {
    if ($Fresh) {
        & "$PSScriptRoot\start-test-client.ps1" -Candidate $Candidate -Name $Name -Vanilla:$Vanilla `
            -StaticSelector:$StaticSelector -Rewind:$Rewind -DisableTween:$DisableTween -Seed $Seed -Setting $Setting -Probe:$Probe `
            -Resources $Resources | Out-Null
        $t = 0; while (!(Test-Path "$v\control.json") -and $t -lt 180) { Start-Sleep 2; $t += 2 }
        if (!(Test-Path "$v\control.json")) { throw 'Client did not start.' }
        Start-Sleep 6
    }
    $cmds = $Commands.Replace('{v}', $v.Replace('\', '/')).Split(';') | ForEach-Object { $_.Trim() } | Where-Object { $_ }
    $out = $cmds | & "$base\standalone\horizon-ctl.exe" --socket ($v.Replace('\', '/') + '/control.json') script
    $code = $LASTEXITCODE
    $out | Set-Content "$v\last.jsonl"
    if ($code -ne 0) { throw "Control script exited with status ${code}: $($out | Select-Object -Last 3)" }
} finally {
    if ($Stop) {
        Get-Process horizon-client -ErrorAction SilentlyContinue |
            Where-Object { $_.Path -eq "$base\standalone\horizon-client.exe" } | Stop-Process -Force
    }
}
