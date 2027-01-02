from math import exp,tanh
PALETTES={
'GreatWhite':'323C43 4F6067 71848A ABB7B5 E0E3D9 53646D 374954 6A7E82 ABC1BB 52686B 657880 1B2429 EFF0DD 777D7B',
'WhaleShark':'355361 496D7B 638A93 91A6A0 D8DFD2 557A83 365866 65868A D4DFC4 5A7B7E 61797B 182830 EDF0DD 546B67',
'TigerShark':'525857 667272 7B8888 A3AAA4 D3D7CA 657778 485D60 778989 506266 607173 68797C 1D282B E8E8D9 677A78',
'MakoShark':'1E3555 355578 597C9A A9BDCC DCE3DB 365673 283E5A 537792 B1CDCC 496578 526E83 18252F E9EEE0 657785',
'ThresherShark':'3C4953 506377 768C9A A7BDC0 D5DDCF 52647B 364A5F 708B97 A8BDC0 516671 657784 1A2933 E8ECD8 657783',
'BluefinTuna':'20384D 325D72 597F8F A4B9BC E0E6DB 405D72 2A4656 607E88 BDA75C 506971 5C7278 212D35 E6EBE0 6C7F82',
'MolaMola':'535C60 6F7D7F 879595 A5B2AB C5CEC3 738384 566E70 849797 BFCBC2 687D7C 727F7C 27363B E2E9D8 647674',
'Sawfish':'505C55 68756B 85968C A9B2A7 D1D6C5 65766B 475B53 75887E C3C7B5 586961 61756C 1A2823 E2E6D2 637466',
'Coelacanth':'2E4051 455B70 617889 879DA6 AEC2C3 475E76 31475D 637F91 A3BCB7 536778 586F80 1B2A38 E5ECD9 607585',
}
def configure(species,rows,pal):
    # The edited profiles establish width and thickness before attaching eyes or markings.
    rr=[]
    for y,w,a,b in rows:
        if species=='GreatWhite':
            p=exp(-((y+1.91)/.54)**2);w*=1+.11*p;b*=1+.087*p
        elif species=='WhaleShark':
            p=exp(-((y+2.25)/.57)**2);w*=1+.069*p;a*=1-.16*p;b*=1-.072*p
        elif species=='TigerShark':
            p=exp(-((y+2.16)/.49)**2);w*=1+.124*p;a*=1-.07*p
        elif species=='MakoShark':
            p=exp(-((y+.81)/1.23)**2);w*=1-.075*p;a*=1-.055*p;b*=1-.047*p
        elif species=='ThresherShark':
            a*=1-.045*exp(-((y+1.2)/.9)**2)
        elif species=='BluefinTuna':
            p=exp(-((y+.77)/.79)**2);w*=1+.114*p;a*=1+.076*p;b*=1+.071*p
        elif species=='MolaMola':
            front=exp(-((y+1.20)/.33)**2);a*=1+.21*front;b*=1+.16*front;w*=.89
        elif species=='Sawfish':
            shoulder=exp(-((y+1.63)/.53)**2);w*=1+.087*shoulder;a*=1-.19*shoulder;b*=1-.105*shoulder
        elif species=='Coelacanth':
            p=exp(-((y+1.48)/.42)**2);w*=1+.11*p;b*=1+.075*p
        rr.append((y,w,a,b))
    return rr,PALETTES[species]
def sculpt(species,vertices):
    out=[]
    for x,y,z in vertices:
        if species=='ThresherShark' and y>1.73:
            # Tail rises from the peduncle, then sweeps aft in a shallow sickle.
            dx=y-1.73
            if z>0:
                pull=.72+.28*tanh(z*2.9)
                y+=dx*.93*pull+z*.30
                z*=.67+.21*exp(-z*1.6)
            else:
                y+=dx*.14
                z*=.86
        elif species=='MakoShark' and y<-2.12:
            y-=.145*min(1,(-y-2.12)/.6)
        elif species=='MolaMola':
            if abs(z)>1.02:
                t=min(1,(abs(z)-1.02)/.74)
                y=(y-.78)*(1-.32*t)+.78+.17*t
            if y>1.18:
                y=1.18+(y-1.18)*.82
        elif species=='Sawfish' and y<-2.02:
            y=-2.02+(y+2.02)*1.09
        elif species=='BluefinTuna' and y>1.89:
            y+=.084*abs(z)
            z*=1.02-.07*exp(-abs(z)*2)
        out.append((x,y,z))
    return out
