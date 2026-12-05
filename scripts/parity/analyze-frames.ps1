param([Parameter(Mandatory)][ValidateSet('hud', 'overlays', 'motion')][string]$Scenario,
    [Parameter(Mandatory)][string]$Java, [Parameter(Mandatory)][string]$Horizon, [Parameter(Mandatory)][string]$Out,
    [int]$Scale = 2, [int]$HorizonLatencyMs = 38)
# Measures HUD/overlay elements in timed frames (<phase>-<NN>-<ms>.png) of both clients at the same GUI scale.
# Each probe is a GUI-pixel region plus a colour class; per frame it reports the bounding box of matching pixels
# (w, h, x0, y0, cx in GUI px), the matching area n, `peak` (brightest min channel, text opacity proxy) and
# `diff` (GUI px^2 that differ from the last frame of the same phase, i.e. distance from the settled pose).
# Horizon stamps are reply times; $HorizonLatencyMs (calibrated with the window probe) is subtracted.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Add-Type -TypeDefinition @'
using System;
public static class FrameProbe {
    static bool Match(int kind, int r, int g, int b) {
        int lo = Math.Min(r, Math.Min(g, b));
        switch (kind) {
            case 1: return r - b > 45 && r > 60 && g > 25;                       // wood: planks, bow
            case 2: return lo > 200;                                               // white: text, selector, boss fill
            case 3: return g > 180 && g - r > 60 && g - b > 120;                   // experience number green
            case 4: return lo > 140 && Math.Abs(r - b) < 40 && Math.Abs(r - g) < 40; // armor icon grey
            case 5: return b - r < 60 && !(lo > 200);                              // boss bar body (not sky, not text)
            case 6: return b < 200 && b > r + 30;                                  // dimmed sky behind the chat box
            default: return false;
        }
    }
    // Returns n, x0, y0, x1, y1, diff, peak in framebuffer pixels (x0 = -1 when nothing matched).
    public static double[] Measure(int[] a, int[] r, int w, int h, int x0, int y0, int x1, int y1, int kind) {
        int n = 0, bx0 = int.MaxValue, by0 = int.MaxValue, bx1 = -1, by1 = -1, diff = 0, peak = 0;
        for (int y = Math.Max(0, y0); y < Math.Min(h, y1); y++) for (int x = Math.Max(0, x0); x < Math.Min(w, x1); x++) {
            int c = a[y * w + x]; int R = (c >> 16) & 255, G = (c >> 8) & 255, B = c & 255;
            if (Match(kind, R, G, B)) { n++; bx0 = Math.Min(bx0, x); by0 = Math.Min(by0, y); bx1 = Math.Max(bx1, x); by1 = Math.Max(by1, y); }
            peak = Math.Max(peak, Math.Min(R, Math.Min(G, B)));
            if (r != null) { int q = r[y * w + x]; if (Math.Abs(R - ((q >> 16) & 255)) + Math.Abs(G - ((q >> 8) & 255)) + Math.Abs(B - (q & 255)) > 48) diff++; }
        }
        return new double[] { n, bx1 < 0 ? -1 : bx0, by0, bx1, by1, diff, peak };
    }
}
'@
# GDI+ is loaded by PowerShell; pixels are handed to the C# probe as ARGB ints.
function Read-Pixels([string]$path) {
    $bm = [Drawing.Bitmap]::new($path)
    try {
        $d = $bm.LockBits([Drawing.Rectangle]::new(0, 0, $bm.Width, $bm.Height), 'ReadOnly', 'Format32bppArgb')
        $px = [int[]]::new($bm.Width * $bm.Height); [Runtime.InteropServices.Marshal]::Copy($d.Scan0, $px, 0, $px.Length); $bm.UnlockBits($d)
        @{ px = $px; w = $bm.Width; h = $bm.Height }
    } finally { $bm.Dispose() }
}
# Probes: phase -> list of @(tag, kind, x0, y0, x1, y1) in GUI px (480x270 GUI at scale 2).
$kinds = @{ none = 0; wood = 1; white = 2; green = 3; armor = 4; boss = 5; dim = 6 }
$probes = if ($Scenario -eq 'hud') {
    $planks = @('planks', 'wood', 162, 236, 198, 270); $name = @('name', 'white', 218, 198, 300, 222)
    $sword = @('sword', 'none', 140, 236, 180, 270); $bow = @('bow', 'wood', 180, 232, 222, 270)
    $armor = @('armor', 'armor', 140, 212, 240, 231)
    @{ select = @($planks, $name); rewind = @($planks, $name, $sword); attack = @(, $sword); use = @(, $bow); release = @(, $bow)
       xp = @(, @('xp', 'green', 205, 214, 275, 241)); 'armor-up' = @(, $armor); 'armor-down' = @(, $armor)
       lack = @(, @('selector', 'white', 136, 244, 184, 270)) }
} elseif ($Scenario -eq 'overlays') {
    $bar = @('chatbox', 'dim', 2, 200, 240, 270); $boss = @('boss', 'boss', 90, 0, 390, 24)
    @{ 'chat-open' = @(, $bar); 'chat-close' = @(, $bar); 'chat-message' = @(, @('message', 'white', 0, 160, 330, 231))
       'boss-open' = @(, $boss); 'boss-hurt' = @(, @('fill', 'white', 90, 11, 390, 19)); 'boss-close' = @(, $boss) }
} else {
    # Motion probes at GUI scale 2 in 960x540 (leftPos 152, topPos 52).
    @{ move = @(@('path', 'wood', 156, 132, 216, 214), @('dest', 'wood', 156, 132, 180, 156))
       swap = @(@('path', 'wood', 156, 132, 254, 214), @('dest', 'wood', 228, 190, 254, 214))
       same = @(, @('twin', 'wood', 210, 189, 235, 214))
       place = @(, @('slot', 'wood', 192, 150, 217, 175))
       quick = @(, @('slots', 'wood', 156, 150, 217, 175))
       output = @(, @('result', 'wood', 302, 76, 326, 100)) }
}
$rows = foreach ($client in @(@{ n = 'java'; d = $Java; lag = 0 }, @{ n = 'horizon'; d = $Horizon; lag = $HorizonLatencyMs })) {
    $files = Get-ChildItem $client.d -Filter '*.png' | Where-Object { $_.Length -gt 0 -and $_.BaseName -match '^(.+)-(\d+)-(\d+)$' -and $probes.ContainsKey($Matches[1]) }
    foreach ($group in $files | Group-Object { $_.BaseName -replace '-\d+-\d+$', '' }) {
        $ordered = $group.Group | Sort-Object { [int]$_.BaseName.Split('-')[-2] }
        $rest = Read-Pixels $ordered[-1].FullName
        foreach ($f in $ordered) {
            $img = Read-Pixels $f.FullName
            $ms = [int]$f.BaseName.Split('-')[-1] - $client.lag
            foreach ($p in $probes[$group.Name]) {
                $m = [FrameProbe]::Measure($img.px, $rest.px, $img.w, $img.h, $p[2] * $Scale, $p[3] * $Scale, $p[4] * $Scale, $p[5] * $Scale, $kinds[$p[1]])
                $hit = $m[1] -ge 0
                [pscustomobject]@{
                    client = $client.n; phase = $group.Name; probe = $p[0]; ms = $ms
                    n = [math]::Round($m[0] / ($Scale * $Scale), 1)
                    w = if ($hit) { [math]::Round(($m[3] - $m[1] + 1) / $Scale, 1) } else { $null }
                    h = if ($hit) { [math]::Round(($m[4] - $m[2] + 1) / $Scale, 1) } else { $null }
                    x0 = if ($hit) { [math]::Round($m[1] / $Scale, 1) } else { $null }
                    y0 = if ($hit) { [math]::Round($m[2] / $Scale, 1) } else { $null }
                    cx = if ($hit) { [math]::Round(($m[1] + $m[3] + 1) / 2 / $Scale, 1) } else { $null }
                    diff = [math]::Round($m[5] / ($Scale * $Scale), 1); peak = $m[6]
                }
            }
        }
    }
}
$outDir = (New-Item -ItemType Directory -Force -Path $Out).FullName
$rows | Sort-Object phase, probe, client, ms | Export-Csv "$outDir\$Scenario.csv" -NoTypeInformation
# Chart: one panel per phase/probe; x = ms after input, y = settled-pose distance (diff, GUI px^2) and bbox width.
$keys = $rows | Select-Object phase, probe -Unique | Sort-Object phase, probe
$cols = 4; $W = 330; $H = 200; $pad = 34
$bmp = [Drawing.Bitmap]::new($W * $cols, $H * [math]::Ceiling($keys.Count / $cols))
$g = [Drawing.Graphics]::FromImage($bmp); $g.SmoothingMode = 'AntiAlias'; $g.Clear([Drawing.Color]::White)
$font = [Drawing.Font]::new('Segoe UI', 8)
$colors = @{ java = [Drawing.Color]::FromArgb(31, 119, 180); horizon = [Drawing.Color]::FromArgb(214, 39, 40) }
$i = 0
foreach ($k in $keys) {
    $ox = ($i % $cols) * $W; $oy = [math]::Floor($i / $cols) * $H
    $sel = $rows | Where-Object { $_.phase -eq $k.phase -and $_.probe -eq $k.probe }
    $tmax = [math]::Max(200, ($sel | Measure-Object ms -Maximum).Maximum)
    $vmax = [math]::Max(1, ($sel | Measure-Object diff -Maximum).Maximum)
    $g.DrawString("$($k.phase) / $($k.probe): diff to settled (solid), width (dashed)", $font, [Drawing.Brushes]::Black, $ox + 4, $oy + 2)
    $g.DrawRectangle([Drawing.Pens]::LightGray, $ox + $pad, $oy + 18, $W - $pad - 8, $H - $pad - 18)
    $g.DrawString("$tmax ms", $font, [Drawing.Brushes]::Gray, $ox + $W - 50, $oy + $H - $pad + 2)
    $g.DrawString("$vmax", $font, [Drawing.Brushes]::Gray, $ox + 2, $oy + 18)
    $wmax = [math]::Max(1, ($sel | Where-Object { $null -ne $_.w } | Measure-Object w -Maximum).Maximum)
    foreach ($cl in 'java', 'horizon') {
        $pen = [Drawing.Pen]::new($colors[$cl], 2); $dash = [Drawing.Pen]::new($colors[$cl], 1); $dash.DashStyle = 'Dash'
        $prev = $null; $prevW = $null
        foreach ($p in $sel | Where-Object client -eq $cl | Sort-Object ms) {
            $x = $ox + $pad + [math]::Max(0, $p.ms) / $tmax * ($W - $pad - 8)
            $pt = [Drawing.PointF]::new($x, $oy + 18 + ($H - $pad - 18) * (1 - $p.diff / $vmax))
            if ($prev) { $g.DrawLine($pen, $prev, $pt) }; $prev = $pt
            if ($null -ne $p.w) {
                $pw = [Drawing.PointF]::new($x, $oy + 18 + ($H - $pad - 18) * (1 - $p.w / $wmax))
                if ($prevW) { $g.DrawLine($dash, $prevW, $pw) }; $prevW = $pw
            }
        }
    }
    $i++
}
$bmp.Save("$outDir\$Scenario.png"); $g.Dispose(); $bmp.Dispose()
"Wrote $outDir\$Scenario.csv and $Scenario.png"
