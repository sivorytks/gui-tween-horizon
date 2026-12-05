# Runs cargo from the cached launcher toolchain, offline, with project-local CARGO_HOME.
$project = Split-Path $PSScriptRoot -Parent
$rust = Join-Path $project 'target\launcher-home\rust\1.99.1-x86_64-pc-windows-gnu'
if (!(Test-Path -LiteralPath "$rust\bin\cargo.exe")) {
    $rust = 'C:\Users\admin\Desktop\smooth scrolling port\smooth-scrolling-port\target\launcher-test\home\rust\1.99.1-x86_64-pc-windows-gnu'
}
if (!(Test-Path -LiteralPath "$rust\bin\cargo.exe")) { throw 'The cached Horizon Rust toolchain is missing.' }
$env:PATH = "$rust\bin;$rust\mingw64\bin;$env:PATH"
$env:CARGO_HOME = Join-Path $project 'target\cargo-home'
$env:CARGO_TARGET_DIR = Join-Path $project 'target'
& "$rust\bin\cargo.exe" --offline @args
exit $LASTEXITCODE
