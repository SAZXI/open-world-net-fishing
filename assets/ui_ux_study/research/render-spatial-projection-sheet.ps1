Add-Type -AssemblyName PresentationCore, WindowsBase
$shapes = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'spatial-projection-sheet.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$visual = [System.Windows.Media.DrawingVisual]::new()
$context = $visual.RenderOpen()
$converter = [System.Windows.Media.BrushConverter]::new()
$typeface = [System.Windows.Media.Typeface]::new('Segoe UI')
$boldface = [System.Windows.Media.Typeface]::new('Segoe UI Semibold')
foreach ($shape in $shapes) {
    $fill = if ($shape.fill) { $converter.ConvertFromString($shape.fill) } else { $null }
    if ($shape.type -eq 'rect') {
        $pen = if ($shape.stroke) { [System.Windows.Media.Pen]::new($converter.ConvertFromString($shape.stroke), 1) } else { $null }
        $bounds = [System.Windows.Rect]::new($shape.x, $shape.y, $shape.w, $shape.h)
        $context.DrawRoundedRectangle($fill, $pen, $bounds, $shape.radius, $shape.radius)
    } elseif ($shape.type -eq 'line') {
        $pen = [System.Windows.Media.Pen]::new($fill, 2)
        $context.DrawLine($pen, [System.Windows.Point]::new($shape.x, $shape.y), [System.Windows.Point]::new($shape.x2, $shape.y2))
    } else {
        $face = if ($shape.bold) { $boldface } else { $typeface }
        $label = [System.Windows.Media.FormattedText]::new($shape.value, [System.Globalization.CultureInfo]::InvariantCulture,
            [System.Windows.FlowDirection]::LeftToRight, $face, $shape.size, $fill, 1.0)
        $context.DrawText($label, [System.Windows.Point]::new($shape.x, $shape.y))
    }
}
$context.Close()
$bitmap = [System.Windows.Media.Imaging.RenderTargetBitmap]::new(1200, 480, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
$bitmap.Render($visual)
$encoder = [System.Windows.Media.Imaging.PngBitmapEncoder]::new()
$encoder.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($bitmap))
$stream = [System.IO.File]::Create((Join-Path $PSScriptRoot 'spatial-projection-sheet.png'))
try { $encoder.Save($stream) } finally { $stream.Dispose() }
