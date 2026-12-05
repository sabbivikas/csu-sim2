"""Swept, closed hair shells. The scalp, curl masses and long layers share a surface."""
from math import sin, cos, pi, tau, sqrt, exp
from mathutils import Vector

CURLS = {"afro": (.038, 15), "coily": (.024, 17), "curly": (.020, 11),
         "taper": (.012, 12), "crop": (.013, 10), "tips": (.018, 13)}
LAYERS = {"long": .200, "butterfly": .166, "wolf": .129, "bob": .078}


def clumps(style, far):
    points, faces, card_uv = [], [], {}
    curly = style in CURLS
    volume, frequency = CURLS.get(style, (.009, 11))
    cols, rows = (26, 10) if far else (72, 22)
    centres = []
    if curly:
        for k in range(86 if style in ("afro", "coily") else 56):
            a = k*pi*(3-sqrt(5))
            t = 2.15*sqrt((k+.5)/(86 if style in ("afro", "coily") else 56))
            centres.append((sin(t)*cos(a),cos(t),sin(t)*sin(a)))
    for j in range(rows+1):
        v = j/rows
        for i in range(cols):
            a = tau*i/cols
            # Forehead opens into temples and nape. Cubic easing keeps a
            # soft continuous transition from both banks of the centre part.
            front = max(0, -sin(a))
            edge = {"afro":2.10-.57*front, "coily":1.72-.48*front,
                    "curly":1.98-.55*front, "taper":1.34-.08*front,
                    "crop":1.36-.02*front,"tips":1.67-.23*front}.get(style,1.97-.79*front**3)
            t = .009 + edge*v
            axis = (sin(t)*cos(a),cos(t),sin(t)*sin(a))
            if curly:
                # Smooth overlapping curl fields in skull space; no disconnected
                # ribbons, intersecting beads or degenerate decimated ringlets.
                x,y,z = axis
                dot = max(x*cx+y*cy+z*cz for cx,cy,cz in centres)
                dome = exp(-max(0,1-dot)*(80 if style=="curly" else 105))
                r = volume + .019*dome + .0025*sin(2*frequency*x+2*sin(frequency*z))*sin(frequency*y)
                rim = .005*sin(9*a+sin(a*5))*v**4
                pos = (x*(.111+r),1.658+y*(.132+r)+rim,.008+z*(.110+r))
            else:
                # Joined fluted sections fan round the cheeks, lengthening at
                # the back. Highlights follow their changing surface normals.
                curtain = 1-front**4
                strand = a*frequency+2.2*sin(3.7*v+a)+.5*sin(a*3)
                ridge = .0055*cos(strand)*sin(t)**1.3
                tail = max(0,(v-.48)/.52)
                drape = LAYERS[style]*curtain*tail**1.4
                t = min(t,1.66)
                flare = .012*sin(pi*tail)*curtain
                pos = (cos(a)*sin(t)*(.117+ridge+flare),
                       1.659+cos(t)*.134-drape+.010*cos(strand)*tail,
                       .012+sin(a)*sin(t)*(.120+ridge+flare))
            points.append(pos)
    for j in range(rows):
        for i in range(cols):
            a=j*cols+i
            b=j*cols+(i+1)%cols
            faces.append((a,b,b+cols,a+cols))
    faces.append(tuple(reversed(range(cols))))
    # Tuck the ends inward instead of capping a concave hairline with a flat polygon.
    for i in range(cols):
        x,y,z=points[rows*cols+i]
        points.append((x*.68,y+.013,.012+(z-.012)*.68))
        a=rows*cols+i
        b=rows*cols+(i+1)%cols
        faces.append((a,b,b+cols,a+cols))
    # Swept, elliptical locks give the silhouette a readable part and layered
    # ends. Their backs overlap the continuous base from root to tip.
    nlocks = (15 if curly else 11) if not far else (0 if curly else 7)
    for k in range(nlocks):
        a = tau*(k+.35)/nlocks
        front = max(0,-sin(a))
        if not curly and front>.81:
            continue
        if curly:
            edge = {"afro":2.10-.57*front,"coily":1.72-.48*front,"curly":1.98-.55*front,
                    "taper":1.34-.08*front,"crop":1.36-.02*front,"tips":1.67-.23*front}[style]
        start = len(points)
        steps, sides = (5,5) if far else (10,7)
        for j in range(steps+1):
            u=j/steps
            if curly:
                b=a+.088*sin(u*tau*1.12+k)
                t=edge-.30+.32*u+.065*cos(u*tau*1.12+k)
                r=volume+.012+.003*sin(pi*u)
                centre=Vector(((.111+r)*sin(t)*cos(b),1.658+(.132+r)*cos(t),.008+(.110+r)*sin(t)*sin(b)))
                normal=Vector((cos(b)*sin(t),cos(t),sin(b)*sin(t)))
                w=.010*(.25+.75*sin(pi*(.05+.93*u))**.62)
            else:
                b=a+.16*sin(u*5+k*2.7)*u+.08*sin(a)*u
                t=min(1.66,.38+2.06*u)
                fall=LAYERS[style]*(1-front**4)*max(0,(u-.43)/.57)**1.35
                flare=.011*sin(pi*u)
                centre=Vector(((.120+flare)*sin(t)*cos(b),1.659+.139*cos(t)-fall+.015*cos(k)*u,
                               .012+(.123+flare)*sin(t)*sin(b)))
                normal=Vector((sin(t)*cos(b),cos(t),sin(t)*sin(b)))
                w=(.024+.004*cos(k))*(.09+.91*sin(pi*(.04+.95*u))**.65)
            tangent=Vector((-sin(b),0,cos(b)))
            for i in range(sides):
                angle=tau*i/sides
                points.append(centre + w*cos(angle)*tangent + w*.52*sin(angle)*normal)
                if j:
                    q=start+(j-1)*sides+i
                    n=start+(j-1)*sides+(i+1)%sides
                    faces.append((q,n,n+sides,q+sides))
        faces.append(tuple(reversed(range(start,start+sides))))
        faces.append(tuple(range(start+steps*sides,start+(steps+1)*sides)))
        if not far:
            # A two-column curved card at the edge of each lock carries three
            # tapering flyaways. UVs are two four-bit values in the textile byte.
            card_start = len(points)
            for row in range(5):
                v = row/4
                center_row = start + (steps-2)*sides
                root = Vector(points[center_row])
                tip = Vector(points[start+steps*sides])
                drift = tip-root
                center = tip + drift*(v-.6) + tangent*(.005*sin(pi*v))
                for col in range(2):
                    card_uv[len(points)] = 16+round(14*v)*16+15*col
                    points.append(center+tangent*((col-.5)*.012))
                if row:
                    q = card_start+2*row
                    face = (q-2,q-1,q+1,q)
                    edge1=Vector(points[q-1])-Vector(points[q-2])
                    edge2=Vector(points[q])-Vector(points[q-2])
                    faces.append(face if edge1.cross(edge2).dot(normal)>0 else tuple(reversed(face)))
    return points,faces,card_uv
