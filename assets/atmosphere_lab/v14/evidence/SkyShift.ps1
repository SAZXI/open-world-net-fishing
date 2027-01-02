Add-Type -AssemblyName System.Drawing
$source=@'
using System;
using System.Drawing;
public static class SkyShift {
 static double[,] Load(string path) {
  using(var bmp=new Bitmap(path)) {
   int w=bmp.Width,h=bmp.Height; var y=new double[h,w]; var f=new double[h,w];
   for(int j=0;j<h;j++) for(int i=0;i<w;i++) {
    var c=bmp.GetPixel(i,j); y[j,i]=.2126*c.R+.7152*c.G+.0722*c.B;
   }
   for(int j=5;j<h-5;j++) for(int i=8;i<w-8;i++)
    f[j,i]=y[j,i]-(y[j,i-8]+y[j,i+8]+y[j-5,i]+y[j+5,i])/4;
   return f;
  }
 }
 public static string Compare(string a,string b) {
  var x=Load(a); var y=Load(b); double best=-2,zero=0; int bx=0,by=0;
  for(int dy=-12;dy<=12;dy++) for(int dx=-250;dx<=250;dx++) {
   double ab=0,aa=0,bb=0;
   for(int j=190;j<290;j+=3) for(int i=330;i<670;i+=3) {
    double u=x[j,i],v=y[j+dy,i+dx]; ab+=u*v; aa+=u*u; bb+=v*v;
   }
   double c=ab/Math.Sqrt(aa*bb);
   if(dx==0 && dy==0) zero=c;
   if(c>best) {best=c;bx=dx;by=dy;}
  }
  return String.Format(System.Globalization.CultureInfo.InvariantCulture,
   "Best shift ({0},{1}) px, normalized high-pass similarity {2:F3}; zero-shift {3:F3}. Cloud evolution and weak features limit interpretation.",bx,by,best,zero);
 }
}
'@
$references=@(Get-ChildItem (Join-Path $PSHOME 'ref') -Filter '*.dll' | Select-Object -ExpandProperty FullName) + @([System.Drawing.Bitmap].Assembly.Location) + @(Get-ChildItem $PSHOME -Filter 'System.Private.Windows*.dll' | Select-Object -ExpandProperty FullName)
Add-Type -TypeDefinition $source -ReferencedAssemblies $references -ErrorAction Stop
[SkyShift]::Compare((Join-Path $PSScriptRoot 'Breezy.jpg'),(Join-Path $PSScriptRoot 'BreezyDriftEnd.jpg'))
