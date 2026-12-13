"""Pirates 3D. Deck crew, the rum float, Koko and Admiral Duck.
Blender Z up, +Y forward. The elbows, shoulders, neck and wings have
local pivots so the runtime can pose each character on the moving deck.
"""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from atelier import *

GOLD='ffbf3b'
YELLOW='ffda43'
WHITE='fff7da'
BLACK='211528'
NAVY='123368'
RED='dc272c'
ORANGE='ff8224'
LEATHER='632c20'
def rot(a):return Matrix.Rotation(a,3,'Y')
def rx(a):return Matrix.Rotation(a,3,'X')

def finish(m,origin=(0,0,0),parent=None):
    o=m.finish()
    if parent:o.parent=parent
    o.location=origin
    return o

def eyes(m,p,s=1,patch=False):
    x,y,z=p
    for side in (-1,1):
        a=V((side*x,y,z))
        if patch and side>0:
            m.oval(a,(.087*s,.053*s,.083*s),BLACK,n=12,m=8)
            m.tube([a+V((-.14,.001,.038))*s,a+V((0,.026,.045))*s,a+V((.15,-.086,.092))*s],.014*s,BLACK,'Enamel',7)
        else:
            m.oval(a,(.066*s,.042*s,.084*s),WHITE,n=12,m=8)
            m.oval(a+V((-.003,.034,.002))*s,(.036*s,.025*s,.054*s),BLACK,n=10,m=7)
            m.oval(a+V((-.01,.055,.022))*s,(.012*s,.011*s,.013*s),'ffffff',n=8,m=4)
            m.tube([a+V((-.056,-.004,.088-.018*side))*s,
                    a+V((.009,.022,.1))*s,a+V((.068,-.018,.088+.018*side))*s],
                   [.018*s,.024*s,.012*s],BLACK,'Enamel',6)

def hat(m,origin,k,color,feather=False):
    # Curled, pinched brim rising into three peaks; gilded piping on both sides.
    o=V(origin)
    def brim(u,v):
        a=TAU*u
        tri=.5+.5*cos(3*(a-pi/2))
        r=.246+.178*v+.102*v*tri
        rise=.023+v*v*(.233-.181*tri)+.076*v*cos(a*2+pi)
        return o+k*V((cos(a)*r,sin(a)*r*.85,rise))
    m.oval(o+Z*.107*k,(.329*k,.304*k,.21*k),color,n=18,m=9)
    m.grid(48,6,brim,color)
    for v in (1.,.88):
        m.tube([brim(j/48,v) for j in range(49)],(.023 if v==1 else .01)*k,GOLD,'Enamel',6,False)
    m.tube([o+Z*.04*k,o+Z*.126*k],[.337*k,.343*k],RED if not feather else '1c87ef','Enamel',24)
    # Skull and crossed bones on the front fold.
    front=o+V((0,.37,.229))*k
    for i in [-1,1]:
        a=front+V((-.091,.002,-.09+i*.031))*k;b=front+V((.091,.002,-.09-i*.031))*k
        m.rod(a,b,.012*k,WHITE,'Enamel',6)
        for q in (a,b):m.oval(q,[.017*k]*3,WHITE,n=6,m=4)
    m.oval(front,(.076*k,.036*k,.065*k),WHITE,n=12,m=6)
    m.box(front-Z*.05*k,(.07*k,.046*k,.056*k),WHITE,'Enamel')
    for i in [-1,1]:m.oval(front+V((i*.029,.032,.004))*k,[.019*k]*3,BLACK,n=7,m=5)
    if feather:
        stem=[o+k*V((-.16-.39*t,.053-.135*t,.165+.34*sin(1.95*t))) for t in (0,.25,.5,.75,1)]
        m.tube(stem,[.016*k,.065*k,.086*k,.051*k,.005*k],'12bfff','Enamel',9)
        m.tube([p+Y*.061*k for p in stem],.007*k,'d4fdff','Enamel',5)

def sailor(name,blue,chief=True):
    reset()
    coat=('0a50b6' if blue else 'b11e32') if chief else ('1e7bc9' if blue else 'd73024')
    hair=('25142c' if blue else 'c34510') if chief else '4a251b'
    lip='9c3d32' if not blue else '832937'
    skin=('b95d38' if blue else 'ffaf68') if chief else 'e58a4b'
    lining='42daff' if blue else 'ff5c35'
    body=Mesh('Coat')
    for sgn in (-1,1):
        x=.144*sgn
        boot=V((x,.026,.115))
        body.oval(boot,(.116,.179,.104),LEATHER,n=11,m=6)
        body.oval(boot-Z*.058,(.118,.18,.052),BLACK,n=10,m=6)
        body.rod((x,0,.114),(x*.74,0,.504),.094,NAVY,'Enamel',10,.128)
        body.rod((x,0,.128),(x,0,.28),.117,LEATHER,'Enamel',10,.128)
        body.rod((x,0,.266),(x,0,.304),.132,GOLD,'Enamel',10)
    body.tube([(0,0,z) for z in (.347,.4,.58,.77,.9)],[.266,.259,.203,.261,.155],coat,'Enamel',16)
    body.rod((0,0,.447),(0,0,.518),.252,BLACK,'Enamel',16)
    body.box((0,.248,.48),(.137,.043,.095),GOLD,'Enamel')
    body.box((0,.273,.48),(.078,.01,.045),LEATHER,'Enamel')
    if chief:
        for i in (-1,1):
            body.tube([(i*.131,.15,.86),(i*.088,.24,.723),(i*.046,.206,.53)],.023,GOLD,'Enamel')
            for j in range(3):body.oval((i*.134,.182+.016*j,.563+j*.091),[.026]*3,GOLD,n=7,m=4)
            body.oval((i*.269,0,.797),(.147,.184,.073),GOLD,n=10,m=6)
            for k in range(5):body.rod((i*(.36-.012*(k-2)**2),-.12+.06*k,.79),(i*(.397-.012*(k-2)**2),-.12+.06*k,.667),.015,GOLD,'Enamel',5)
        body.tube([(0,.239,.81),(0,.255,.73),(0,.232,.6)],[.117,.076,.031],WHITE,'Enamel',9)
    else:
        for j in range(3):
            z=.57+j*.091
            body.rod((0,0,z),(0,0,z+.046),.22+j*.023,WHITE,'Enamel',14,.233+j*.022)
    body.rod((0,0,.803),(0,0,1.04),.139,skin,'Enamel',10)
    body.loop((0,0,.879),.183,.057,lining,'Enamel',Z,13,6)
    torso=finish(body)
    head=Mesh('Face')
    head.oval((0,0,.218),(.305,.288,.31),skin,n=18,m=12)
    head.oval((0,-.077,.29),(.329,.267,.296),hair,n=14,m=9)
    for i in (-1,1):
        head.oval((i*.295,0,.197),(.07,.061,.092),skin)
        head.loop((i*.336,.018,.099),.062,.018,GOLD,'Enamel',Y,13,5)
    if blue and chief:
        for j in range(11):
            a=pi*(j/10-.5)
            for k in range(3):
                r=.303+.073*k+.036*cos(j*2.7+k)
                head.oval((r*sin(a),-.91*r*cos(a)-.044,.311-.189*k+.063*sin(j*6.4)),
                          (.099+.022*k,.109+.02*k,.192),hair,n=9,m=7,rough=.145)
    elif chief:
        for j in range(11):
            a=pi*(j/10-.5)
            head.oval((.236*sin(a),.268*cos(a),.08-.092*cos(a)),(.098,.125,.211-.04*abs(sin(a))),hair,n=9,m=8,rough=.112)
        for i in (-1,1):
            head.tube([(0,.376,.174),(i*.109,.357,.14),(i*.227,.303,.107),(i*.31,.284,.174)],
                      [.047,.063,.029,.006],'ef6819','Enamel',9)
    eyes(head,(.117,.251,.254),1.08,chief and not blue)
    head.oval((0,.292,.195),(.057 if blue else .086,.069 if blue else .109,.067),skin if blue else 'ec7548')
    y=.38 if chief and not blue else .269
    head.oval((0,y,.077),(.097,.025,.048),lip)
    head.oval((0,y+.016,.095),(.086,.015,.025),WHITE)
    head.rod((0,0,.358),(0,0,.468),.334,lining,'Enamel',18,.326)
    if chief:hat(head,(0,-.023,.39),1.22,NAVY if blue else '941d23',blue)
    else:
        head.oval((0,0,.44),(.33,.31,.169),coat,n=13,m=7)
        for j in range(2):
            head.rod((-.278,-.149,.409),(-.49,-.277+j*.16,.273+j*.17),.061,lining,'Enamel',7,.026)
    finish(head,(0,0,.878),torso)
    for side in (-1,1):
        arm=Mesh('Left' if side<0 else 'Right')
        elbow=(side*.084,.047,-.176)
        hand=(side*.101,.237,-.267)
        arm.tube([(0,0,0),elbow,hand],[.119,.098,.081],coat,'Enamel',10)
        arm.rod((side*.096,.162,-.238),hand,.103,GOLD if chief else WHITE,'Enamel',9)
        arm.oval(hand,(.103,.106,.114),skin,n=10,m=7)
        arm.oval((side*.046,.294,-.212),(.052,.073,.053),skin,n=9,m=5)
        if side==-1 and chief:
            # The captain's tankard turns with the hand.
            h=V((-.115,.345,-.211))
            arm.rod(h-Z*.127,h+Z*.129,.098,'8e3d1f','Enamel',12,.114)
            for d in (-.093,.094):arm.loop(h+Z*d,.11,.016,GOLD,'Enamel',Z,12,5)
            arm.loop(h-Y*.111,.078,.018,GOLD,'Enamel',X,12,5)
            for k in range(5):arm.oval(h+Z*.138+V((cos(k*2),sin(k*2),0))*.06,[.054]*3,WHITE,n=7,m=4)
        finish(arm,(side*.254,0,.75),torso)
    save(name)

def barrel():
    reset()
    m=Mesh('Rum')
    def edge(a,z,r=0.):return V((sin(a),cos(a),0))*(.905-.135*z*z+r)+Z*z
    for j in range(16):
        a=TAU*j/16
        col=['b55a26','e58128','d57526','ed9c42'][j%4]
        m.grid(3,8,lambda u,t:edge(a+(.01+.98*u)*TAU/16,2*t-1),col,'Oak')
    for j in (-1,1):
        m.rod((0,0,j*.9),(0,0,j*.985),.766,'bb642d','Oak',24)
        for y in range(-2,3):
            length=sqrt(.733**2-(y*.272)**2)
            m.rod((-length,.272*y,j*.987),(length,.272*y,j*.987),.012,LEATHER,'Enamel',4)
        for k in (.72,.94):
            z=j*k;r=edge(0,z).y
            m.tube([Z*(z-.061),Z*(z+.061)],[r+.04+j*.012,r+.04-j*.012],'272338','Enamel',24)
            for sign in (-1,1):
                m.loop(Z*(z+.062*sign),r+.034-j*sign*.014,.024,GOLD,'Enamel',Z,24,5)
            for n in range(10):m.oval(edge(TAU*n/10,z,.049),[.045]*3,GOLD,n=6,m=4)
    m.rod((0,0,-.388),(0,0,.388),.923,'bd1d22','Enamel',36)
    for z in (-.381,.381):m.loop((0,0,z),.927,.031,YELLOW,'Enamel',Z,32,5)
    m.rod((.22,.19,.948),(.22,.19,1.12),.19,'efad52','Oak',12,.203)
    m.loop((.22,.19,1.01),.191,.031,GOLD,'Enamel',Z,14,5)
    # Chunky raised sign on both sides of the cask. Coordinates read from front.
    letters=[
        [(0,0),(0,1),(.67,1),(1,.81),(1,.63),(.7,.47),(0,.47),(.47,.47),(1,0)],
        [(0,1),(0,.23),(.25,0),(.75,0),(1,.23),(1,1)],
        [(0,0),(0,1),(.5,.41),(1,1),(1,0)]]
    for sign in (0,pi):
        for j,strokes in enumerate(letters):
            pts=[]
            for x,v in strokes:
                th=sign-((j-1)*.52+(x-.5)*.331)
                pts.append((.944*sin(th),.944*cos(th),v*.475-.237))
            for a,b in zip(pts,pts[1:]):m.rod(a,b,.052,WHITE,'Enamel',7)
            for a in pts:m.oval(a,[.052]*3,WHITE,n=7,m=4)
    finish(m)
    save('rum')

def duck():
    reset()
    m=Mesh('Float')
    m.oval((0,0,.064),(.85,1.08,.656),'ffce13',n=24,m=14)
    m.oval((0,-.903,.364),(.4,.405,.306),'ffc51b',n=16,m=9,rot=rx(-.54))
    for j in (-1,1):
        m.oval((j*.689,-.109,.147),(.243,.538,.296),'ffb721',n=14,m=9,rot=rx(-.314))
        for f in range(3):
            m.oval((j*.871,-.247+f*.092,.207-.062*f),(.038,.272,.048),'ffe946',n=11,m=6,rot=rx(-.25))
    hull=finish(m)
    m=Mesh('Face')
    m.oval((0,0,.21),(.64,.623,.637),YELLOW,n=24,m=14)
    m.oval((0,.637,.059),(.383,.39,.148),'ef6212',n=18,m=9)
    m.oval((0,.65,.116),(.397,.407,.072),'963019',n=18,m=8)
    m.oval((0,.636,.146),(.408,.427,.126),ORANGE,n=18,m=9)
    for i in (-1,1):m.oval((i*.118,.818,.251),(.036,.054,.014),'b34010',n=8,m=5)
    eyes(m,(.27,.521,.382),2.02,True)
    hat(m,(0,-.049,.596),2.15,BLACK)
    finish(m,(0,.421,.647),hull)
    save('kwak')

def parrot():
    reset()
    m=Mesh('Bird')
    m.oval((0,0,.441),(.314,.283,.412),'0a9c49',n=15,m=10)
    m.oval((0,.156,.468),(.261,.193,.318),'76d538',n=13,m=9)
    for sgn in (-1,1):
        m.rod((sgn*.135,0,.01),(sgn*.097,0,.24),.036,ORANGE,'Enamel',6)
        for j in (-1,1):
            m.rod((sgn*.135,0,.055),(sgn*.135+j*.041,.12,.021),.029,ORANGE,'Enamel',6)
        for j in range(2):
            m.oval((sgn*.069,-.368,.272-.12*j),(.08,.38,.064),'0d9bce' if j else '36c326',rot=rx(.47))
    body=finish(m)
    for sgn in (-1,1):
        m=Mesh('Left' if sgn<0 else 'Right')
        m.oval((sgn*.113,0,-.02),(.238,.182,.087),'0cc381',n=12,m=8)
        for j in range(5):
            m.oval((sgn*(.288-.013*j),-.269+.092*j,-.027),(.381-.011*j,.087,.051),['2345b9','065ecd','138de9','08b4dc','10baa0'][j],n=11,m=6,rot=Matrix.Rotation(sgn*(-.49+.089*j),3,'Z'))
        finish(m,(sgn*.212,0,.598),body)
    m=Mesh('Face')
    m.oval((0,.012,.124),(.353,.331,.363),'13b94c',n=16,m=10)
    for side in (-1,1):
        m.oval((side*.171,.233,.119),(.145,.097,.171),WHITE,n=12,m=8)
    eyes(m,(.155,.298,.148),1.42)
    m.oval((0,.357,-.064),(.144,.163,.119),'ac3410',n=14,m=8)
    m.tube([(0,.282,.076),(0,.402,.074),(0,.497,.022),(0,.545,-.128)],
           [.133,.151,.116,.017],ORANGE,'Enamel',14)
    m.oval((0,.014,.34),(.366,.33,.198),RED,n=16,m=9)
    m.loop((0,.014,.319),.339,.04,'af1423','Enamel',Z,18,6)
    for j in range(2):m.rod((.286,-.148,.33),(.56,-.27+j*.09,.24+j*.16),.081,RED,'Enamel',7,.019)
    finish(m,(0,.033,.718),body)
    save('koko')

sailor('bram',False)
sailor('zora',True)
sailor('maat',False,False)
sailor('matroos',True,False)
barrel()
parrot()
duck()
