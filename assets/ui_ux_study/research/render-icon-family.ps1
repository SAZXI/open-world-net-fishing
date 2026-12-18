Add-Type -AssemblyName PresentationCore, WindowsBase
$directory = $PSScriptRoot
$visual = [System.Windows.Media.DrawingVisual]::new()
$context = $visual.RenderOpen()
$converter = [System.Windows.Media.BrushConverter]::new()
$brush = { param($color) $converter.ConvertFromString($color) }
$names = @("sell", "collection", "net", "net-basket", "settings")
$sizes = @(16, 16, 20, 24, 32)
$labels = @("16 regular", "16 tuned", "20 tuned", "24", "32")
$typeface = [System.Windows.Media.Typeface]::new("Segoe UI")
$drawText = {
    param($value, $x, $y, $size, $color)
    $text = [System.Windows.Media.FormattedText]::new(
        $value, [System.Globalization.CultureInfo]::InvariantCulture,
        [System.Windows.FlowDirection]::LeftToRight, $typeface, $size, $color, 1.0)
    $context.DrawText($text, [System.Windows.Point]::new($x, $y))
}
for ($theme = 0; $theme -lt 2; $theme++) {
    $background = & $brush $(if ($theme -eq 0) { "#f1f5f9" } else { "#102432" })
    $foreground = & $brush $(if ($theme -eq 0) { "#102432" } else { "#f1f5f9" })
    $pen = [System.Windows.Media.Pen]::new($foreground, 2)
    $pen.StartLineCap = $pen.EndLineCap = [System.Windows.Media.PenLineCap]::Round
    $pen.LineJoin = [System.Windows.Media.PenLineJoin]::Round
    $context.PushTransform([System.Windows.Media.TranslateTransform]::new(0, $theme * 380))
    $context.DrawRoundedRectangle($background, $null, [System.Windows.Rect]::new(0, 0, 730, 370), 10, 10)
    & $drawText $(if ($theme -eq 0) { "Light" } else { "Dark" }) 20 8 16 $foreground
    for ($i = 0; $i -lt $sizes.Count; $i++) {
        & $drawText $labels[$i] (160 + $i * 110) 25 13 $foreground
    }
    for ($row = 0; $row -lt $names.Count; $row++) {
        & $drawText $names[$row] 20 (64 + $row * 60) 15 $foreground
        foreach ($i in 0..4) {
            $size = $sizes[$i]
            $suffix = if ($i -in @(1, 2)) { "-small" } else { "" }
            [xml]$icon = Get-Content -LiteralPath (Join-Path $directory ("icon-family/" + $names[$row] + $suffix + ".svg")) -Raw
            $pen.Thickness = if ($suffix) { 1.7 } else { 2 }
            $context.PushTransform([System.Windows.Media.TranslateTransform]::new((160 + $i * 110), (58 + $row * 60 + (32 - $size) / 2)))
            $context.PushTransform([System.Windows.Media.ScaleTransform]::new(($size / 24.0), ($size / 24.0)))
            foreach ($shape in $icon.DocumentElement.FirstChild.ChildNodes) {
                switch ($shape.LocalName) {
                    "path" { $geometry = [System.Windows.Media.Geometry]::Parse($shape.GetAttribute("d")) }
                    "circle" {
                        $geometry = [System.Windows.Media.EllipseGeometry]::new(
                            [System.Windows.Point]::new([double]$shape.cx, [double]$shape.cy), [double]$shape.r, [double]$shape.r)
                    }
                    "rect" {
                        $geometry = [System.Windows.Media.RectangleGeometry]::new(
                            [System.Windows.Rect]::new([double]$shape.x, [double]$shape.y, [double]$shape.width, [double]$shape.height),
                            [double]$shape.rx, [double]$shape.rx)
                    }
                    default { throw "Unsupported SVG element $($shape.LocalName)" }
                }
                $context.DrawGeometry($null, $pen, $geometry)
            }
            $context.Pop()
            $context.Pop()
        }
    }
    $context.Pop()
}
$context.Close()
$bitmap = [System.Windows.Media.Imaging.RenderTargetBitmap]::new(1460, 1500, 192, 192, [System.Windows.Media.PixelFormats]::Pbgra32)
$bitmap.Render($visual)
$encoder = [System.Windows.Media.Imaging.PngBitmapEncoder]::new()
$encoder.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($bitmap))
$stream = [System.IO.File]::Create((Join-Path $directory "icon-family.png"))
try { $encoder.Save($stream) } finally { $stream.Dispose() }
