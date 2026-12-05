# Exact Horizon SDK pins and project-local copies of already installed build inputs.
$script:DefaultNightly = 'nightly-2026-11-18-0b14f8a'

function Read-NightlyTarget([string]$Version, [string]$LauncherHome, [string]$CachedBuildRoot) {
    if ($Version -notmatch '^nightly-\d{4}-\d{2}-\d{2}-[a-f0-9]{7}$') {
        throw "Use an exact installed Horizon nightly (nightly-YYYY-MM-DD-abcdef0): $Version"
    }
    $short = $Version.Substring($Version.Length - 7)
    # Horizon's Windows launcher uses an ASCII ProgramData build cache when its home contains a space.
    $resolved = (Resolve-Path -LiteralPath $LauncherHome).Path
    $hash = [Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($resolved))
    $buildRoot = if ($resolved -cmatch '^[!-~]+$') { $resolved } else {
        $key = [Convert]::ToHexString($hash).Substring(0, 8).ToLowerInvariant()
        Join-Path $env:ProgramData "horizon-launcher-$key"
    }
    $local = Join-Path $buildRoot 'native'
    $roots = @()
    if ($CachedBuildRoot) { $roots += (Join-Path (Resolve-Path -LiteralPath $CachedBuildRoot).Path 'native') }
    $roots += $local
    foreach ($root in $roots) {
        $sdkRoot = Join-Path $root 'sdk'
        if (!(Test-Path -LiteralPath $sdkRoot -PathType Container)) { continue }
        foreach ($folder in Get-ChildItem -LiteralPath $sdkRoot -Directory -Filter "$short*") {
            $path = Join-Path $folder.FullName 'sdk.json'
            if (!(Test-Path -LiteralPath $path -PathType Leaf)) { continue }
            $index = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
            if ($index.build.commit -notmatch '^[a-f0-9]{40}$' -or
                $index.mixins.rev -notmatch '^[a-f0-9]{40}$' -or
                "nightly-$($index.build.date)-$($index.build.commit.Substring(0, 7))" -ne $Version) {
                continue
            }
            return [pscustomobject]@{
                Version = $Version; Horizon = $index.build.commit; Mixins = $index.mixins.rev
                Game = $index.build.game; Cache = $root; LocalCache = $local
            }
        }
    }
    throw "No verified launcher SDK index for $Version in the project's build cache or -CachedBuildRoot."
}

function Import-NightlyInputs($Target, [string]$LauncherHome, [string]$InstalledVersions) {
    if ($Target.Cache -ne $Target.LocalCache) {
        $commit = $Target.Horizon
        $unit = "$commit-x86_64-pc-windows-gnu"
        # Stage the cached input and its validation records. The shared launcher cache stays read-only.
        $imports = @(
            @{ Relative = "sdk/$commit"; Required = @('sdk.json') },
            @{ Relative = "source/$commit"; Required = @('.horizon-revision') },
            @{ Relative = "prebuilt/$unit"; Required = @('api.stamp', 'engine.stamp', 'runtime.stamp') }
        )
        foreach ($entry in $imports) {
            $source = Join-Path $Target.Cache $entry.Relative
            $destination = Join-Path $Target.LocalCache $entry.Relative
            $complete = @($entry.Required | Where-Object {
                !(Test-Path -LiteralPath (Join-Path $destination $_) -PathType Leaf)
            }).Count -eq 0
            if ($complete) { continue }
            $missing = $entry.Required | Where-Object {
                !(Test-Path -LiteralPath (Join-Path $source $_) -PathType Leaf)
            }
            if ($missing) { continue } # The launcher can obtain missing slices from its configured source.
            New-Item -ItemType Directory -Path $destination -Force | Out-Null
            foreach ($item in Get-ChildItem -LiteralPath $source -Force) {
                if ($item.Name -match '\.lock$|^\.last-used$') { continue }
                if ($item.Name -in $entry.Required) { continue }
                Copy-Item -LiteralPath $item.FullName -Destination $destination -Recurse -Force
            }
            foreach ($file in $entry.Required) {
                Copy-Item -LiteralPath (Join-Path $source $file) -Destination $destination -Force
            }
        }
        $versionLink = "sdk/versions/$($Target.Version)"
        $sourceLink = Join-Path $Target.Cache $versionLink
        $localLink = Join-Path $Target.LocalCache $versionLink
        if (!(Test-Path -LiteralPath $localLink) -and (Test-Path -LiteralPath $sourceLink -PathType Leaf) -and
            (Get-Content -LiteralPath $sourceLink -Raw).Trim() -eq $commit) {
            New-Item -ItemType Directory -Path (Split-Path -Parent $localLink) -Force | Out-Null
            Copy-Item -LiteralPath $sourceLink -Destination $localLink
        }
    }
    $localVersion = Join-Path $LauncherHome "versions/$($Target.Version)"
    if ($InstalledVersions) {
        $installed = Join-Path (Resolve-Path -LiteralPath $InstalledVersions).Path $Target.Version
    }
    if (!(Test-Path -LiteralPath "$localVersion/.installed")) {
        if (!$InstalledVersions) { throw "Install $($Target.Version) locally or pass -InstalledVersions to import it." }
        if (!(Test-Path -LiteralPath "$installed/.installed") -or
            !(Test-Path -LiteralPath "$installed/horizon-client.exe")) {
            throw "No installed client for $($Target.Version) at $installed."
        }
        New-Item -ItemType Directory -Path $localVersion -Force | Out-Null
        foreach ($item in Get-ChildItem -LiteralPath $installed -Force) {
            if ($item.Name -in '.local', '.installed', '.last-used') { continue }
            Copy-Item -LiteralPath $item.FullName -Destination $localVersion -Recurse -Force
        }
        Copy-Item -LiteralPath "$installed/.installed" -Destination $localVersion
    }
    $relativeResources = ".local/horizon-client/$($Target.Game)"
    $localResources = Join-Path $localVersion $relativeResources
    $resourceManifest = 'horizon-resources.json'
    if ($InstalledVersions -and !(Test-Path -LiteralPath "$localResources/$resourceManifest")) {
        $resources = Join-Path $installed $relativeResources
        if (!(Test-Path -LiteralPath "$resources/$resourceManifest" -PathType Leaf)) {
            throw "Prepare $($Target.Version) in the launcher before importing its resources."
        }
        # Copy only the prepared client assets. Publish the preparation manifest after the copy.
        $copyOptions = @('/E', '/XJ', '/R:1', '/W:1', '/NFL', '/NDL', '/NJH', '/NJS', '/NP',
            '/XF', $resourceManifest, '.horizon-prepare.lock', '.last-used')
        & robocopy $resources $localResources @copyOptions | Out-Null
        if ($LASTEXITCODE -ge 8) { throw "Could not import prepared client resources: robocopy exit $LASTEXITCODE" }
        Copy-Item -LiteralPath "$resources/$resourceManifest" -Destination $localResources
    }
}
