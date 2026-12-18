param([string]$OutputPath = (Join-Path $PSScriptRoot 'task-panel-study.png'))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$bitmap = [System.Drawing.Bitmap]::new(1560, 880)
$graphics = [System.Drawing.Graphics]::FromImage($bitmap)
$graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$graphics.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
function Get-StudyColor($hex) { [System.Drawing.ColorTranslator]::FromHtml($hex) }
function Draw-StudyBox($x, $y, $w, $h, $radius, $fill, $border = '') {
    $shape = [System.Drawing.Drawing2D.GraphicsPath]::new()
    $d = $radius * 2
    $shape.AddArc($x, $y, $d, $d, 180, 90)
    $shape.AddArc(($x+$w-$d), $y, $d, $d, 270, 90)
    $shape.AddArc(($x+$w-$d), ($y+$h-$d), $d, $d, 0, 90)
    $shape.AddArc($x, ($y+$h-$d), $d, $d, 90, 90)
    $shape.CloseFigure()
    $brush = [System.Drawing.SolidBrush]::new((Get-StudyColor $fill))
    try {
        $graphics.FillPath($brush, $shape)
        if ($border) {
            $pen = [System.Drawing.Pen]::new((Get-StudyColor $border), 1)
            try { $graphics.DrawPath($pen, $shape) } finally { $pen.Dispose() }
        }
    } finally { $brush.Dispose(); $shape.Dispose() }
}
function Draw-StudyText($value, $x, $y, $size, $color, [bool]$bold = $false) {
    $style = if ($bold) { [System.Drawing.FontStyle]::Bold } else { [System.Drawing.FontStyle]::Regular }
    $font = [System.Drawing.Font]::new('Segoe UI', $size, $style, [System.Drawing.GraphicsUnit]::Pixel)
    $brush = [System.Drawing.SolidBrush]::new((Get-StudyColor $color))
    try { $graphics.DrawString($value, $font, $brush, [single]$x, [single]$y) }
    finally { $font.Dispose(); $brush.Dispose() }
}
function Draw-TaskRow($x, $y, $w, $title, $progress, $fraction, [bool]$ready) {
    Draw-StudyBox $x $y $w 82 10 '#1D3545' '#416071'
    Draw-StudyText $title ($x+12) ($y+8) 16 '#F1F5F9' $true
    Draw-StudyText $progress ($x+12) ($y+30) 13 '#B9D2DE'
    Draw-StudyBox ($x+12) ($y+60) ($w-136) 6 3 '#314C5B'
    if ($fraction -gt 0) { Draw-StudyBox ($x+12) ($y+60) ([Math]::Max(6, ($w-136)*$fraction)) 6 3 '#70D9C1' }
    $button = if ($ready) { '#70D9C1' } else { '#314C5B' }
    $ink = if ($ready) { '#102432' } else { '#D2E1E8' }
    Draw-StudyBox ($x+$w-108) ($y+19) 96 44 8 $button
    Draw-StudyText $(if ($ready) { 'Claim' } else { 'In progress' }) ($x+$w-101) ($y+31) 13 $ink $true
}
function Draw-Panel($x, $y, $w, $h, [bool]$compact) {
    Draw-StudyBox $x $y $w $h 16 '#102432' '#527387'
    Draw-StudyText 'Weekly tasks' ($x+16) ($y+10) 21 '#F1F5F9' $true
    Draw-StudyBox ($x+$w-92) ($y+10) 76 44 8 '#294556'
    Draw-StudyText 'Close' ($x+$w-78) ($y+21) 15 '#F1F5F9' $true
    Draw-StudyBox ($x+16) ($y+56) 80 44 8 '#294556'
    Draw-StudyText 'Daily' ($x+35) ($y+67) 15 '#F1F5F9'
    Draw-StudyBox ($x+104) ($y+56) 92 44 8 '#70D9C1'
    Draw-StudyText 'Weekly' ($x+119) ($y+67) 15 '#102432' $true
    Draw-StudyBox ($x+114) ($y+94) 72 3 1 '#102432'
    Draw-StudyText '2 of 3 complete · 2 rewards ready' ($x+16) ($y+106) 14 '#B9D2DE'
    $listY = $y+130
    $listH = $h-192
    $saved = $graphics.Save()
    try {
        $graphics.SetClip([System.Drawing.RectangleF]::new(($x+12), $listY, ($w-24), $listH))
        $rowWidth = if ($compact) { $w-48 } else { $w-36 }
        Draw-TaskRow ($x+16) $listY $rowWidth 'Catch fish in Challenge Mode' '12 / 12 fish · +155 XP' 1 $true
        Draw-TaskRow ($x+16) ($listY+90) $rowWidth 'Complete net hauls' '15 / 15 hauls · +125 XP' 1 $true
        Draw-TaskRow ($x+16) ($listY+180) $rowWidth 'Catch fish' '9 / 45 fish · +140 XP' 0.2 $false
        if ($compact) {
            Draw-StudyBox ($x+$w-19) ($listY+4) 4 ($listH*0.53) 2 '#70D9C1'
        }
    } finally { $graphics.Restore($saved) }
    Draw-StudyBox ($x+16) ($y+$h-54) 190 42 8 '#70D9C1'
    Draw-StudyText 'Claim all weekly' ($x+29) ($y+$h-45) 15 '#102432' $true
}
try {
    $graphics.Clear((Get-StudyColor '#0A1923'))
    Draw-StudyText 'Task panel · layout study' 32 20 30 '#F1F5F9' $true
    Draw-StudyText 'Concept illustration  /  fictional task data  /  not a Studio screenshot' 32 62 16 '#B9D2DE'
    Draw-StudyText '01  Wider panel' 32 106 21 '#70D9C1' $true
    Draw-StudyBox 32 142 700 592 18 '#193343' '#416071'
    Draw-Panel 72 170 620 530 $false
    Draw-StudyText '02  Compact landscape' 784 106 21 '#70D9C1' $true
    Draw-StudyBox 784 142 744 418 18 '#193343' '#416071'
    Draw-Panel 800 158 712 386 $true
    Draw-StudyText 'Reading the layout' 784 584 22 '#F1F5F9' $true
    Draw-StudyText '1  Keep the period and Close control visible.' 784 621 17 '#B9D2DE'
    Draw-StudyText '2  Let the task list scroll while the claim action stays visible.' 784 654 17 '#B9D2DE'
    Draw-StudyText '3  Pair the progress bar with numbers and an action label.' 784 687 17 '#B9D2DE'
    Draw-StudyText 'Review touch size, long translations and focus on the target device.' 32 780 19 '#F1F5F9' $true
    Draw-StudyText 'The drawing explores hierarchy and spacing. It does not measure usability or platform hit regions.' 32 814 16 '#B9D2DE'
    $bitmap.Save($OutputPath, [System.Drawing.Imaging.ImageFormat]::Png)
} finally { $graphics.Dispose(); $bitmap.Dispose() }
