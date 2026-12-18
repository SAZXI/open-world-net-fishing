Add-Type -AssemblyName PresentationCore, WindowsBase
$directory = $PSScriptRoot
$visual = [System.Windows.Media.DrawingVisual]::new()
$context = $visual.RenderOpen()
$converter = [System.Windows.Media.BrushConverter]::new()
function Get-StudyBrush([string]$color) { $converter.ConvertFromString($color) }
function New-StudyText([string]$value, [string]$family, [double]$size, [string]$color) {
    [System.Windows.Media.FormattedText]::new(
        $value, [System.Globalization.CultureInfo]::GetCultureInfo("en-US"),
        [System.Windows.FlowDirection]::LeftToRight,
        [System.Windows.Media.Typeface]::new($family), $size, (Get-StudyBrush $color), 1.0)
}
function Draw-StudyText([string]$value, [double]$x, [double]$y, [double]$size, [string]$color) {
    $label = New-StudyText $value "Segoe UI" $size $color
    $context.DrawText($label, [System.Windows.Point]::new($x, $y))
}
$background = Get-StudyBrush "#102432"
$border = [System.Windows.Media.Pen]::new((Get-StudyBrush "#7392a3"), 1)
$context.DrawRectangle($background, $null, [System.Windows.Rect]::new(0, 0, 900, 540))
Draw-StudyText "Type specimens · 16 DIP" 20 12 24 "#f1f5f9"
Draw-StudyText "WPF measurements at 96 DPI · outlined areas show available width" 20 46 14 "#b0c4d0"
Draw-StudyText "Typeface and natural width" 20 82 14 "#89e3cf"
Draw-StudyText "160 DIP" 280 82 14 "#89e3cf"
Draw-StudyText "260 DIP" 490 82 14 "#89e3cf"
$sample = "Seasonal net upgrade available"
$families = @("Segoe UI", "Arial", "Georgia")
$available = @([System.Windows.Media.Fonts]::SystemFontFamilies | ForEach-Object { $_.Source })
$measurements = @()
foreach ($index in 0..($families.Count - 1)) {
    $family = $families[$index]
    if ($family -notin $available) { throw "Font unavailable: $family" }
    $y = 112 + $index * 135
    $natural = New-StudyText $sample $family 16 "#f1f5f9"
    Draw-StudyText $family 20 $y 18 "#f1f5f9"
    Draw-StudyText ("Width {0:N1} DIP" -f $natural.WidthIncludingTrailingWhitespace) 20 ($y + 28) 13 "#b0c4d0"
    Draw-StudyText ("Height {0:N1} DIP" -f $natural.Height) 20 ($y + 46) 13 "#b0c4d0"
    foreach ($width in @(160, 260)) {
        $x = if ($width -eq 160) { 280 } else { 490 }
        $wrapped = New-StudyText $sample $family 16 "#f1f5f9"
        $wrapped.MaxTextWidth = $width
        $context.DrawRectangle($null, $border, [System.Windows.Rect]::new($x, $y, $width, 76))
        $context.DrawText($wrapped, [System.Windows.Point]::new($x + 0.5, $y))
        $measurements += [pscustomobject]@{ family = $family; size = 16; width = $width; naturalWidth = $natural.WidthIncludingTrailingWhitespace; wrappedHeight = $wrapped.Height }
    }
}
Draw-StudyText "Same text and nominal size. Check actual reading and clipping on the target device." 20 510 13 "#b0c4d0"
$context.Close()
$bitmap = [System.Windows.Media.Imaging.RenderTargetBitmap]::new(900, 540, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
$bitmap.Render($visual)
$encoder = [System.Windows.Media.Imaging.PngBitmapEncoder]::new()
$encoder.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($bitmap))
$stream = [System.IO.File]::Create((Join-Path $directory "type-specimens.png"))
try { $encoder.Save($stream) } finally { $stream.Dispose() }
$json = ConvertTo-Json -InputObject $measurements -Depth 4
[System.IO.File]::WriteAllText((Join-Path $directory "type-specimens.json"), $json, [System.Text.UTF8Encoding]::new($false))
