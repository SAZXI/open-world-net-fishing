from pathlib import Path
p=Path('build_super_rare.py')
s=p.read_text(encoding='utf-8-sig')
s=s.replace("anchors,palette=DATA[species]","anchors,palette=DATA[species]\nfrom reference_v2 import configure, sculpt\nanchors,palette=configure(species,anchors,palette)")
s=s.replace("    if species=='GreatWhite' and deg>90 and deg<118 and (i+angle(j))%4>=2: col='cream'","""    if species=='GreatWhite':
        threshold=93+3*sin(i*.7)+2*sin(i*1.9)
        col=('back' if deg<42 else 'top') if deg<threshold else 'cream'
    if species=='MakoShark':
        col='back' if deg<54 else 'top' if deg<84 else 'jade' if deg<101 else 'cream'
    if species=='BluefinTuna':
        col='back' if deg<46 else 'top' if deg<66 else 'jade' if deg<86 else 'gold' if deg<119 else 'cream'
    if species=='WhaleShark' and 3<=i<=14 and 45<deg<119 and (i%3==1 or (j%4==0 and i%4==1)):
        col='gold' if deg>=100 else 'jade'
    if species=='MolaMola' and 1<=i<=11 and 30<deg<116:
        b=sin(i*1.45+j*1.18)+.65*sin(i*.94-j*.91)
        if b>.94:col='gold'
        if b<-1.16:col='top'""")
s=s.replace("along=(.19 if species=='WhaleShark' else .21)*uv","along=(.145 if species=='WhaleShark' else .19)*uv").replace("across=(.32 if species=='WhaleShark' else .25)*uv","across=(.239 if species=='WhaleShark' else .23)*uv")
s=s.replace("0.50+","0.50+")
s=s.replace("stagger=.063*(cos(a)-.42)*sin(stripe_data[k]*.7+.6) if k in stripe_data else 0","stagger=(.042*sin(a*3+stripe_data[k]*1.31)+.033*cos(a)*sin(stripe_data[k]*1.3)) if k in stripe_data else 0")
s=s.replace("if 1<=cell<=cutoff:col='spot'","if 1<=cell<=cutoff:col='jade' if cell==cutoff else ('gill' if idx%4==2 else 'spot')")
s=s.replace("1<=i<=15 and 2<=cell<=9 and ((i+cell)%2==0 or (cell==9 and i%4==1))","0<=i<=15 and 0<=cell<=9 and (i+cell)%2==0")
s=s.replace("(.026,.96,.79),(.061,.83,.48),(.079,.60,.21)","(.029,.98,.88),(.063,.93,.56),(.091,.81,.25)").replace("finish=.096","finish=.105")
s=s.replace("if species=='GreatWhite':\n    dorsal","""def front_lip(xs):
    vv=[]
    for x in xs:
        z=-.056+.029*(abs(x)/.50)**1.7
        for zz in (z-.006,z+.006):
            hit,_,_,_=bvh.ray_cast(Vector((x,-4,zz)),Vector((0,1,0)),4.5)
            if hit is None:return
            vv.extend((tuple(hit+Vector((0,-.006,0))),tuple(hit+Vector((0,.008,0)))))
    ff=[]
    for i in range(len(xs)-1):
        a=4*i;b=a+4;ff.extend([(a,a+2,b+2,b),(a+1,b+1,b+3,a+3),(a,b,b+1,a+1),(a+2,a+3,b+3,b+2)])
    end=len(vv)-4;ff.extend([(0,1,3,2),(end,end+2,end+3,end+1)])
    mesh(vv,ff,'mouth')
if species=='GreatWhite':
    dorsal""",1)
s=s.replace("flipper(.395,-1.69,-.176,1.06,.82,.277)","flipper(.407,-1.66,-.183,1.01,.87,.354)")
s=s.replace("crescent(1.87,1.00,.87,.76,.063)","crescent(1.87,1.02,.96,.69,.063)")
s=s.replace("(.14,1.193)","(.14,1.193)")  # keep first dorsal separate from its rearward placement
s=s.replace("ventral([j*.060 for j in range(-8,9)],lambda x:-2.552+.102*(abs(x)/.48)**1.8,.009)","front_lip([j*.052 for j in range(-9,10)])")
s=s.replace("flipper(.315,-1.63,-.136,.73,.54,.213)","flipper(.315,-1.64,-.147,.56,.46,.219)")
s=s.replace("crescent(1.84,1.01,.96,.72,.058)","crescent(1.84,1.02,1.00,.69,.058)")
s=s.replace("(side*(x+.38),y+sweep*.70,z-.228)],[.098,.126,.065]","(side*(x+.43),y+sweep*.88,z-.264)],[.101,.119,.043]")
s=s.replace("(side*(x+.391),y+sweep*.78,z-.23),.028","(side*(x+.412),y+sweep*.85,z-.246),.044")
s=s.replace("flipper(.371,-1.71,-.104,.83,.90,.14)","flipper(.367,-1.81,-.106,.91,1.0,.105)")
s=s.replace("j*.065","j*.065").replace("outx=xb+.075+.034*j/21","outx=xb+.053+.030*j/21")
s=s.replace("# Existing Fishnett export, axis convention and skinning workflow.","V=sculpt(species,V)\n# Existing Fishnett export, axis convention and skinning workflow.")
s=s.replace("stats['triangles']<3600","stats['triangles']<4500")
s=s.replace("else (7.,-3.3,6.2)","else (7.,-4.6,4.8)")
s=s.replace("cz=vertical*.82 if species=='ThresherShark' else .15","cz=vertical*.82 if species=='ThresherShark' else .15")
s=s.replace("3.5 if species=='Sawfish' else 2.35","3.9 if species=='Sawfish' else (2.72 if species=='WhaleShark' else 2.35)")
p.write_text(s,encoding='utf-8')
