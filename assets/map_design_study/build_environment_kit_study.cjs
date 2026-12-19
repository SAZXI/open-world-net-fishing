// Concept sheet for the environment kit. These shapes are planning illustrations.
const fs=require('node:fs');
const path=require('node:path');
let seed=941;
const rand=()=>{seed=(1664525*seed+1013904223)>>>0;return seed/4294967296;};
const rect=(x,y,w,h,c,stroke='none')=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${c}" stroke="${stroke}"/>`;
const txt=(x,y,t,n=14,c='#e9f4ec')=>`<text x="${x}" y="${y}" font-size="${n}" fill="${c}">${t}</text>`;
let faces=[];
function face(p,c) {faces.push({p,c});}
function box(x,y,z,w,h,d,colors) {
  const [top,front,side]=colors;
  face([[x,y,z+d],[x+w,y,z+d],[x+w,y+h,z+d],[x,y+h,z+d]],front);
  face([[x+w,y,z],[x+w,y,z+d],[x+w,y+h,z+d],[x+w,y+h,z]],side);
  face([[x,y+h,z],[x+w,y+h,z],[x+w,y+h,z+d],[x,y+h,z+d]],top);
}
const wood=['#c39a64','#98704a','#76563f'],stone=['#899494','#65767a','#4a5c64'],sand=['#d9bb80','#b79a67','#9b8056'];
function rock(x,z,r,h) {
  const n=7,base=[],mid=[];
  for(let i=0;i<n;i++) {
    const a=i*Math.PI*2/n,rr=r*(.8+rand()*.3);
    base.push([x+Math.cos(a)*rr,0,z+Math.sin(a)*rr*.8]);
    mid.push([x+Math.cos(a)*rr*.65,h*(.48+rand()*.3),z+Math.sin(a)*rr*.57]);
  }
  const peak=[x-r*.18,h,z-r*.1];
  for(let i=0;i<n;i++) {
    const j=(i+1)%n;
    face([base[i],base[j],mid[j]],['#63757b','#718186','#52656e'][i%3]);
    face([base[i],mid[j],mid[i]],['#718186','#63757b','#596d74'][i%3]);
    face([mid[i],mid[j],peak],['#89999a','#75898e','#62777f'][i%3]);
  }
}
function roof(x,y,z,w,d,h) {
  face([[x,y,z],[x+w,y,z],[x+w/2,y+h,z]],'#a56e4e');
  face([[x,y,z],[x,y,z+d],[x+w/2,y+h,z+d],[x+w/2,y+h,z]],'#bc8660');
  face([[x+w,y,z],[x+w,y,z+d],[x+w/2,y+h,z+d],[x+w/2,y+h,z]],'#80583f');
  face([[x,y,z+d],[x+w,y,z+d],[x+w/2,y+h,z+d]],'#a56e4e');
}
const kit=[
  ['Pier section','12 × 40 studs',()=>{
    for(const x of [0,9]) for(const z of [0,18,36]) box(x,-6,z,2,9,2,wood);
    for(let z=0;z<40;z+=4) box(0,2,z,12,1,3.7,wood);
  }],
  ['Dock head','36 × 12 studs',()=>{
    for(const x of [0,16,32]) for(const z of [0,9]) box(x,-5,z,2,8,2,wood);
    for(let x=0;x<36;x+=4) box(x,2,0,3.7,1,12,wood);
  }],
  ['Shore rocks','8–22 stud clusters',()=>{rock(-4,0,8,9);rock(5,4,5,5);rock(3,-6,6,7);}],
  ['Cliff outcrop','60 × 45 studs',()=>{rock(0,0,26,28);rock(-15,6,13,16);rock(15,3,15,19);}],
  ['Coastal palm','18–28 studs tall',()=>{
    box(0,0,0,2,18,2,['#b99760','#99784d','#795d3e']);
    for(let i=0;i<7;i++) {
      const a=i*2*Math.PI/7,dx=Math.cos(a),dz=Math.sin(a);
      face([[1,19,1],[1+dx*8-dz*3,20,1+dz*8+dx*3],[1+dx*13,16,1+dz*13],[1+dx*8+dz*3,19,1+dz*8-dx*3]],['#73935c','#547a51','#8ca36a'][i%3]);
    }
  }],
  ['Path tile','16 × 16 studs',()=>{box(0,0,0,16,.7,16,sand);face([[0,.8,0],[16,.8,0],[7,.8,9]],'#e1c68f');}],
  ['Shop stall','24 × 20 studs',()=>{box(0,0,0,24,1,20,wood);box(3,1,3,18,10,12,wood);roof(1,11,1,22,16,6);}],
  ['Lighthouse','16 stud base',()=>{box(0,0,0,16,3,16,stone);box(3,3,3,10,21,10,['#dfcfab','#c1b18e','#a6987b']);box(2,24,2,12,6,12,wood);roof(1,30,1,14,14,5);}],
  ['Rock arch','32 × 24 studs',()=>{
    box(0,0,0,8,18,15,stone);box(24,0,1,8,18,15,stone);
    face([[0,16,0],[8,16,0],[15,25,0],[27,17,0],[32,17,0],[23,28,0],[8,26,0]],'#78888c');
    face([[8,26,0],[23,28,0],[32,17,0],[32,17,15],[23,28,15],[8,26,15],[0,16,15],[0,16,0]],'#62757b');
  }],
  ['Reef patch','24 stud spread',()=>{
    box(0,0,0,24,2,18,stone);
    for(let i=0;i<10;i++) {
      const x=2+rand()*18,z=2+rand()*13,h=3+rand()*7;
      box(x,2,z,2,h,2,['#e0ae8f','#b77e6e','#945f58']);
    }
  }],
  ['Sand ripples','24 stud patch',()=>{
    box(0,0,0,24,1,20,sand);
    for(let z=2;z<19;z+=4) {
      face([[1,1,z],[22,1,z+1],[22,2,z+2],[1,2,z+1]],'#d9bd83');
      face([[1,2,z+1],[22,2,z+2],[22,1,z+3],[1,1,z+2]],'#bba06d');
    }
  }],
  ['Mooring post','3 stud base',()=>{box(0,0,0,3,9,3,wood);box(-1,6,-1,5,1.5,5,stone);}]
];
const project=([x,y,z])=>[(x-z)*.86,(x+z)*.36-y];
let s='<svg xmlns="http://www.w3.org/2000/svg" width="1120" height="840" viewBox="0 0 1120 840"><g font-family="Arial,sans-serif">';
s+=rect(0,0,1120,840,'#102735')+txt(24,35,'Horizon | environment asset kit',25)+txt(24,60,'Step 7 · concept sheet · dimensions are proposed',14,'#a9c9cf');
kit.forEach(([name,size,build],i)=>{
  faces=[];build();
  const all=faces.flatMap(f=>f.p.map(project)),xs=all.map(p=>p[0]),ys=all.map(p=>p[1]);
  const minX=Math.min(...xs),maxX=Math.max(...xs),minY=Math.min(...ys),maxY=Math.max(...ys);
  const scale=Math.min(220/(maxX-minX||1),116/(maxY-minY||1));
  const ox=130-(minX+maxX)*scale/2,oy=82-(minY+maxY)*scale/2;
  const x=20+(i%4)*272,y=82+Math.floor(i/4)*247;
  let card=rect(0,0,260,235,'#193744','#41606b')+txt(12,23,name,17)+txt(12,220,size,13,'#a9c9cf');
  faces.sort((a,b)=>a.p.reduce((n,p)=>n+p[0]+p[2]+p[1]*.7,0)/a.p.length-b.p.reduce((n,p)=>n+p[0]+p[2]+p[1]*.7,0)/b.p.length);
  for(const f of faces) {
    const p=f.p.map(project).map(([u,v])=>[ox+u*scale,oy+v*scale+30].join(',')).join(' ');
    card+=`<polygon points="${p}" fill="${f.c}" stroke="${f.c}" stroke-width=".6"/>`;
  }
  s+=`<g transform="translate(${x} ${y})">${card}</g>`;
});
s+=txt(24,830,'Illustrations show shape and material direction. Asset sizes vary by design.',13,'#a9c9cf')+'</g></svg>';
fs.writeFileSync(path.join(__dirname,'environment-kit-concept.svg'),s);
