"""Both ships are fully editable models. Their submeshes are also the detachable parts in game."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from atelier import *

def ship(blue):
    reset()
    name='storm' if blue else 'dragon'
    for k,file in [('Hero',name),('Rose',name+'_stripe'),('Banner','jolly')]:
        material('Sail'+k,.78,0,file+'.png')
    material('SailLinen',.83)
    trim='e8f4ff' if blue else 'ffd062'
    gilt='8bbad1' if blue else 'd98621'
    pale='adeeff' if blue else 'ffe5a0'
    paint='236ac2' if blue else 'c02a2e'
    dark='0c204b' if blue else '751823'
    wood='563122' if not blue else '3b2e2f'
    oak='b35b2d' if not blue else '72402d'
    planks=['965237','a9582d','8b4e2c','ab5b36','814124'] if not blue else ['784333','663628','864737','794435']
    ash='382320'
    bone='fff3c8'
    rope='c88c54'; rope2='603925'
    iron='282431'; ebon='151424'
    deckcols=['efaf6a','df934b','e9a057','ca8342','d68643']
    def wide(y):
        return (1.84 if not blue else 1.74)*(1-.18*(max(0,-y)/5.7)**2-.964*(max(0,y)/6.1)**3.0+.044*cos(.52*y))
    def deck(y):
        return 1.56+.51*(y/5.65)**2 + (max(0,y-3)*.10 if blue else 0)
    def flank(y,t):
        return wide(y)*(.90+.16*sin((t-.05)*pi)-.65*max(0,1-t*2.15)**2)
    def pos(s,y,t,ext=0):
        return V((s*(flank(y,t)+ext),y,-1.34+(deck(y)+1.34)*t))
    def edge(y):
        return deck(y)+.37+max(0,y-3.25)*.095
    def brass(m,a,b,r=.04):m.rod(a,b,r,trim,'Brass',8)
    def lamp(m,p,s=1):
        p=V(p)
        m.rod(p-Z*.18*s,p+Z*.22*s,.127*s,'ffdb68','Glass',6,.15*s)
        m.rod(p+Z*.18*s,p+Z*.36*s,.21*s,iron,'Iron',6,.05*s)
        m.rod(p-Z*.21*s,p-Z*.13*s,.17*s,gilt,'Brass',6)
        for i in range(6):
            v=V((cos(TAU*i/6),sin(TAU*i/6),0))*.145*s
            m.rod(p+v-Z*.18*s,p+v+Z*.18*s,.017*s,iron,'Iron',4)
        m.oval(p+Z*.375*s,[.05*s]*3,trim,'Brass',6,4)
    # Give every animated piece its own pivot. The lip is its child, so
    # posing the Blender model also places the flash and projectile origin.
    def mount(bank,index,p,axis):
        tag=f'{bank}_{index}'
        reach=1.18 if bank in ('L','R') else 1.64
        m=Mesh('Mount_'+tag)
        ring=[(-.18,.27),(.16,.29),(.34,.26),(.74,.218),(.87,.244),(.92,.272),(1.,.272),(1.,.19),(.69,.17)]
        for j,((z,r),(zz,rr)) in enumerate(zip(ring,ring[1:])):
            shade=iron if j<4 else (trim if j==6 else gilt) if j<7 else '100c17'
            m.tube([Z*z*reach,Z*zz*reach],[r,rr],shade,'Iron',16,False) if z!=zz else m.grid(16,1,lambda u,v:(cos(TAU*u)*(r+(rr-r)*v),sin(TAU*u)*(r+(rr-r)*v),z*reach),shade,'Iron',False)
        m.rod(Z*.65*reach,Z*.696*reach,.174,'090611','Iron',16)
        for t,r in [(.22,.283),(.74,.221),(.91,.268)]:
            m.loop(Z*t*reach,r,.029,trim,'Iron',Z,16,6)
        body=m.finish()
        body.location=p
        body.rotation_euler=axis.to_track_quat('Z','Y').to_euler()
        lip=bpy.data.objects.new('Port_'+tag,None)
        bpy.context.collection.objects.link(lip)
        lip.parent=body
        lip.empty_display_type='SINGLE_ARROW'
        lip.empty_display_size=.33
        lip.location=Z*reach
    h=Mesh('Keel')
    ys=[-5.7+11.8*i/32 for i in range(33)]
    for s in [-1,1]:
        # Straked hull, dark caulk and molded wales
        for j in range(16):
            u,v=j/16,(j+1)/16
            col=random.choice(planks) if j>=6 else '3d2527'
            if j in [7,11,15]:col=dark
            if j in [12,13,14]:col=wood
            h.grid(32,1,lambda a,b:pos(s,-5.7+11.8*a,u+b*(v-u),.014*b),col,'Oak',True,s<0,lambda a,b:(a*2.4+.171*j,.079*j+b*.069))
            if j>=6:h.tube([pos(s,y,v,.012) for y in ys],.017,ash,'Oak',4)
        for t,r,col in [(.5,.057,trim),(.553,.066,wood),(.706,.087,ash),(.729,.028,gilt),(.94,.066,trim),(1,.074,dark)]:
            h.tube([pos(s,y,t,.052) for y in ys],r,col,'Brass' if col in [trim,gilt] else 'Oak',6)
        for i,y in enumerate(ys[:-1]):
            yy=ys[i+1]
            h.poly([pos(s,y,1),pos(s,yy,1),[s*flank(yy,1),yy,edge(yy)],[s*flank(y,1),y,edge(y)]],dark,'Oak')
        for dz,r,col in [(0,.072,trim),(.265,.04,wood),(.39,.052,gilt)]:
            h.tube([(s*flank(y,1),y,edge(y)+dz) for y in ys],r,col,'Brass' if dz!=.265 else 'Oak',7)
        for y in ys:
            x=s*flank(y,1);z=edge(y)
            h.rod((x,y,z-.13),(x,y,z+.415),.048,wood,'Oak',6)
            h.oval((x,y,z+.42),(.059,.059,.059),trim,'Brass',6,3)
        for index,y in enumerate([-4.7,-3.5,-2.3,-1.1,.1,1.3,2.5,3.7,4.78]):
            p=pos(s,y,.833,.07)
            theta=atan2(-s*(flank(y+.05,.833)-flank(y-.05,.833)),.1)
            rot=Matrix.Rotation(theta,3,'Z')
            axis=rot@X*s
            h.box(p,(.11,.69,.53),ash,'Oak',rot)
            h.box(p+axis*.072,(.093,.57,.45),ebon,'Enamel',rot)
            mount('R' if s>0 else 'L',index,p+axis*.10,axis)
            h.box(p+axis*.17+Z*.409,(.39,.65,.077),paint,'Oak',rot@Matrix.Rotation(s*-.31,3,'Y'))
            for v in [-1,1]: h.box(p+axis*.09+rot@Y*.325*v,(.085,.06,.49),gilt,'Brass',rot)
        # Gold quatrefoils under the gun deck
        for y in [-5.2+i*.68 for i in range(16)]:
            x,z=pos(s,y,.622,.045).x,pos(s,y,.622).z
            h.poly([(x,y-.125,z),(x,y,z+.14),(x,y+.125,z),(x,y,z-.14)],trim,'Brass')
        # Broad profiled stem and carved side scrolls
        for y in [4.1,4.65,5.13]:
            x=flank(y,1)
            h.tube([pos(s,y+.04*sin(t*pi),t,.095) for t in [.49,.57,.66,.77,.88,.99]],.052,gilt,'Brass',6)
        for t in [0,.28,.59]:
            h.tube([(s*flank(y,1),y,edge(y)+.07+t) for y in ys[-7:]]+[(.075*s,6.53,2.86+t)],.045,trim,'Brass',6)
        # Paired painted chase ports in the bow and stern.
        for bank,p,axis in [
            ('Bow',V((s*.66,4.92,1.56)),V((s*.14,1.,.04)).normalized()),
            ('Aft',V((s*.84,-5.7,1.31)),V((s*.09,-1.,.03)).normalized())]:
            h.box(p,(.54,.33,.52),dark,'Oak')
            mount(bank,int(s>0),p+axis*.14,axis)
    for y in [-5.7,6.1]:
        h.grid(2,16,lambda u,v:[flank(y,v)*(2*u-1),y,pos(1,y,v).z],wood,'Oak')
    h.tube([(0,-5.8,-1.06),(0,-3,-1.33),(0,3,-1.33),(0,5,-.88),(0,5.92,.1),(0,6.4,1.67),(0,7.1,2.59)],.166,wood,'Oak',8)
    # Continuous planks taper with the hull to leave a tiny shadow seam
    h.grid(16,32,lambda u,v:((u*2-1)*flank(11.8*v-5.7,1),11.8*v-5.7,deck(11.8*v-5.7)-.022),ash,'Oak')
    for j in range(18):
        h.grid(1,32,lambda u,v:(((j+.022+u*.957)/9-1)*flank(11.8*v-5.7,1),11.8*v-5.7,deck(11.8*v-5.7)),random.choice(deckcols),'Oak',False,False,lambda a,b:(b*3,j*.072+.077*a))
    h.finish()

    c=Mesh('Quarterdeck')
    top=3.25 if blue else 3.04
    c.box((0,-4.47,2.38),(2.81,2.53,1.17),wood)
    for i in range(17):
        c.box(((i-8)*.196,-4.60,top),(.191,2.94,.127),random.choice(deckcols))
    for z,col in [(1.96,dark),(2.07,trim),(2.95,gilt),(top-.04,dark),(top+.05,trim),(top+.28,wood),(top+.49,trim)]:
        c.tube([(-1.64,-3.17,z),(-1.69,-5.60,z),(-1.49,-6.10,z),(1.49,-6.10,z),(1.69,-5.60,z),(1.64,-3.17,z)],.061,col,'Brass' if col in [trim,gilt] else 'Oak',7)
    for i in range(-4,5):
        c.rod((i*.359,-6.1,top),(i*.359,-6.1,top+.51),.052,wood,'Oak',6)
    def window(p,ang):
        r=Matrix.Rotation(ang,3,'Z')
        def block(x,y,z,a,b,d,col,mat):c.box(V(p)+r@V((x,y,z)),(a,b,d),col,mat,r)
        block(0,0,0,.57,.11,.73,ebon,'Oak')
        block(0,-.071,0,.477,.076,.586,'ffc751','Glass')
        for dx in [-.25,0,.25]:
            block(dx,-.133,0,.046,.065,.66,ash,'Oak')
        for dz in [-.31,.0,.31]:
            block(0,-.133,dz,.55,.06,.043,trim if dz else wood,'Brass')
    for i in range(-2,3):window((i*.593,-5.77,2.522),0)
    for s in [-1,1]:
        for i in range(4):window((s*1.53,-5.51+.581*i,2.522),s*pi/2)
        for j in range(9):c.rod((s*1.68,-5.62+j*.30,top),(s*1.68,-5.62+j*.30,top+.49),.047,wood,'Oak')
        for j in range(6):
            y=-3.04+j*.185;z=top-.13-j*(top-deck(-2.12)-.1)/6
            c.box((s*1.03,y,z),(.72,.23,.09),deckcols[j%4])
            c.box((s*1.03,y+.12,z),(.72,.035,.063),gilt,'Brass')
            brass(c,(s*1.38,y,z),(s*1.38,y,z+.49),.031)
        c.rod((s*1.38,-3.19,top+.47),(s*1.38,-2.02,deck(-2)+.55),.059,wood,'Oak')
        c.rod((s*1.47,-6.06,2.19),(s*1.47,-6.06,top+.75),.101,dark,'Oak',8)
        lamp(c,(s*1.47,-6.06,top+.98),1.2)
        for j in range(3):
            c.rod((s*(1.46-j*.137),-6.09,2.05),(s*(1.19-j*.157),-6.19,1.11+j*.064),.068,gilt,'Brass',6)
        c.tube([(s*(.78+.54*cos(i*.3)*exp(-i*.028)),-6.196,1.66+.36*sin(i*.3)*exp(-i*.028)) for i in range(31)],.037,trim,'Brass',5)
        c.rod((s*1.39,-5.59,1.19),(s*1.61,-6.1,2.03),.12,wood,'Oak')
    c.box((0,-3.18,2.3),(.77,.15,1.33),ash)
    for i in range(5):c.box(((i-2)*.131,-3.088,2.26),(.119,.06,1.075),oak)
    c.oval((.19,-3.02,2.29),[.067]*3,trim,'Brass')
    c.rod((0,-5.33,top),(0,-5.33,top+.63),.079,wood,'Oak')
    c.loop((0,-5.22,top+.57),.362,.045,trim,'Brass',Y,20,6)
    for i in range(8):
        p=V((0,-5.22,top+.57));d=V((cos(i*pi/4),0,sin(i*pi/4)))
        c.rod(p,p+d*.49,.031,wood,'Oak',6)
        c.oval(p+d*.48,[.045]*3,gilt,'Brass',6,4)
    c.finish()
    # Deck fittings, grating and provisions
    a=Mesh("Cargo")
    for x,y in [(-.88,-1.64),(1.13,.91),(-.86,3.49),(-.72,.73)]:
        z=deck(y)
        a.tube([(x,y,z+t*.67) for t in (0,.25,.5,.75,1)],[.213,.25,.26,.25,.213],oak,'Oak',10)
        for t in [.1,.51,.89]:a.loop((x,y,z+t*.67),.243 if t!=.51 else .262,.021,iron,'Iron',Z,10,4)
    for x,y in [(.44,1.63),(-.83,1.46)]:
        z=deck(y)+.23
        a.box((x,y,z),(.62,.54,.49),oak)
        for s in [-1,1]:
            a.box((x+.26*s,y,z),(.069,.59,.56),deckcols[0])
            a.rod((x-.27,y-.22*s,z+.26),(x+.27,y+.22*s,z+.26),.035,deckcols[1],'Oak',4)
    for y in [-1.26,3.79]:
        z=deck(y)+.085
        a.box((0,y,z),(1.05,.82,.127),ash)
        for i in range(8):a.box(((i-3.5)*.136,y,z+.084),(.049,.826,.045),deckcols[1])
        for i in range(6):a.box((0,y+(i-2.5)*.15,z+.099),(1.018,.041,.045),oak)
    for s in [-1,1]:
        p=V((s*1.57,4.04,1.68))
        a.loop(p,.128,.045,iron,'Iron',X,12)
        a.rod(p,p-Z*.89,.059,iron,'Iron')
        a.rod(p-Z*.23-Y*.37,p-Z*.23+Y*.37,.054,wood,'Oak')
        for k in [-1,1]:
            a.tube([p-Z*.9,p-Z*.84+k*Y*.25,p-Z*.622+k*Y*.413],[.083,.065,.024],iron,'Iron')
            a.rod(p-Z*.669+k*Y*.376,p-Z*.46+k*Y*.413,.119,iron,'Iron',4,.006)
        lamp(a,(s*1.24,4.51,edge(4.51)+.623),.73)
    a.finish()
    # Two distinct figureheads: a crowned sea bird and a horned, open-jawed dragon.
    a=Mesh("Figurehead")
    a.tube([(0,5.86,1.3),(0,6.54,1.7),(0,6.85,2.1),(0,6.96,2.48)],[.32,.267,.18,.264],gilt,'Brass',10)
    a.oval((0,6.99,2.43),(.288,.347,.315),trim,'Brass',12,7)
    if blue:
        a.tube([(0,7.14,2.47),(0,7.51,2.45),(0,7.626,2.29)],[.193,.104,.018],gilt,'Brass',8)
        for i in [-1,0,1]:
            a.rod((i*.112,6.93,2.62),(i*.171,6.81,2.93-.084*abs(i)),.094,trim,'Brass',5,.006)
    else:
        a.rod((0,7.08,2.44),(0,7.616,2.34),.234,trim,'Brass',9,.141)
        a.rod((0,7.08,2.27),(0,7.567,2.04),.123,gilt,'Brass',7,.067)
        for i in range(7):
            a.rod((0,6.78-i*.11,2.49-.107*i),(0,6.513-i*.133,2.72-.11*i),.124,paint,'Enamel',5,.012)
    for s in [-1,1]:
        a.oval((s*.228,7.13,2.531),(.05,.101,.063),ebon,'Enamel',8,5)
        a.oval((s*.274,7.167,2.532),(.028,.037,.039),'ff6a0a','Glass',6,4)
        if not blue:
            a.tube([(s*.178,6.98,2.6),(s*.302,6.76,2.89),(s*.313,6.46,2.95)],[.127,.074,.009],gilt,'Brass',7)
            for i in range(4):a.rod((s*.105,7.291+i*.077,2.277),(s*.105,7.32+i*.077,2.17),.034,bone,'Enamel',5,.003)
        for i in range(7):
            a.tube([(s*.14,6.52,1.71+i*.061),(s*.53,6.142,1.658+i*.106),(s*(1.12-.07*i),5.58+.031*i,1.63+i*.177)],[.107,.11,.015],trim if i%2 else gilt,'Brass',6)
    a.rod((0,4.35,2.45),(0,8.48,3.98),.142,wood,'Oak',10,.082)
    for i in range(12):
        y=5.28+.28*i
        a.rod((0,y,2.45+(y-4.35)*.37),(0,y+.066,2.45+(y+.066-4.35)*.37),.147-i*.004,trim if i%3==2 else rope,'Brass',8)
    for s in [-1,1]:
        for i in [0,1]:a.rod((s*.9,4.9,1.89+i*.34),(0,8.28-i*.56,3.9-i*.21),.024,rope2)
    a.finish()

    def pennant(m,base,w,h,jolly=False):
        def pt(u,v):
            cut=0 if jolly else .24*(1-abs(v-.5)*2)
            return V(base)+V(((.27*u+.178*sin(9*u+.72*v)*u)*w,-w*u*(1-cut),h*(v-1)+.094*sin(6*u+2*v)*u-.13*u))
        m.grid(20,8,pt,'ffffff' if jolly else paint,'SailBanner' if jolly else 'SailLinen')
        if not jolly:
            for v in [0,1]:m.tube([pt(i/18,v) for i in range(19)],.018,trim,'Hemp',4)
    for index,(y,height,spread) in enumerate([(3.12,8.42,4.38),(-.32,10.48,5.64),(-3.87,8.22,3.61)]):
        if blue:
            y+=[.09,.22,-.257][index];height+=[.39,.18,.72][index];spread*=[1.014,.96,.91][index]
        btm=deck(y) if index!=2 else top
        m=Mesh(['Foremast','Mainmast','Mizzen'][index])
        crow=height*.77
        m.rod((0,y,btm),(0,y,height),.162,wood,'Oak',12,.073)
        for z in [btm+.16,btm+.59,crow-.76,crow-.12,crow+.23,height-.98,height-.09]:
            radius=.172-.073*(z-btm)/(height-btm)
            m.rod((0,y,z-.069),(0,y,z+.065),radius,gilt,'Brass',10)
        m.oval((0,y,height),(.114,.114,.139),trim,'Brass',8,5)
        m.rod((0,y,crow-.285),(0,y,crow),.192,wood,'Oak',12,.456)
        for dz in [0,.28]:m.loop((0,y,crow+dz),.446,.027,trim,'Brass',Z,12,5)
        for j in range(12):
            p=V((.441*cos(j*pi/6),y+.441*sin(j*pi/6),crow))
            m.rod(p,p+.28*Z,.025,wood,'Oak',5)
        for s in [-1,1]:
            # Shrouds and ratlines
            lo=V((s*flank(y-.53,1),y-.53,edge(y-.53)))
            if index==2:lo.z=top+.1
            hi=V((s*.154,y,crow+.024))
            for j in range(5):
                p=lo+Y*(j-2)*.317
                m.rod(p,hi+Y*(j-2)*.037,.026 if j in [0,4] else .016,rope2,'Hemp',5)
                m.oval(p+Z*.09,[.078]*3,wood,'Oak',6,4)
                m.rod(p+Z*.12,p+Z*.34,.031,rope,'Hemp',5)
            for j in range(1,19):
                a=j/20;p=lo.lerp(hi,a)
                m.rod(p-Y*(.665-.58*a),p+Y*(.665-.58*a),.014,rope,'Hemp',4)
            m.rod((s*.225,y,crow),(0,y,height-.28),.018,rope2)
        if index==0:
            for end in [(0,8.455,3.965),(0,7.083,3.455)]:
                m.rod(end,(0,y,height-.431),.025,rope2)
        elif index==1:
            for sy,sz in [(3.12,8.16),(-3.87,7.71)]:
                m.tube([(0,y,height-.77),(0,(sy+y)*.5,(height+sz)*.5-.672),(0,sy,sz)],.022,rope2)
                m.rod((0,y,crow),(0,sy,sz-.65),.016,rope)
        else:
            for s in [-1,1]:m.rod((s*1.448,-5.86,top+.73),(0,y,height-.2),.019,rope2)
        # Yard angles and bellied cloth. The blue ship has a high split topsail.
        ang=[-.23,.207,.43][index]+(.12 if blue else 0)
        across=V((cos(ang),sin(ang),0));fwd=V((-sin(ang),cos(ang),0))
        bottom=[2.92,2.86,top+.83][index]
        mid=crow-.18
        panels=[(bottom,mid,spread), (crow+.31,height-.64,spread*.701)]
        if blue and index==1:
            panels=[(bottom,mid-.53,spread),(mid-.29,height-1.788,spread*.79),(height-1.61,height-.54,spread*.537)]
        for k,(low,high,w) in enumerate(panels):
            hero=(index!=2 and k==0)
            ctr=V((0,y,high))+fwd*.148
            m.rod(ctr-across*(w*.55),ctr+across*(w*.55),.074,wood,'Oak',8)
            for s in [-1,1]:
                arm=ctr+s*across*(w*.55)
                m.rod(arm,arm+s*across*.132,.07,gilt,'Brass',7,.028)
                m.rod(arm,(0,y,min(height,high+.933)),.018,rope2)
                if k==0:
                    m.rod(arm,(s*flank(y-.45,1),y-.45,btm+.469),.019,rope2)
                else:m.rod(arm,(0,y,high-(high-low)*1.32),.018,rope)
            def pt(u,v):
                x=2*u-1
                curve=sin(v*pi)
                a=x*w*.5*(1-.094*curve+.055*(1-v))
                belly=(.844+.156*cos(x*pi))*(.19*(1-v)+curve*min(w*.193,(high-low)*.353))
                belly+=.04*cos(u*34+.38*sin(v*8))*curve
                lift=(1-v)**3*((.17 if hero else .061)*(1-x*x)+.055*cos(27*u))
                return ctr+across*a+fwd*(belly+.032)+Z*((low-high)*(1-v)+lift-.04)
            cloth='SailHero' if hero else ('SailRose' if k==0 or k==1 else 'SailLinen')
            m.grid(32,18,pt,'ffffff' if cloth!='SailLinen' else bone,cloth)
            for s in [-1,1]:
                m.tube([pt((1+s)*.5,i/18) for i in range(19)],.025,rope,'Hemp',4)
                m.rod(pt((1+s)*.5,0),(s*1.312,y-.75,btm+.43),.019,rope2)
            for j in range(11):
                xx=(j*.1-.5)*w
                m.loop(ctr+across*xx,.085,.016,rope,'Hemp',across,7,4)
        pennant(m,(0,y,height-.044),2.08 if index==1 else 1.48,1.22 if index==1 else .497,index==1)
        m.finish()

    j=Mesh('Jibs')
    for i in range(2):
        peak=V((0,3.26,7.94+(.39 if blue else 0)-i*.13))
        end=V((0,8.26-i*1.79,4.018-i*.693))
        clew=V((-.04,5.56-i*1.945,3.277-i*.504))
        def sail(u,v):
            p=clew.lerp(end,u).lerp(peak,v*.985)
            return p+X*((.228+.34*sin(u*pi))*sin(pi*v)+.173*sin(u*pi)*(1-v))
        j.grid(10,14,sail,bone if i==1 else paint,'SailLinen')
        for u in [0,1]:j.tube([sail(u,t/18) for t in range(19)],.035,gilt if i==0 else rope,'Hemp',5)
        j.rod(clew,end,.034,trim,'Hemp')
        j.rod(clew,(1.11,4.22,2.53),.021,rope2)
    pennant(j,(0,-5.943,top+2.55),2.32,1.47,True)
    j.rod((0,-5.943,top),(0,-5.943,top+2.64),.071,wood,'Oak',8,.036)
    j.oval((0,-5.943,top+2.69),[.083]*3,trim,'Brass',8,4)
    j.finish()
    save(name)
for blue in (False,True):ship(blue)
