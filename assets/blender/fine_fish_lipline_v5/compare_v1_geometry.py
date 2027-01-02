import bpy, sys, pathlib, json
from collections import Counter
root=pathlib.Path(sys.argv[sys.argv.index('--')+1])
before=root.parent/'fine_fish_smooth_v4'
mark={'Pike':-2.22,'Salmon':-1.88,'Walleye':-1.87,'Clownfish':-1.27,'Angelfish':-1.30,'ReefRay':-.98,'KelpEel':-2.37,'Pufferfish':-1.22,'Barracuda':-2.39}
def sample(p,cut):
    with bpy.data.libraries.load(str(p),link=False) as (src,dst): dst.objects=list(src.objects)
    ob,=[x for x in dst.objects if x and x.type=='MESH']
    m=ob.data
    values=m.color_attributes.get('Col')
    assert values and values.domain=='CORNER'
    a=Counter()
    for f in m.polygons:
        vv=[m.vertices[m.loops[i].vertex_index].co for i in f.loop_indices]
        if min(v.y for v in vv)<cut:continue
        # Position plus corner color, independent of winding and loop index.
        sig=tuple(sorted(tuple(round(x,5) for x in p)+tuple(round(x,5) for x in values.data[i].color_srgb) for p,i in zip(vv,f.loop_indices)))
        a[sig]+=1
    for o in dst.objects:
        if o:bpy.data.objects.remove(o,do_unlink=True)
    assert a
    return a
report=[]
for n,cut in mark.items():
    b=sample(before/n/f'Fish_{n}.blend',cut); a=sample(root/n/f'Fish_{n}.blend',cut)
    assert b==a,(n,len(b-a),len(a-b))
    report.append({'id':n,'matched_face_and_corner_color_count_away_from_muzzle':sum(a.values())})
    print(n,sum(a.values()),'matching body faces with colors',flush=True)
(root/'Fine Fish - V4 Body Comparison.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf8')
