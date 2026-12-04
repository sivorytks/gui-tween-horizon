. "$PSScriptRoot\common.ps1"
$in = Read-HookInput
if (-not $in) { exit 0 }
$ti = $in.tool_input
$allowed = @($script:Project, $env:TEMP, (Join-Path $env:LOCALAPPDATA 'Temp\claude'))
if ($ti.file_path -or $ti.notebook_path) {
    $f = if ($ti.file_path) { $ti.file_path } else { $ti.notebook_path }
    $full = [IO.Path]::GetFullPath($f)
    foreach ($a in $allowed) { if ($a -and $full.StartsWith($a, [StringComparison]::OrdinalIgnoreCase)) { exit 0 } }
    [Console]::Error.WriteLine("Blocked: write outside the project folder ($full). Neighbouring mod projects are read-only.")
    exit 2
}
if ($ti.command) {
    $cmd = [string]$ti.command
    $write = 'Set-Content|Add-Content|Out-File|Remove-Item|Move-Item|Rename-Item|Copy-Item|New-Item|Clear-Content|\bdel\b|\brm\b|\bmv\b|git\s+(push|reset|clean)|>>?\s'
    if ($cmd -match '(?i)smooth scrolling port|particular' -and $cmd -match "(?i)$write") {
        [Console]::Error.WriteLine('Blocked: command may modify a read-only neighbouring project (Smooth Scrolling / Particular). Copy files into this project instead.')
        exit 2
    }
}
exit 0