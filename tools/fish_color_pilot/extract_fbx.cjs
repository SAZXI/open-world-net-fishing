const { readFBX } = require('./inspect_fbx.cjs');
function extract(path) {
 const f=readFBX(path), objects=f.nodes.find(n=>n.name==='Objects');
 const gs=objects.children.filter(n=>n.name==='Geometry'&&n.props[2]==='Mesh');
 if(gs.length!==1) throw Error('Expected one mesh geometry');
 const g=gs[0], child=(n,k)=>{const v=n.children.find(c=>c.name===k);if(!v)throw Error('Missing '+k);return v.props[0]};
 const layer=g.children.find(n=>n.name==='LayerElementColor');
 if(!layer||child(layer,'MappingInformationType')!=='ByPolygonVertex'||child(layer,'ReferenceInformationType')!=='IndexToDirect')throw Error('Unsupported color mapping');
 const xyz=child(g,'Vertices'), raw=child(g,'PolygonVertexIndex'), rgba=child(layer,'Colors'), ci=child(layer,'ColorIndex');
 const nl=g.children.find(n=>n.name==='LayerElementNormal');
 if(!nl||child(nl,'MappingInformationType')!=='ByPolygonVertex'||child(nl,'ReferenceInformationType')!=='IndexToDirect')throw Error('Unsupported normal mapping');
 const nr=child(nl,'Normals'), ni=child(nl,'NormalsIndex'), normals=[];
 for(let i=0;i<nr.length;i+=3)normals.push(nr.slice(i,i+3).map(x=>+x.toFixed(6)));
 const vertices=[];for(let i=0;i<xyz.length;i+=3)vertices.push(xyz.slice(i,i+3).map(x=>+x.toFixed(6)));
 const colors=[];for(let i=0;i<rgba.length;i+=4)colors.push(rgba.slice(i,i+4).map(x=>+x.toFixed(5)));
 const faces=[];let face=[];
 for(let i=0;i<raw.length;i++){let v=raw[i];face.push([v<0?~v:v,ci[i],ni[i]]);if(v<0){
  if(face.length<3)throw Error('Degenerate polygon');
  for(let j=1;j<face.length-1;j++)faces.push([face[0],face[j],face[j+1]]);
  face=[];
 }}
 const metadata={textureObjects:objects.children.filter(n=>n.name==='Texture').length,
  videoObjects:objects.children.filter(n=>n.name==='Video').length,
  uvLayers:g.children.filter(n=>n.name==='LayerElementUV').length,
  colorLayers:g.children.filter(n=>n.name==='LayerElementColor').length};
 return {vertices,colors,normals,faces,metadata};
}
module.exports={extract};
if(require.main===module)process.stdout.write(JSON.stringify(extract(process.argv[2])));
