(function(root,factory){
  const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.CutoutRig=api;
})(globalThis,function(){
  'use strict';
  const translate=(x,y)=>[1,0,0,1,x,y];
  const rotate=a=>[Math.cos(a),Math.sin(a),-Math.sin(a),Math.cos(a),0,0];
  function multiply(a,b){return [a[0]*b[0]+a[2]*b[1],a[1]*b[0]+a[3]*b[1],
    a[0]*b[2]+a[2]*b[3],a[1]*b[2]+a[3]*b[3],a[0]*b[4]+a[2]*b[5]+a[4],a[1]*b[4]+a[3]*b[5]+a[5]];}
  const point=(m,x=0,y=0)=>[m[0]*x+m[2]*y+m[4],m[1]*x+m[3]*y+m[5]];
  const rad=d=>d*Math.PI/180,smooth=t=>t*t*(3-2*t);
  const keys=[[0,70,12,0],[.22,-10,-24,-12],[.48,-105,28,12],[.63,-105,-14,-8],[.8,-10,-18,-8],[1,70,12,0]];
  function pose(t,wrongPivot=false){
    t=((t%1)+1)%1;let i=0;while(i<keys.length-2&&t>keys[i+1][0])i++;
    const a=keys[i],b=keys[i+1],u=smooth((t-a[0])/(b[0]-a[0]));
    const [shoulder,elbow,wrist]=[1,2,3].map(k=>rad(a[k]+(b[k]-a[k])*u));
    const upper=multiply(translate(27,-54),rotate(shoulder));
    const joint=multiply(upper,translate(62,0));
    const lower=wrongPivot?multiply(multiply(multiply(joint,translate(14,0)),rotate(elbow)),translate(-14,0))
      :multiply(joint,rotate(elbow));
    const hand=multiply(multiply(lower,translate(51,0)),rotate(wrist));
    return {upper,lower,hand,joint,handDrawing:t>=.23&&t<.75?'open':'fist',front:t>=.18&&t<.82,
      gap:Math.hypot(...point(lower).map((v,k)=>v-point(joint)[k]))};
  }
  return {translate,rotate,multiply,point,pose};
});
