param([Parameter(Mandatory)][string]$Candidate, [switch]$Resume, [string[]]$Extra = @(),
    [string]$Version, [string]$CachedBuildRoot, [string]$InstalledVersions, [string]$LauncherPath)
# Builds the native mod with the Horizon launcher using the project-local launcher home.
# Read-only references: launcher exe and SDK mirror in the Smooth Scrolling workspace.
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/nightly-target.ps1"
if ($Candidate -notmatch '^[a-z0-9-]+$') { throw 'Use a simple lowercase candidate name.' }
$project = Split-Path $PSScriptRoot -Parent
$neighbour = 'C:\Users\admin\Desktop\smooth scrolling port'
$sdkMirror = "$neighbour\smooth-scrolling-port\target\launcher-test\sdk-mirror"
$home_ = Join-Path $project 'target\launcher-home'
$stage = Join-Path $project "target\builds\$Candidate"
if ((Test-Path $stage) -and !$Resume) { throw "Candidate already exists: $stage" }
$package = Join-Path $stage 'packages\gui_tween'
$targetFile = Join-Path $stage 'build-target.json'
if ($Resume -and (Test-Path -LiteralPath $targetFile)) {
    $staged = Get-Content -LiteralPath $targetFile -Raw | ConvertFrom-Json
    if ($Version -and $Version -ne $staged.Version) { throw 'A staged candidate cannot change its SDK pin.' }
    $Version = $staged.Version
}
if (!$Version) { $Version = $script:DefaultNightly }
if ($LauncherPath) {
    $launcher = (Resolve-Path -LiteralPath $LauncherPath).Path
} else {
    $historicalLauncher = "$neighbour\references\horizon\launcher-0.2.78\horizon-launcher.exe"
    $installedLauncher = "$env:LOCALAPPDATA\Programs\Horizon Launcher\horizon-launcher.exe"
    $launchers = if ($Version -eq $script:DefaultNightly) { @($historicalLauncher, $installedLauncher) } else {
        @($installedLauncher, $historicalLauncher)
    }
    $launcher = $launchers | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
}
if (!$launcher) { throw 'No Horizon launcher found.' }
$target = Read-NightlyTarget $Version $home_ $CachedBuildRoot
Import-NightlyInputs $target $home_ $InstalledVersions
if (!$Resume) {
    New-Item -ItemType Directory -Path $package -Force | Out-Null
    Copy-Item -LiteralPath "$project\src" -Destination "$package\src" -Recurse
    Copy-Item -LiteralPath "$project\Cargo.native.toml" -Destination "$package\Cargo.toml"
    foreach ($n in 'horizon-mod.toml', 'icon.png', 'LICENSE', 'NOTICE.md') {
        if (Test-Path "$project\$n") { Copy-Item -LiteralPath "$project\$n" -Destination $package }
    }
    $manifestPath = Join-Path $package 'horizon-mod.toml'
    $manifest = Get-Content -LiteralPath $manifestPath -Raw
    $manifest = $manifest -replace '(?m)^horizon = "[a-f0-9]{40}"\r?$', "horizon = `"$($target.Horizon)`"" `
        -replace '(?m)^mixins = "[a-f0-9]{40}"\r?$', "mixins = `"$($target.Mixins)`""
    [IO.File]::WriteAllText($manifestPath, $manifest)
    $target | Select-Object Version, Horizon, Mixins, Game | ConvertTo-Json |
        Set-Content -LiteralPath $targetFile -Encoding utf8NoBOM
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
if ($Version -eq $script:DefaultNightly -and (Test-Path -LiteralPath $sdkMirror)) { $env:HORIZON_SDK_BASE = $sdkMirror }
New-Item -ItemType Directory -Path $env:HORIZON_HOME -Force | Out-Null
$ErrorActionPreference = 'Continue'
& $launcher native-build "$stage\packages" --version $Version 2>&1 | ForEach-Object { "$_" } | Tee-Object -FilePath "$stage\launcher.log"
if ($LASTEXITCODE -ne 0) { throw "Native build failed: $LASTEXITCODE" }
Write-Output "Built: $stage"
