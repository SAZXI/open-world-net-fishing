(function(root,factory){
  const api=factory();
  if(typeof module==='object'&&module.exports)module.exports=api;
  else root.FaceBlend=api;
})(typeof globalThis!=='undefined'?globalThis:this,function(){
  // Coordinates are in a front-facing drawing. L and R mean image left and right.
  const base={
    cheekL:[68,180],jawL:[82,226],chinL:[119,264],chin:[160,274],chinR:[201,264],jawR:[238,226],cheekR:[252,180],
    mouthL:[115,220],upperL:[133,217],upper:[160,218],upperR:[187,217],mouthR:[205,220],
    lowerR:[185,224],lower:[160,225],lowerL:[135,224],
    lEyeOut:[78,145],lEyeTop:[106,132],lEyeIn:[137,145],lEyeBottom:[106,155],
    rEyeOut:[242,145],rEyeTop:[214,132],rEyeIn:[183,145],rEyeBottom:[214,155],
    lBrowOut:[78,124],lBrowIn:[137,119],rBrowOut:[242,124],rBrowIn:[183,119]
  };
  const shapes={
    jaw:{jawL:[-2,7],chinL:[-2,20],chin:[0,25],chinR:[2,20],jawR:[2,7],
      mouthL:[0,8],upperL:[0,2],upper:[0,1],upperR:[0,2],mouthR:[0,8],lowerR:[0,25],lower:[0,29],lowerL:[0,25]},
    smileL:{mouthL:[-12,-12],upperL:[-4,-3],lowerL:[-4,-3],cheekL:[-2,-3]},
    smileR:{mouthR:[12,-12],upperR:[4,-3],lowerR:[4,-3],cheekR:[2,-3]},
    blinkL:{lEyeTop:[0,14],lEyeBottom:[0,-8]},
    blinkR:{rEyeTop:[0,14],rEyeBottom:[0,-8]},
    browL:{lBrowOut:[0,-11],lBrowIn:[0,-16]},
    browR:{rBrowOut:[0,-11],rBrowIn:[0,-16]}
  };
  // Authored interaction offsets, sculpted in the combined jaw-and-smile pose.
  const correctives={
    smileL:{mouthL:[3,4],upperL:[1,-2],lowerL:[1,-3]},
    smileR:{mouthR:[-3,4],upperR:[-1,-2],lowerR:[-1,-3]}
  };
  function evaluate(weights={},corrected=true){
    const w={};
    for(const name of Object.keys(shapes)){
      const v=weights[name]??0;
      if(!Number.isFinite(v)||v<0||v>1)throw Error('Weights must be between zero and one.');
      w[name]=v;
    }
    const points=Object.fromEntries(Object.entries(base).map(([k,p])=>[k,p.slice()]));
    function add(shape,weight){
      for(const [k,d] of Object.entries(shape)){
        points[k][0]+=weight*d[0];points[k][1]+=weight*d[1];
      }
    }
    for(const [name,shape] of Object.entries(shapes))add(shape,w[name]);
    if(corrected)for(const side of ['smileL','smileR'])add(correctives[side],w.jaw*w[side]);
    return points;
  }
  function paths(p){
    const xy=k=>p[k].join(' ');
    const face='M '+xy('cheekL')+' C 49 105 78 48 160 48 C 242 48 271 105 '+xy('cheekR')+' '+
      'Q '+xy('jawR')+' '+xy('chinR')+' Q '+xy('chin')+' '+xy('chinL')+' Q '+xy('jawL')+' '+xy('cheekL')+' Z';
    const mouth='M '+xy('mouthL')+' C '+xy('upperL')+' '+xy('upperL')+' '+xy('upper')+
      ' C '+xy('upperR')+' '+xy('upperR')+' '+xy('mouthR')+
      ' C '+xy('lowerR')+' '+xy('lowerR')+' '+xy('lower')+
      ' C '+xy('lowerL')+' '+xy('lowerL')+' '+xy('mouthL')+' Z';
    const eye=side=>{
      const a=side==='l'?'lEye':'rEye';
      return 'M '+xy(a+'Out')+' Q '+xy(a+'Top')+' '+xy(a+'In')+
        ' Q '+xy(a+'Bottom')+' '+xy(a+'Out')+' Z';
    };
    const brow=side=>'M '+xy(side+'BrowOut')+' Q '+xy(side+'BrowIn')+' '+xy(side+'BrowIn');
    return {face,mouth,eyes:[eye('l'),eye('r')],brows:[brow('l'),brow('r')]};
  }
  return {names:Object.keys(shapes),evaluate,paths};
});
