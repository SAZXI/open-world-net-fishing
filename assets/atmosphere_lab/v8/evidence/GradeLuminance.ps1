# Relative luminance from screenshot sRGB, with fixed scene-only regions.
Add-Type -AssemblyName System.Drawing
$source=@'
using System;
using System.Drawing;
using System.Collections.Generic;
using System.Globalization;
public static class GradeLuminance {
 static double Linear(double x) { x/=255; return x<=0.04045 ? x/12.92 : Math.Pow((x+0.055)/1.055,2.4); }
 static int Encode(double x) { return (int)Math.Round(255*(x<=0.0031308 ? 12.92*x : 1.055*Math.Pow(x,1/2.4)-0.055)); }
 static double Y(Color c) { return .2126*Linear(c.R)+.7152*Linear(c.G)+.0722*Linear(c.B); }
 public static string Analyze(string path,string gray,string name) {
  using(var bmp=new Bitmap(path))
  using(var output=new Bitmap(bmp.Width,bmp.Height)) {
   var y=new double[bmp.Height,bmp.Width];
   for(int j=0;j<bmp.Height;j++) for(int i=0;i<bmp.Width;i++) {
    double v=Y(bmp.GetPixel(i,j)); y[j,i]=v; int g=Encode(v);
    output.SetPixel(i,j,Color.FromArgb(g,g,g));
   }
   output.Save(gray,System.Drawing.Imaging.ImageFormat.Png);
   string rows="";
   int[,] regions={{20,620,220,110},{330,450,220,110},{340,25,540,245},{480,340,370,65},{245,335,145,40},{617,420,17,20}};
   string[] labels={"Dock","Midwater","Sky","Horizon","Island","Lamp"};
   for(int r=0;r<labels.Length;r++) {
    int x=regions[r,0],top=regions[r,1],w=regions[r,2],h=regions[r,3],dark=0,bright=0;
    var values=new List<double>(); double sum=0;
    for(int j=top;j<top+h;j++) for(int i=x;i<x+w;i++) {
     double v=y[j,i]; values.Add(v); sum+=v; if(v<.01)dark++; if(v>.95)bright++;
    }
    values.Sort(); int n=values.Count;
    rows+=String.Format(CultureInfo.InvariantCulture,"{0},{1},{2:F5},{3:F5},{4:F5},{5:F2},{6:F2}\n",
      name,labels[r],sum/n,values[(int)(.05*(n-1))],values[(int)(.95*(n-1))],100.0*dark/n,100.0*bright/n);
   }
   return rows;
  }
 }
}
'@
$references=@(Get-ChildItem (Join-Path $PSHOME 'ref') -Filter '*.dll' | Select-Object -ExpandProperty FullName) + @([System.Drawing.Bitmap].Assembly.Location) + @(Get-ChildItem $PSHOME -Filter 'System.Private.Windows*.dll' | Select-Object -ExpandProperty FullName)
Add-Type -TypeDefinition $source -ReferencedAssemblies $references -ErrorAction Stop
$csv="View,Region,MeanY,P05Y,P95Y,Below001Percent,Above095Percent`n"
foreach ($name in @('OriginalClear','V6BoldClear','GradedClear','OriginalCoastalMist','V6BoldCoastalMist','GradedCoastalMist')) {
 $gray=Join-Path $PSScriptRoot "${name}_Gray.png"
 if (Test-Path -LiteralPath $gray) { throw 'Grayscale output already exists' }
 $csv+=[GradeLuminance]::Analyze((Join-Path $PSScriptRoot "$name.jpg"),$gray,$name)
}
$csvPath=Join-Path $PSScriptRoot 'Luminance.csv'
if (Test-Path -LiteralPath $csvPath) { throw 'CSV already exists' }
[System.IO.File]::WriteAllText($csvPath,$csv)
$csv
