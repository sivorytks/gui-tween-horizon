. "$PSScriptRoot\common.ps1"
$in = Read-HookInput
$f = $in.tool_input.file_path
if (-not $f -or $f -notmatch '\.rs$') { exit 0 }
$fmt = Get-Tool 'rustfmt'
if ($fmt) { & $fmt --edition 2024 $f 2>&1 | Out-Null }
# Targeted diagnostics: only when a Cargo project exists; output capped.
$manifest = Get-ChildItem $script:Project -Filter Cargo.toml -Recurse -Depth 2 -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notmatch '\\target\\' } | Select-Object -First 1
if (-not $manifest) { exit 0 }
$out = & "$script:Project\scripts\cargo.ps1" check --manifest-path $manifest.FullName 2>&1 | Out-String
if ($LASTEXITCODE -ne 0) {
    $lines = ($out -split "`n" | Where-Object { $_ -match 'error|warning' } | Select-Object -First 15) -join "`n"
    @{ hookSpecificOutput = @{ hookEventName = 'PostToolUse'; additionalContext = "cargo check diagnostics:`n$lines" } } | ConvertTo-Json -Depth 4 -Compress
}
exit 0