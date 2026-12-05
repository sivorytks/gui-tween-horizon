param([Parameter(Mandatory)][string]$Glob, [int]$X = 300, [int]$Scale = 2)
# Prints "ms top_px top_gui" for captured frames: the first row (from the top) at column X whose pixel is the
# container panel's light border/background (~C6C6C6 or white). Frame names end in -<ms>.png.
Add-Type -AssemblyName System.Drawing
foreach ($f in Get-ChildItem $Glob | Sort-Object { [int]($_.BaseName -replace '.*-', '') }) {
    $bm = [Drawing.Bitmap]::FromFile($f.FullName); $top = -1
    for ($y = 0; $y -lt $bm.Height; $y++) {
        $c = $bm.GetPixel($X, $y)
        if (($c.R -ge 190 -and $c.G -ge 190 -and $c.B -ge 190) -and [Math]::Abs($c.R - $c.B) -lt 8) { $top = $y; break }
    }
    $bm.Dispose()
    "{0} {1} {2}" -f ($f.BaseName -replace '.*-', ''), $top, $(if ($top -ge 0) { [Math]::Round($top / $Scale, 1) } else { '' })
}
