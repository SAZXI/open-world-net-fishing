from pathlib import Path
p=Path('mouth_profiles.py')
s=p.read_text(encoding='utf-8')
s=s.replace("assert n==10 and all(i<n for i in f[-2])","""assert n>=10 and n%2==0 and all(i<n for i in f[-2])
    left=round(n*.20); right=round(n*.30)
    # Keep a single narrow side panel at the seam even with a denser ring.
    left=min(left,n//4); right=left+1
    lipv=(left,right,n-right,n-left)
    lipf=(left,n-right)""")
s=s.replace('w=nose_w=w0/.9510565','w=nose_w=w0/max(abs(sin(i*2*pi/n)) for i in range(n))')
s=s.replace('if i in (2,3,7,8):','if i in lipv:').replace('(1 if q>0 else -1)','(1 if i in (left,n-left) else -1)')
# Only the generalized V5 function uses these face rules.
start=s.index('assert n>=10')
s=s[:start]+s[start:].replace('i in (2,7)','i in lipf').replace('(i+.5)*36','(i+.5)*360/n').replace("i in (3,4,5,6)","n*.3<=i<n*.7")
p.write_text(s,encoding='utf-8')
p=Path('build_double_rare.py')
s=p.read_text()
s=s.replace('i in (2,7)','i in lipf')
p.write_text(s,encoding='utf-8')
