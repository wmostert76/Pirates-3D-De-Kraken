"""Lagoon outcrops, split palm leaves, a sea arch and a ruined watchtower."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from atelier import *

def island(kind):
    reset()
    random.seed(377+kind)
    material("Leaves",.685)
    material("Basalt",.8)
    stone=Mesh("Limestone")
    trunks=Mesh("Palms")
    leaves=Mesh("Fronds")
    foliage=Mesh("Jungle")
    lime=['a19d86','beb7a1','908e81','777d7c','a39f8b','c6bda8']
    greens=['488827','688f19','238542','6f9e1d','44781b','19775b','257653']
    palette=['60bf40','1ca25f','459c28','8fca27','428934','118c4e','6ac635','8cbd3a']
    def rock(p,size,col=None):
        p=V(p)
        n=random.randrange(7,11)
        phase=random.uniform(0,6.28)
        a,b,c=size
        shift=V((random.uniform(-.23,.23)*a,random.uniform(-.23,.23)*b,0))
        rings=[(-1,.74),(-.52,1),(.48,.97),(.79,.82),(.97,.54)]
        col=col or random.choice(lime)
        pts=[]
        for j,(z,r) in enumerate(rings):
            layer=[]
            for k in range(n):
                t=k/n*TAU+phase+.019*j
                v=V((cos(t)*a*r,sin(t)*b*r,z*c))
                layer.append(stone.point(p+shift*z+v*random.uniform(.895,1.116),col))
            if j:
                for k in range(n):
                    h=(k+1)%n
                    stone.face([pts[-1][k],pts[-1][h],layer[h],layer[k]],"Basalt")
            pts.append(layer)
        idx=stone.point(p+Z*c*1.034+shift,col)
        for k in range(n):stone.face([pts[-1][k],pts[-1][(k+1)%n],idx],"Basalt")
    def leaves_at(p,scale,m,ct=14,palm=True):
        offset=random.random()*TAU
        for j in range(ct):
            t=offset+2.399963*j
            rad=V((cos(t),sin(t),0));side=Z.cross(rad)
            L=scale*random.uniform(.85,1.23)*(1-.294*j/ct)
            width=L*(.158 if palm else .253)
            pitch=(j/ct)*1.58-.88
            col=random.choice(palette if palm else greens)
            if j>ct*.74:col=random.choice(['b6d636','8dc72d','6ac653'])
            def line(u):
                return p+L*(rad*(u*cos(pitch*.68))+Z*(.36*sin(2.85*u)+u*pitch))
            pts=[line(k/7) for k in range(8)]
            m.tube(pts,[.016*L*(1-i/8) for i in range(8)],'99b830','Leaves',4,False)
            for s in [-1,1]:
                splits=12 if palm else 4
                for i in range(splits):
                    u=i/splits;v=(i+1)/splits
                    notch=0 if i<=1 else random.uniform(.65,1.0)
                    def wing(x):
                        w=sin(pi*x)**.72*width
                        return line(x)+side*(s*w)+rad*w*.63-Z*(w*.43+random.random()*.065*L*x)
                    start=line(u)
                    q=wing(u);b=wing(v)
                    m.poly([start,q,(q+b)*.5,b,line(v)],col,'Leaves') if not palm else m.poly([start,q.lerp(start,.148 if notch>.75 else .39),q.lerp(b,.25),b,line(v)],col,'Leaves')
    def palm(x,y,h,t):
        base=V((x,y,-.09))
        rad=V((cos(t),sin(t),0))
        def tp(u):return base+Z*(u*h)+rad*h*(.41*u-.215*u*u+.087*sin(u*3.1))
        for j in range(19):
            u,v=j/19,(j+1)/19
            w=h*(.042-.024*u+.021*exp(-u*17))
            trunks.rod(tp(u),tp(v),w,random.choice(['97633d','825032','ad7b4c']),'Oak',8,w*.895)
            trunks.rod(tp(u),tp(u+.0091),w*1.06,'5a432c','Oak',8)
        leaves_at(tp(1),h*.51,leaves,16,True)
        for j in range(7):
            a=random.random()*TAU
            trunks.oval(tp(1)+V((.207*cos(a),.207*sin(a),-.26)),(.166,.166,.232),'866322','Oak',6,4)
    def bush(x,y,z,sz):
        p=V((x,y,z))
        foliage.oval(p,(sz,sz*.84,sz*.75),random.choice(greens),'Leaves',8,5,rough=.17)
        leaves_at(p+Z*.44*sz,sz,foliage,8,False)
    for i in range(45):
        a=random.uniform(0,TAU);r=random.uniform(3.2,11.31)
        size=random.uniform(.25,1.56)
        rock((cos(a)*r,sin(a)*r,.014),(size,size*.86,size*random.uniform(.59,1.43)))
    for i in range(11):
        a=random.uniform(0,TAU);r=random.uniform(1,6.91)
        size=random.uniform(1.71,3.56)
        rock((cos(a)*r,sin(a)*r,.081),(size,size*.92,size*random.uniform(.61,1.11)))
    for i in range(27):
        a=random.uniform(0,TAU);r=random.uniform(3.4,8.05)
        bush(cos(a)*r,sin(a)*r,.82,random.uniform(.69,1.61))
    if kind==0:
        coords=[(-6,1,7.37,2.4),(-4,-2,6.35,-1.2),(2,6,9.41,2.16),(5.4,4,8.26,.78),(6.1,-.72,6.33,-.77),(1,-4,5.72,-1.43),(-4,4,7.48,1.5)]
        for i in range(4):
            rock((-1+i,0,1.1),(2.83,2.12,[3.64,4.35,5.67,3.2][i]))
        for i in range(12):bush(random.uniform(-2,3),random.uniform(-1,1),random.uniform(5.15,5.92),random.uniform(.81,1.74))
    elif kind==1:
        coords=[(-6,2,7.37,2.4),(-5,5,5.84,1.21),(4.5,-4,7.5,-1.27),(6,2,6.43,.57)]
        for s in [-1,1]:
            for i in range(4):
                z=2.1+i*3.32
                rock((s*(6-.25*i),0,z),(2.87-i*.19,3.78-i*.54,3.24))
                rock((s*(5.2-.34*i),1,z+.971),(2.1,2.45,2.74))
            rock((s*3.8,0,10.72),(2.34,2.89,2.22))
        rock((0,0,12.48),(4.71,2.17,2.263))
        for i in range(19):bush(random.uniform(-6,6),random.uniform(-1,1),random.uniform(13.45,14.31),random.uniform(.62,1.27))
    else:
        coords=[(-5,-1,8.71,-2.36),(-4,-4,6.95,-.78),(2,6,7.86,.24),(5,5,5.56,1.01),(7,-2.71,6.11,-.44)]
        rock((0,0,2.1),(4.79,4.21,3.16))
        for j in range(13):
            r=2.06-.039*j
            for i in range(14):
                if j==12 and i%2==0:continue
                t=TAU*(i+.5*(j%2))/14
                stone.box((cos(t)*r,sin(t)*r,5.1+j*.553),(.683,r*.47,.541),random.choice(lime),'Basalt',t)
        trunks.rod((0,0,10.63),(0,0,15.77),.129,'624327','Oak',8,.078)
        leaves.grid(14,3,lambda u,v:(3.46*u,.41*sin(u*8),13.74+1.91*v-.19*u),'301d32','Leaves')
    for args in coords:palm(*args)
    stone.finish();trunks.finish();leaves.finish();foliage.finish()
    save('island'+str(kind))
for i in range(3):island(i)
# Coastal birds with articulated wing sections.
reset()
body=Mesh('Gull')
body.oval((0,0,0),(.106,.35,.117),'fff4df','Enamel',9,7)
body.oval((0,.236,.065),(.081,.134,.098),'fdf6e5')
body.rod((0,.354,.054),(0,.514,.017),.038,'ffa331','Enamel',5,.006)
body.poly([(0,-.183,0),(-.153,-.439,0),(.15,-.439,0)],'efedda')
body.finish()
for s in [-1,1]:
    m=Mesh('Left' if s<0 else 'Right')
    for j in range(9):
        x=j/9
        def p(u,v):return (s*(.026+.868*u),.123-.28*u**2-.325*v*(1-u**4),.192*sin(3.64*u)+.056*sin(v*pi))
        m.grid(1,2,lambda u,v:p(x+u/9,v),'35435b' if j>=7 else 'f5f8ee')
    m.finish()
save('gull')
