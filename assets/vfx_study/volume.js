// Single-scattering integration through a bounded participating medium.
function phaseHG(g,mu) {
  return (1-g*g)/(4*Math.PI*Math.pow(1+g*g-2*g*mu,1.5));
}
function transmittanceVolume(extinction,distance) {
  return Math.exp(-extinction*distance);
}
function densityVolume(x,y,z,homogeneous=false) {
  if(x < -2 || x > 2 || y < -1.2 || y > 1.2 || z < 0 || z > 4) return 0;
  if(homogeneous) return 1;
  const plume=Math.exp(-2.8*(x+.45*Math.sin(z*1.8+y*2))**2-1.1*(y+.2*Math.cos(z*2))**2);
  const turbulence=.72+.16*Math.sin(6*x+2*z)*Math.cos(5*y-z)+.12*Math.sin(11*y+3*z);
  return Math.max(0,.10+1.45*plume*turbulence);
}
function lightDepthVolume(x,y,z,dir,sigma,homogeneous,steps=8) {
  const p=[x,y,z],lo=[-2,-1.2,0],hi=[2,1.2,4];
  let distance=Infinity;
  for(let k=0;k<3;k++) {
    if(dir[k]>1e-8) distance=Math.min(distance,(hi[k]-p[k])/dir[k]);
    if(dir[k]<-1e-8) distance=Math.min(distance,(lo[k]-p[k])/dir[k]);
  }
  if(!Number.isFinite(distance) || distance<=0) return 0;
  const ds=distance/steps;
  let tau=0;
  for(let i=0;i<steps;i++) {
    const t=(i+.5)*ds;
    tau+=sigma*densityVolume(x+dir[0]*t,y+dir[1]*t,z+dir[2]*t,homogeneous)*ds;
  }
  return tau;
}
function integrateVolume(x,y,{sigma=1,g=0,steps=32,homogeneous=false,light=8}={}) {
  const dir=[-.6,.25,Math.sqrt(1-.6*.6-.25*.25)];
  const ds=4/steps,phase=phaseHG(g,dir[2]);
  let trans=1,r=0,b=0,green=0;
  for(let i=0;i<steps;i++) {
    const z=(i+.5)*ds,d=densityVolume(x,y,z,homogeneous);
    const extinction=sigma*d;
    const stepT=transmittanceVolume(extinction,ds);
    const lightT=Math.exp(-lightDepthVolume(x,y,z,dir,sigma,homogeneous));
    // Scattering albedo is 0.85. Integrate constant source over each step.
    const scatter=trans*(1-stepT)*.85*phase*light*lightT;
    r+=scatter;green+=scatter*.82;b+=scatter*.58;
    trans*=stepT;
  }
  const bg=[.07,.15,.23];
  return {rgb:[r+trans*bg[0],green+trans*bg[1],b+trans*bg[2]],trans};
}
if(typeof module!=="undefined" && module.exports)
  module.exports={phaseHG,transmittanceVolume,densityVolume,integrateVolume};
