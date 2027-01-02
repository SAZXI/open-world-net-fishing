Add-Type -AssemblyName System.Drawing
$ErrorActionPreference = 'Stop'
$root = Join-Path $PSScriptRoot 'stills'
$views = @('OceanLow', 'OceanSide', 'OceanTop')
$profiles = @('Lab13', 'Lab14-1p5x', 'Lab14-2x')
$labels = @('Lab 13 baseline', 'Lab 14 1.5x', 'Lab 14 2x')
$width = 560
$height = 454
$header = 30
$canvas = [System.Drawing.Bitmap]::new($width * 3, ($height + $header) * 3)
$graphics = [System.Drawing.Graphics]::FromImage($canvas)
$font = [System.Drawing.Font]::new('Segoe UI', 14)
$brush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::White)
try {
    $graphics.Clear([System.Drawing.Color]::FromArgb(28, 36, 42))
    $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    for ($row = 0; $row -lt 3; $row++) {
        for ($col = 0; $col -lt 3; $col++) {
            $image = [System.Drawing.Image]::FromFile((Join-Path $root "$($views[$row])-$($profiles[$col])-t0.jpg"))
            try {
                $x = $col * $width
                $y = $row * ($height + $header)
                $graphics.DrawString("$($views[$row]) | $($labels[$col]) | t=0", $font, $brush, $x, $y)
                $graphics.DrawImage($image, $x, ($y + $header), $width, $height)
            } finally { $image.Dispose() }
        }
    }
    $canvas.Save((Join-Path $PSScriptRoot 'Matched-T0.png'), [System.Drawing.Imaging.ImageFormat]::Png)
} finally {
    $brush.Dispose()
    $font.Dispose()
    $graphics.Dispose()
    $canvas.Dispose()
}
