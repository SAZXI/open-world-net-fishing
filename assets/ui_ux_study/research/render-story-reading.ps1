param([string]$OutputPath = (Join-Path $PSScriptRoot "story-reading-concept.png"))
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing
$bitmap = [System.Drawing.Bitmap]::new(1400, 790)
$g = [System.Drawing.Graphics]::FromImage($bitmap)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
function Color-FromHex($hex) { [System.Drawing.ColorTranslator]::FromHtml($hex) }
function Fill-Box($x, $y, $w, $h, $color) {
    $brush = [System.Drawing.SolidBrush]::new((Color-FromHex $color))
    try { $g.FillRectangle($brush, [single]$x, [single]$y, [single]$w, [single]$h) }
    finally { $brush.Dispose() }
}
function Fill-RoundedBox($x, $y, $w, $h, $radius, $color) {
    $path = [System.Drawing.Drawing2D.GraphicsPath]::new()
    $d = 2 * $radius
    $path.AddArc($x, $y, $d, $d, 180, 90)
    $path.AddArc(($x+$w-$d), $y, $d, $d, 270, 90)
    $path.AddArc(($x+$w-$d), ($y+$h-$d), $d, $d, 0, 90)
    $path.AddArc($x, ($y+$h-$d), $d, $d, 90, 90)
    $path.CloseFigure()
    $brush = [System.Drawing.SolidBrush]::new((Color-FromHex $color))
    try { $g.FillPath($brush, $path) } finally { $brush.Dispose(); $path.Dispose() }
}
function Fill-Polygon($coordinates, $color) {
    $points = [System.Drawing.PointF[]]@(
        for ($i=0; $i -lt $coordinates.Count; $i+=2) {
            [System.Drawing.PointF]::new($coordinates[$i], $coordinates[($i+1)])
        }
    )
    $brush = [System.Drawing.SolidBrush]::new((Color-FromHex $color))
    try { $g.FillPolygon($brush, $points) } finally { $brush.Dispose() }
}
function Draw-Label($text, $x, $y, $width, $height, $size, $color, [bool]$bold = $false) {
    $style = if ($bold) { [System.Drawing.FontStyle]::Bold } else { [System.Drawing.FontStyle]::Regular }
    $font = [System.Drawing.Font]::new("Segoe UI", $size, $style, [System.Drawing.GraphicsUnit]::Pixel)
    $brush = [System.Drawing.SolidBrush]::new((Color-FromHex $color))
    $rect = [System.Drawing.RectangleF]::new($x, $y, $width, $height)
    try { $g.DrawString($text, $font, $brush, $rect) } finally { $font.Dispose(); $brush.Dispose() }
}
function Draw-Coast($x, $y) {
    Fill-Box $x $y 650 490 "#88B3B7"
    Fill-Polygon @($x,($y+142),($x+92),($y+70),($x+155),($y+110),($x+275),($y+38),($x+380),($y+124),($x+493),($y+58),($x+650),($y+129),($x+650),($y+210),$x,($y+210)) "#638F9A"
    Fill-Box $x ($y+163) 650 327 "#326B80"
    Fill-Polygon @($x,($y+240),($x+130),($y+210),($x+285),($y+250),($x+455),($y+210),($x+650),($y+235),($x+650),($y+490),$x,($y+490)) "#28566D"
    Fill-Polygon @($x,($y+385),($x+155),($y+330),($x+300),($y+360),($x+490),($y+310),($x+650),($y+340),($x+650),($y+490),$x,($y+490)) "#21475D"
    Fill-Polygon @(($x+15),($y+320),($x+98),($y+298),($x+130),($y+315),($x+55),($y+335)) "#8B7258"
    Fill-Polygon @(($x+540),($y+310),($x+614),($y+299),($x+633),($y+310),($x+563),($y+321)) "#B6A185"
    Fill-Polygon @(($x+581),($y+299),($x+583),($y+244),($x+612),($y+296)) "#E6D6B0"
}
try {
    Fill-Box 0 0 1400 790 "#10232E"
    Draw-Label "DRIFT ISLES  /  INTERFACE STUDY" 32 20 700 24 15 "#A8D4D5" $true
    Draw-Label "Dialogue reading layouts" 32 46 900 52 36 "#F3F5EF" $true
    Draw-Label "Episode 15  ·  Line 4 of 4  ·  Concept comparison" 32 100 1000 28 18 "#C7D9DB"
    Draw-Label "A  /  Compact panel" 32 145 650 36 23 "#F3F5EF" $true
    Draw-Label "B  /  Reading panel" 718 145 650 36 23 "#F3F5EF" $true
    Draw-Coast 32 187
    Draw-Coast 718 187
    $quote = "Give the cold wind an hour to settle, lad. She rushes because she's scared of losing what's left—and you hold fast for the same reason."
    foreach ($layout in @("compact", "reading")) {
        if ($layout -eq "compact") { $x=150; $w=414; $y=287; $h=285; $size=16 }
        else { $x=754; $w=578; $y=261; $h=341; $size=21 }
        Fill-RoundedBox $x $y $w $h 16 "#142936"
        Draw-Label "CHAPTER 6  /  EPISODE 15" ($x+20) ($y+16) ($w-40) 24 13 "#A4C5CC" $true
        Draw-Label "Cold Shoulder" ($x+20) ($y+42) ($w-40) 34 24 "#F3F5EF" $true
        Fill-Box ($x+20) ($y+83) ($w-40) 1 "#45616C"
        Draw-Label "Brisk" ($x+20) ($y+94) 100 28 18 "#F4C86B" $true
        Draw-Label "Ice Fisher  ·  4 / 4" ($x+120) ($y+96) ($w-140) 25 15 "#C7D9DB"
        Fill-RoundedBox ($x+20) ($y+128) ($w-40) ($h-191) 8 "#203B48"
        Draw-Label $quote ($x+30) ($y+135) ($w-60) ($h-205) $size "#F3F5EF"
        Fill-RoundedBox ($x+20) ($y+$h-49) 88 35 8 "#203B48"
        Draw-Label "Previous" ($x+29) ($y+$h-43) 76 25 14 "#F3F5EF"
        Fill-RoundedBox ($x+$w-112) ($y+$h-49) 92 35 8 "#F4C86B"
        Draw-Label "Finish" ($x+$w-90) ($y+$h-43) 64 25 15 "#142936" $true
    }
    Draw-Label "More of the world remains visible." 32 695 640 30 18 "#F3F5EF" $true
    Draw-Label "Test readability as text grows." 32 728 640 28 16 "#C7D9DB"
    Draw-Label "More space for enlarged dialogue." 718 695 650 30 18 "#F3F5EF" $true
    Draw-Label "Test whether the panel obscures play." 718 728 650 28 16 "#C7D9DB"
    $bitmap.Save($OutputPath, [System.Drawing.Imaging.ImageFormat]::Png)
} finally { $g.Dispose(); $bitmap.Dispose() }
