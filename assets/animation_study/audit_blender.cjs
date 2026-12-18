// Run saved-file checks with the installed Blender 5.3 executable.
const {spawnSync}=require('node:child_process');
const fs=require('node:fs'),path=require('node:path');
const dir=path.resolve(__dirname,'../blender/animation_study');
const blender=process.env.BLENDER_PATH||'C:\\Program Files (x86)\\Steam\\steamapps\\common\\Blender\\blender.exe';
const cases=[
  ['verify_acting_choices.py','acting_choices_study.blend'],
  ['verify_advanced.py','retarget_bake_study.blend'],
  ['verify_advanced.py','skinning_twist_study.blend'],
  ['verify_cast.py','fishing_cast_study.blend'],
  ['verify_cast_sound_timing.py','cast_cinematography.blend'],
  ['verify_cinematic_scene.py','cast_cinematography.blend'],
  ['verify_cinematic_native.py',null],
  ['verify_cloth_bake.py','cloth_bake_study.blend'],
  ['verify_cmu_walk.py','cmu_walk_study.blend'],
  ['verify_corrective_shape.py','corrective_shape_study.blend'],
  ['verify_curve_editor.py','curve_editor_study.blend'],
  ['verify_dialogue.py','dialogue_study.blend'],
  ['verify_euler_quaternion.py',null],
  ['verify_fish_leap_foley.py','fish_leap_study.blend'],
  ['verify_fish_lure_video.py',null],
  ['verify_fish_lure_sound.py',null],
  ['verify_gait_rig.py','gait_rig_study.blend'],
  ['verify_gait_rig.py','run_rig_study.blend'],
  ['verify_ik_pole.py','ik_pole_study.blend'],
  ['verify_ik_skin.py','ik_skin_study.blend'],
  ['verify_knee_support.py','knee_support_study.blend'],
  ['verify_knee_support.py','knee_support_live.blend'],
  ['verify_liquid_dam_study.py','liquid_dam_study/liquid_dam_study.blend'],
  ['verify_liquid_dam_study.py','liquid_dam_study_56/liquid_dam_study.blend'],
  ['verify_nla_blend.py','nla_blend_study.blend'],
  ['verify_retarget_basis.py','retarget_basis_study.blend'],
  ['verify_retarget_contact.py','retarget_contact_study.blend'],
  ['verify_rigid_impact.py','rigid_impact_study.blend'],
  ['verify_rope_study.py','rope_study.blend'],
  ['verify_rotation_inertia.py',null],
  ['verify_space_switch.py','space_switch_study.blend'],
  ['verify_spacetime_leg.py','spacetime_leg_fixed.blend'],
  ['verify_spacetime_leg.py','spacetime_leg_moving.blend'],
  ['verify_spacetime_live_ik.py','spacetime_live_ik_fixed.blend'],
  ['verify_spacetime_live_ik.py','spacetime_live_ik_moving.blend'],
  ['verify_study.py','animation_study.blend'],
  ['verify_swim_wave.py','swim_wave_study.blend']
];
let failed=0;
for(const [script,blend] of cases){
  const args=['--background','--factory-startup'];
  if(blend)args.push(path.join(dir,blend));
  args.push('--python-exit-code','1','--python',path.join(dir,script));
  const r=spawnSync(blender,args,{encoding:'utf8',timeout:120000,windowsHide:true,maxBuffer:4000000});
  if(r.error||r.status!==0){
    failed++;console.error('FAIL',script,blend||'',r.error?.message||'',(r.stderr+'\n'+r.stdout).slice(-1800));
  }else console.log('PASS',script,blend||'');
}
console.log('Blender checks',cases.length,'failures',failed);
if(failed)process.exitCode=1;
