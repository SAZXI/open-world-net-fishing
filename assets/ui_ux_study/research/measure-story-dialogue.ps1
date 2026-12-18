param(
    [string]$SourcePath = (Join-Path $PSScriptRoot "../../../src/ReplicatedStorage/Shared/StoryEpisodesConfig.luau"),
    [string]$FontName = "Arial",
    [ValidateRange(1, 100)][float]$FontSize = 13
)

# Approximate text fit using Windows font metrics. Roblox uses Gotham and its
# own layout engine, so these estimates require in-Studio verification.
Add-Type -AssemblyName System.Drawing
$source = Get-Content -LiteralPath $SourcePath -Raw
$pattern = '(?ms)speaker = "([^"]*)",\s*role = "([^"]*)",\s*text = "([^"]*)",\s*voiceLineId = "([^"]*)"'
$entries = [regex]::Matches($source, $pattern)
if ($entries.Count -eq 0) { throw "No dialogue entries found in $SourcePath" }

$bitmap = [System.Drawing.Bitmap]::new(1, 1)
$graphics = [System.Drawing.Graphics]::FromImage($bitmap)
$font = [System.Drawing.Font]::new($FontName, $FontSize, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
$format = [System.Drawing.StringFormat]::new()
try {
    Write-Output "Font: $($font.Name), $FontSize pixel units. Source entries: $($entries.Count)"
    foreach ($width in @(388, 320, 260)) {
        $overflow = @()
        foreach ($entry in $entries) {
            $characters = 0
            $lines = 0
            $bounds = $graphics.MeasureString(
                $entry.Groups[3].Value, $font,
                [System.Drawing.SizeF]::new($width, 10000),
                $format, [ref]$characters, [ref]$lines
            )
            if ($bounds.Height -gt 56) {
                $overflow += [pscustomobject]@{
                    Id = $entry.Groups[4].Value
                    Lines = $lines
                    Height = [math]::Round($bounds.Height, 1)
                }
            }
        }
        Write-Output "Width $width, available height 56: $($overflow.Count) estimated overflows"
        $overflow | Sort-Object Height -Descending | Select-Object -First 5 | Format-Table -AutoSize | Out-String | Write-Output
    }
} finally {
    $format.Dispose()
    $font.Dispose()
    $graphics.Dispose()
    $bitmap.Dispose()
}
