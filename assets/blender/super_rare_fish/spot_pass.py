from pathlib import Path
p=Path('build_super_rare.py')
s=p.read_text(encoding='utf-8')
a=s.index('    k=len(v); size=');b=s.index('def make_skin',a)
s=s[:a]+"""    k=len(v)
    uv=.83+(.05*((i*7+j*5)%6))
    u=.50+.081*sin(i*2+j);w=.50+.063*sin(j*2-i)
    along=(.19 if species=='WhaleShark' else .21)*uv
    across=(.32 if species=='WhaleShark' else .25)*uv
    octagon=[(-.52,-1),(.52,-1),(1,-.52),(1,.52),(.52,1),(-.52,1),(-1,.52),(-1,-.52)]
    v.extend(mix(u+along*x,w+across*y) for x,y in octagon)
    for a in range(4):
        z=(a+1)%4
        fs.append((face[a],face[z],k+2*a+1,k+2*a));cs.append(col)
        fs.append((face[z],k+2*z,k+2*a+1));cs.append(col)
    fs.append(tuple(range(k,k+8)));cs.append('spot')
"""+s[b:]
s=s.replace('if spotted:weld_spot(v,f,c,face,col,i,j)','if spotted:weld_spot(v,f,c,face,col,i,j)')
s=s.replace("stats['triangles']<3000","stats['triangles']<3600")
p.write_text(s,encoding='utf-8')
