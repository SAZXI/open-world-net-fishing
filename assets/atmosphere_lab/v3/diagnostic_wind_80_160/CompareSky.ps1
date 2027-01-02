# Compare high-pass luminance in the sky only. Positive shift means rightward.
Add-Type -AssemblyName System.Drawing
$source=@'
using System;
using System.Drawing;
public static class SkyCompare {
 public static double[,] Load(string path) {
  using(var bmp=new Bitmap(path)) {
   int w=bmp.Width,h=310;
   var l=new double[h,w]; var f=new double[h,w];
   for(int y=0;y<h;y++) for(int x=0;x<w;x++) { var c=bmp.GetPixel(x,y); l[y,x]=.299*c.R+.587*c.G+.114*c.B; }
   for(int y=15;y<h-15;y++) for(int x=15;x<w-15;x++)
    f[y,x]=l[y,x]-(l[y,x-12]+l[y,x+12]+l[y-12,x]+l[y+12,x])/4;
   return f;
  }
 }
 public static string Compare(string a,string b) {
  var x=Load(a); var z=Load(b); double best=-2,zero=0; int shift=0,nBest=0;
  for(int d=-400;d<=400;d++) {
   double sx=0,sy=0,sxx=0,syy=0,sxy=0; int n=0;
   for(int y=24;y<292;y+=4) for(int i=24;i<900;i+=4) {
    int j=i+d; if(j<16||j>=900||(y<170&&(j<320||i<320))) continue;
    double u=x[y,i],v=z[y,j]; sx+=u;sy+=v;sxx+=u*u;syy+=v*v;sxy+=u*v;n++;
   }
   double corr=(sxy-sx*sy/n)/Math.Sqrt((sxx-sx*sx/n)*(syy-sy*sy/n));
   if(d==0) zero=corr;
   if(corr>best) {best=corr;shift=d;nBest=n;}
  }
  return String.Format("shift={0}px corr={1:F3} zero={2:F3} samples={3}",shift,best,zero,nBest);
 }
}
'@
$references=@(Get-ChildItem (Join-Path $PSHOME 'ref') -Filter '*.dll' | Select-Object -ExpandProperty FullName) + @([System.Drawing.Bitmap].Assembly.Location) + @(Get-ChildItem $PSHOME -Filter 'System.Private.Windows*.dll' | Select-Object -ExpandProperty FullName)
Add-Type -TypeDefinition $source -ReferencedAssemblies $references -ErrorAction Stop
foreach ($w in @(80,160)) {
 "Wind $w : " + [SkyCompare]::Compare((Join-Path $PSScriptRoot "Wind${w}_Start.jpg"),(Join-Path $PSScriptRoot "Wind${w}_End.jpg"))
}
$prior=Join-Path (Split-Path $PSScriptRoot -Parent) 'diagnostic_wind'
"Prior wind 40 : " + [SkyCompare]::Compare((Join-Path $prior 'Wind40_Start.jpg'),(Join-Path $prior 'Wind40_End.jpg'))
