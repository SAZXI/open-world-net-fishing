(function(root,factory){
  const api=factory();
  if(typeof module==='object'&&module.exports)module.exports=api;
  else root.AnimationDiagnostic=api;
})(globalThis,function(){
  'use strict';
  const domains=[
    'Timing and spacing','Drawing and cutout','Transforms and rigs','Acting and sound',
    'Locomotion and contact','Procedural and runtime','Camera and compositing',
    'Physics and effects','Motion capture','Blender production','Roblox delivery','Review and staging'
  ];
  const questions=[];
  function number(domain,sections,prompt,answer,unit,tolerance,explanation){
    questions.push({id:questions.length,domain,sections,kind:'number',prompt,answer,unit,tolerance,explanation});
  }
  function choice(domain,sections,prompt,options,answer,explanation){
    questions.push({id:questions.length,domain,sections,kind:'choice',prompt,options,answer,explanation});
  }
  number(0,[1,2,72],'A pose is keyed at frame 1 and again at frame 25. At 24 fps, how many seconds separate the keys?',1,'seconds',.001,'There are 24 intervals between the keys. Divide 24 by 24 fps.');
  number(0,[15,20],'A marker moves from 0 to 10 units in 2 seconds with constant speed. How far does it travel in 0.3 seconds?',1.5,'units',.001,'The speed is 10 / 2 = 5 units per second. Multiply by 0.3.');
  choice(0,[26,79],'A rotation goes from 350° to 10°. The intended motion is the shortest turn. Which unwrapped end angle works?',['10°','370°','-350°','190°'],'370°','From 350° to 370° is a positive 20° turn. Interpolating directly to 10° would take the long path.');
  number(1,[13,23,77],'A 24 fps shot holds each of 12 different drawings for exactly two frames. How long is the shot?',1,'seconds',.001,'Twelve drawings times two frames gives 24 playback frames, or one second.');
  choice(1,[45,70],'A cutout fish fin separates from the body during rotation. What should you inspect first?',['The pivot location and attachment overlap','The exposure duration of the background','The camera shutter angle','The number of colors in the palette'],'The pivot location and attachment overlap','A misplaced pivot or insufficient overlap exposes a gap as the fin rotates.');
  number(1,[45,77],'An exposure sheet has 8 drawings on twos, followed by 4 drawings on ones. How many playback frames are occupied?',20,'frames',0,'Eight times two plus four times one gives 20 frames.');
  number(2,[5,54,56],'A two-link arm has lengths 0.8 and 0.6 units. What is its greatest straight-line reach from the shoulder?',1.4,'units',.001,'At full extension the link lengths add. A target farther away is unreachable without changing the setup.');
  choice(2,[24,57,69],'An elbow crease collapses at a deep bend while the rest pose is clean. What is the most useful next check?',['Inspect weights and the bend deformation, then test a corrective shape','Increase the animation frame rate','Move the camera closer and keep the rig unchanged','Normalize the audio waveform'],'Inspect weights and the bend deformation, then test a corrective shape','Inspect the deformation at the problem pose. Weight changes or a pose-driven corrective can address the crease.');
  number(2,[26,62],'A source joint turns 30° relative to its rest basis. A target joint uses a different local axis. How many degrees should the intended rotation magnitude remain after a pure basis conversion?',30,'degrees',.001,'Conjugating a rotation by a basis change preserves its angle. The local axis coordinates can change.');
  number(3,[34,47],'A spoken stress peaks at 0.75 seconds. At 24 fps with frame 1 at time zero, which frame contains the peak?',19,'frame',0,'0.75 × 24 = 18 intervals. Add one for frame numbering.');
  choice(3,[12,31,78],'A character hesitates before casting after spotting danger. Which change most directly clarifies the thought?',['Hold the gaze on the danger before shifting into anticipation','Add equal motion to every facial control','Move the release earlier than the glance','Increase all gestures to the same amplitude'],'Hold the gaze on the danger before shifting into anticipation','A readable gaze and pause can establish the thought before the action.');
  number(3,[47,66],'A sound transient occurs at 1.20 s and the visible impact at 1.28 s. How many milliseconds later should the sound be moved to align them?',80,'ms',.01,'The image arrives 0.08 seconds later. Delay the sound by 80 milliseconds for exact alignment.');
  choice(4,[27,38,64],'A foot is planted on a moving deck. Which coordinate space should remain constant for the contact point?',['Deck-local space','World space','Camera space','The foot’s rotating local space'],'Deck-local space','The support surface moves in world space. A planted point stays fixed relative to the deck.');
  number(4,[39,55],'During ideal flight, vertical velocity starts at 4 m/s. With gravity 10 m/s² downward, what is vertical velocity after 0.3 s?',1,'m/s upward',.001,'v = v₀ − gt = 4 − 10 × 0.3 = 1 m/s.');
  number(4,[53,63],'A root warp moves a planted foot 0.12 m forward in world space. If the support is stationary, how far must the foot be corrected backward to restore its original point?',.12,'m',.0001,'The correction has equal magnitude and opposite direction. Reach and joint limits still need checking.');
  number(5,[28,40],'Two poses have scalar values 2 and 10. A linear blend gives the second pose weight 0.25 and the first weight 0.75. What is the result?',4,'units',.001,'0.75 × 2 + 0.25 × 10 = 4. This scalar example does not describe quaternion interpolation.');
  choice(5,[52,58],'A procedural tail offset grows each frame even though the input stays constant. What should you inspect?',['Whether the offset is applied to a freshly evaluated base pose','Whether the tail has enough triangles','Whether the camera uses an orthographic lens','Whether the animation is exported at 24 fps'],'Whether the offset is applied to a freshly evaluated base pose','Repeatedly composing an offset onto the previous result can accumulate rotation.');
  number(5,[28,74],'A client receives an authoritative state for tick 100 while its prediction is at tick 107. How many later ticks must it replay to reach tick 107?',7,'ticks',0,'Replay ticks 101 through 107, using the saved inputs and the authoritative starting state.');
  number(6,[9,37],'A camera translates 3 m in 2 seconds at constant speed. What is its speed?',1.5,'m/s',.001,'Divide distance by elapsed time.');
  number(6,[83],'White at 50% opacity is composited over black in linear light. What is the output linear RGB value per channel?',.5,'linear RGB',.001,'Source-over on an opaque black background gives 0.5 × 1 + 0.5 × 0 = 0.5. Display encoding is a separate step.');
  choice(6,[43,50,75],'A title is readable in a still but hard to read in playback. What should you review first?',['Its exposure duration and motion while visible','The number of hidden layers','The rig’s bone roll','The file’s absolute path'],'Its exposure duration and motion while visible','Reading depends on time and movement. Review at the intended playback rate.');
  number(7,[21,71],'A ball hits a stationary floor at 6 m/s. Its coefficient of restitution is 0.5. Ignoring other effects, what is its rebound speed?',3,'m/s',.001,'The normal rebound speed is the incoming normal speed times restitution.');
  number(7,[43,72],'At 24 fps, a 180° shutter spans half a frame. How long is the exposure in seconds?',1/48,'seconds',.0001,'Exposure = (180 / 360) / 24 = 1 / 48 second.');
  choice(7,[36,87],'A liquid sheet loses thin droplets at low resolution. What is the best controlled comparison?',['Bake the same setup at higher resolution and compare matching times','Change the camera, gravity and resolution together','Judge only the first frame of the higher-resolution bake','Smooth the shading and assume the lost droplets return'],'Bake the same setup at higher resolution and compare matching times','Keeping other settings fixed helps isolate resolution effects. Smooth shading cannot restore missing geometry.');
  number(8,[33,85],'A capture contains 241 samples at 120 Hz, including both endpoints. What is the time between the first and last sample?',2,'seconds',.001,'There are 240 intervals. Divide by 120 Hz.');
  number(8,[32,85],'A filtered foot endpoint is at (1, 0, 0) and the source endpoint is at (1.03, 0.04, 0), in the same units. What is their distance?',.05,'units',.0001,'The Euclidean distance is √(0.03² + 0.04²) = 0.05.');
  choice(8,[22,63,86],'A retargeted walk matches joint angles but the shorter character slides at contact. What should you investigate?',['Target proportions, root travel and support-space foot constraints','Only the source audio sample rate','Only the source bone names','The render engine’s shadow resolution'],'Target proportions, root travel and support-space foot constraints','Different proportions change endpoint trajectories. Check reach and correct contacts on the target rig.');
  number(9,[6,68],'An NLA strip starts at frame 1 and ends at frame 49 at 24 fps. How many seconds separate those endpoints?',2,'seconds',.001,'The span is 48 frame intervals divided by 24 fps.');
  choice(9,[35,62,86],'A Blender action looks correct but an exported rig twists. What is the most useful first comparison?',['Rest axes, coordinate conversion and evaluated poses in the imported file','Only the number of keyframes','Only the material roughness','The original camera focal length'],'Rest axes, coordinate conversion and evaluated poses in the imported file','Compare transforms and rest bases through the export and import boundary.');
  number(9,[6,32],'A 2-second clip sampled at 24 fps includes both endpoints and starts at frame 1. What is the final frame number?',49,'frame',0,'Two seconds gives 48 intervals. With the first sample at frame 1, the final sample is frame 49.');
  choice(10,[7,46,51],'A Roblox fish clip works in a preview but does not play in the experience. What should you check?',['Asset permissions, loaded track status and rig compatibility in Studio','Only the Blender viewport theme','Only the clip’s thumbnail color','Only the source mesh polygon count'],'Asset permissions, loaded track status and rig compatibility in Studio','Inspect the actual runtime track and asset access, then verify the rig and animation binding.');
  number(10,[28,74],'A client prediction is corrected by a server snapshot 0.15 seconds old. At 60 fixed ticks per second, how many ticks of history cover that age?',9,'ticks',0,'0.15 × 60 = 9 ticks. Real systems also need margin for jitter and scheduling.');
  choice(10,[40,52,58],'A distant fish updates its procedural pose less often. What should remain consistent when it becomes near again?',['Its motion phase and a fresh base pose for offsets','A permanently frozen phase','A growing accumulated rotation','The exact same update cost as a nearby fish'],'Its motion phase and a fresh base pose for offsets','Maintain time continuity and apply offsets to a fresh pose when evaluation resumes.');
  choice(11,[9,37,60],'Two characters exchange positions during a cut and the audience loses track of direction. What should you review?',['Screen direction, staging and the axis of action across the cut','Only the texture resolution','Only the joint count','Only the audio bit depth'],'Screen direction, staging and the axis of action across the cut','Track the subjects and camera sides of the action axis across the cut.');
  number(11,[25,48],'A review compares positions at 0, 0.5 and 1 second. The marker positions are 0, 3 and 8 units along a straight path. How much farther does it travel in the second half than the first?',2,'units',.001,'The first interval covers 3 units and the second covers 5. Their difference is 2.');
  choice(11,[10,30,59,80],'A quiz score is high after a shot exercise. What evidence best supports a claim of practical skill?',['The playable shot, a specific critique and a verified revision','The score alone','A list of software installed','The number of guide sections opened'],'The playable shot, a specific critique and a verified revision','A quiz checks selected knowledge. A reviewed artifact and revision show how it was applied.');

  function shuffle(items,random=Math.random){
    const a=items.slice();
    for(let i=a.length-1;i>0;i--){const j=Math.floor(random()*(i+1));[a[i],a[j]]=[a[j],a[i]];}
    return a;
  }
  function grade(id,response){
    const q=questions[id];
    if(!q||q.id!==id)throw Error('Unknown question.');
    if(q.kind==='number'){
      if(typeof response!=='number'||!Number.isFinite(response))throw Error('Enter a finite number.');
      return Math.abs(response-q.answer)<=q.tolerance+1e-10;
    }
    if(!q.options.includes(response))throw Error('Choose a listed answer.');
    return response===q.answer;
  }
  function summary(responses){
    const seen=new Set(),stats=domains.map(()=>({correct:0,total:0}));
    for(const {id,response} of responses){
      if(seen.has(id))throw Error('Duplicate question.');
      seen.add(id);
      const correct=grade(id,response),s=stats[questions[id].domain];
      s.total++;if(correct)s.correct++;
    }
    return stats;
  }
  return {domains,questions,shuffle,grade,summary};
});
