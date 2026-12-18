param([string]$OutputPath = (Join-Path $PSScriptRoot 'license-type-study.png'))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$bitmap = [System.Drawing.Bitmap]::new(1200, 570)
$graphics = [System.Drawing.Graphics]::FromImage($bitmap)
$graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$graphics.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
function Get-LicenseColor($hex) { [System.Drawing.ColorTranslator]::FromHtml($hex) }
function Draw-LicenseBox($x, $y, $w, $h, $color) {
    $brush = [System.Drawing.SolidBrush]::new((Get-LicenseColor $color))
    try { $graphics.FillRectangle($brush, [single]$x, [single]$y, [single]$w, [single]$h) }
    finally { $brush.Dispose() }
}
function Draw-LicenseText($value, $x, $y, $w, $size, $color, [bool]$bold = $false, [bool]$right = $false) {
    $style = if ($bold) { [System.Drawing.FontStyle]::Bold } else { [System.Drawing.FontStyle]::Regular }
    $font = [System.Drawing.Font]::new('Segoe UI', $size, $style, [System.Drawing.GraphicsUnit]::Pixel)
    $brush = [System.Drawing.SolidBrush]::new((Get-LicenseColor $color))
    $format = [System.Drawing.StringFormat]::new()
    $format.FormatFlags = [System.Drawing.StringFormatFlags]::NoWrap
    $format.Trimming = [System.Drawing.StringTrimming]::EllipsisCharacter
    if ($right) { $format.Alignment = [System.Drawing.StringAlignment]::Far }
    try {
        $rect = [System.Drawing.RectangleF]::new([single]$x, [single]$y, [single]$w, [single]($size + 5))
        $graphics.DrawString($value, $font, $brush, $rect, $format)
    } finally { $format.Dispose(); $brush.Dispose(); $font.Dispose() }
}
function Draw-LicensePill($x, $y, $layout, $rank) {
    $ink = '#F1F5F9'
    $w = if ($layout -eq 'two') { 230 } else { 204 }
    $wrap = $layout -eq 'two' -and $rank.Length -gt 24
    $h = if ($wrap) { 86 } elseif ($layout -eq 'two') { 68 } elseif ($layout -eq 'compact') { 48 } else { 42 }
    Draw-LicenseBox $x $y $w $h '#182B3C'
    Draw-LicenseText 'Lv. 10' ($x+12) ($y+6) 44 13 $ink $true
    if ($layout -eq 'current') {
        Draw-LicenseText $rank ($x+54) ($y+6) 92 11 $ink
        Draw-LicenseText '120/240' ($x+134) ($y+6) 58 11 $ink $false $true
    } else {
        Draw-LicenseText '120/240 XP' ($x+65) ($y+6) ($w-77) 14 $ink $false $true
        if ($layout -eq 'two') {
            if ($wrap) {
                Draw-LicenseText 'International Coastal' ($x+12) ($y+27) ($w-24) 14 $ink
                Draw-LicenseText 'Fishing Specialist' ($x+12) ($y+45) ($w-24) 14 $ink
            } else {
                Draw-LicenseText $rank ($x+12) ($y+27) ($w-24) 14 $ink
            }
        }
    }
    Draw-LicenseBox ($x+12) ($y+$h-9) ($w-24) 4 '#496779'
    Draw-LicenseBox ($x+12) ($y+$h-9) (($w-24)/2) 4 '#89E3CF'
}
try {
    $graphics.Clear((Get-LicenseColor '#EDF3F8'))
    Draw-LicenseText 'License HUD · typography comparison' 28 18 1100 28 '#182B3C' $true
    Draw-LicenseText 'Schematic at 1:1 drawing units · Segoe UI substitute for game fonts' 28 55 1100 16 '#40566A'
    $columns = @(
        @{ X = 28; Name = 'Current'; Layout = 'current' },
        @{ X = 420; Name = 'A · Two lines'; Layout = 'two' },
        @{ X = 812; Name = 'B · Compact'; Layout = 'compact' }
    )
    foreach ($column in $columns) {
        $x = $column.X
        Draw-LicenseBox $x 100 360 340 '#D9E5ED'
        Draw-LicenseText $column.Name ($x+16) 112 320 20 '#182B3C' $true
        Draw-LicenseText 'Typical rank' ($x+16) 151 320 15 '#40566A'
        Draw-LicensePill ($x+16) 175 $column.Layout 'Coastal Scout'
        Draw-LicenseText 'Long rank' ($x+16) 268 320 15 '#40566A'
        Draw-LicensePill ($x+16) 292 $column.Layout 'International Coastal Fishing Specialist'
        $note = if ($column.Layout -eq 'current') { 'Small type shares a crowded row.' }
            elseif ($column.Layout -eq 'two') { 'Long ranks add a line of height.' }
            else { 'Rank moves to the details panel.' }
        Draw-LicenseText $note ($x+16) 391 328 15 '#40566A'
    }
    Draw-LicenseText 'Compare rank visibility, text size and HUD space.' 28 470 1100 20 '#182B3C' $true
    Draw-LicenseText 'This drawing uses substitute fonts and fixed units. Check the actual game and devices before adopting a layout.' 28 508 1140 16 '#40566A'
    $bitmap.Save($OutputPath, [System.Drawing.Imaging.ImageFormat]::Png)
} finally { $graphics.Dispose(); $bitmap.Dispose() }
