param([Parameter(Mandatory)][string]$Candidate, [switch]$Resume, [string[]]$Extra = @())
# Builds the native mod with the Horizon launcher using the project-local launcher home.
# Read-only references: launcher exe and SDK mirror in the Smooth Scrolling workspace.
$ErrorActionPreference = 'Stop'
if ($Candidate -notmatch '^[a-z0-9-]+$') { throw 'Use a simple lowercase candidate name.' }
$project = Split-Path $PSScriptRoot -Parent
$neighbour = 'C:\Users\admin\Desktop\smooth scrolling port'
$launcher = @("$neighbour\references\horizon\launcher-0.2.78\horizon-launcher.exe", "$env:LOCALAPPDATA\Programs\Horizon Launcher\horizon-launcher.exe") |
    Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (!$launcher) { throw 'No Horizon launcher found.' }
$sdkMirror = "$neighbour\smooth-scrolling-port\target\launcher-test\sdk-mirror"
$home_ = Join-Path $project 'target\launcher-home'
$stage = Join-Path $project "target\builds\$Candidate"
if ((Test-Path $stage) -and !$Resume) { throw "Candidate already exists: $stage" }
$package = Join-Path $stage 'packages\gui_tween'
if (!$Resume) {
    New-Item -ItemType Directory -Path $package -Force | Out-Null
    Copy-Item -LiteralPath "$project\src" -Destination "$package\src" -Recurse
    Copy-Item -LiteralPath "$project\Cargo.native.toml" -Destination "$package\Cargo.toml"
    foreach ($n in 'horizon-mod.toml', 'icon.png', 'LICENSE', 'NOTICE.md') {
        if (Test-Path "$project\$n") { Copy-Item -LiteralPath "$project\$n" -Destination $package }
    }
    foreach ($e in $Extra) { Copy-Item -LiteralPath $e -Destination (Join-Path (Join-Path $stage 'packages') (Split-Path $e -Leaf)) -Recurse }
    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $hmod = "$stage\$Candidate.hmod"
    $root = (Resolve-Path $package).Path
    $zip = [IO.Compression.ZipFile]::Open($hmod, [IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($f in Get-ChildItem -LiteralPath $root -Recurse -File) {
            $rel = $f.FullName.Substring($root.Length + 1).Replace('\', '/')
            [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $f.FullName, $rel) | Out-Null
        }
    } finally { $zip.Dispose() }
}
$env:HORIZON_LAUNCHER_HOME = (New-Object -ComObject Scripting.FileSystemObject).GetFolder($home_).ShortPath
$env:HORIZON_HOME = Join-Path $stage 'game-home'
if (Test-Path -LiteralPath $sdkMirror) { $env:HORIZON_SDK_BASE = $sdkMirror } else { Remove-Item Env:HORIZON_SDK_BASE -ErrorAction SilentlyContinue }
New-Item -ItemType Directory -Path $env:HORIZON_HOME -Force | Out-Null
$ErrorActionPreference = 'Continue'
& $launcher native-build "$stage\packages" --version nightly-2026-11-18-0b14f8a 2>&1 | ForEach-Object { "$_" } | Tee-Object -FilePath "$stage\launcher.log"
if ($LASTEXITCODE -ne 0) { throw "Native build failed: $LASTEXITCODE" }
Write-Output "Built: $stage"
