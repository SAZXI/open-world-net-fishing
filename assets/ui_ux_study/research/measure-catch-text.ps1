Add-Type -AssemblyName PresentationCore, WindowsBase
$sourcePath = Join-Path $PSScriptRoot "../../../src/ReplicatedStorage/Shared/FishConfig.luau"
$source = Get-Content -LiteralPath $sourcePath -Raw -Encoding UTF8
$matches = [regex]::Matches($source, 'Id = "([^"]+)",\s*DisplayName = "([^"]+)",\s*Rarity = "([^"]+)"')
if ($matches.Count -eq 0) { throw "No fish definitions found" }
$face = [System.Windows.Media.Typeface]::new("Segoe UI Bold")
$brush = [System.Windows.Media.Brushes]::White
$rows = [System.Collections.Generic.List[object]]::new()
$samples = @($matches | ForEach-Object {
    [pscustomobject]@{
        id = $_.Groups[1].Value
        name = $_.Groups[2].Value
        rarity = $_.Groups[3].Value -creplace '([a-z])([A-Z])', '$1 $2'
        synthetic = $false
    }
})
# Deliberately long test strings. These are not game translations.
$samples += [pscustomobject]@{ id = "stress"; name = "Very Long Localized Fish Name for Layout Testing"; rarity = "Super Rare"; synthetic = $true }
foreach ($sample in $samples) {
    $name = $sample.name
    $rarity = $sample.rarity
    foreach ($variant in @("plain", "two mutations")) {
        $text = "$rarity • $name"
        if ($variant -eq "two mutations") { $text += "`nShadow · Rainbow" }
        $height = if ($variant -eq "plain") { 46 } else { 62 }
        foreach ($viewport in @(320, 625, 1524)) {
            $width = [Math]::Min(390.0, 0.72 * $viewport)
            $fit = 0
            $minHeight = 0
            $heightAt21 = 0
            $fitHeight = 0
            foreach ($size in 12..21) {
                $formatted = [System.Windows.Media.FormattedText]::new(
                    $text, [System.Globalization.CultureInfo]::InvariantCulture,
                    [System.Windows.FlowDirection]::LeftToRight, $face, $size, $brush, 1.0)
                $formatted.MaxTextWidth = $width
                if ($size -eq 12) { $minHeight = $formatted.Height }
                if ($size -eq 21) { $heightAt21 = $formatted.Height }
                if ($formatted.Height -le $height) { $fit = $size; $fitHeight = $formatted.Height }
            }
            $rows.Add([pscustomobject]@{
                id = $sample.id; name = $name; rarity = $rarity; synthetic = $sample.synthetic
                variant = $variant; viewport = $viewport; width = $width; height = $height
                largestFit = $fit; minHeight = [Math]::Round($minHeight, 2)
                heightAt21 = [Math]::Round($heightAt21, 2)
                fitHeight = [Math]::Round($fitHeight, 2)
            })
        }
    }
}
$output = Join-Path $PSScriptRoot "catch-text-measurements.json"
[System.IO.File]::WriteAllText($output, ($rows | ConvertTo-Json -Depth 4 -Compress), [System.Text.UTF8Encoding]::new($false))
Write-Output "Measured $($matches.Count) fish and one stress sample in $($rows.Count) scenarios."
