from pathlib import Path
p=Path('build_super_rare.py')
s=p.read_text()
s=s.replace("if species=='WhaleShark': PAL['mist']='7C9BA1'","if species=='WhaleShark': PAL['mist']='7C9BA1'\nif species=='MolaMola': PAL['mist']='94A3A0'")
a=s.index("    if species=='MolaMola' and 1<=i")
b=s.index("    return col",a)
s=s[:a]+s[b:]
s=s.replace("threshold=93+3*sin(i*.7)+2*sin(i*1.9)","threshold=98")
s=s.replace("z=cos(a)","z=cos(a)\n            if species=='GreatWhite':z+=.057*sin(y*2.1+.7)*exp(-((z+.12)/.44)**2)",1)
s=s.replace('from math import sin,cos,pi,sqrt','from math import sin,cos,pi,sqrt,exp')
s=s.replace("def weld_spot(v,fs,cs,face,col,i,j):","def weld_spot(v,fs,cs,face,col,i,j,tone='spot'):")
s=s.replace("fs.append(tuple(range(k,k+8)));cs.append('spot')","fs.append(tuple(range(k,k+8)));cs.append(tone)")
s=s.replace("if spotted:weld_spot(v,f,c,face,col,i,j)","""if spotted:weld_spot(v,f,c,face,col,i,j)
            elif species=='MolaMola' and 2<=i<=11 and 3<=cell<=8 and (i*5+cell*7)%13 in (0,3,4):
                weld_spot(v,f,c,face,col,i,j,'mist')""")
p.write_text(s)
