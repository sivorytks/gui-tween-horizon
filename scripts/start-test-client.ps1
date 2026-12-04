param([Parameter(Mandatory)][string]$Candidate, [string]$Name = 'run1', [switch]$Vanilla)
# Starts a hidden standalone Horizon client with the built candidate and a control socket.
$ErrorActionPreference = 'Stop'
$project = Split-Path $PSScriptRoot -Parent
$home_ = Join-Path $project 'target\launcher-home'
$version = (Get-Content "$home_\instances.json" -Raw | ConvertFrom-Json).instances.horizon.version
if ($Vanilla) { $version = 'nightly-2026-11-18-0b14f8a' } elseif ($version -notmatch '^native-0b14f8a-[a-f0-9]+$') { throw "Unexpected native version: $version" }
$base = Join-Path $project "target\runs\$Candidate-$Name"
$run = Join-Path $base 'standalone'; $visual = Join-Path $base 'visual'
if (Test-Path $base) { throw "Run already exists: $base" }
Copy-Item -LiteralPath "$home_\versions\$version" -Destination $run -Recurse
New-Item -ItemType Directory -Path $visual | Out-Null
$fixture = 'C:\Users\admin\Desktop\smooth scrolling port\smooth-scrolling-port\target\launcher-test\chat-alpha02\visual'
Copy-Item -LiteralPath "$fixture\options.txt", "$fixture\horizon-graphics.txt" -Destination $visual
$resources = Join-Path $home_ 'versions\nightly-2026-11-18-0b14f8a\.local\horizon-client\26.3'
$arguments = @('--resources', ('"' + $resources + '"'), '--game-dir', ('"' + $visual + '"'),
    '--home', ('"' + $visual + '"'), '--control', '--control-socket', ('"' + $visual + '/control.json"'),
    '--width', '960', '--height', '540', '--render-distance', '2',
    '--world', 'Tween-Test', '--creative', '--test-terrain')
$proc = Start-Process -FilePath "$run\horizon-client.exe" -ArgumentList $arguments -WorkingDirectory $run -WindowStyle Hidden `
    -RedirectStandardOutput "$visual\client.stdout" -RedirectStandardError "$visual\client.stderr" -PassThru
Write-Output "Test client PID $($proc.Id); run dir $base"
