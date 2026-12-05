param([Parameter(Mandatory)][string]$Java, [Parameter(Mandatory)][string]$Horizon, [Parameter(Mandatory)][string]$Out,
    [int]$Scale = 2, [int]$PanelW = 176, [int]$PanelH = 166)
# Measures the inventory window in timed frames (<phase>-<NN>-<ms>.png) of both clients:
#   dy    panel top edge minus its rest position, GUI px (searched in the panel's centre column)
#   item  contrast of the hotbar slot 0 item against the slot background, 1 = as at rest
#   dim   luminance of a world strip right of the panel relative to the frame with no screen
# Writes a CSV and a PNG chart per phase.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
function Measure-Frame([string]$path) {
    $bm = [Drawing.Bitmap]::new($path)
    try {
        $w = $bm.Width; $h = $bm.Height
        $cx = [int]($w / 2)
        $top = $null
        for ($y = 0; $y -lt $h - 4; $y++) {
            $ok = $true
            foreach ($d in 0, 2, 4) {
                $c = $bm.GetPixel($cx, $y + $d)
                if ([math]::Abs($c.R - 198) -gt 8 -or [math]::Abs($c.G - 198) -gt 8 -or [math]::Abs($c.B - 198) -gt 8) { $ok = $false; break }
            }
            if ($ok) { $top = $y; break }
        }
        $lum = 0; $n = 0
        for ($y = 80; $y -lt 400; $y += 8) { for ($x = $w - 250; $x -lt $w - 20; $x += 8) { $c = $bm.GetPixel($x, $y); $lum += $c.R + $c.G + $c.B; $n++ } }
        $item = $null
        if ($null -ne $top) {
            $left = [int](($w - $PanelW * $Scale) / 2)
            $sx = $left + 8 * $Scale; $sy = $top + 142 * $Scale
            $acc = 0; $m = 0
            for ($y = $sy + 2; $y -lt $sy + 13 * $Scale; $y += 2) {
                for ($x = $sx + 2; $x -lt $sx + 13 * $Scale; $x += 2) {
                    if ($y -lt $h -and $x -lt $w) { $c = $bm.GetPixel($x, $y); $acc += [math]::Abs($c.R - 139) + [math]::Abs($c.G - 139) + [math]::Abs($c.B - 139); $m++ }
                }
            }
            if ($m) { $item = $acc / $m }
        }
        $probe = $bm.GetPixel(2, 2)
        # Probe colour: marker 200 plus open/close ticks x 20 (either channel order).
        $pr = if ([math]::Abs($probe.B - 200) -le 2) { @(($probe.R / 20.0), ($probe.G / 20.0)) } elseif ([math]::Abs($probe.R - 200) -le 2) { @(($probe.B / 20.0), ($probe.G / 20.0)) } else { $null }
        [pscustomobject]@{ top = $top; lum = $lum / $n; item = $item; h = $h; probe = $pr }
    } finally { $bm.Dispose() }
}
$rows = @()
$javaTicks = @{}
# The counters are advanced after the frame is drawn: a frame shows the previous frame's values.
if (Test-Path "$Java\ticks.csv") {
    $prev = $null
    Import-Csv "$Java\ticks.csv" | ForEach-Object {
        $shown = if ($prev -and $prev.phase -eq $_.phase) { $prev } else { [pscustomobject]@{ open_tick = 0; close_tick = 8 } }
        $javaTicks["$($_.phase)-$([int]$_.ms)"] = $shown
        $prev = $_
    }
}
foreach ($client in @(@{ n = 'java'; d = $Java }, @{ n = 'horizon'; d = $Horizon })) {
    $files = Get-ChildItem $client.d -Filter '*.png' | Where-Object { $_.BaseName -match '^(open|close|reopen|interrupt)-\d+-\d+$' }
    $m = foreach ($f in $files) {
        $parts = $f.BaseName.Split('-')
        $r = Measure-Frame $f.FullName
        $closing = $parts[0] -in 'close', 'interrupt'
        $tick = $null
        if ($client.n -eq 'horizon' -and $r.probe) { $tick = if ($closing) { $r.probe[1] } else { $r.probe[0] } }
        if ($client.n -eq 'java') { $jt = $javaTicks["$($parts[0])-$([int]$parts[2])"]; if ($jt) { $tick = if ($closing) { 8 - [double]$jt.close_tick } else { [double]$jt.open_tick } } }
        [pscustomobject]@{ client = $client.n; phase = $parts[0]; ms = [int]$parts[2]; tick = $tick; top = $r.top; lum = $r.lum; item = $r.item; h = $r.h }
    }
    $restTop = [math]::Round(($m[0].h - $PanelH * $Scale) / 2)
    $rest = $m | Where-Object { $_.phase -eq 'open' } | Sort-Object ms | Select-Object -Last 1
    $world = $m | Where-Object { $_.phase -eq 'close' } | Sort-Object ms | Select-Object -Last 1
    foreach ($x in $m) {
        $rows += [pscustomobject]@{
            client = $x.client; phase = $x.phase; ms = $x.ms; tick = if ($null -ne $x.tick) { [math]::Round($x.tick, 2) } else { $null }
            dy = if ($null -ne $x.top) { [math]::Round(($x.top - $restTop) / $Scale, 1) } else { $null }
            item = if ($null -ne $x.item -and $rest.item) { [math]::Round($x.item / $rest.item, 2) } else { $null }
            dim = if ($world.lum) { [math]::Round($x.lum / $world.lum, 2) } else { $null }
        }
    }
}
New-Item -ItemType Directory -Force -Path $Out | Out-Null
$rows | Sort-Object phase, client, ms | Export-Csv "$Out\window.csv" -NoTypeInformation
# Chart: one panel per phase, dy (left axis, GUI px) and item/dim (0..1, scaled onto the same plot).
$phases = 'open', 'close', 'interrupt'
$W = 420; $H = 300; $pad = 40
$bmp = [Drawing.Bitmap]::new($W * $phases.Count, $H)
$g = [Drawing.Graphics]::FromImage($bmp); $g.SmoothingMode = 'AntiAlias'; $g.Clear([Drawing.Color]::White)
$font = [Drawing.Font]::new('Segoe UI', 8)
$colors = @{ java = [Drawing.Color]::FromArgb(31, 119, 180); horizon = [Drawing.Color]::FromArgb(214, 39, 40) }
$i = 0
foreach ($ph in $phases) {
    $ox = $i * $W
    $g.DrawString("$ph  x: animation tick; solid: panel dy (GUI px); dashed: item opacity x100", $font, [Drawing.Brushes]::Black, $ox + 4, 4)
    $g.DrawRectangle([Drawing.Pens]::LightGray, $ox + $pad, 20, $W - $pad - 10, $H - $pad - 20)
    $tmax = 10; $vmin = -10; $vmax = 310
    $px = { param($t) $ox + $pad + ($t / $tmax) * ($W - $pad - 10) }
    $py = { param($v) 20 + ($H - $pad - 20) * (1 - ($v - $vmin) / ($vmax - $vmin)) }
    foreach ($t in 0, 2, 4, 6, 8, 10) { $g.DrawString("$t", $font, [Drawing.Brushes]::Gray, (& $px $t) - 8, $H - $pad + 2) }
    foreach ($v in 0, 100, 200, 300) { $g.DrawString("$v", $font, [Drawing.Brushes]::Gray, $ox + 4, (& $py $v) - 6) }
    foreach ($cl in 'java', 'horizon') {
        $pts = $rows | Where-Object { $_.client -eq $cl -and $_.phase -eq $ph -and $null -ne $_.tick } | Sort-Object tick
        $pen = [Drawing.Pen]::new($colors[$cl], 2)
        $dash = [Drawing.Pen]::new($colors[$cl], 1.5); $dash.DashStyle = 'Dash'
        $prev = $null; $prevI = $null
        foreach ($p in $pts) {
            if ($null -ne $p.dy) {
                $pt = [Drawing.PointF]::new((& $px $p.tick), (& $py $p.dy))
                $g.FillEllipse([Drawing.SolidBrush]::new($colors[$cl]), $pt.X - 2, $pt.Y - 2, 4, 4)
                if ($prev) { $g.DrawLine($pen, $prev, $pt) }; $prev = $pt
            }
            if ($null -ne $p.item) {
                $pi = [Drawing.PointF]::new((& $px $p.tick), (& $py ($p.item * 100)))
                if ($prevI) { $g.DrawLine($dash, $prevI, $pi) }; $prevI = $pi
            }
        }
    }
    $g.DrawString('java', $font, [Drawing.SolidBrush]::new($colors.java), $ox + $W - 90, $H - 18)
    $g.DrawString('horizon', $font, [Drawing.SolidBrush]::new($colors.horizon), $ox + $W - 55, $H - 18)
    $i++
}
$bmp.Save("$Out\window.png"); $g.Dispose(); $bmp.Dispose()
$rows | Sort-Object phase, client, ms | Select-Object client, phase, ms, tick, dy, item, dim | Format-Table -AutoSize | Out-String -Width 120
