def hammer_sweep(x,y):
    """Four gently scalloped front lobes, with a narrowed neck behind them."""
    if y>=-1.98:return 0
    v=min(1,abs(x)/1.16)
    leading=.092*max(0,1-v/.26)+.101*max(0,1-abs(v-.58)/.24)+.124*v**5
    return leading*min(1,max(0,(-1.98-y)/.63))

def refine_mouth(v,f,co,n,species):
    assert n==14
    tail=f.pop(); tailc=co.pop(); cap=f.pop();co.pop()
    assert set(cap)==set(range(n))
    PAL['mouth']=mixed_color('cream','gill',.47)
    prev=list(range(n))
    # Broad blunt front, with real rounded thickness and no mouth cavity.
    for advance,xscale,zscale in ((.053,.995,.75),(.101,.908,.35)):
        row=[]
        for i in range(n):
            x,y,z=v[i]
            row.append(len(v));v.append((x*xscale,y-advance,-.005+(z+.005)*zscale))
        for i in range(n):
            j=(i+1)%n
            f.append((prev[i],prev[j],row[j],row[i]))
            a=min((i+.5)*360/n,360-(i+.5)*360/n)
            co.append('back' if a<43 else 'top' if a<78 else 'jade' if a<111 else 'gold' if a<145 else 'cream')
        prev=row
    mid=len(v);v.append((0,v[0][1]-.125,-.005))
    for i in range(n):
        f.append((prev[i],prev[(i+1)%n],mid))
        co.append('top' if min((i+.5)*360/n,360-(i+.5)*360/n)<94 else 'cream')
    f.append(tail);co.append(tailc)

def paint_ventral_crease():
    # Thin pigment patch precisely against the closed underside. Its edges
    # remain embedded; it is not an air cavity and doesn't change the face.
    points=[(-.37,-2.275),(-.24,-2.242),(0,-2.223),(.24,-2.242),(.37,-2.275)]
    vv=[]
    for x,y in points:
        for yy in (y-.011,y+.011):
            hit=bvh.ray_cast(Vector((x,yy,-2)),Vector((0,0,1)),5)[0]
            if hit is None:return
            vv.extend([tuple(hit+Vector((0,0,-.004))),tuple(hit+Vector((0,0,.012)))])
    fs=[]
    for i in range(len(points)-1):
        a=i*4;b=a+4
        fs.extend([(a,a+2,b+2,b),(a+1,b+1,b+3,a+3),(a,b,b+1,a+1),(a+2,a+3,b+3,b+2)])
    e=len(vv)-4
    fs.extend([(0,1,3,2),(e,e+2,e+3,e+1)])
    mesh(vv,fs,'mouth')
