from math import exp,sqrt
def hammer_section(x,y,z,w):
    # Broad, thin blade with a central notch, paired shallow scallops,
    # and outer eye lobes. Blend into the round shark shoulder.
    h=max(0,min(1,(-y-1.92)/.62))
    u=abs(x)/w
    blade=u**.82
    x=(1-h)*x+h*(1 if x>=0 else -1)*w*blade
    shift=.077*exp(-(blade/.105)**2)+.065*exp(-((blade-.70)/.075)**2)+.121*blade**5
    # Lift the eye shelf and let the upper/lower skin roll into the side.
    # Confine the added volume to the outside lobes, not the scalloped bridge.
    along=exp(-((y+2.40)/.179)**2)
    lobe=exp(-((blade-.884)/.25)**2)*along*h
    crown=exp(-((blade-.76)/.33)**2)*along*h
    z=z*(1+1.32*lobe)+.029*crown+.011*h*blade**3
    if z>=0:
        z+=.030*crown*(1-min(1,blade)**7)
    else:
        z-=.012*lobe
    # Pull the outer equator in very slightly. The lip of the lobe
    # stays rounded rather than flaring into a paper edge.
    x*=1-.022*lobe*blade**4
    return (x,y+h*shift,z)

def hammer_eye(side,y,z,r):
    outer=[(y+r*cos(j*pi/6),z+r*.87*sin(j*pi/6)) for j in range(12)]
    inner=[(y+(a-y)*.66,z+(b-z)*.66) for a,b in outer]
    vv=[surf(side,a,b,.0035) for a,b in outer]+[surf(side,a,b,.012) for a,b in inner]+[surf(side,y,z,.019),surf(side,y,z,-.010)]
    assert all(v is not None for v in vv)
    ff=[]
    for j in range(12):
        k=(j+1)%12
        ff.extend([(j,k,k+12,j+12),(j+12,k+12,24),(k,j,25)])
    mesh(vv,ff,['socket','eye','socket']*12)

def refine_mouth(v,f,co,n,species):
    assert n==32
    tail=f.pop(); tailc=co.pop(); cap=f.pop();co.pop()
    assert set(cap)==set(range(n))
    PAL['mouth']=mixed_color('cream','gill',.47)
    prev=list(range(n))
    # Broad blunt front, with real rounded thickness and no mouth cavity.
    for advance,xscale,zscale in ((.019,.984,.72),(.036,.945,.36)):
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
    mid=len(v);v.append((0,v[0][1]-.045,-.005))
    for i in range(n):
        f.append((prev[i],prev[(i+1)%n],mid))
        co.append('top' if min((i+.5)*360/n,360-(i+.5)*360/n)<94 else 'cream')
    f.append(tail);co.append(tailc)

def paint_ventral_crease():
    # Thin pigment patch precisely against the closed underside. Its edges
    # remain embedded; it is not an air cavity and doesn't change the face.
    points=[(x,-2.355+.19*(abs(x)/.33)**1.6) for x in [-.33,-.272,-.204,-.136,-.068,0,.068,.136,.204,.272,.33]]
    vv=[]
    for x,y in points:
        for yy in (y-.006,y+.006):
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
