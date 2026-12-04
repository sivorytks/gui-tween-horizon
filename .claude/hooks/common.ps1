# Shared helpers for hooks. Read-only use of the Smooth Scrolling cached Rust toolchain.
$script:Project = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$script:Ref = 'C:\Users\admin\Desktop\smooth scrolling port'
$script:RustHome = Join-Path $script:Ref 'smooth-scrolling-port\target\launcher-test\home\rust\1.99.1-x86_64-pc-windows-gnu'
function Get-Tool([string]$name) {
    $c = Get-Command $name -ErrorAction SilentlyContinue
    if ($c) { return $c.Source }
    $p = Join-Path $env:USERPROFILE ".cargo\bin\$name.exe"
    if (Test-Path $p) { return $p }
    foreach ($g in "C:\Program Files\Git\cmd\$name.exe") { if (Test-Path $g) { return $g } }
    $p = Join-Path $script:RustHome "bin\$name.exe"
    if (Test-Path $p) { return $p }
    return $null
}
function Read-HookInput { try { [Console]::In.ReadToEnd() | ConvertFrom-Json } catch { $null } }