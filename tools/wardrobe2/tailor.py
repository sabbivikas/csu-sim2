"""Blender pattern drafting in metre-scale Godot bind coordinates (+Y up, -Z front).
Closed and open profile sweeps, shaped gussets, turned edges and cord paths
are modelled separately so their materials and deformation zones stay editable.
"""
import math
from math import sin, cos, pi, exp
from mathutils import Vector
from mathutils.bvhtree import BVHTree
TAU = 2*pi

class Pattern:
    def __init__(self, distant=False):
        self.far = distant
        self.points, self.faces, self.codes = [], [], []
        self.material = 0
        self.slot = 2
        self.region = 1
        self.spring = 0
    def surface(self, rows, sides, point, closed=True):
        if self.far:
            if sides>=8: sides=6
            if rows>=5: rows=4
        elif self.family in ('top','bottom','shoes'):
            sides=max(4,round(sides*.83))
            rows=max(2,round(rows*.90))
        base = len(self.points)
        cols = sides if closed else sides+1
        for j in range(rows+1):
            for i in range(cols):
                self.points.append(tuple(point(i/sides, j/rows)))
                self.codes.append((self.slot,self.region,self.material,self.spring))
        for j in range(rows):
            for i in range(sides):
                a = base+j*cols+i
                b = base+j*cols+(i+1)%cols
                self.faces.append((a,a+cols,b+cols,b))
    def loft(self, profile, n=32, steps=16, ripple=0, custom=None):
        """Circumference profile of (height, centre x, centre z, width, depth)."""
        def point(u,v):
            level=v*(len(profile)-1)
            j=min(int(level),len(profile)-2)
            k=level-j
            y,x,z,w,d=[a+(b-a)*k for a,b in zip(profile[j],profile[j+1])]
            a=TAU*u
            wave=ripple*(.65*sin(a*7+v*4)+.35*sin(a*11-v*8))*sin(pi*v)
            p=[x+(w+wave)*cos(a),y,z+(d+wave)*sin(a)]
            return custom(p,a,v) if custom else p
        self.surface(min(steps,5) if self.far else steps,min(n,8) if self.far else n,point)
    def cord(self, path, radius, width=None, sides=6):
        pts=[Vector(p) for p in path]
        def point(u,v):
            j=min(round(v*(len(pts)-1)),len(pts)-1)
            tangent=(pts[min(j+1,len(pts)-1)]-pts[max(j-1,0)]).normalized()
            normal=tangent.cross(Vector((0,0,1)))
            if normal.length<.001: normal=tangent.cross(Vector((1,0,0)))
            normal.normalize()
            side=tangent.cross(normal)
            r=radius(v) if callable(radius) else radius
            return pts[j]+normal*(width or r)*cos(TAU*u)+side*r*sin(TAU*u)
        if self.far and len(pts)>5:
            pts=pts[::max(1,len(pts)//4)]+[pts[-1]]
            if pts[-1]==pts[-2]: pts.pop()
        self.surface(len(pts)-1,3 if self.far else sides,point)
    def ell(self,x,y,z,w,h,d,steps=10,n=24):
        self.surface(4 if self.far else steps,8 if self.far else n,lambda u,v:
            (x+w*cos(TAU*u)*sin(.012+v*(pi-.024)),y-h*cos(.012+v*(pi-.024)),z+d*sin(TAU*u)*sin(.012+v*(pi-.024))))
    def patch(self, points, depth=.003):
        # A convex sewn patch with a slightly raised facing and a rolled edge.
        c=Vector(tuple(sum(p[k] for p in points)/len(points) for k in range(3)))
        ring=[Vector(p) for p in points]
        if (ring[1]-ring[0]).cross(ring[2]-ring[0]).z>0:
            ring.reverse()
        start=len(self.points)
        for scale,offset in [(1,0),(.95,depth),(.01,depth*1.25)]:
            for p in ring:
                q=c+(p-c)*scale; q.z-=offset
                self.points.append(tuple(q)); self.codes.append((self.slot,self.region,self.material,self.spring))
        for j in range(2):
            for i in range(len(ring)):
                a=start+j*len(ring)+i;b=start+j*len(ring)+(i+1)%len(ring)
                self.faces.append((a,b,b+len(ring),a+len(ring)))
    def part(self,slot,region=1,material=0,spring=0):
        self.slot,self.region,self.material,self.spring=slot,region,material,spring

def top(m,id):
    short=id in ('tee','graphic','polo','dashiki','sari','slip')
    puff=id in ('puffer','longpuffer')
    bomber=id in ('jacket','varsity')
    openfront=id in ('blazer','shirt','flannel','jacket','varsity','gown')
    hood=id in ('hoodie','coat','longpuffer')
    long=id in ('kameez','kurta','thobe','aodai','longcoat','longpuffer','gown','sari','slip')
    hem={'sari':.149,'slip':.54,'thobe':.159,'aodai':.34,'gown':.234,'kameez':.62,'kurta':.71,'puffer':1.00,'jeogori':1.14,'longpuffer':.51,'longcoat':.58,'coat':.78,'flannel':.85,'shirt':.89,'blazer':.86}.get(id,.94)
    loose=.021 if puff or id in ('fleece','hoodie','sweater','coat','varsity') else .007
    fabric= 3 if puff or id in ('coat','jacket','gown') else 1 if id in ('sweater','quarterzip','jeogori') else 2 if id in ('fleece','hoodie','varsity') else 4 if id=='blazer' else 6
    m.part(2,11 if long else 1,fabric,2 if long else 0)
    def panel(p,a,v):
        m.slot=2
        if openfront and sin(a)<-.6:
            # Exposed under-tee and facing share the front panel boundary.
            # The joined topology cannot flicker as the torso bends.
            opening=.034+.042*min(1,abs(p[1]-1.18)*3.2)
            if abs(p[0])<opening:
                m.slot=8
                p[2]+=.009
            elif abs(p[0])<opening+.012:
                m.slot=3
        if id=='slip' or id=='aodai':
            p[0]*=1-.12*exp(-((p[1]-1.09)/.12)**2)
            p[2]*=1-.07*exp(-((p[1]-1.09)/.12)**2)
        if id=='jeogori':p[1]+=.035*(1-v)*cos(a)
        if puff:
            b=.013*(sin(v*pi*7)**2)
            p[0]+=b*cos(a);p[2]+=b*sin(a)
        if long and p[1]<.94:
            p[0]*=1+.035*cos(10*a+2*v)
        if id in ('shirt','flannel','kurta','kameez'):
            p[1]+=.023*cos(2*a)*max(0,1-v*6)
        return p
    hip=.214 if long else .176+loose
    prof=[(hem,0,0,hip,.135 if long else .112+loose), (hem+.018,0,0,hip+.002,.119+loose), (max(hem+.03,1.00),0,.003,.181+loose,.12+loose),(1.17,0,0,.17+loose,.119+loose),(1.34,0,0,.19+loose,.13+loose),(1.425,0,.002,.216,.117+loose),(1.465,0,.004,.18,.098),(1.485,0,.004,.071,.068)]
    m.loft(prof,40,21,.0045,panel)
    surface=BVHTree.FromPolygons([Vector(v) for v in m.points],m.faces)
    for s in (-1,1):
        arm=3 if s==1 else 5
        m.part(8 if id=='varsity' else 2,arm,fabric)
        end=1.28 if short else .933
        x=s*.211
        sleeve=[(end,x,0,.063 if short else .05,.065 if short else .05),(end+.035,x,.002,.067,.067),(end+.066,x,.004,.071+loose*.3,.07+loose*.3),(max(end+.07,1.17),x,.003,.068+loose*.5,.072+loose*.5),(1.34,x,0,.073+loose*.4,.078),(1.415,x*.98,.002,.075,.079),(1.455,x*.93,.002,.058,.064),(1.468,x*.89,0,.031,.034)]
        m.loft(sleeve,20,13,.0035)
        m.part(3,arm,1)
        m.loft([(end-.004,x,0,.052 if not short else .064,.052 if not short else .066),(end+.006,x,0,.054 if not short else .065,.054 if not short else .067),(end+.032,x,0,.059 if not short else .067,.059 if not short else .069)],16,3)
        m.part(0,arm,0)
        if short:
            m.loft([(.906,x,0,.038,.038),(1.075,x,0,.05,.053),(1.17,x,0,.054,.056),(1.30,x,0,.055,.057)],12,5)
    m.part(3,1,1)
    collar=.054 if id in ('quarterzip','fleece','puffer','thobe','aodai') else .015
    m.loft([(1.477,0,.004,.079,.075),(1.488,0,.005,.077,.074),(1.487+collar,0,.006,.07,.066)],24,4)
    if id in ('hoodie','sweater','jacket','varsity','jeogori'):
        m.part(3,1,1)
        m.loft([(hem-.004,0,0,hip+.001,.117+loose),(hem+.008,0,0,hip+.004,.118+loose),(hem+.043,0,0,hip+.003,.12+loose)],30,3)
    if hood:
        m.part(2,1,fabric)
        m.loft([(1.27,0,.122,.038,.021),(1.32,0,.125,.102,.036),(1.425,0,.088,.135,.087),(1.50,0,.035,.112,.10),(1.521,0,.025,.081,.088)],24,9,.004)
        for s in (-1,1):
            m.part(8,1,6,1)
            m.cord([(s*(.053+.008*sin(v*pi)),1.482-v*.15,-.092-.078*sin(v*pi/2)) for v in [i/9 for i in range(10)]],.0036)
    details_start=len(m.points)
    depth=.124+loose
    if openfront or puff or id in ('quarterzip','fleece','coat','longcoat','longpuffer'):
        stop=1.29 if id=='quarterzip' else hem+.015
        m.part(7,1,4)
        m.cord([(0,stop+(1.481-stop)*v,-(depth+.004)*min(1,.5+(1-v)*4)) for v in [i/16 for i in range(17)]],.003,.006)
        if openfront:
            for s in (-1,1):
                m.part(3,1,fabric)
                m.patch([(s*.069,1.485,-.056),(s*.115,1.44,-.101),(s*.070,1.374,-depth),(s*.025,1.426,-depth)])
    if id in ('hoodie','fleece','flannel','shirt','jacket','varsity','blazer','coat','puffer'):
        for s in (-1,1):
            high=id in ('flannel','shirt','fleece')
            y=1.35 if high else max(hem+.13,1.06)
            m.part(2,1,fabric)
            m.patch([(s*.045,y,-depth),(s*.12,y+.012,-depth*.84),(s*.117,y-.076,-depth*.86),(s*.077,y-.097,-depth*.97),(s*.044,y-.079,-depth)])
            m.part(3,1,fabric)
            m.cord([(s*.046,y-.005,-depth-.003),(s*.080,y,-depth*.97-.004),(s*.12,y+.008,-depth*.85-.003)],.0025)
    if id=='hoodie':
        m.part(2,1,2)
        m.patch([(-.106,.984,-.115),(-.114,1.027,-.111),(-.074,1.104,-.134),(.074,1.104,-.134),(.114,1.027,-.111),(.106,.984,-.115)],.014)
        for s in (-1,1):
            m.part(3,1,1)
            m.cord([(s*.108,1.009,-.126),(s*.094,1.046,-.142),(s*.073,1.09,-.15)],.0038)
    if id in ('graphic','dashiki','sari','jeogori','slip'):
        m.part(8 if id=="graphic" else 3,1,5)
        if id=='graphic': # Original offset lake-wave print.
            for j in range(3):
                m.cord([((i/20-.5)*.18,1.34-j*.018+.014*sin(i/20*TAU+j*.8),-depth-.007+.025*((i/20-.5)*2)**2) for i in range(21)],.0038)
        elif id in ('sari','jeogori','slip'):
            m.patch([(-.135,1.446,-.092),(-.087,1.476,-.071),(.15,1.196,-.105),(.117,1.155,-.119)])
        else:
            for s in (-1,1):
                m.cord([(s*.066,1.468,-.087),(s*.058,1.398,-depth),(0,1.323,-depth-.007)],.005)

    # Relax pocket facings, embroidery and closures onto the actual sewn body.
    # Rays travel in bind space so the offsets survive the shared skin weights.
    for i in range(details_start,len(m.points)):
        x,y,z=m.points[i]
        if z>=-.04:continue
        hit=surface.ray_cast(Vector((x,y,-.50)),Vector((0,0,1)),.6)[0]
        if hit is not None:
            _,ny,nz=m.points[i]
            clearance=.0025+max(0,min(.009,(-nz-depth)*.28))
            m.points[i]=(x,ny,min(nz,hit.z-clearance))

def bottom(m,id):
    skirt=id in ('skirt','midi','chima')
    cropped=id=='shorts'
    cloth={'legging':1,'jogger':2,'track':3,'cargo':5,'salwar':6,'skirt':6,'midi':6,'chima':6}.get(id,0)
    m.part(4,0,cloth)
    m.loft([(.846,0,0,.16,.108),(.90,0,.006,.173,.114),(.955,0,.003,.15,.106),(.993,0,0,.144,.103)],32,10,.003)
    if skirt:
        m.part(4,11,cloth,2)
        end={'skirt':.652,'midi':.37,'chima':.148}[id]
        def pleat(p,a,v):
            f=(1-v)**.7*(.011 if id!='midi' else .006)*cos(a*(18 if id=='skirt' else 9)+v*.8)
            return (p[0]+f*cos(a),p[1]+.006*(1-v)*sin(a*4),p[2]+f*sin(a))
        m.loft([(end,0,0,.218 if id!='chima' else .242,.16),(end+.02,0,0,.216,.155),(.83,0,0,.185,.129),(.965,0,0,.147,.107)],48,16,.001,pleat)
    for s in (-1,1):
        reg=7 if s==1 else 9
        x=.094*s
        a={'wide':.093,'baggy':.088,'cargo':.08,'track':.071,'jogger':.049,'legging':.042,'salwar':.051}.get(id,.065)
        end=({"skirt":.652,"midi":.37,"chima":.148}[id] if skirt else .64 if cropped else .097)
        if skirt:
            m.part(0,reg,0)
            knee=[(.10,x,0,.043,.044),(.34,x,.006,.064,.068),(.51,x,0,.059,.062),(.69,x,0,.070,.072),(.87,x*.89,0,.073,.073)]
            exposed=[row for row in knee if row[0]<end]
            exposed.append((end+.004,x,0,min(.067,.041+.042*end),min(.070,.042+.045*end)))
            m.loft(exposed,20,9)
            continue
        m.part(4,reg,cloth)
        def folds(p,angle,v):
            f=.0065*exp(-((v-.13)/.13)**2)*sin(v*64+angle*2.0)
            if id=='legging': f*=.15
            return (p[0]+f*cos(angle),p[1],p[2]+f*sin(angle))
        m.loft([(end,x,0,a,a*.99),(end+.017,x,-.003,a+.003,a+.003),(end+.048,x,-.005,a+.008,a+.008),(max(end+.06,.34),x,.004,a+.013,a+.014),(max(end+.065,.52),x,-.003,.078 if id!='legging' else .061,.081),(max(end+.075,.65),x,0,.088,.094),(.81,x*.99,.003,.093,.10),(.90,x*.84,0,.084,.090),(.944,x*.75,0,.076,.085)],24,18,.003,folds)
        if id in ('trousers','baggy','wide','cargo'):
            m.part(4,reg,5)
            # Patch pocket with an angled entry and a stitched back yoke.
            m.patch([(x-.052,.883,-.085),(x+.048,.887,-.087),(x+.046,.815,-.096),(x-.037,.793,-.092)],.005)
            m.part(13,reg,5)
            m.cord([(x-.052,.879,-.091),(x-.014,.865,-.103),(x+.039,.836,-.101)],.0019)
            m.part(4,reg,0)
            m.cord([(x-.055,.857,.088),(x,.838,.105),(x+.054,.853,.085)],.003)
        if cropped:
            m.part(0,reg)
            m.loft([(.102,x,0,.041,.042),(.35,x,.003,.063,.067),(.51,x,0,.059,.062),(.65,x,0,.067,.071)],16,8)
        m.part(3 if id=='track' else 4,reg,cloth)
        m.cord([(x+s*(a+.004),end+.008,0),(x+s*(a+.012),max(end+.035,.34),0),(x+s*.084,max(end+.06,.59),0),(x+s*.09,.79,.002),(x*.85+s*.079,.91,.002)],.0025,.0038)
        if id=='cargo':
            m.part(4,reg,5)
            m.patch([(x-.053,.746,-.082),(x+.055,.752,-.084),(x+.050,.622,-.09),(x-.052,.624,-.089)],.015)
            m.part(4,reg,5)
            m.patch([(x-.055,.753,-.093),(x+.056,.759,-.095),(x+.051,.72,-.102),(x-.05,.716,-.104)])
    m.part(4,0,cloth)
    m.loft([(.951,0,0,.150,.111),(.957,0,0,.152,.112),(.986,0,0,.147,.107)],32,3)

def footwear(m,id):
    for s in (-1,1):
        x=s*.094;reg=7 if s==1 else 9
        boot=id in ('boots','platform')
        h={'hightops':.194,'boots':.279,'platform':.215,'slides':.158,'loafers':.129}.get(id,.15)
        sole=.050 if id=='platform' else .034 if id in ('sneakers','boots') else .023
        m.part(13 if not boot else 7,reg,4)
        m.loft([(.009,x,-.051,.062,.125),(.015,x,-.051,.066,.128),(sole,x,-.051,.067,.127),(sole+.008,x,-.050,.064,.124)],26,6)
        m.part(5,reg,4 if boot or id=='loafers' else 5)
        m.loft([(sole+.003,x,-.05,.063,.124),(.063,x,-.056,.064,.119),(.083,x,-.051,.059,.113),(.103,x,-.014,.054,.083),(min(h-.019,.123),x,.003,.047,.061),(h-.012,x,.004,.049,.055),(h,x,.005,.052,.055)],30,13,.0016)
        if id in ('runner','sneakers','hightops'):
            m.part(3 if id=='runner' else 13,reg,5)
            for side in [-1,1]:
                m.cord([(x+.049*side,.067,-.13),(x+.059*side,.066,-.078),(x+.062*side,.073,-.017),(x+.05*side,.096,.029)],.003,.009)
            m.part(7,reg,5)
            m.cord([(x-.044,.081,-.121),(x,.091,-.133),(x+.044,.081,-.121)],.0034)
        if id=='slides':
            m.part(8,reg,1);m.loft([(.105,x,0,.046,.051),(.132,x,0,.047,.051),(.19,x,0,.044,.047)],24,7)
        elif id!='loafers':
            m.part(7 if not boot else 3,reg,5)
            for j in range(4 if not m.far else 1):
                y=.083+j*.008;z=-.126+j*.019
                m.cord([(x-.029,y,z),(x,y+.009,z-.004),(x+.029,y+.001,z+.009)],.0028)
        else:
            m.part(3,reg,4);m.patch([(x-.044,.091,-.111),(x+.044,.091,-.111),(x+.041,.111,-.076),(x-.041,.111,-.076)])
        if boot and not m.far:
            m.part(7,reg,4)
            for j in range(7):
                z=-.145+j*.029
                m.ell(x,.011,z,.054,.007,.014,4,10)

def hair(m,id):
    m.part(1,2)
    coils=id in ('afro','coily','curly','taper','tips','crop')
    close=id in ('buzz','designbuzz','waves','fade','taper','undercut','pixie','short','crop')
    braid=id in ('braids','boxbraids','cornrows','knotless','twists','locs')
    bun=id in ('bun','topknot','space','pony')
    length={'long':.29,'butterfly':.24,'wolf':.18,'flow':.13,'bob':.145,'mullet':.21,'wavy':.16}.get(id,.065)
    volume=.036 if id=='afro' else .015 if coils else .005 if close else .012
    volume+={'buzz':-.003,'designbuzz':-.002,'undercut':.009,'pixie':.013,'short':.010,'fade':.002,'waves':.004,'mullet':.004}.get(id,0)
    def shell(u,v):
        a=TAU*u; front=(1-sin(a))/2
        edge=1.555+.158*front**2.4
        if close: edge+=.042*(1-front)
        if id in ('fade','taper','undercut'): edge+=.028*(1-front)*abs(cos(a))
        if id=='pixie': edge+=.017*cos(a)
        if id=='mullet': edge+=.022*abs(cos(a))
        if id=='wolf': edge-=.012*cos(7*a)
        if id in ('curtain','flow','butterfly'): edge-=.02*front*(1-abs(cos(a)))
        t=(1-v)*math.acos(max(-1,min(1,(edge-1.66)/(.127+volume))))+.012*v
        wave=(.003 if close else .005)*sin(22*a+t*2)
        return ((.108+volume+wave)*sin(t)*cos(a),1.66+(.126+volume)*cos(t),.008+(.119+volume+wave)*sin(t)*sin(a))
    m.surface(5 if m.far else 13,12 if m.far else 40,shell)
    if coils:
        count=7 if m.far else (26 if id=="crop" else 34)
        for j in range(count):
            a=j*2.39996;t=.20+1.15*(j/count)**.55
            x=(.103+volume)*sin(t)*cos(a);z=.008+(.108+volume)*sin(t)*sin(a)
            y=1.67+(.114+volume)*cos(t)
            m.part(8 if id=='tips' and j%3==0 else 1,2)
            m.ell(x,y,z,.026 if id=='afro' else .018,.025,.023,4,7)
    elif braid or (not close and not bun):
        n=(5 if m.far else 12) if braid else (5 if m.far else (9 if id in ("curtain","wolf","flow","mullet","butterfly") else 13))
        for j in range(n):
            a=-.39+(pi+.78)*j/(n-1)
            drape= .21+.04*sin(j*4.1) if braid else length*(.68+.32*sin(a))+.023*cos(j*.84)
            if id=='cornrows': drape=.06+.02*sin(a)
            if id=='boxbraids': drape+=.042*(j%2)
            if id=='knotless': drape+=.07
            if id=='locs': drape-=.044*cos(j*.65)
            if id=='mullet': drape*=.5+.65*sin(a)
            if id=='wolf': drape*=.7+.3*cos(j*2)
            if id=='bob': drape=.138
            path=[]
            for k in range(13):
                v=k/12;t=.48+1.25*min(1,v*2)
                curl=.009*sin(v*20+j) if id in ('twists','wavy','butterfly') else .004*sin(v*12+j)
                path.append(((.111+curl)*sin(t)*cos(a)*(1+.10*v),1.66+.122*cos(t)-drape*max(0,v*2-1),.009+(.122+curl)*sin(t)*sin(a)))
            m.part(1,2,0,3 if drape>.10 else 0)
            m.cord(path,lambda v:(.009 if braid else .012)*(1.0-.65*v)* (1+.10*sin(52*v) if braid else 1),width=.009 if braid else .022,sides=6)
    if id in ('curtain','butterfly','flow','wolf','mullet','pixie','crop'):
        for s in (-1,1):
            for j in range(1 if m.far else 4):
                m.part(1,2)
                m.cord([(s*(.006+.014*j+.081*v**.72),1.769-.111*v+.022*sin(pi*v)-j*.002,-.033-.084*sin(v*pi*.72)+j*.002) for v in [i/10 for i in range(11)]],lambda v:.014*(1-.74*v),width=.017)
    if bun:
        for x in ([-.077,.077] if id=='space' else [0]):
            m.part(1,2);y=1.765 if id in ('space','topknot') else 1.697
            m.ell(x,y,.089,.048,.045,.05,10,18)
            if id=='pony':m.cord([(0,y,.11),(.017,1.60,.156),(.023,1.49,.143),(.018,1.44,.126)],lambda v:.033*(1-.7*v))
    if id in ('waves','buzz','short','fade','undercut','pixie','designbuzz'):
        for j in range(2 if m.far else 13):
            a=TAU*j/13
            m.part(1,2)
            m.cord([shell(((a+.19*v+.045*sin(v*8))/TAU)%1,.24+.67*v) for v in [k/9 for k in range(10)]],.0016 if id in ('buzz','designbuzz') else .0034,width=.0025 if id=='waves' else .0045,sides=4)
    if id=='designbuzz':
        m.part(0,2);m.cord([(.097,1.71,.023),(.110,1.68,.007),(.108,1.677,-.012)],.0022)

def headwear(m,id):
    m.part(6,2,1 if id=='beanie' else 5)
    soft=id in ('hijab','sporthijab','hijabwrap','niqab','headscarf')
    if soft:
        def shell(u,v):
            a=u*TAU;front=max(0,-sin(a))
            edge=(1.471 if id=="sporthijab" else 1.522 if id=="headscarf" else 1.427)+(.25 if id=="sporthijab" else .194 if id=="headscarf" else .294)*front**2.0 if id!="niqab" else 1.428+.254*min(1,front/.60)**2
            t=(1-v)*min(1.56,math.acos(max(-1,min(1,(edge-1.665)/.141))))+.012*v
            y=1.665+.143*cos(t)-max(0,1.665-edge)*(1-v)**2
            return ((.130+.02*(1-v))*cos(a)*sin(t),y,.012+.142*sin(a)*sin(t)+.005*cos(9*a)*sin(t))
        m.surface(5 if m.far else 18,12 if m.far else 40,shell)
        if id in ('hijab','hijabwrap','headscarf'):
            m.part(6,2,6)
            if id=='headscarf':
                m.ell(0,1.605,.142,.035,.023,.022,7,13)
                for s in [-1,1]: m.cord([(0,1.61,.144),(s*.025,1.55,.15),(s*.032,1.49,.148)],.005,.019)
            else:
                for j in range(3 if id=='hijabwrap' else 1):
                    m.cord([(.131*cos(a),1.525+.042*sin(a+.8)+j*.019,.011+.135*sin(a)) for a in [TAU*i/26 for i in range(27)]],.004,.011)
        if id=='niqab':
            m.part(6,2,6)
            m.surface(5 if m.far else 13,10 if m.far else 28,lambda u,v: ((u-.5)*(.266-.018*v),1.448+v*(.187+.002*cos(u*TAU)),-.160+.041*abs(2*u-1)**2-.007*sin(v*pi)),False)
        return
    dome={'kippah':.055,'cap':.09,'gradcap':.046,'bucket':.092,'turban':.115,'patka':.10}.get(id,.127)
    low=1.70 if id!='kippah' else 1.753
    m.loft([(low,0,.003,.12 if id!='kippah' else .083,.128 if id!='kippah' else .082),(low+.014,0,.004,.122,.128),(low+dome*.68,0,.009,.095,.104),(low+dome*.90,0,.011,.06,.066),(low+dome,0,.01,.006,.006)],40,15,.0024)
    if id in ('beanie','turban','patka'):
        m.part(6,2,1)
        for j in range(4 if id=='turban' else 2):
            m.loft([(low+.005+j*.015,0,.004,.122-j*.004,.132-j*.004),(low+.018+j*.015,0,.004,.126-j*.004,.135-j*.004),(low+.032+j*.015,0,.004,.12-j*.004,.13-j*.004)],24,4,custom=lambda p,a,v:(p[0],p[1]+(.018*sin(a+.4) if id=='turban' else 0),p[2]))
    if id=='cap':
        m.surface(4 if m.far else 9,10 if m.far else 28,lambda u,v:(.108*cos(pi*u)*(1-.1*v),low+.006-.018*v-.009*cos(pi*u)**2,-.009-(.124+.074*v)*sin(pi*u)),False)
    if id=='bucket':
        m.loft([(low-.038,0,0,.153,.163),(low-.033,0,0,.155,.165),(low+.012,0,0,.117,.125)],36,7,.003)
    if id=='gradcap':
        m.patch([(-.177,low+.052,0),(0,low+.052,-.177),(.177,low+.052,0),(0,low+.052,.177)])
        m.cord([(.145,low+.056,0),(.152,low+.045,-.012),(.15,low-.048,-.018)],.005)

def accessory(m,group,id):
    if group=='bag':
        back=id=='backpack'; tote=id=='tote'
        x=-.275 if tote else .101 if id=='crossbody' else 0
        y=1.17 if back else 1.015 if tote or id=='crossbody' else 1.24
        z=.177 if back else .018 if tote else -.162
        w=.144 if back else .10 if tote else .126
        h=.170 if back else .133 if tote else .077
        d=.071 if back else .047
        m.part(9,1,5)
        m.loft([(y-h,x,z,w*.60,d*.60),(y-h+.016,x,z,w*.94,d),(y-h*.5,x,z,w,d*1.08),(y+h*.50,x,z,w,d),(y+h*.9,x,z,w*.86,d*.80),(y+h,x,z,w*.65,d*.38)],32,14,.0035)
        m.part(7,1,5)
        if back:
            for s in (-1,1):
                path=[(s*.086,y+h*.8,.183),(s*.12,1.44,.114),(s*.127,1.478,.032),(s*.135,1.452,-.079),(s*.125,1.34,-.134),(s*.115,1.19,-.127),(s*.154,1.12,-.04),(s*.14,y-.10,.139)]
                m.cord(path,.008,.022)
        elif tote:
            for s in (-1,1):
                m.cord([(x-.073,y+h,z+s*.033),(x-.064,1.366,z+s*.035),(x-.042,1.473,z+s*.017),(x,1.48,z),(x+.077,y+h,z+s*.033)],.005,.012)
        else:
            m.part(9,1,5,4)
            m.cord([(x+w*.75,y,z),(.139,1.195,-.115),(.013,1.32,-.155),(-.12,1.443,-.103),(-.138,1.47,.015),(-.107,1.42,.107),(.12,1.15,.116),(.158,y,.015),(x+w*.74,y,z)],.006,.015)
        m.part(9,1,5)
        if back:
            m.loft([(y-h+.018,x,z+d*.82,w*.62,.017),(y-h+.039,x,z+d*.91,w*.81,.030),(y-.024,x,z+d*.94,w*.82,.031),(y-.006,x,z+d*.86,w*.70,.018)],24,6,.0025)
        if tote:
            for sign in [-1,1]:
                m.cord([(x+sign*w*.54,y-h*.87,z-d*.8),(x+sign*w*.55,y,z-d*1.08),(x+sign*w*.55,y+h*.84,z-d*.81)],.0025,.008)
        m.part(3,1,4)
        m.cord([(x+w*cos(a),y+h*.55,z-d*.94-.006*sin(a)) for a in [pi*i/18 for i in range(19)]],.0035)
    elif group=='audio':
        if id=='headphones':
            m.part(7,2,4);m.cord([(.136*cos(i*pi/24),1.654+.158*sin(i*pi/24),.008) for i in range(25)],.011,.017)
        for s in (-1,1):
            m.part(7 if id=='headphones' else 8,2,4)
            m.ell(s*(.128 if id=='headphones' else .111),1.652,.002,.023 if id=='headphones' else .009,.049 if id=='headphones' else .011,.038 if id=='headphones' else .011)
            if id=='earbuds':m.cord([(s*.115,1.651,-.001),(s*.117,1.629,-.003)],.004)
    elif group=='neckwear':
        if id=='chain':
            for i in range(24 if not m.far else 8):
                n=24 if not m.far else 8;a=TAU*i/n
                x=.105*cos(a);z=.108*sin(a);y=1.49-.082*max(0,-sin(a))
                m.part(8,1,4)
                m.cord([(x+.007*cos(t)*sin(a),y+.005*sin(t),z-.007*cos(t)*cos(a)) for t in [TAU*j/8 for j in range(9)]],.0018)
        else:
            m.part(6,1,5);m.loft([(1.326,0,-.124,.024,.012),(1.40,0,-.084,.134,.067),(1.473,0,.008,.132,.139),(1.509,0,.009,.084,.098)],36,15,.007)
    elif group=='wrist':
        m.part(8,3,4)
        for j in range(2):
            m.cord([(.216+.018*cos(t),.854+j*.009,.001+.028*sin(t)) for t in [TAU*i/20 for i in range(21)]],.0025)
    else:
        m.part(6,2,4);m.ell(0,1.663,.130,.041,.032,.013)
        for j in range(5):
            m.cord([(-.035+j*.016,1.684,.13),(-.030+j*.016,1.676,.147),(-.026+j*.016,1.632,.137)],.004)

def detail(m,g,id):
    if g=='gloves':
        for s in (-1,1):
            reg=3 if s==1 else 5
            m.part(6,reg,1)
            m.loft([(.803,s*.213,0,.008,.009),(.819,s*.213,0,.032,.031),(.859,s*.212,0,.049,.037),(.90,s*.21,0,.046,.04),(.936,s*.21,.001,.045,.043)],22,10,.0015)
            m.ell(s*.175,.867,-.017,.017,.034,.016,6,12)
            m.part(3,reg,1);m.loft([(.904,s*.21,0,.047,.044),(.916,s*.21,0,.048,.046),(.943,s*.21,0,.046,.044)],16,4)
    elif g=='glasses':
        for s in (-1,1):
            m.part(7,2,4);x=s*.047
            m.cord([(x+.042*cos(t),1.651+.023*sin(t),-.115+.009*abs(cos(t))) for t in [TAU*i/24 for i in range(25)]],.0035)
            m.cord([(s*.089,1.657,-.106),(s*.109,1.66,-.039),(s*.114,1.652,.012)],.0028)
            if id=='shades':m.ell(x,1.651,-.111,.040,.022,.004,6,16)
        m.cord([(-.011,1.653,-.110),(0,1.660,-.117),(.011,1.653,-.110)],.003)
    elif g in ('earring','hearing'):
        for s in (-1,1):
            m.part(8 if g=='earring' else 7,2,4)
            if g=='earring':m.ell(s*.115,1.63,.001,.007,.007,.007,7,12)
            else:
                m.cord([(s*.116,1.637,.020),(s*.121,1.649,.022),(s*.118,1.665,.01),(s*.112,1.662,-.005),(s*.112,1.648,-.009)],.004)
    elif g=='forehead':
        m.part(6,2);m.ell(0,1.676,-.11,.005,.007,.003,7,12)
    elif g=='nose':
        m.part(8,2,4);m.cord([(.014+.006*cos(t),1.621+.007*sin(t),-.129) for t in [TAU*i/16 for i in range(17)]],.0015)
    elif g=='lanyard':
        m.part(3,1,5)
        for s in (-1,1):
            m.cord([(s*.076,1.48,.029),(s*.084,1.447,-.092),(s*.054,1.404,-.148),(0,1.326,-.168)],.0023,.006)
        m.part(11,1,3)
        base=len(m.points)
        for x,y in [(-.025,1.315),(.025,1.315),(.025,1.25),(-.025,1.25)]:
            m.points.append((x,y,-.174));m.codes.append((11,1,3,0))
        m.faces.append((base,base+1,base+2,base+3))
    elif g=='scarf':
        m.part(6,1,1);m.loft([(1.417,0,0,.124,.133),(1.446,0,.007,.134,.142),(1.485,0,.008,.132,.14),(1.519,0,.006,.092,.096)],30,12,.006)
        m.patch([(-.105,1.46,-.09),(-.051,1.456,-.126),(-.027,1.186,-.15),(-.075,1.174,-.144)])
        for i in range(8):m.cord([(-.073+i*.006,1.181,-.145),(-.074+i*.006,1.158,-.143)],.0018)
    elif g=='wrist':
        m.part(7 if id=='watch' else 8,5,4)
        m.cord([(-.212+.045*cos(t),.923,.003+.045*sin(t)) for t in [TAU*i/24 for i in range(25)]],.004 if id=='bangle' else .007,width=.005 if id=='bangle' else .011)
        if id=='watch':m.ell(-.253,.924,0,.009,.018,.017,6,14)
    else:
        m.part(1,2)
        must=id in ('pencil','moustache','chevron')
        if must or id in ('beard','fullbeard','goatee'):
            for s in (-1,1):
                m.cord([(s*.002,1.605,-.109),(s*.014,1.607,-.108),(s*.031,1.60,-.103)],.002 if id=='pencil' else .005)
        if not must:
            n=10 if m.far else 32
            for j in range(n):
                a=pi*j/(n-1);x=.082*cos(a);z=-.096*sin(a);y=1.602-.032*sin(a)
                if id=='goatee' and abs(x)>.027:continue
                m.cord([(x,y+.02,z),(x*.95,y+.004,z-.004),(x*.81,y-(.018 if id=='fullbeard' else .006),z*.91)],.008 if id!='stubble' else .005)
