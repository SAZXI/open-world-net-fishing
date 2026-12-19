const fs=require('node:fs'),path=require('node:path');
const root=path.resolve(__dirname,'../..');
const file=path.join(root,'myrobloxgame/docs/05_Production/Horizon Studio Blockout Plan.md');
const before=fs.readFileSync(file,'utf8');
const marker='## 10.6 World and water integration';
const index=before.indexOf(marker);
if(index<0 || before.indexOf('## 10.7',index)>=0) throw Error('Unexpected plan sections');
const section=`## 10.6 World and water integration

The [combined source manifest](../../../assets/map_design_study/world_water_cutover/manifest.json) records the 27 Luau files installed under \`src/\`. The [source backup](../../../assets/map_design_study/world_water_source_backup_10_6/manifest.json) records the original and installed hashes and retains the original files.

The low-quality water fallback covers the 4,000 × 4,800 stud frame using 16 tiles. Wave shelters, swimming boundaries, environmental warmth and dock prompts follow the redesigned world.

The [staging command](../../../assets/map_design_study/stage_world_water_cutover.luau) assembled the selected island revisions, seabed, shop and dock markers. The installed world includes 12 plots and 36 active showcase slots. Existing quest NPCs and record boards were repositioned. The Driftshore dive feature was retained at a smaller scale. The provisional underwater art pass remains excluded.

The [cutover command](../../../assets/map_design_study/world_water_cutover_edit.luau) archived the previous roots in \`ServerStorage.HorizonWorldBackup_10_6\` and installed six replacement roots in Studio Edit. Restore mode reverses the world swap. The source backup provides a separate hash-guarded restore.

All 27 Studio sources matched the installed disk sources after synchronization. The [disk audit](../../../assets/map_design_study/world_water_audit.json) checked the inventory, 62 shared references and planar water coverage. Edit inspection confirmed the six roots, five shops, five docks, 12 plots, 36 slots, spawn and retained rift feature.

The Edit viewport showed the new layout with visible haze and broad seabed facets. Runtime water rendering, lighting, collision, prompts, sailing, swimming and multiplayer behavior remain unverified. The place is unsaved.

## 10.7 Gameplay and visual validation

Verify spawn, shop access, plot assignment and showcase interaction in Play Solo. Check dock departures, sailing routes, swimming and water appearance in motion. Review the island silhouettes and seabed at player height. Multiplayer and device performance need separate testing.
`;
fs.writeFileSync(file,before.slice(0,index)+section);
console.log('Recorded world integration in the production plan');
