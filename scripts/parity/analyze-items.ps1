param([Parameter(Mandatory)][string]$Java, [Parameter(Mandatory)][string]$Horizon, [Parameter(Mandatory)][string]$Out,
    [int]$Scale = 2, [int]$HorizonLatencyMs = 38)
# Measures the chest stack in the timed `items` frames of both clients (GUI scale 2, 960x540):
#   w/h   chest model bounding box in GUI px (brown pixels) around the slot (hover, pickup) or the pointer (drag, placed)
#   text  tooltip text opacity proxy: brightest text pixel above the tooltip background, 0..1
# Horizon stamps are reply times; $HorizonLatencyMs (calibrated with the window probe) is subtracted.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$regions = @{
    hover = @(312, 380, 362, 428); pickup = @(312, 380, 362, 428)
    drag = @(372, 318, 452, 400); placed = @(372, 318, 452, 400); baseline = @(312, 380, 362, 428)
}
$tipRegions = @{ hover = @(360, 330, 520, 396); placed = @(440, 296, 600, 362) }
function Get-StackMetrics([string]$path, [string]$phase) {
    $bm = [Drawing.Bitmap]::new($path)
    try {
        $r = $regions[$phase]
        $x0 = 9999; $x1 = -1; $y0 = 9999; $y1 = -1
        for ($y = $r[1]; $y -lt $r[3]; $y++) {
            for ($x = $r[0]; $x -lt $r[2]; $x++) {
                $c = $bm.GetPixel($x, $y)
                if ($c.R - $c.B -gt 45 -and $c.R -gt 60 -and $c.G -gt 25) {
                    if ($x -lt $x0) { $x0 = $x }; if ($x -gt $x1) { $x1 = $x }; if ($y -lt $y0) { $y0 = $y }; if ($y -gt $y1) { $y1 = $y }
                }
            }
        }
        $text = $null
        if ($tipRegions.ContainsKey($phase)) {
            $t = $tipRegions[$phase]; $best = 0; $bg = 255
            # Tooltip background: dark violet pixels (R and B above G); its box bounds the text search.
            $bx0 = 9999; $bx1 = -1; $by0 = 9999; $by1 = -1
            for ($y = $t[1]; $y -lt $t[3]; $y++) {
                for ($x = $t[0]; $x -lt $t[2]; $x++) {
                    $c = $bm.GetPixel($x, $y)
                    if ($c.R -lt 60 -and $c.B -lt 80 -and $c.B -gt $c.G + 3) {
                        $lo = [math]::Min($c.R, [math]::Min($c.G, $c.B)); if ($lo -lt $bg) { $bg = $lo }
                        if ($x -lt $bx0) { $bx0 = $x }; if ($x -gt $bx1) { $bx1 = $x }; if ($y -lt $by0) { $by0 = $y }; if ($y -gt $by1) { $by1 = $y }
                    }
                }
            }
            for ($y = $by0 + 4; $y -le $by1 - 4; $y++) {
                for ($x = $bx0 + 4; $x -le $bx1 - 4; $x++) {
                    $c = $bm.GetPixel($x, $y)
                    $lo = [math]::Min($c.R, [math]::Min($c.G, $c.B))
                    if ($lo -gt $best) { $best = $lo }
                }
            }
            if ($bg -lt 255) { $text = [math]::Round([math]::Max(0, ($best - $bg) / (255 - $bg)), 2) } else { $text = 'no-bg' }
        }
        [pscustomobject]@{
            w = if ($x1 -ge 0) { [math]::Round(($x1 - $x0 + 1) / $Scale, 1) } else { $null }
            h = if ($y1 -ge 0) { [math]::Round(($y1 - $y0 + 1) / $Scale, 1) } else { $null }
            text = $text
        }
    } finally { $bm.Dispose() }
}
$rows = foreach ($client in @(@{ n = 'java'; d = $Java; lag = 0 }, @{ n = 'horizon'; d = $Horizon; lag = $HorizonLatencyMs })) {
    foreach ($f in Get-ChildItem $client.d -Filter '*.png' | Where-Object { $_.BaseName -match '^(baseline|hover|pickup|drag|placed)-\d+-\d+$' }) {
        $p = $f.BaseName.Split('-')
        $m = Get-StackMetrics $f.FullName $p[0]
        [pscustomobject]@{ client = $client.n; phase = $p[0]; ms = [int]$p[2] - $client.lag; w = $m.w; h = $m.h; text = $m.text }
    }
}
New-Item -ItemType Directory -Force -Path $Out | Out-Null
$rows | Sort-Object phase, ms, client | Export-Csv "$Out\items.csv"
$rows | Sort-Object phase, ms, client | Format-Table -AutoSize | Out-String -Width 100
