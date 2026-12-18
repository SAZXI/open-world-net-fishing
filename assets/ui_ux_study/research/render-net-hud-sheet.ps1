param(
    [string]$SheetName = "net-hud-sheet",
    [int]$Width = 1408,
    [int]$Height = 1030
)
Add-Type -AssemblyName PresentationCore, WindowsBase
$shapes = Get-Content -LiteralPath (Join-Path $PSScriptRoot "$SheetName.json") -Raw -Encoding UTF8 | ConvertFrom-Json
$visual = [System.Windows.Media.DrawingVisual]::new()
$context = $visual.RenderOpen()
$converter = [System.Windows.Media.BrushConverter]::new()
$normal = [System.Windows.Media.Typeface]::new("Segoe UI")
$bold = [System.Windows.Media.Typeface]::new("Segoe UI Semibold")
foreach ($shape in $shapes) {
    $brush = $converter.ConvertFromString($shape.fill)
    if ($shape.type -eq "text") {
        $face = if ($shape.bold) { $bold } else { $normal }
        $label = [System.Windows.Media.FormattedText]::new(
            $shape.value, [System.Globalization.CultureInfo]::InvariantCulture,
            [System.Windows.FlowDirection]::LeftToRight, $face, $shape.size, $brush, 1.0)
        $x = if ($shape.center) { $shape.x - $label.Width / 2 } else { $shape.x }
        $context.DrawText($label, [System.Windows.Point]::new($x, $shape.y))
    } else {
        $pen = if ($shape.stroke) { [System.Windows.Media.Pen]::new($converter.ConvertFromString($shape.stroke), 1) } else { $null }
        if ($shape.type -eq "ellipse") {
            $context.DrawEllipse($brush, $pen, [System.Windows.Point]::new($shape.x + $shape.w / 2, $shape.y + $shape.h / 2), $shape.w / 2, $shape.h / 2)
        } else {
            $bounds = [System.Windows.Rect]::new($shape.x, $shape.y, $shape.w, $shape.h)
            $context.DrawRoundedRectangle($brush, $pen, $bounds, $shape.radius, $shape.radius)
        }
    }
}
$context.Close()
$bitmap = [System.Windows.Media.Imaging.RenderTargetBitmap]::new($Width, $Height, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
$bitmap.Render($visual)
$encoder = [System.Windows.Media.Imaging.PngBitmapEncoder]::new()
$encoder.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($bitmap))
$stream = [System.IO.File]::Create((Join-Path $PSScriptRoot "$SheetName.png"))
try { $encoder.Save($stream) } finally { $stream.Dispose() }
