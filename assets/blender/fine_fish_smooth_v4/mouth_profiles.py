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
def refine_mouth(v,f,co,n,species):
    reach,level,breadth,jaw=CLOSED_PROFILES[species]
    tip=min(y for _,y,_ in v[:n])
    bottom=min(z for _,_,z in v[:n]);top=max(z for _,_,z in v[:n])
    w=max(abs(x) for x,_,_ in v[:n]);seam=bottom+level*(top-bottom)
    assert all(i<n for i in f[-2])
    tail=f.pop();tail_color=co.pop();f.pop();co.pop()
    lip='spot' if species=='ReefRay' else 'gold'
    PAL['mouth']=mixed_color('cream' if species=='ReefRay' else 'jade','gill',.24)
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
            for t,u in ((.52,.18),(.63,.18),(.63,.82),(.52,.82)):
                v.append(tuple(a.lerp(b,t).lerp(d.lerp(c,t),u)))
            f[i]=(base,base+1,base+2,base+3);co[i]='mouth'
            for k in range(4):
                j=(k+1)%4
                f.append((outer[k],outer[j],base+j,base+k));co.append(tone)
    f.append(tail);co.append(tail_color)
