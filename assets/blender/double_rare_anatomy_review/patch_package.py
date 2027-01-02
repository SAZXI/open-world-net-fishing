from pathlib import Path
p=Path('package_double_rare.py')
s=p.read_text(encoding='utf-8')
s=s.replace("0<report['triangles']<900","0<report['triangles']<2400")
s=s.replace("'Cobalt crest / silver streaks','Sapphire sail / split tail','Wide-kite wings / head lobes','Wide head / tall dorsal','Silver ribbon / coral crest','Slate ribbon / mint flashes','Nacre body / swept tail','Broad shoulders / mottled sides','Abyssal gray / amber lure'","'Fuller shoulder / curved dorsal','Cambered sail / long filaments','Curved wing roots / turned tips','V4 / rounded eye lobes','Slim ribbon / five crest filaments','Fuller cheek / mint marks','Rounded snout / swept dorsal','Heavy cheeks / rounded tail','Deep jaw / amber lure'")
s=s.replace('STEEL TIER   /   NINE 3D HERO MODELS   /   BLENDER RENDERS','ANATOMY PASS   /   NINE 3D MODELS   /   BLENDER RENDERS')
s=s.replace('Fishnett - Double Rare v2 Preview.png','Fishnett - Double Rare Anatomy Preview.png').replace('Fishnett - Double Rare Fish Kit v2.zip','Fishnett - Double Rare Anatomy Kit.zip')
s=s.replace(",'Fishnett - Hammerhead Before and After.png'","").replace("'compare_hammerhead.py',","'species_profiles.py',")
s=s.replace("entries['Mouth QA/Hammerhead - Dorsal QA.png']=home/'Hammerhead'/'Hammerhead - Dorsal QA.png'","""for s in ids:
    for pic in (home/s).glob('*QA.png'):
        entries['Angle Reviews/'+pic.name]=pic
assert len(json.loads((home/'Double Rare - FBX Readback.json').read_text()))==9
""")
p.write_text(s,encoding='utf-8')
