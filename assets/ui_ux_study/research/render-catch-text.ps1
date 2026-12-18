Add-Type -AssemblyName PresentationCore, WindowsBase
$rows = Get-Content -LiteralPath (Join-Path $PSScriptRoot "catch-text-measurements.json") -Raw -Encoding UTF8 | ConvertFrom-Json
$visual = [System.Windows.Media.DrawingVisual]::new()
$context = $visual.RenderOpen()
$brushes = @{}
$converter = [System.Windows.Media.BrushConverter]::new()
function Get-StudyBrush([string]$Color) {
    if (-not $brushes.ContainsKey($Color)) { $brushes[$Color] = $converter.ConvertFromString($Color) }
    return $brushes[$Color]
}
$face = [System.Windows.Media.Typeface]::new("Segoe UI Bold")
function Draw-StudyRect($X, $Y, $W, $H, $Color) {
    $context.DrawRoundedRectangle((Get-StudyBrush $Color), $null, [System.Windows.Rect]::new($X, $Y, $W, $H), 8, 8)
}
function Draw-StudyText($Text, $X, $Y, $Size, $Color, $Width = 0, $Centered = $false) {
    $formatted = [System.Windows.Media.FormattedText]::new(
        $Text, [System.Globalization.CultureInfo]::InvariantCulture,
        [System.Windows.FlowDirection]::LeftToRight, $face, $Size, (Get-StudyBrush $Color), 1.0)
    if ($Width -gt 0) { $formatted.MaxTextWidth = $Width }
    if ($Centered) { $formatted.TextAlignment = [System.Windows.TextAlignment]::Center }
    $context.DrawText($formatted, [System.Windows.Point]::new($X, $Y))
}
Draw-StudyRect 0 0 1160 850 "#102432"
Draw-StudyText "Catch reveal text sizing" 24 12 28 "#edf5f8"
Draw-StudyText "Segoe UI Bold estimates · source-sized label vs. flexible height" 24 52 16 "#b9cdd6"
Draw-StudyText "Scaled text estimate" 24 90 20 "#8ce5ce"
Draw-StudyText "Fixed 21-unit text proposal" 604 90 20 "#8ce5ce"
$cases = @(
    @{ id = "Hammerhead"; viewport = 320; variant = "plain" },
    @{ id = "stress"; viewport = 625; variant = "two mutations" },
    @{ id = "ThresherShark"; viewport = 625; variant = "two mutations" }
)
for ($i = 0; $i -lt $cases.Count; $i++) {
    $case = $cases[$i]
    $row = $rows | Where-Object { $_.id -eq $case.id -and $_.viewport -eq $case.viewport -and $_.variant -eq $case.variant } | Select-Object -First 1
    if (-not $row) { throw "Missing case $($case.id)" }
    $y = 130 + $i * 225
    $text = "$($row.rarity) • $($row.name)"
    if ($row.variant -eq "two mutations") { $text += "`nShadow · Rainbow" }
    foreach ($x in @(24, 604)) {
        Draw-StudyRect $x $y 530 208 "#203949"
        Draw-StudyText "$($row.name) · $($row.viewport) viewport" ($x + 12) ($y + 8) 16 "#b9cdd6"
        $h = if ($x -eq 24) { $row.height } else { [Math]::Max($row.height, [Math]::Ceiling($row.heightAt21) + 12) }
        $size = if ($x -eq 24) { $row.largestFit } else { 21 }
        Draw-StudyRect ($x + 12) ($y + 42) $row.width $h "#183341"
        $textHeight = if ($x -eq 24) { $row.fitHeight } else { $row.heightAt21 }
        $textY = $y + 42 + [Math]::Max(0.0, ($h - $textHeight) / 2)
        Draw-StudyText $text ($x + 12) $textY $size "#a8e8f4" $row.width $true
        Draw-StudyText "$size units · label $($row.width) × $h" ($x + 12) ($y + 179) 14 "#b9cdd6"
    }
}
Draw-StudyText "Illustrative font metrics. Roblox rendering and preferred text size require a Studio check." 24 814 15 "#b9cdd6"
$context.Close()
$bitmap = [System.Windows.Media.Imaging.RenderTargetBitmap]::new(1160, 850, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
$bitmap.Render($visual)
$encoder = [System.Windows.Media.Imaging.PngBitmapEncoder]::new()
$encoder.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($bitmap))
$stream = [System.IO.File]::Create((Join-Path $PSScriptRoot "catch-text-comparison.png"))
try { $encoder.Save($stream) } finally { $stream.Dispose() }
