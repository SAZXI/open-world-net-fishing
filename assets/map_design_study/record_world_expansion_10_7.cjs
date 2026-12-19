const fs=require('node:fs'),path=require('node:path');
const file=path.resolve(__dirname,'../../myrobloxgame/docs/05_Production/Horizon Studio Blockout Plan.md');
const before=fs.readFileSync(file,'utf8');
const marker='## 10.7 Gameplay and visual validation';
const i=before.indexOf(marker);
if(i<0||before.indexOf('## 10.8',i)>=0)throw Error('Unexpected plan sections');
const section=`## 10.7 World spacing expansion

The approved expansion increases the horizontal world frame from 4,000 × 4,800 to 6,000 × 7,200 studs. Island centers move 50% farther from the world origin while island geometry, buildings, shops and plots retain their dimensions.

The [same-scale comparison](../../../assets/map_design_study/world_expansion_10_7/spacing-comparison.png) shows the authored shorelines. The [spatial audit](../../../assets/map_design_study/world_expansion_10_7/spatial_audit.json) measured the closest shore gap at 966 studs, up from 474.

The [expansion manifest](../../../assets/map_design_study/world_expansion_10_7/manifest.json) records six updated source files and their original hashes. The [generator](../../../assets/map_design_study/build_world_expansion_10_7.cjs) preserves the original source under the expansion folder. All six Studio sources matched disk after Argon synchronization.

The [staging command](../../../assets/map_design_study/stage_world_expansion_10_7.luau) moved the islands and their markers and rebuilt the expanded seabed with the original depths. The [cutover command](../../../assets/map_design_study/cutover_world_expansion_10_7.luau) installed the six world roots in Studio Edit and retained the previous world in \`ServerStorage.HorizonExpansionBackup_10_7\`. Restore mode reverses the world swap.

All five shop and dock markers aligned with the new coordinates. Thirty-five planned dock-to-waypoint routes passed the layout checks, and 6,240 sampled collision rays found no obstruction. The temporary Argon session was disconnected after verification. The place remains unsaved.

## 10.8 Gameplay and visual validation

Check spawn, shop access, plot assignment and showcase interaction in Play Solo. Review water, seabed, island visibility and sailing at player height. Measure travel times and check swimming and multiplayer behavior. The Edit viewport showed substantial haze at the overview distance. Runtime appearance and steering remain unverified.
`;
fs.writeFileSync(file,before.slice(0,i)+section);
console.log('Recorded expansion and remaining validation');
