"""One armature with eight independently posed chains and smooth overlapping weights."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from atelier import *
reset()
material('Abyss',.305,.13)
material('Suckers',.31)
material('Cornea',.14,.19)
material('Pearls',.248,.19)
material('Luminous',.27,0,glow=.34)
n=bpy.data.materials['Luminous'].node_tree.nodes.get('Principled BSDF')
n.inputs['Emission Color'].default_value=(.03,.86,.63,1)
def mix(a,b,x):return tuple(j+(k-j)*max(0,min(1,x)) for j,k in zip(rgb(a),rgb(b)))
violet='572768';skin='9b3871';wine='5b1d50';pink='ed5b78';plum='421547'
mauve='753284';azure='54fbe3';apricot='ffad89'
black='0e0a20'
head=Mesh('Crown')
def dome(u,t):
    theta=u*TAU
    r=sin(t*pi)**.57*(3.25+.32*sin(t*pi*3.1))*(1+.029*cos(theta*12+.5*sin(t*9))+.016*sin(theta*18+t*5))
    return V((r*cos(theta),r*.924*sin(theta)-1.4*t*t,8.6*t-1.6))
def colour(u,t):
    theta=u*TAU
    pulse=.21*cos(12*theta+.5*sin(t*9))-.15*cos(theta*4+4*t)
    return mix(wine,mix(mauve,pink,.41+.35*cos(theta*6)),t+.19+pulse)
head.grid(72,40,dome,colour,'Abyss')
for j in range(12):
    u=j/12
    pts=[dome(u,.56+.42*i/12) for i in range(13)]
    head.tube(pts,[.082*sin(i*pi/12)+.016 for i in range(13)],violet,'Abyss',6)
    for i in range(9):
        t=.67+.285*i/9
        p=dome(u+.018*sin(i*.27),t)
        r=(.14-.007*i)*random.uniform(.44,1.31)
        head.oval(p,[r]*3,azure if i%4==0 else 'df68af','Luminous' if i%4==0 else 'Pearls',7,4)
        head.oval(dome(u+.029,t+.018),[r*.49]*3,'e094ce','Pearls',6,4)
# Backswept fins crown a hooded mantle, above two elliptical eyes.
for s in [-1,1]:
    def horn(a,b,r):
        a,b=V(a),V(b)
        head.tube([a,a.lerp(b,.55)+Z*.13,b],[r,r*.55,.018],skin,'Abyss',10)
    for j in range(4):
        z=3.9+.57*j
        p=(s*(2.68-j*.135),-.72,z)
        horn(p,(s*(4.072-j*.42),-1.83,z+1.34-j*.116),.39)
    for i in range(3):
        y=-1.87+i*.41
        head.tube([(s*2.15,y,2.1),(s*3.04,y-.08,2.47),(s*(4.2-i*.23),y-.24,3.38-i*.22)],[.39,.38,.023],violet,'Abyss',10)
    pivot=V((s*1.521,2.09,2.914))
    rot=Matrix.Rotation(-s*.48,3,'Z')@Matrix.Rotation(.47,3,'X')@Matrix.Rotation(-s*.21,3,'Y')
    for center,radii,col,mat in [((0,0,0),(1.327,.847,1.22),plum,'Abyss'),((0,.273,.0),(1.122,.795,.951),'341731','Cornea'),((0,.52,0),(.953,.722,.804),'ff8509','Glass'),((0,.746,.028),(.744,.57,.707),'ffcf31','Glass'),((0,.952,.05),(.211,.49,.617),black,'Cornea'),((-.184,.1+1.24,.281),(.128,.078,.147),'fff8dc','Glass')]:
        head.oval(pivot+rot@V(center),radii,col,mat,28,16,rot)
    for k in range(3):
        pts=[pivot+rot@V((s*(2.68*t-1.235),.64-k*.242-.28*t*t,.151+.832*sin(t*2.23)+k*.243)) for t in (i/16 for i in range(17))]
        head.tube(pts,[.124+.226*sin(i/16*pi) for i in range(17)],[violet,skin,wine][k],'Abyss',10)
    for i in range(3):
        head.tube([(s*(.55+i*.421),2.7-i*.041,2.69-i*.084),(s*(.63+i*.53),3.184-i*.056,1.965-i*.063),
            (s*(1.12+i*.49),3.468-i*.12,1.32-i*.058),(s*(1.62+i*.495),3.35-i*.2,1.143-i*.177),(s*(1.89+i*.56),3.07-i*.2,1.47-i*.34)],
            [.297,.235,.198,.142,.023],skin if i==1 else mauve,'Abyss',10)
    for i in range(13):
        x=.215+i*.226
        head.oval((s*x,2.71-.143*x*x,4.52+.58*sin(x*.93)),[.097+.041*cos(i)]*3,azure,'Luminous',8,5)
# Beak
head.tube([(0,2.552,2.92),(0,3.021,2.663),(0,3.567,2.291),(0,3.782,1.57)],[.421,.532,.368,.02],black,'Cornea',14)
head.tube([(0,2.655,1.135),(0,3.164,1.22),(0,3.558,1.943)],[.424,.355,.039],plum,'Cornea',12)
head.finish()
# Every limb has its own bones. Rest pose is vertical for clean inverse bind matrices.
N=16
arms=Mesh('Coils')
bone_data=bpy.data.armatures.new('Tide')
rig=bpy.data.objects.new('EightArms',bone_data)
bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active=rig
bpy.ops.object.mode_set(mode='EDIT')
def bonename(i,j):return 'Coil%d_%02d'%(i,j)
starts=[]
for i in range(8):
    angle=i*TAU/8
    root=V((6*cos(angle),6*sin(angle),-2.0))
    starts.append((len(arms.v),root))
    for j in range(N):
        bone=bone_data.edit_bones.new(bonename(i,j))
        bone.head=root+Z*j
        bone.tail=root+Z*(j+1)
        if j:bone.parent=prev;bone.use_connect=True
        prev=bone
    # Suckers face local +Y. Two rows taper into a hooked tip.
    r0=1.125 if i%2==0 else .89
    def rad(t):return r0*(.045+.955*(max(0,1-t))**.744)*(1+.024*cos(26*pi*t))
    def tube(u,t):
        a=u*TAU
        r=rad(t)*(1+.024*sin(7*a+t*7))
        return root+V((r*cos(a),r*sin(a),t*N))
    def c(u,t):
        a=TAU*u
        deep=mix(violet,skin,.42+.32*cos(a*5+t*4)+.27*sin(t*4.4+i))
        return mix(deep,pink,(sin(a)-.58)*2.9)
    arms.grid(24,60,tube,c,'Abyss')
    for k in range(19):
        for s in [-1,1]:
            t=.064+.90*(1-(1-k/19)**1.57)+s*.006
            ang=pi/2+s*.377
            axis=V((cos(ang),sin(ang),0))
            p=root+axis*rad(t)*.953+Z*t*N
            r=rad(t)*.276
            arms.rod(p-axis*r*.42,p+axis*r*.234,r*1.1,'d03970','Suckers',10,r)
            arms.loop(p+axis*r*.321,r*.778,r*.255,apricot,'Suckers',axis,10,5)
            arms.rod(p+axis*r*.197,p+axis*r*.239,r*.606,wine,'Abyss',9)
            # Peripheral glowing flecks on the back of the arms
            a=-pi/2+s*(.81+.16*sin(k*.65+i))
            point=tube(a/TAU,t)
            r=rad(t)*(.082+.038*sin(k*1.8))
            arms.oval(point,[r]*3,'8affdc' if k%3==0 else 'ff83a3','Luminous' if k%3==0 else 'Pearls',6,4)
bpy.ops.object.mode_set(mode='OBJECT')
model=arms.finish()
mod=model.modifiers.new('Bend','ARMATURE')
mod.object=rig
model.parent=rig
for i,(idx,root) in enumerate(starts):
    groups=[model.vertex_groups.new(name=bonename(i,j)) for j in range(N)]
    end=starts[i+1][0] if i<7 else len(arms.v)
    for k in range(idx,end):
        z=max(0,min(N-1,arms.v[k][2]-root.z-.5))
        low=int(z)
        groups[low].add([k],1-(z-low),'REPLACE')
        if z>low:groups[low+1].add([k],z-low,'REPLACE')
save('kraken')
# Pose the editable Blender file in an emerging curl. Godot animates the chains live.
for i,(_idx,root) in enumerate(starts):
    angle=TAU*i/8
    for j in range(N):
        pb=rig.pose.bones[bonename(i,j)]
        pb.rotation_mode='XYZ'
        if j==0:
            pb.rotation_euler=(.22,pi/2-angle,0)
        else:
            pb.rotation_euler=(.17*cos(.31*j)+(.292 if j>11 else 0),.021,.067*sin(.41*j+i))
bpy.context.view_layer.update()
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'kraken.blend'),compress=True)
