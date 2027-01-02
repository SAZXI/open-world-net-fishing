from math import exp,sin
def sculpt_profile(species, verts):
    # These local shapes change the silhouette, not merely the material.
    result=[]
    for x,y,z in verts:
        if species=='Marlin':
            h=exp(-((y+1.43)/.52)**2)
            bill=exp(-((y+2.70)/.58)**2)
            x*=1+.18*h-.12*bill
            z=z*(1+.10*h)+.032*bill
            if y < -2.23: y-=.15*min(1,(-2.23-y)/1.3)
        elif species=='Sailfish':
            h=exp(-((y+1.04)/.82)**2)
            x*=1-.075*h
            if z>.58:
                z=.58+(z-.58)*1.17
                x+=.07*sin((y+.95)*2.3)*(z-.58)
            z+=.030*exp(-((y+2.39)/.37)**2)
        elif species=='MantaRay':
            w=min(1,abs(x)/2.75)
            camber=exp(-((w-.42)/.28)**2)*exp(-((y+.35)/1.05)**2)
            z=z*(1+.24*camber)+.115*camber+.10*(w**4)
            y+=.11*w*w-.11*exp(-((w-.64)/.23)**2)*exp(-((y+.5)/.69)**2)
            x*=1+.06*w
        elif species=='Oarfish':
            taper=1/(1+exp(-(y+1.66)*4))
            x*=1-.24*taper
            if y<-1.88: z+=.033*exp(-((y+2.13)/.25)**2)
            z+=.095*max(0,(y+1.40)/4.39)*sin((y+.45)*1.42)
        elif species=='StormEel':
            cheek=exp(-((y+2.19)/.40)**2)
            x*=1+.16*cheek
            z=z*(1+.12*cheek)+.024*cheek
            x+=.14*sin((y+1.7)*1.34)*max(0,(y+1.62)/4.6)
        elif species=='PearlShark':
            cheek=exp(-((y+2.38)/.34)**2)
            x*=1+.23*cheek
            z*=1+.13*cheek
            z+=.036*cheek
            if y<-2.20:y+=.10*min(1,(-2.20-y)/.44)
        elif species=='GiantGrouper':
            cheek=exp(-((y+1.49)/.43)**2)
            x*=1+.14*cheek
            z=z*(1+.085*cheek)-.043*cheek
        elif species=='Anglerfish':
            cheek=exp(-((y+1.26)/.45)**2)
            x*=1+.23*cheek
            if z<.39:z-=.073*cheek
            else:z+=.025*cheek
        result.append((x,y,z))
    return result

