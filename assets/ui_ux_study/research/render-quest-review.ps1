param([string]$OutputPath = (Join-Path $PSScriptRoot 'quest-review-concept.png'))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$bitmap = [System.Drawing.Bitmap]::new(1200, 760)
$graphics = [System.Drawing.Graphics]::FromImage($bitmap)
$graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$graphics.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
function Get-Color([string]$hex) { return [System.Drawing.ColorTranslator]::FromHtml($hex) }
function Draw-Rectangle($x, $y, $w, $h, $color) {
    $brush = [System.Drawing.SolidBrush]::new((Get-Color $color))
    try { $graphics.FillRectangle($brush, [single]$x, [single]$y, [single]$w, [single]$h) } finally { $brush.Dispose() }
}
function Draw-Round($x, $y, $w, $h, $radius, $fill, $border = '') {
    $shape = [System.Drawing.Drawing2D.GraphicsPath]::new()
    $d = $radius * 2
    $shape.AddArc($x, $y, $d, $d, 180, 90)
    $shape.AddArc(($x + $w - $d), $y, $d, $d, 270, 90)
    $shape.AddArc(($x + $w - $d), ($y + $h - $d), $d, $d, 0, 90)
    $shape.AddArc($x, ($y + $h - $d), $d, $d, 90, 90)
    $shape.CloseFigure()
    $brush = [System.Drawing.SolidBrush]::new((Get-Color $fill))
    try {
        $graphics.FillPath($brush, $shape)
        if ($border) {
            $pen = [System.Drawing.Pen]::new((Get-Color $border), 1)
            try { $graphics.DrawPath($pen, $shape) } finally { $pen.Dispose() }
        }
    } finally { $brush.Dispose(); $shape.Dispose() }
}
function Draw-Polygon($coordinates, $color) {
    $points = [System.Drawing.PointF[]]@(
        for ($i = 0; $i -lt $coordinates.Count; $i += 2) {
            [System.Drawing.PointF]::new($coordinates[$i], $coordinates[($i + 1)])
        }
    )
    $brush = [System.Drawing.SolidBrush]::new((Get-Color $color))
    try { $graphics.FillPolygon($brush, $points) } finally { $brush.Dispose() }
}
function Draw-Text($value, $x, $y, $size, $color, [bool]$bold = $false) {
    $style = if ($bold) { [System.Drawing.FontStyle]::Bold } else { [System.Drawing.FontStyle]::Regular }
    $font = [System.Drawing.Font]::new('Segoe UI', $size, $style, [System.Drawing.GraphicsUnit]::Pixel)
    $brush = [System.Drawing.SolidBrush]::new((Get-Color $color))
    try { $graphics.DrawString($value, $font, $brush, [single]$x, [single]$y) }
    finally { $font.Dispose(); $brush.Dispose() }
}
function Draw-Fish($x, $y, $color) {
    Draw-Polygon @($x,($y+9),($x+11),$y,($x+24),($y+2),($x+30),($y+9),($x+22),($y+16),($x+10),($y+17)) $color
    Draw-Polygon @($x,($y+9),($x-7),($y+2),($x-7),($y+16)) $color
    Draw-Round ($x+22) ($y+6) 3 3 1 '#142B38'
}
try {
    # Coastal scene, built from flat facets.
    Draw-Rectangle 0 0 1200 760 '#A9D7D7'
    Draw-Polygon @(0,240,100,164,170,194,280,112,395,198,515,158,640,237,760,179,840,205,965,121,1050,178,1200,151,1200,300,0,300) '#719FA6'
    Draw-Polygon @(0,248,105,188,170,209,280,112,322,205,395,198,510,251,640,237,760,179,790,239,840,205,965,121,1000,215,1050,178,1200,151,1200,302,0,302) '#557F88'
    Draw-Rectangle 0 257 1200 503 '#397C8C'
    Draw-Polygon @(0,338,195,302,379,334,547,302,714,345,918,305,1200,325,1200,760,0,760) '#306A7E'
    Draw-Polygon @(0,495,195,445,330,476,519,423,740,475,930,416,1200,449,1200,760,0,760) '#285B72'
    Draw-Polygon @(0,625,170,553,301,574,480,531,647,601,820,555,1018,600,1200,540,1200,760,0,760) '#244E66'
    foreach ($wave in @(@(48,365,65),@(175,419,46),@(970,371,78),@(1060,448,65),@(75,575,72),@(1010,579,95),@(908,678,54))) {
        Draw-Polygon @($wave[0],$wave[1],($wave[0]+$wave[2]),($wave[1]-3),($wave[0]+$wave[2]-12),($wave[1]+2)) '#5891A0'
    }
    # Dock and a small boat provide scale outside the dialog.
    Draw-Polygon @(0,486,145,447,240,474,78,528,0,512) '#856C52'
    Draw-Polygon @(0,502,78,528,240,474,240,487,78,543,0,518) '#584D42'
    Draw-Polygon @(942,490,1048,474,1091,486,1055,507,976,514) '#B6A185'
    Draw-Polygon @(942,490,976,514,1055,507,1091,486,1060,519,977,526) '#5B5047'
    Draw-Polygon @(1012,476,1015,406,1054,469) '#E6D6B0'
    # Persistent HUD, subdued behind the modal.
    Draw-Round 22 20 174 44 12 '#193A4A' '#668B96'
    Draw-Text 'SUNNY ISLAND' 36 31 15 '#E3F0EF' $true
    Draw-Round 1000 20 178 44 12 '#193A4A' '#668B96'
    Draw-Text '3,250 coins' 1020 30 17 '#F4DA96' $true
    $shade = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(85, 9, 24, 34))
    try { $graphics.FillRectangle($shade, 0, 0, 1200, 760) } finally { $shade.Dispose() }
    Draw-Round 349 90 502 600 20 '#142936' '#63808A'
    Draw-Text 'BARNABY  /  SUNNY ISLAND' 374 110 13 '#A4C5CC' $true
    Draw-Text 'Review turn-in' 374 133 30 '#F3F5EF' $true
    Draw-Text 'First Haul on the Cove' 374 174 17 '#C7D9DB'
    Draw-Rectangle 374 208 452 1 '#38515D'
    Draw-Text 'FISH TO HAND OVER' 374 221 13 '#A4C5CC' $true
    Draw-Text '3 ordinary Perch selected' 374 241 18 '#F3F5EF' $true
    Draw-Round 374 273 452 137 10 '#203B48' '#385763'
    for ($i = 0; $i -lt 3; $i++) {
        $rowY = 282 + 42 * $i
        Draw-Fish 393 ($rowY + 7) '#91C8C2'
        Draw-Text 'Perch' 432 ($rowY + 1) 16 '#F3F5EF' $true
        Draw-Text (@('0.8 kg','1.1 kg','1.3 kg')[$i]) 742 ($rowY + 2) 14 '#C7D9DB'
        if ($i -lt 2) { Draw-Rectangle 432 ($rowY + 37) 376 1 '#385763' }
    }
    Draw-Text 'Your mutated Perch stays in your bag.' 374 420 14 '#C7D9DB'
    Draw-Rectangle 374 450 452 1 '#38515D'
    Draw-Text 'REWARD' 374 462 13 '#A4C5CC' $true
    Draw-Text '+3,250 coins' 374 483 19 '#F4DA96' $true
    Draw-Text '+45 XP' 548 483 19 '#F3F5EF' $true
    Draw-Text 'These fish will leave your bag.' 374 521 15 '#C7D9DB'
    Draw-Rectangle 374 552 452 1 '#38515D'
    Draw-Round 374 570 126 48 10 '#203B48' '#72919B'
    Draw-Text 'Back' 418 582 17 '#F3F5EF' $true
    Draw-Round 512 570 314 48 10 '#F4C86B'
    Draw-Text 'Turn in 3 fish' 605 582 18 '#142936' $true
    Draw-Text 'Concept preview  •  Fictional bag contents' 374 633 13 '#A4C5CC'
    $bitmap.Save($OutputPath, [System.Drawing.Imaging.ImageFormat]::Png)
} finally { $graphics.Dispose(); $bitmap.Dispose() }
