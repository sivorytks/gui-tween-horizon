. "$PSScriptRoot\common.ps1"
$git = Get-Tool 'git'
if (-not $git -or -not (Test-Path (Join-Path $script:Project '.git'))) { exit 0 }
Set-Location $script:Project
if (& $git status --porcelain) {
    & $git add -A | Out-Null
    & $git commit -q -m "chore: checkpoint $(Get-Date -Format 'yyyy-MM-dd HH:mm')" | Out-Null
}
exit 0