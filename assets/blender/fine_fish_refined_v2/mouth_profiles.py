# Front closure profiles: axial reach, mouth half-width / snout width,
# opening half-height, seam height (bottom=0, top=1), lower jaw reach, corner rise.
MOUTH_PROFILES = {
    'Pike':       (.112,.74,.0045,.40,.012,.006,'404D36'),
    'Salmon':     (.077,.62,.0055,.37,.006,.004,'526873'),
    'Walleye':    (.073,.72,.0055,.38,.007,.004,'5E6042'),
    'Clownfish':  (.080,.39,.0060,.43,-.018,.001,'94532F'),
    'Angelfish':  (.073,.43,.0044,.44,-.012,.003,'84734E'),
    'KelpEel':    (.074,.58,.0043,.39,.011,.004,'405B4E'),
    'Pufferfish': (.081,.46,.0072,.42,-.008,.001,'897B51'),
    'Barracuda':  (.121,.78,.0058,.37,.032,.002,'415765'),
}
def refine_mouth(v,f,co,n,species):
    # The ray retains a ventral mouth, not a front-facing opening.
    if species=='ReefRay':return refine_ventral_mouth(v,f,co,n,species)
    reach,frac,gap,seam_fraction,jaw,smile,tone=MOUTH_PROFILES[species]
    PAL['mouth']=tone
    assert all(i<n for i in f[-2])
    tail=f.pop();tailc=co.pop();f.pop();co.pop()
    upper=max(v[i][2] for i in range(n));lower=min(v[i][2] for i in range(n))
    width=max(abs(v[i][0]) for i in range(n));tip=min(v[i][1] for i in range(n))
    seam=lower+(upper-lower)*seam_fraction
    mouth_w=width*frac
    prev=list(range(n))
    # Continuous bevel, rounded lip shoulders, then a shallow inset seam.
    # The outer two rings inherit the fish's body colors.
    local_values=[(max(width*.81,mouth_w*1.13),.56,.47,.009),
                  (mouth_w,.98,0,gap+.004),
                  (mouth_w*.80,.78,0,gap)]
    for ring,(ww,advance,inherit,hh) in enumerate(local_values):
        row=[]
        for i in range(n):
            x,_,z=v[i]
            sx=x/max(width,.0001)
            q=cos(i*2*pi/n)
            yy=tip-reach*advance*(1-.24*sx*sx)-jaw*max(0,-q)*advance
            zz=seam+(z-seam)*inherit+(hh*q if not inherit else 0)+smile*(sx*sx)
            row.append(len(v));v.append((ww*sx,yy,zz))
        for i in range(n):
            j=(i+1)%n
            f.append((prev[i],prev[j],row[j],row[i]))
            if ring==2:
                co.append('mouth')
            else:
                a=min((i+.5)*360/n,360-(i+.5)*360/n)
                co.append('back' if a<27 else 'top' if a<63 else 'jade' if a<102 else 'gold' if a<141 else 'cream')
        prev=row
    center=len(v);v.append((0,tip-reach*.61,seam))
    for i in range(n):
        f.append((prev[i],prev[(i+1)%n],center));co.append('mouth')
    f.append(tail);co.append(tailc)
