"""Structural weave designs for the net collection. Coordinates use unit radius."""
import math

from mathutils import Matrix, Vector as V

TAU = math.tau


def make_distinct_net(p, design, mesh_class, radius, theme):
    m = mesh_class(radius)
    dome = design["dome"]
    family = design["weave"]
    thread = p["thread"]
    sides = 5

    def point(x, z, offset=0):
        return V((x, dome * max(0, 1-x*x-z*z) + offset, z))

    def path(points, role="thread", width=None, closed=False):
        if len(points) > 1:
            m.tube(points, width or thread, role, sides, closed)

    def trace(coords, role="thread", width=None, closed=False, offset=0):
        path([point(x, z, offset) for x, z in coords], role, width, closed)

    def ring(r, count=32, role="binding", width=None, phase=0):
        trace([(r*math.cos(TAU*i/count+phase), r*math.sin(TAU*i/count+phase))
               for i in range(count)], role, width, True)

    def radial(count, twist=0, role="spoke", width=None):
        for i in range(count):
            pts = []
            for j in range(13):
                t = j/12
                r = .08 + .88*t
                a = TAU*i/count + twist*(1-t)
                pts.append(point(r*math.cos(a), r*math.sin(a), .003))
            path(pts, role, width or thread*1.4)

    def grid(angle, count, bend=0, weave=0, width=None, role="thread"):
        a = math.radians(angle)
        d = V((math.cos(a), math.sin(a)))
        n = V((-d.y, d.x))
        for i in range(-count+1, count):
            q = i/count
            extent = math.sqrt(1-q*q) * .96
            pts = []
            for j in range(13):
                t = j/12
                v = n*q*.96 + d*((2*t-1)*extent)
                v += n * (bend*math.sin(math.pi*t)*math.sin(TAU*t+i*.65))
                h = weave*math.sin(math.pi*t)*math.cos(TAU*t*count+i*math.pi)
                pts.append(point(v.x, v.y, h))
            path(pts, role, width or thread)

    # Continuous rim with material-specific fittings, shaped with the assembly.
    floats = p["floats"]
    count, cross = floats*32, 8
    verts, faces, roles = [], [], []
    pattern=theme["pattern"]
    for i in range(count):
        a = TAU*i/count
        phase = abs(((i+16)%32)/32-.5)
        shoulder = max(0, 1-abs(phase-.12)/.035)
        barrel = max(0, min(1, (.16-phase)/.04))
        if family=="plain":
            shoulder *= .45
            barrel *= .6
        elif pattern=="nodes":
            shoulder=max(0,1-abs(phase-.105)/.03)
            barrel=max(0,1-(phase/.17)**4) if phase<.17 else 0
        elif pattern in ("forge","poles","lantern","crown","storm"):
            shoulder=max(0,min(1,(.035-abs(phase-.12))/.012))
        elif pattern=="chain":
            shoulder=max(0,1-abs(phase-.065)/.025,1-abs(phase-.145)/.025)
        elif pattern in ("pearl","moon","bubble"):
            barrel=max(0,1-(phase/.18)**2) if phase<.18 else 0
            shoulder=max(0,1-abs(phase-.14)/.035)
        elif pattern=="wave":
            shoulder=max(0,1-abs(phase-.115)/.038)
        r = .032 + .010*barrel*theme["barrel"] + .018*shoulder*theme["collar"]
        def section(v):
            return math.copysign(abs(v)**theme["section"],v)
        for j in range(cross):
            t = TAU*j/cross
            rr = 1 + r*section(math.cos(t))
            h=r*section(math.sin(t))
            if pattern=="wave":
                h+=.003*math.sin(2*a*floats)
            verts.append(V((rr*math.cos(a),h,rr*math.sin(a))))
        role = "accent" if .10 <= phase <= .145 else "binding" if phase < .10 else "rim"
        if pattern=="chain":
            role="accent" if .05<=phase<=.08 or .13<=phase<=.15 else "binding" if phase<.16 else "rim"
        if pattern=="poles" and phase<.095 and (i//32)%2:
            role="thread"
        for j in range(cross):
            face_role=role
            if pattern in ("lantern","crown","moon") and phase<.09 and j in (1,2):
                face_role="accent"
            if pattern=="chain" and phase<.04 and j in (0,3,4):
                face_role="dark"
            roles.append(face_role)
    for i in range(count):
        for j in range(cross):
            faces.append((i*cross+j, i*cross+(j+1)%cross,
                          ((i+1)%count)*cross+(j+1)%cross, ((i+1)%count)*cross+j))
    start = len(m.roles)
    m.geometry(verts, faces, "rim")
    m.roles[start:] = roles
    ring(.94, max(24, floats*4), "binding", thread*.75)

    if family == "plain":
        grid(45, 4, weave=.004)
        grid(-45, 4, weave=-.004, role="threadShade")
        radial(4, width=None)
    elif family == "fan":
        # Stems spread from a narrow gathered end toward the opposite rim.
        stems=[]
        for i in range(11):
            q=-.88+1.76*i/10
            end=V((q,math.sqrt(.96**2-q*q)))
            start=V((q*.32,-math.sqrt(.96**2-(q*.32)**2)))
            coords=[]
            for j in range(17):
                t=j/16
                v=start.lerp(end,t)
                v.x+=.055*math.sin(math.pi*t)*(1-q*q)
                coords.append(v)
            stems.append(coords)
            trace(coords, "thread" if i%2 else "spoke", thread*1.15)
        for j in (4,8,12):
            trace([stem[j] for stem in stems], "binding", thread*1.05, offset=.006)
    elif family == "trellis":
        grid(0, 6, width=thread*1.15)
        grid(90, 6, width=thread*1.15, role="spoke")
        # A few continuous node wraps across the horizontal stems.
        for z in (-.48, 0, .48):
            for x in (-.48, 0, .48):
                trace([(x-.025,z-.025),(x+.025,z+.025)], "accent", thread*1.25, offset=.009)
    elif family == "square":
        grid(0, 5, width=thread*1.45, role="spoke")
        grid(90, 5, width=thread*1.35, role="thread")
        ring(.73, 8, "binding", thread*1.25, math.pi/8)
    elif family == "chevron":
        # Nested angular ribs, joined by straight radial braces.
        for r in (.30,.50,.70,.90):
            pts = []
            for i in range(24):
                a = TAU*i/24
                rr = r*(1 if i%2 == 0 else .88)
                pts.append((rr*math.cos(a),rr*math.sin(a)))
            trace(pts, "spoke", thread*1.15, True)
        radial(6, width=thread)
    elif family == "pearl":
        radial(12, width=thread)
        for r in (.26,.46,.66,.85):
            ring(r, 32, "thread", thread*.95)
    elif family == "lantern":
        radial(6, width=thread*2.1)
        for r in (.36,.64,.88):
            ring(r, 6, "binding", thread*1.35, math.pi/6)
        radial(6, twist=.32, role="threadShade", width=thread*.75)
    elif family == "spiral":
        radial(10, twist=1.1, width=thread*1.15)
        radial(5, twist=-.65, role="threadShade", width=thread*.85)
        ring(.51, 32, "binding", thread*.85)
    elif family == "wave":
        grid(0, 7, bend=.13, weave=.004, width=thread*1.05)
        grid(72, 4, bend=.035, weave=-.004, role="threadShade")
    elif family == "honeycomb":
        # Clip a regular hexagonal lattice to the rim and deduplicate edges.
        size = .22
        edges = {}
        for q in range(-4,5):
            for r in range(-4,5):
                cx = size*1.5*q
                cz = size*math.sqrt(3)*(r+q/2)
                corners = [(cx+size*math.cos(TAU*j/6),
                            cz+size*math.sin(TAU*j/6)) for j in range(6)]
                for j in range(6):
                    a,b = corners[j],corners[(j+1)%6]
                    key = tuple(sorted((tuple(round(v,4) for v in a),
                                        tuple(round(v,4) for v in b))))
                    edges[key]=(a,b)
        for a,b in edges.values():
            av,bv=V(a),V(b)
            d=bv-av
            aa=d.dot(d); bb=2*av.dot(d); cc=av.dot(av)-.94**2
            disc=bb*bb-4*aa*cc
            if disc<=0: continue
            lo=max(0,(-bb-math.sqrt(disc))/(2*aa))
            hi=min(1,(-bb+math.sqrt(disc))/(2*aa))
            if hi-lo<.025: continue
            trace([av+d*(lo+(hi-lo)*j/3) for j in range(4)], "thread", thread*1.25)
    elif family == "poles":
        # A reinforced U-shaped frame meets the rim at its two pole ends.
        grid(0, 4, width=thread, role="threadShade")
        grid(90, 4, width=thread*.85, role="thread")
        x=.48
        end=-math.sqrt(.96**2-x*x)
        coords=[(-x,end+( .28-end)*j/5) for j in range(6)]
        coords += [(x*math.cos(math.pi-math.pi*j/8),
                    .28+x*math.sin(math.pi-math.pi*j/8)) for j in range(1,9)]
        coords += [(x,.28+(end-.28)*j/5) for j in range(1,6)]
        trace(coords, "spoke", thread*2.0, offset=.009)
        for px in (-x,x):
            trace([(px,end),(px,end+.08),(px,end+.16)],
                  "accent", thread*2.15, offset=.012)
    elif family == "zigzag":
        for i in range(-3,4):
            z=i*.23
            extent=math.sqrt(.93**2-z*z)
            coords=[(-extent+2*extent*j/8, z+(0 if j in (0,8) else .055*(-1)**j))
                    for j in range(9)]
            trace(coords, "spoke", thread*1.2)
        grid(90, 5, width=thread*.9, role="threadShade")
    elif family == "links":
        # Interlocking elongated hexagonal links, with radial support ties.
        for row in range(-3,4):
            for col in range(-3,4):
                x=col*.28+(row%2)*.14
                z=row*.235
                if x*x+z*z > .73**2: continue
                coords=[(x-.16,z),(x-.08,z+.09),(x+.08,z+.09),
                        (x+.16,z),(x+.08,z-.09),(x-.08,z-.09)]
                trace(coords, "thread", thread*1.15, True, .004*(row%2))
        radial(6, width=thread*.9)
    elif family == "crown":
        radial(8, width=thread*1.6)
        for r in (.28,.48,.68,.88):
            ring(r, 8, "binding", thread*1.1, math.pi/8)
        # Diagonals between the outer octagonal bands.
        for i in range(8):
            a=TAU*i/8+math.pi/8
            trace([(r*math.cos(a+t*TAU/8),r*math.sin(a+t*TAU/8))
                   for r,t in ((.48,0),(.68,.5),(.88,1))], "thread", thread)
    else:
        raise ValueError(family)

    # A plain structural hub, without a floating emblem.
    m.piece("cylinder", (.035,.125,.125),
            Matrix.Translation(V((0,dome+.012,0))) @ Matrix.Rotation(math.pi/2,4,"Z"), "seal")
    ring_pts=[V((.127*math.cos(TAU*i/8),dome+.032,.127*math.sin(TAU*i/8)))
              for i in range(8)]
    path(ring_pts, "binding", thread*.65, True)
    return m


def shape_vertices(vertices, radius, design):
    """Deform the complete assembly together so all seams stay aligned."""
    sx, sy = design["scale"]
    lobes, amp, sides = design["lobes"], design["amplitude"], design["polygon"]
    result=[]
    for x,y,z in vertices:  # Blender coordinates, with Z up.
        r=math.hypot(x,y)/radius
        a=math.atan2(y,x)
        f=1+amp*math.cos(lobes*a)*min(r,1)**2
        if sides:
            sector=(a+math.pi/sides)%(TAU/sides)-math.pi/sides
            f*=1+(.72*(math.cos(math.pi/sides)/math.cos(sector)-1))*min(r,1)**2
        result.append((x*sx*f,y*sy*f,z))
    return result
