. "$PSScriptRoot\common.ps1"
$in = Read-HookInput
$f = $in.tool_input.file_path
if (-not $f -or $f -notmatch '\.rs$') { exit 0 }
# Format only. No automatic cargo check after each edit: run `scripts/cargo.ps1 check` explicitly at task boundaries.
$fmt = Get-Tool 'rustfmt'
if ($fmt) { & $fmt --edition 2024 $f 2>&1 | Out-Null }
exit 0
