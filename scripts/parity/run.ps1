# Compares Rust easing output with the upstream Java implementation (bit patterns of f32 results).
$ErrorActionPreference = 'Stop'
$project = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$java = 'C:\Users\admin\AppData\Roaming\PrismLauncher\java\java-runtime-epsilon\bin\java.exe'
$tmp = Join-Path $project 'target\parity'
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory $tmp -Force | Out-Null
$up = Join-Path $project 'upstream\GUI-Tween\common\src\main\java\com\remarxk\guitween\util'
function Flatten([string]$text) { ($text -replace 'package [^;]+;', '') -replace 'import com[^;]+;', '' }
Set-Content "$tmp\Ease.java" (Flatten (Get-Content "$up\Ease.java" -Raw))
# TweenUtil minus the Minecraft-dependent colour helper.
$src = Flatten (Get-Content "$up\TweenUtil.java" -Raw)
$src = $src -replace 'import net\.minecraft\.util\.Mth;', ''
$src = $src -replace '(?s)public static int blinkWhiteRedstonePingPong.*$', '}'
Set-Content "$tmp\TweenUtil.java" $src
Set-Content "$tmp\Parity.java" (Flatten (Get-Content "$PSScriptRoot\Parity.java" -Raw))
$javaOut = & $java "$tmp\Parity.java" 2>&1
if ($LASTEXITCODE -ne 0) { $javaOut | Select-Object -First 10; throw 'Java run failed (a JDK with the compiler is required).' }
$rustOut = & "$project\scripts\cargo.ps1" run --offline --quiet --example parity 2>&1
$a = @($javaOut); $b = @($rustOut | Where-Object { $_ -match '^[A-Z_]+ ' })
if ($a.Count -ne $b.Count) { throw "Curve count differs: java $($a.Count), rust $($b.Count)" }
$bad = 0; $exact = 0
for ($i = 0; $i -lt $a.Count; $i++) {
    $ja = $a[$i].Split(' '); $rb = $b[$i].Split(' ')
    for ($k = 1; $k -lt $ja.Length; $k++) {
        $x = [Convert]::ToUInt32($ja[$k], 16); $y = [Convert]::ToUInt32($rb[$k], 16)
        if ($x -eq $y) { $exact++; continue }
        $fx = [BitConverter]::ToSingle([BitConverter]::GetBytes($x), 0); $fy = [BitConverter]::ToSingle([BitConverter]::GetBytes($y), 0)
        if ([Math]::Abs($fx - $fy) -gt 1e-6) { $bad++; if ($bad -le 10) { "{0} i={1}: java {2} rust {3}" -f $ja[0], ($k - 1), $fx, $fy } }
    }
}
if ($bad) { throw "$bad mismatches" }
"$($a.Count) curves x 201 samples: no mismatch above 1e-6 ($exact bit-exact)."
