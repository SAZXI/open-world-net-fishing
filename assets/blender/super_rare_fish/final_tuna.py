from pathlib import Path
p=Path('build_super_rare.py')
s=p.read_text(encoding='utf-8')
a=s.index('    for yy,zz in [(1.00,.255)')
b=s.index('    for s in (-1,1):',a)
s=s[:a]+"""    for yy in (1.02,1.17,1.32,1.46,1.59,1.71):
        for side in (-1,1):
            idx=2 if side>0 else 3
            def contour(y):
                for A,B in zip(anchors,anchors[1:]):
                    if A[0]<=y<=B[0]:return A[idx]+(B[idx]-A[idx])*(y-A[0])/(B[0]-A[0])
                return anchors[-1][idx]
            z=contour(yy)
            nacelle([(yy-.072,contour(yy-.072)-side*.036),(yy+.016,z+side*.066),(yy+.093,contour(yy+.093)-side*.029)],(yy+.012,z+side*.008),.019,'spot','spot')
"""+s[b:]
p.write_text(s,encoding='utf-8')
