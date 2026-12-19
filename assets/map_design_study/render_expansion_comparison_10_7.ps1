Add-Type -AssemblyName System.Drawing
$data=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 'world_expansion_10_7/comparison_data.json') | ConvertFrom-Json
$bitmap=[System.Drawing.Bitmap]::new(1120,800)
$g=[System.Drawing.Graphics]::FromImage($bitmap)
$g.SmoothingMode=[System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.TextRenderingHint=[System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
function MakeBrush([string]$hex){ [System.Drawing.SolidBrush]::new([System.Drawing.ColorTranslator]::FromHtml($hex)) }
function DrawLabel([string]$s,[float]$x,[float]$y,[float]$size,[string]$color){
 $font=[System.Drawing.Font]::new('Segoe UI',$size,[System.Drawing.FontStyle]::Regular,[System.Drawing.GraphicsUnit]::Pixel)
 $brush=MakeBrush $color
 $g.DrawString($s,$font,$brush,$x,$y)
 $brush.Dispose();$font.Dispose()
}
function MapPoint([float]$x,[float]$z,[float]$left,[float]$top){
 [System.Drawing.PointF]::new(($left+($x+1950)*0.078),($top+($z+6780)*0.078))
}
$g.Clear([System.Drawing.ColorTranslator]::FromHtml('#101f2a'))
DrawLabel 'Horizon / World spacing' 24 13 28 '#edf5f6'
DrawLabel 'Same scale in both views  |  Shoreline schematic' 24 48 15 '#a7bdc8'
$ids=@('ALand','BLand','CLand','DLand','ELand')
$names=@('Sunny Island','Lantern Harbor','Driftshore','Deep Reef','Sunken Reach')
$colors=@('#b2d89a','#f0bf79','#76cdb9','#91bce0','#c6a6de')
foreach($panel in @(@{Key='before';X=20;Title='Previous / 4,000 x 4,800'},@{Key='after';X=570;Title='Expanded / 6,000 x 7,200'})){
 $left=[float]($panel.X+25);$top=[float]112
 $panelBrush=MakeBrush '#192f3e';$ocean=MakeBrush '#17455c'
 $g.FillRectangle($panelBrush,[float]$panel.X,78,530,620)
 $g.FillRectangle($ocean,$left,$top,468,562)
 $panelBrush.Dispose();$ocean.Dispose()
 DrawLabel $panel.Title ($panel.X+20) 84 19 '#e5f1f3'
 $grid=[System.Drawing.Pen]::new([System.Drawing.ColorTranslator]::FromHtml('#27536a'),1)
 for($v=0;$v -le 6;$v++){
  $x=$left+$v*78
  $g.DrawLine($grid,[float]$x,$top,[float]$x,[float]($top+562))
 }
 for($v=0;$v -le 7;$v++){
  $y=$top+$v*78
  $g.DrawLine($grid,$left,[float]$y,[float]($left+468),[float]$y)
 }
 $grid.Dispose()
 $edge=[System.Drawing.Pen]::new([System.Drawing.ColorTranslator]::FromHtml('#79a6b7'),1.5)
 $edge.DashStyle=[System.Drawing.Drawing2D.DashStyle]::Dash
 if($panel.Key -eq 'before'){
  $g.DrawRectangle($edge,[float]($left+650*0.078),[float]($top+2260*0.078),[float](4000*0.078),[float](4800*0.078))
 } else {
  $g.DrawRectangle($edge,$left,$top,468,562)
 }
 $edge.Dispose()
 $polys=$data.($panel.Key)
 for($i=0;$i -lt $ids.Count;$i++){
  $poly=$polys.($ids[$i])
  $points=[System.Drawing.PointF[]]@($poly | ForEach-Object { MapPoint $_[0] $_[1] $left $top })
  $brush=MakeBrush $colors[$i];$g.FillPolygon($brush,$points);$brush.Dispose()
 }
 for($i=0;$i -lt $ids.Count;$i++){
  $poly=$polys.($ids[$i])
  $cx=($poly | ForEach-Object {$_[0]} | Measure-Object -Average).Average
  $cz=($poly | ForEach-Object {$_[1]} | Measure-Object -Average).Average
  $p=MapPoint $cx $cz $left $top
  $leader=[System.Drawing.Pen]::new([System.Drawing.ColorTranslator]::FromHtml('#dce8ec'),1)
  $g.DrawLine($leader,[float]$p.X,[float]$p.Y,[float]($p.X+16),[float]($p.Y-10));$leader.Dispose()
  $badge=MakeBrush '#10242f';$g.FillEllipse($badge,[float]($p.X+12),[float]($p.Y-19),18,18);$badge.Dispose()
  DrawLabel ([string]($i+1)) ($p.X+16.5) ($p.Y-18.5) 13 '#ffffff'
 }
}
for($i=0;$i -lt $names.Count;$i++){
 $x=24+$i*220
 $brush=MakeBrush $colors[$i];$g.FillEllipse($brush,[float]$x,718,16,16);$brush.Dispose()
 DrawLabel (('{0}  {1}' -f ($i+1),$names[$i])) ($x+22) 714 15 '#e4eff2'
}
DrawLabel 'Closest shores: 474 to 966 studs. Island sizes stay the same.' 24 758 18 '#a7bdc8'
$out=Join-Path $PSScriptRoot 'world_expansion_10_7/spacing-comparison.png'
$bitmap.Save($out,[System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose();$bitmap.Dispose()
Write-Output $out
