const fs=require('node:fs'),path=require('node:path');
const dir=path.resolve(__dirname,'../blender/animation_study');
const report=JSON.parse(fs.readFileSync(path.join(dir,'cast_visibility_report.json'),'utf8'));
const imageDir='../blender/animation_study/cast_visibility_samples/';
const pct=v=>(100*v).toFixed(1)+'%';
const cards=report.rows.map(row=>{
  const src=imageDir+row.view+'_'+row.frame+'.png';
  return '<article><h2>'+row.view+' · frame '+row.frame+'</h2>'+
    '<a href="'+src+'"><img src="'+src+'" alt="Visibility mask for '+row.view+' at frame '+row.frame+'"></a>'+
    '<p>Hand '+pct(row.hand.visible_fraction)+' ('+row.hand.visible_pixels+'/'+row.hand.isolated_pixels+
    ' pixels)<br>Net '+pct(row.net.visible_fraction)+' ('+row.net.visible_pixels+'/'+row.net.isolated_pixels+' pixels)</p></article>';
}).join('\n');
const html='<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'+
  '<title>Cast visibility review</title><style>body{background:#132131;color:#e8f0f6;font:16px/1.5 system-ui;margin:0}main{max-width:1200px;margin:auto;padding:20px}a{color:#81dfd2}section{display:grid;grid-template-columns:repeat(auto-fit,minmax(290px,1fr));gap:12px}article{background:#1c3042;border:1px solid #40576b;padding:12px;border-radius:8px}h2{font-size:1rem;text-transform:capitalize}img{width:100%;display:block}</style>'+
  '<main><a href="index.html">Animation lab</a><h1>Cast visibility review</h1>'+
  '<p>Red marks the casting hand and green marks the net. Open any image for its full raster. The fraction compares visible pixels with the same target rendered alone in the frame.</p>'+
  '<section>'+cards+'</section><p>Counts use 480 × 300 pixels with antialiasing disabled. Clipped portions are excluded from the denominator. Review the original animation at speed to judge the acting.</p></main></html>';
fs.writeFileSync(path.join(__dirname,'cast_visibility_review.html'),html);
console.log('Wrote cast visibility review.');
