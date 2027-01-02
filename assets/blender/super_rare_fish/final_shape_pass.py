from pathlib import Path
p=Path('build_super_rare.py')
s=p.read_text(encoding='utf-8')
a=s.index("    if species=='TigerShark' and i>=3")
b=s.index("    if species=='GreatWhite'",a)
s=s[:a]+s[b:]
s=s.replace("    rr=list(anchors)\n    n=count; v=[];f=[];c=[]\n    for y,w,up,down in rr:", """    rr=[]; stripe_data={}
    for i,a in enumerate(anchors):
        rr.append(a)
        if species=='TigerShark' and 2<=i<=12:
            b=anchors[i+1]
            wide=.30+.055*sin(i*1.76)
            for t in (.35-wide/2,.35+wide/2):
                ix=len(rr);rr.append(tuple(x+(y-x)*t for x,y in zip(a,b)))
                stripe_data[ix]=i
    n=count; v=[];f=[];c=[]
    for k,(y,w,up,down) in enumerate(rr):""")
s=s.replace('            v.append((w*side,y,mid+(up-down)*.5*z))',"""            stagger=.063*(cos(a)-.42)*sin(stripe_data[k]*.7+.6) if k in stripe_data else 0
            v.append((w*side,y+stagger,mid+(up-down)*.5*z))""")
s=s.replace('            cell=min(j,n-1-j)','''            cell=min(j,n-1-j)
            if i in stripe_data and i+1 in stripe_data and stripe_data[i]==stripe_data[i+1]:
                idx=stripe_data[i]
                cutoff=5+(1 if idx%4==1 else 0)-(1 if idx>=10 else 0)
                if 1<=cell<=cutoff:col='spot'
''')
s=s.replace("center=(tip+head)*.5","center=(tip+head)*.5\nvertical=(max(v[2] for v in V)+min(v[2] for v in V))*.5\ncz=vertical*.82 if species=='ThresherShark' else .15")
s=s.replace("repr((0,center,.15))","repr((0,center,cz))")
s=s.replace("('Side QA',(12,center,.16),(0,center,.16),fit,0)","('Side QA',(12,center,vertical),(0,center,vertical),fit,0)")
p.write_text(s,encoding='utf-8')
