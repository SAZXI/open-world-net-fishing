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
    assert n==10 and all(i<n for i in f[-2])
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
    w=nose_w=w0/.9510565
    for i in range(n):
        a=i*2*pi/n; q=cos(a);s=sin(a)
        zz=mid+h*q
        if i in (2,3,7,8):
            zz=seam+lip_step*(1 if q>0 else -1)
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
            if i in (2,3,7,8):
                s=(1 if s>0 else -1)*.968
                zz=seam+lip_step*(1 if q>0 else -1)*(.97-.23*depth)
            yy=tip-depth*reach+.020*depth*s*s-jaw*depth*max(0,-q)*.50
            row.append(len(v));v.append((nose_w*spread*s,yy,zz))
        for i in range(n):
            k=(i+1)%n
            f.append((prev[i],prev[k],row[k],row[i]))
            a=min((i+.5)*360/n,360-(i+.5)*360/n)
            base='back' if a<38 else 'top' if a<73 else 'jade' if a<103 else 'gold' if a<142 else 'cream'
            if i in (2,7) and (leng>=.80 or j>0):base='mouth'
            co.append(base)
        prev=row
    center=len(v);v.append((0,tip-reach*1.035,seam))
    for i in range(n):
        f.append((prev[i],prev[(i+1)%n],center))
        co.append('mouth' if i in (2,7) else 'top' if min((i+.5)*36,360-(i+.5)*36)<68 else 'gold' if i in (3,4,5,6) else 'jade')
    f.append(tail);co.append(tailc)
