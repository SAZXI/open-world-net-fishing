# Fishnett Fine v3: continuous convex snout mesh, no mouth cavity or lip gap.
CLOSED_PROFILES={
 'Pike':(.100,.40,.60,.010), 'Salmon':(.079,.38,.52,.002),
 'Walleye':(.072,.39,.55,.006), 'Clownfish':(.074,.45,.42,-.005),
 'Angelfish':(.071,.44,.44,-.004), 'KelpEel':(.079,.39,.47,.007),
 'Pufferfish':(.078,.43,.46,-.005), 'Barracuda':(.111,.36,.62,.018),
 'ReefRay':(.053,.50,.52,0),
}
def mixed_color(a,b,t):
    aa,bb=PAL[a],PAL[b]
    return ''.join(f'{round(int(aa[i:i+2],16)*(1-t)+int(bb[i:i+2],16)*t):02X}' for i in (0,2,4))
def refine_closed_neutral_ray(v,f,co,n,species):
    reach,level,breadth,jaw=CLOSED_PROFILES[species]
    tip=min(y for _,y,_ in v[:n])
    bottom=min(z for _,_,z in v[:n]);top=max(z for _,_,z in v[:n])
    w=max(abs(x) for x,_,_ in v[:n]);seam=bottom+level*(top-bottom)
    assert all(i<n for i in f[-2])
    tail=f.pop();tail_color=co.pop();f.pop();co.pop()
    lip='spot' if species=='ReefRay' else 'gold'
    PAL['mouth']=mixed_color('cream' if species=='ReefRay' else 'jade','gill',.34)
    prev=list(range(n))
    # Each section gets smaller toward the nose, without a return fold.
    # No internal faces, opening or protruding upper/lower plates.
    rings=((.55,.86,.80),(.88,breadth,.46),(.979,breadth*.50,.205))
    if species=='ReefRay':rings=(rings[0],rings[2])
    for stage,(fore,xy,zs) in enumerate(rings):
        row=[]
        for i in range(n):
            x,y,z=v[i]
            q=cos(i*2*pi/n);s=x/max(w,.0001)
            yy=tip-reach*fore*(1-.10*s*s)-jaw*fore*max(0,-q)*.53
            row.append(len(v));v.append((x*xy,yy,seam+(z-seam)*zs))
        for i in range(n):
            j=(i+1)%n
            f.append((prev[i],prev[j],row[j],row[i]))
            a=min((i+.5)*360/n,360-(i+.5)*360/n)
            base='back' if a<38 else 'top' if a<73 else 'jade' if a<103 else 'gold' if a<142 else 'cream'
            if stage==2 and 81<a<100 and species!='ReefRay':
                base='mouth'
            co.append(base)
        prev=row
    center=len(v);v.append((0,tip-reach*1.04,seam))
    for i in range(n):
        a=min((i+.5)*360/n,360-(i+.5)*360/n)
        f.append((prev[i],prev[(i+1)%n],center))
        co.append('top' if a<60 else 'jade' if a<110 else 'gold' if a<145 else 'cream')
    if species=='ReefRay':
        # A flush ventral stripe on the closed skin. The quads are subdivided
        # without offsets, so the tinted seam cannot read as a recessed hole.
        keep=[]
        for side in (-1,1):
            candidates=[]
            for i,face in enumerate(f):
                if len(face)!=4 or max(face)>=center-n*3:continue
                vs=[v[k] for k in face]
                x=sum(p[0] for p in vs)/4;y=sum(p[1] for p in vs)/4;z=sum(p[2] for p in vs)/4
                if z<-.02 and side*x>0 and abs(x)<.22:
                    candidates.append((abs(y+1.20)*2+abs(x)*2+z*.12,i))
            if candidates:keep.append(min(candidates)[1])
        for i in keep:
            outer=f[i];a,b,c,d=[Vector(v[k]) for k in outer];tone=co[i]
            base=len(v)
            for t,u in ((.54,.035),(.615,.035),(.615,.965),(.54,.965)):
                v.append(tuple(a.lerp(b,t).lerp(d.lerp(c,t),u)))
            f[i]=(base,base+1,base+2,base+3);co[i]='mouth'
            for k in range(4):
                j=(k+1)%4
                f.append((outer[k],outer[j],base+j,base+k));co.append(tone)
    f.append(tail);co.append(tail_color)


# V5 mouth creases are narrow strips of closed surface, not inset holes.
# taper, seam height, jaw, length of painted line, crease contrast.
LIP_ART={
 'Pike':(.108,.36,.013,.98,.59), 'Salmon':(.076,.40,.004,.81,.57),
 'Walleye':(.080,.36,.008,.88,.55), 'Clownfish':(.058,.42,-.004,.63,.56),
 'Angelfish':(.058,.43,-.004,.62,.52), 'Pufferfish':(.058,.43,-.002,.59,.56),
 'KelpEel':(.075,.40,.010,.83,.57), 'Barracuda':(.127,.34,.021,1.,.60),
}
def refine_mouth(v,f,co,n,species):
    if species=='ReefRay':
        # The ventral lip mark extends across the two central underside panels.
        # The surface is continuous and has no dark cavity.
        return refine_closed_neutral_ray(v,f,co,n,species)
    reach,level,jaw,leng,dark=LIP_ART[species]
    assert n>=10 and n%2==0 and all(i<n for i in f[-2])
    left=round(n*.20); right=round(n*.30)
    # Keep a single narrow side panel at the seam even with a denser ring.
    left=min(left,n//4); right=left+1
    lipv=(left,right,n-right,n-left)
    lipf=(left,n-right)
    tip=v[0][1];w0=max(abs(x) for x,_,_ in v[:n])
    zhi=max(z for _,_,z in v[:n]); zlo=min(z for _,_,z in v[:n])
    h=(zhi-zlo)*.5;mid=(zhi+zlo)*.5
    seam=zlo+(zhi-zlo)*level
    tail=f.pop();tailc=co.pop(); f.pop();co.pop()
    PAL['mouth']=mixed_color('jade','eye',dark)
    lip_step=.008 if species in ('Pike','Barracuda','Salmon','Walleye') else .006
    # Make the forward section itself be the rounded snout. There is no
    # tip extrusion: the four sections follow one declining ellipse.
    row0=[]
    w=nose_w=w0/max(abs(sin(i*2*pi/n)) for i in range(n))
    for i in range(n):
        a=i*2*pi/n; q=cos(a);s=sin(a)
        zz=mid+h*q
        if i in lipv:
            zz=seam+lip_step*(1 if i in (left,n-left) else -1)
            s=(1 if s>0 else -1)*.966
        v[i]=(w*s,tip+.011*abs(s),zz)
        row0.append(i)
    prev=row0
    rings=[(.47,.83,.77),(.80,.60,.56),(.97,.29,.27)]
    for j,(depth,spread,vert) in enumerate(rings):
        row=[]
        for i in range(n):
            a=i*2*pi/n;q=cos(a);s=sin(a)
            zz=seam+(mid-seam)*vert+h*vert*q
            if i in lipv:
                s=(1 if s>0 else -1)*.968
                zz=seam+lip_step*(1 if i in (left,n-left) else -1)*(.97-.23*depth)
            yy=tip-depth*reach+.020*depth*s*s-jaw*depth*max(0,-q)*.50
            row.append(len(v));v.append((nose_w*spread*s,yy,zz))
        for i in range(n):
            k=(i+1)%n
            f.append((prev[i],prev[k],row[k],row[i]))
            a=min((i+.5)*360/n,360-(i+.5)*360/n)
            base='back' if a<38 else 'top' if a<73 else 'jade' if a<103 else 'gold' if a<142 else 'cream'
            if i in lipf and (leng>=.80 or j>0):base='mouth'
            co.append(base)
        prev=row
    center=len(v);v.append((0,tip-reach*1.035,seam))
    for i in range(n):
        f.append((prev[i],prev[(i+1)%n],center))
        co.append('mouth' if i in lipf else 'top' if min((i+.5)*360/n,360-(i+.5)*360/n)<68 else 'gold' if n*.3<=i<n*.7 else 'jade')
    f.append(tail);co.append(tailc)

