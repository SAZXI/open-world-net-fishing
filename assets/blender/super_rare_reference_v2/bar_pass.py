from pathlib import Path
p=Path('build_super_rare.py')
s=p.read_text(encoding='utf-8')
s=s.replace("def srgb(k):return", "if species=='WhaleShark': PAL['mist']='7C9BA1'\ndef srgb(k):return")
a=s.index("    if species=='WhaleShark' and 3<=i")
b=s.index("    if species=='MolaMola'",a)
s=s[:a]+s[b:]
a=s.index('def make_skin():')
s=s[:a]+"""def faint_bar(v,fs,cs,face,col,i,j):
    corners=[Vector(v[k]) for k in face]
    def mix(a,b):
        return tuple((corners[0]*(1-a)+corners[1]*a)*(1-b)+(corners[3]*(1-a)+corners[2]*a)*b)
    k=len(v);u=.53+.13*sin(j*.67+i*.31)
    v.extend([mix(u-.085,.10),mix(u+.085,.10),mix(u+.085,.90),mix(u-.085,.90)])
    for a in range(4):
        z=(a+1)%4;fs.append((face[a],face[z],k+z,k+a));cs.append(col)
    fs.append((k,k+1,k+2,k+3));cs.append('mist')
"""+s[a:]
s=s.replace("if spotted:weld_spot(v,f,c,face,col,i,j)\n            else", """if spotted:weld_spot(v,f,c,face,col,i,j)
            elif species=='WhaleShark' and 3<=i<=13 and i%2==0 and 3<=cell<=8:
                faint_bar(v,f,c,face,col,i,j)
            else""")
p.write_text(s,encoding='utf-8')
