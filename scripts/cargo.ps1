# Runs cargo from the cached Smooth Scrolling toolchain (read-only), offline, with project-local CARGO_HOME.
$project = Split-Path $PSScriptRoot -Parent
$rust = 'C:\Users\admin\Desktop\smooth scrolling port\smooth-scrolling-port\target\launcher-test\home\rust\1.99.1-x86_64-pc-windows-gnu'
$env:PATH = "$rust\bin;$rust\mingw64\bin;$env:PATH"
$env:CARGO_HOME = Join-Path $project 'target\cargo-home'
$env:CARGO_INCREMENTAL = '0'
$env:CARGO_TARGET_DIR = Join-Path $project 'target'
& "$rust\bin\cargo.exe" @args
exit $LASTEXITCODE