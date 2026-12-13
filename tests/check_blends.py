"""Read-only integrity check of all editable models, including packed texture data."""
import bpy
from pathlib import Path
src=Path(__file__).resolve().parents[1]
files=sorted((src/'blender').glob('*.blend'))
assert len(files)==17,files
for path in files:
    bpy.ops.wm.open_mainfile(filepath=str(path),load_ui=False)
    assert (src/'models'/(path.stem+'.glb')).is_file()
    meshes=[o for o in bpy.data.objects if o.type=='MESH']
    assert meshes
    assert all(len(o.data.vertices)>0 and o.data.color_attributes.get('Paint') for o in meshes)
    images=[i for i in bpy.data.images if i.source=='FILE' and i.users]
    assert all(i.packed_file for i in images)
    if path.stem in ('dragon','storm'):
        assert set(['Keel','Quarterdeck','Mainmast','Foremast','Mizzen','Figurehead','Cargo','Jibs'])=={o.name for o in meshes if not o.name.startswith("Mount_")}
        assert len(images)==4
        ports={f"Port_{bank}_{j}" for bank,n in [("L",9),("R",9),("Bow",2),("Aft",2)] for j in range(n)}
        assert ports=={o.name for o in bpy.data.objects if o.type=="EMPTY"}
        assert len(meshes)==30
        for key in ports:
            port=bpy.data.objects[key]
            assert port.parent.name==key.replace('Port_','Mount_')
            assert port.location.z>1.0 and abs(port.location.x)+abs(port.location.y)<1e-5
            assert abs(max(v.co.z for v in port.parent.data.vertices)-port.location.z)<.001
    expected={
        'bram':{'Coat','Face','Left','Right'},
        'zora':{'Coat','Face','Left','Right'},
        'maat':{'Coat','Face','Left','Right'},
        'matroos':{'Coat','Face','Left','Right'},
        'kwak':{'Float','Face'},
        'rum':{'Rum'},
        'koko':{'Bird','Face','Left','Right'}
    }
    if path.stem in expected:
        assert {o.name for o in meshes}==expected[path.stem],path
    if path.stem=='kraken':
        assert len(bpy.data.objects['EightArms'].data.bones)==128
        assert len(bpy.data.objects['Coils'].vertex_groups)==128
        assert all(abs(sum(g.weight for g in v.groups)-1)<.0001 for v in bpy.data.objects['Coils'].data.vertices)
    print('PASS',path.name,len(meshes),'meshes',sum(len(o.data.vertices) for o in meshes),'vertices',len(images),'packed textures')
