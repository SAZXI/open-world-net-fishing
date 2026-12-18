(function(root,factory){
  const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.AnimationAssessment=api;
})(globalThis,function(){
  'use strict';
  const domains=[
    {name:'Timing and principles',sections:'1–3, 20',task:'Animate a bouncing float in two timings. Compare spacing and explain the weight.'},
    {name:'Drawing and 2D',sections:'13, 23, 45, 49',task:'Draw a 12-frame fish loop with a breakdown and an exposure sheet.'},
    {name:'Rigs and deformation',sections:'5, 22, 24, 54, 56–57',task:'Pose a two-bone limb at three bends and inspect the crease and pole direction.'},
    {name:'Acting and dialogue',sections:'12, 31, 34, 47',task:'Record a short line, mark stressed syllables and animate two distinct intentions.'},
    {name:'Mechanics and locomotion',sections:'14, 27, 38–39, 55',task:'Block a step with a planted foot and mark the center of mass through contact.'},
    {name:'Procedural and runtime',sections:'8, 16, 28–29, 40, 46, 52–53, 58',task:'Blend two clips and test interrupted transitions, event timing and distant updates.'},
    {name:'Camera and effects',sections:'9, 36–37, 42–44, 50',task:'Stage a cast shot, add a splash and compare two shutter settings.'},
    {name:'Production and delivery',sections:'6–7, 10, 30, 32–33, 35',task:'Export a short clip, import it into a clean scene and compare poses and timing.'}
  ];
  // The first choice is the answer in the source bank. The interface shuffles choices.
  const rows=[
    [0,'A ball travels equal distances each frame. What is its spacing?', ['Uniform','Ease in','Ease out','A hold'],'Equal spatial increments indicate constant speed at a fixed frame rate.'],
    [0,'What does anticipation communicate?', ['A preparation for the action','The final render quality','A change in frame rate','A camera cut'],'A preparatory pose helps the audience read the coming action.'],
    [0,'What is a breakdown used to define?', ['The path and character of motion between keys','The file name','The final audio mix','The export scale'],'A breakdown controls how the movement passes between major poses.'],
    [0,'Why inspect a silhouette in a key pose?', ['To check whether the action reads clearly','To calculate skin weights','To set the playback speed','To determine file size'],'A clear silhouette helps reveal the intended action from the camera view.'],
    [1,'What does an exposure of two frames mean?', ['One drawing appears for two playback frames','Two drawings appear in one frame','The scene plays at half speed','The camera shutter stays open twice as long'],'Exposure specifies how long a drawing is held.'],
    [1,'What does onion skinning show?', ['Nearby drawings as guides','Only the final color','A rig weight map','The audio waveform'],'Ghosted neighboring drawings help compare spacing and arcs.'],
    [1,'A loop has the same drawing at both endpoints. What should you check?', ['Whether playback duplicates the endpoint','Whether the drawing is 3D','Whether the audio is stereo','Whether the camera is locked'],'A duplicated endpoint can cause a visible pause at the seam.'],
    [1,'Why draw a breakdown between extreme fish poses?', ['To control the bend and overlap','To remove the need for timing','To set the export codec','To lock every point in place'],'The breakdown defines the shape and phase of the body wave.'],
    [2,'What does inverse kinematics solve from a wrist target?', ['Joint rotations in the chain','The mesh material','The camera focal length','The clip duration'],'IK finds joint poses that approach a target.'],
    [2,'What does an elbow pole target help control?', ['The direction of the bend','The skin texture','The frame rate','The root scale'],'The pole helps define the bend plane.'],
    [2,'What should normalized vertex weights sum to?', ['One','Zero','The bone count','The frame count'],'Normalized weights sum to one for each influenced vertex.'],
    [2,'Why can a pole become unstable near a straight limb?', ['The bend plane becomes poorly defined','The mesh loses its material','The frame rate doubles','The root becomes stationary'],'Near collinearity, small changes can cause large changes in bend direction.'],
    [3,'What should guide a character’s acting choice?', ['The character’s intention and situation','The number of vertices alone','The export format alone','The viewport color'],'Intent and context determine meaningful gestures and timing.'],
    [3,'What is a viseme?', ['A visible mouth shape associated with speech sounds','A camera movement','A bone constraint','A sound sample'],'Several phonemes can share a similar visible mouth shape.'],
    [3,'How can you emphasize an important spoken word?', ['Coordinate pose, gaze and timing with its stress','Move every facial control equally','Hold every pose for the same duration','Remove all pauses'],'Coordinated emphasis makes the acting choice readable.'],
    [3,'Why review dialogue with the audio playing?', ['To judge synchronization and performance together','To validate bone names','To measure triangle count','To calculate gravity'],'The perceived timing depends on the sound and image together.'],
    [4,'What should a planted foot do on a moving deck?', ['Stay fixed relative to the deck','Stay fixed in world space','Follow the camera','Move at the hip speed'],'Contact is defined in the support surface’s coordinate space.'],
    [4,'What does a capture point include beyond position?', ['Center-of-mass velocity','Mesh color','Audio volume','Clip name'],'The simplified capture point combines position and velocity.'],
    [4,'What happens during ideal ballistic flight?', ['The center of mass accelerates under gravity','The feet provide continuous ground force','The body has zero velocity','The path is always a straight line'],'With negligible air resistance, gravity determines acceleration during flight.'],
    [4,'A foot target is beyond leg reach. What should you inspect?', ['Pelvis position, step placement and chain length','Only the render resolution','Only the audio gain','The texture filtering mode'],'Reach requires a compatible body position and target.'],
    [5,'What can cause additive bone offsets to accumulate?', ['Writing onto an unrefreshed previous pose','Using a fresh baseline each time','Normalizing a quaternion','Playing a clip at half speed alone'],'Repeated composition onto stale output adds the offset again.'],
    [5,'What should happen to gameplay events when visual updates slow down?', ['Process them on the authoritative timeline','Drop every event between samples','Let the camera trigger them','Freeze all gameplay time'],'Visual sampling must not determine authoritative event delivery.'],
    [5,'Why use hysteresis for distance-based animation rates?', ['To reduce rapid switching near a threshold','To increase mesh density','To reverse the clip','To reset the root every frame'],'Separate entry and exit thresholds reduce oscillation.'],
    [5,'What does a joint mask control in a layered animation?', ['Which joints receive the layer and how strongly','The camera exposure','The asset upload price','The gravity direction'],'A mask weights the layer across selected joints.'],
    [6,'What does a longer shutter exposure usually increase?', ['Motion blur','The number of bones','The clip speed','The mesh resolution'],'The image integrates motion over a longer interval.'],
    [6,'Why do nearby planes move more in a sideways camera move?', ['Their projected displacement is larger at shorter depth','They have more keyframes','Their frame rate is higher','They must be opaque'],'Perspective makes displacement inversely proportional to depth in the simple model.'],
    [6,'When should a splash begin in a cast shot?', ['At the first water contact','At an arbitrary beat before contact','At the end of the shot','Whenever the camera moves'],'Contact provides the causal timing for the splash.'],
    [6,'What should a camera cut preserve when continuity is intended?', ['Readable screen direction and action','Identical camera position in every shot','Identical focal length always','A fixed particle count'],'Staging and direction help the viewer follow the action.'],
    [7,'What should an export round-trip check include?', ['Timing, axes, hierarchy and sampled poses','Only the file extension','Only the file size','Only the scene name'],'These checks reveal common transfer errors.'],
    [7,'Why keep the editable source before baking?', ['Baking can replace procedural controls with samples','Baking always deletes the mesh','Source files cannot contain animation','Baked clips cannot be played'],'Keep the rig and controls for revisions.'],
    [7,'How should key reduction be judged?', ['By motion error and important contacts or events','By key count alone','By the number of materials','By the window size'],'A smaller track is useful only if the motion remains acceptable.'],
    [7,'What does a successful file import prove?', ['The file loaded; playback still needs inspection','Every pose and event is correct','The clip is optimized for all devices','The rig is anatomically correct'],'Import success alone does not verify playback or deformation.']
  ];
  const questions=rows.map(([domain,prompt,choices,explanation],id)=>({id,domain,prompt,choices,explanation}));
  function shuffled(items,random=Math.random){
    const out=items.slice();for(let i=out.length-1;i>0;i--){const j=Math.floor(random()*(i+1));[out[i],out[j]]=[out[j],out[i]]}return out;
  }
  function score(answers){
    const byDomain=domains.map(()=>({correct:0,total:0}));
    for(const [id,choice] of answers){const q=questions[id];if(!q)throw Error('Unknown question');
      byDomain[q.domain].total++;if(choice===0)byDomain[q.domain].correct++;}
    return byDomain;
  }
  return {domains,questions,shuffled,score};
});
