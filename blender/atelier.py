"""Small indexed-mesh tools used by the Blender workshop scripts. Metres, +Y bow, +Z up."""
from math import *
from mathutils import Vector as V, Matrix
from pathlib import Path
import bpy, random, os
HERE=Path(__file__).resolve().parent
MODELS=HERE.parent/'models'
TAU=2*pi
Z=V((0,0,1))
Y=V((0,1,0))
X=V((1,0,0))
rgb_cache={}
def rgb(hexval):
    if not isinstance(hexval,str): return hexval
    if hexval not in rgb_cache:
        rgb_cache[hexval]=tuple((int(hexval[i:i+2],16)/255.)**2.2 for i in [0,2,4])+(1.,)
    return rgb_cache[hexval]

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    bpy.context.scene.view_settings.view_transform='Standard'
    random.seed(1617)
    material('Oak',.71,0,'oak.png')
    material('Enamel',.53)
    material('Brass',.29,.57)
    material('Hemp',.85)
    material('Glass',.21,.1,glow=.52)
    material('Iron',.38,.67)

def material(name,rough=.6,metal=0,tex=None,glow=0):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    m.use_backface_culling=False
    n=m.node_tree.nodes
    p=n.get("Principled BSDF")
    p.inputs['Roughness'].default_value=rough
    p.inputs['Metallic'].default_value=metal
    if tex:
        t=n.new("ShaderNodeTexImage")
        t.location=(-420,120)
        t.image=bpy.data.images.load(str(HERE/tex),check_existing=True)
        m.node_tree.links.new(t.outputs['Color'],p.inputs['Base Color'])
    if glow:
        p.inputs['Emission Color'].default_value=(1,.34,.044,1)
        p.inputs['Emission Strength'].default_value=glow
    return m

# vertex colors carry the paint palette. Groups share a small set of PBR surfaces.
class Mesh:
    def __init__(self,name):
        self.name=name
        self.v=[];self.f=[];self.c=[];self.mat=[];self.uv=[];self.smooth=[]
    def point(self,p,col,uv=None):
        self.v.append(tuple(p));self.c.append(rgb(col))
        self.uv.append(uv if uv!=None else ((p[1]+p[0]*.37)*.24,(p[2]+p[0]*.19)*.55))
        return len(self.v)-1
    def face(self,idx,mat,smooth=False):
        self.f.append(tuple(idx));self.mat.append(mat);self.smooth.append(smooth)
    def poly(self,pts,col,mat='Enamel',uv=None):
        self.face([self.point(p,col,uv[i] if uv else None) for i,p in enumerate(pts)],mat)
    def grid(self,n,m,fn,col,mat='Enamel',smooth=True,reverse=False,uvfn=None):
        start=len(self.v)
        for j in range(m+1):
            t=j/m
            for i in range(n+1):
                u=i/n
                self.point(fn(u,t),col(u,t) if callable(col) else col,uvfn(u,t) if uvfn else (u,t))
                if i*j:
                    k=start+j*(n+1)+i
                    q=(k-n-2,k-n-1,k,k-1)
                    self.face(q[::-1] if reverse else q,mat,smooth)
    def box(self,p,size,col,mat='Oak',rot=None):
        a,b,c=(d*.5 for d in size)
        p=V(p)
        pts=[V((x,y,z)) for z in (-c,c) for y in (-b,b) for x in (-a,a)]
        if rot!=None:
            if isinstance(rot,(float,int)):rot=Matrix.Rotation(rot,3,'Z')
            pts=[rot@v for v in pts]
        base=len(self.v)
        for v in pts:self.point(v+p,col)
        for f in [(0,2,3,1),(4,5,7,6),(0,1,5,4),(1,3,7,5),(3,2,6,7),(2,0,4,6)]:
            self.face([base+i for i in f],mat)
    def tube(self,pts,r,col,mat='Hemp',n=6,caps=True,smooth=True):
        pts=[V(p) for p in pts]
        a=None
        for i,p in enumerate(pts):
            t=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
            if a==None:a=t.orthogonal().normalized()
            b=t.cross(a).normalized()
            a=b.cross(t).normalized()
            rad=r[i] if isinstance(r,(list,tuple)) else r
            start=len(self.v)
            for k in range(n):
                theta=TAU*k/n
                self.point(p+(a*cos(theta)+b*sin(theta))*rad,col(i,k) if callable(col) else col,(i/max(len(pts)-1,1),k/n))
            if i:
                for k in range(n):
                    l=start+k;h=start+(k+1)%n
                    self.face((l-n,h-n,h,l),mat,smooth)
            if caps and i==0:self.face(range(start+n-1,start-1,-1),mat)
        if caps:self.face(range(start,start+n),mat)
    def rod(self,a,b,r,col,mat='Hemp',n=6,r2=None):
        self.tube([a,b],[r,r2 if r2!=None else r],col,mat,n)
    def loop(self,p,r,thick,col,mat='Brass',axis=Z,n=14,sides=5,ratio=1):
        a=V(axis).orthogonal().normalized()
        b=V(axis).normalized().cross(a)
        self.tube([V(p)+r*(cos(TAU*i/n)*a+sin(TAU*i/n)*b*ratio) for i in range(n+1)],thick,col,mat,sides,False)
    def oval(self,p,size,col,mat='Enamel',n=10,m=6,rot=None,rough=0):
        p=V(p);a,b,c=size
        def fn(u,t):
            h=(t-.5)*(pi-.001);theta=u*TAU
            r=1+rough*(.6*cos(theta*3+h*4)+.4*sin(theta*5-h*2))*cos(h)
            v=V((a*cos(theta)*cos(h),b*sin(theta)*cos(h),c*sin(h)))*r
            return p+(v if rot==None else rot@v)
        self.grid(n,m,fn,col,mat,not rough)
    def finish(self):
        import numpy as np
        d=bpy.data.meshes.new(self.name)
        d.from_pydata(self.v,[],self.f)
        names=list(dict.fromkeys(self.mat))
        for name in names:d.materials.append(bpy.data.materials[name])
        d.polygons.foreach_set('material_index',np.array([names.index(x) for x in self.mat],dtype='i'))
        d.polygons.foreach_set('use_smooth',np.array(self.smooth,dtype='?'))
        attr=d.color_attributes.new(name="Paint",type='FLOAT_COLOR',domain="POINT")
        attr.data.foreach_set("color",np.array(self.c,dtype='f').ravel())
        d.color_attributes.active_color_index=0
        layer=d.uv_layers.new(name="Canvas")
        idx=np.empty(len(d.loops),dtype='i')
        d.loops.foreach_get("vertex_index",idx)
        layer.data.foreach_set('uv',np.array(self.uv,dtype='f')[idx].ravel())
        d.update()
        obj=bpy.data.objects.new(self.name,d)
        bpy.context.collection.objects.link(obj)
        return obj

def save(name):
    bpy.context.view_layer.update()
    # Export in local coordinates; GLTF bakes the extra paint layer into COLOR_0.
    bpy.ops.export_scene.gltf(filepath=str(MODELS/(name+'.glb')),export_format='GLB',export_animations=False,
        export_vertex_color='ACTIVE',export_skins=True,export_yup=True,export_image_format='AUTO',export_morph=False)
    # Display the same colors in the Blender material preview.
    for m in bpy.data.materials:
        if not m.node_tree:continue
        n=m.node_tree.nodes
        p=n.get('Principled BSDF')
        if not p:continue
        col=n.new('ShaderNodeVertexColor');col.layer_name='Paint';col.location=(-640,-230)
        inp=p.inputs['Base Color']
        if inp.is_linked:
            old=inp.links[0].from_socket
            mult=n.new('ShaderNodeMixRGB');mult.blend_type='MULTIPLY';mult.inputs[0].default_value=1
            mult.location=(-195,190)
            m.node_tree.links.new(old,mult.inputs[1]);m.node_tree.links.new(col.outputs[0],mult.inputs[2])
            m.node_tree.links.new(mult.outputs[0],inp)
        else:m.node_tree.links.new(col.outputs[0],inp)
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type=='VIEW_3D':
                space=area.spaces.active
                space.shading.color_type='VERTEX'
                space.overlay.show_overlays=False
                space.region_3d.view_distance=21
                space.region_3d.view_location=(0,0,3.8)
                space.region_3d.view_rotation=V((-12,16,7)).to_track_quat('Z','Y')
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE/(name+'.blend')),compress=True)
