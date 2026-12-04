param([Parameter(Mandatory)][string]$Candidate, [Parameter(Mandatory)][string]$Name, [Parameter(Mandatory)][string]$Commands, [switch]$Fresh, [switch]$Stop, [switch]$Vanilla)
# Drives a test client: -Fresh starts it and waits for the control socket; Commands is a ';'-separated ctl script.
# Screenshot paths: use {v} for the visual dir.
$ErrorActionPreference = 'Stop'
$project = Split-Path $PSScriptRoot -Parent
$base = Join-Path $project "target\runs\$Candidate-$Name"
$v = ($base + '\visual')
if ($Fresh) {
    & "$PSScriptRoot\start-test-client.ps1" -Candidate $Candidate -Name $Name -Vanilla:$Vanilla | Out-Null
    $t = 0; while (!(Test-Path "$v\control.json") -and $t -lt 180) { Start-Sleep 2; $t += 2 }
    if (!(Test-Path "$v\control.json")) { throw 'Client did not start.' }
    Start-Sleep 6
}
$cmds = $Commands.Replace('{v}', $v.Replace('\', '/')).Split(';') | ForEach-Object { $_.Trim() } | Where-Object { $_ }
$out = $cmds | & "$base\standalone\horizon-ctl.exe" --socket ($v.Replace('\', '/') + '/control.json') script
$out | Set-Content "$v\last.jsonl"
if ($LASTEXITCODE -ne 0) { $out | Select-Object -Last 3 }
if ($Stop) { Get-Process horizon-client -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "$base*" } | Stop-Process -Force }
