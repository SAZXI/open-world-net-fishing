from pathlib import Path
p=Path('build_super_rare.py')
s=p.read_text(encoding='utf-8')
s=s.replace("for s in (-1,1):\n    face(s,*EYES[species])","""for s in (-1,1):
    if species!='Sawfish':
        face(s,*EYES[species])
    else:
        # The eyes sit on the upper surface of this ray-like head.
        x=s*.278;y=-1.880;r=.041
        def eye_surface(a,b,d):
            hit,_,_,_=bvh.ray_cast(Vector((a,b,2)),Vector((0,0,-1)),4)
            assert hit is not None
            return tuple(hit+Vector((0,0,d)))
        outline=[(x+r*cos(i*pi/4),y+r*.92*sin(i*pi/4)) for i in range(8)]
        eye_v=[eye_surface(a,b,.002) for a,b in outline]+[eye_surface(x+(a-x)*.68,y+(b-y)*.68,.016) for a,b in outline]+[eye_surface(x,y,.023),eye_surface(x,y,-.012)]
        eye_f=[];eye_c=[]
        for i in range(8):
            j=(i+1)%8
            eye_f.extend([(i,j,8+j,8+i),(8+i,8+j,16),(j,i,17)])
            eye_c.extend(('socket','eye','socket'))
        mesh(eye_v,eye_f,eye_c)""")
p.write_text(s,encoding='utf-8')
