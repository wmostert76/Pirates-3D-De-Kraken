extends SubViewport
## Transparent character showcase, rendered only while the cabin is open.
const Crew:=preload("res://scripts/crew.gd")
const Loot:=preload("res://scripts/loot.gd")
var captains:Array[Crew.Actor]=[]
var koko:=Crew.Parrot.new()
var duck:Node3D
var team:=0
var clock:=0.
var cheers:=0.
var opened:=false
var pivot:=Node3D.new()

func _init() -> void:
    transparent_bg=true
    size=Vector2i(992,812)
    msaa_3d=Viewport.MSAA_4X
    own_world_3d=true
    render_target_update_mode=SubViewport.UPDATE_DISABLED
    add_child(pivot)
    pivot.add_child(koko)

func _ready() -> void:
    var camera:=Camera3D.new()
    var env:=Environment.new()
    env.background_mode=Environment.BG_COLOR
    env.background_color=Color(0,0,0,0)
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color("dfdffd")
    env.ambient_light_energy=.66
    env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    env.ssao_enabled=true
    env.ssao_radius=.48
    env.ssao_intensity=2.1
    camera.environment=env
    camera.fov=35.5
    add_child(camera)
    camera.position=Vector3(.1,2.13,5.06)
    camera.look_at(Vector3(0,.742,0))
    for k in 2:
        var lamp:=DirectionalLight3D.new()
        lamp.rotation_degrees=[Vector3(-36,-29,0),Vector3(-51,154,0)][k]
        lamp.light_color=Color("ffe7c8") if k==0 else Color("83ffff")
        lamp.light_energy=1.46 if k==0 else 1.77
        lamp.shadow_enabled=k==0
        lamp.directional_shadow_max_distance=12.
        add_child(lamp)
    # A plinth, turned brass beading and dark painted wood.
    for j in 4:
        var rim:=MeshInstance3D.new()
        var geo:=CylinderMesh.new()
        geo.top_radius=[1.49,1.5,1.42,1.43][j]
        geo.bottom_radius=geo.top_radius
        geo.height=[.22,.041,.087,.033][j]
        var mat:=StandardMaterial3D.new()
        mat.albedo_color=Color(["782e1a","e9a341","4e1f1a","fece66"][j])
        mat.metallic=.42 if j%2==1 else 0.
        mat.roughness=.38
        geo.material=mat
        rim.mesh=geo
        pivot.add_child(rim)
        rim.position.y=[-.11,-.028,-.227,-.251][j]
    for i in 2:
        var pirate:=Crew.Actor.new()
        pivot.add_child(pirate)
        pirate.build(i,true,Vector3(-.39,.0,0.),PI-.28,i)
        pirate.scale=Vector3.ONE*1.22
        pirate.visible=i==0
        captains.append(pirate)
    var cask:Node3D=Loot.CASK.instantiate()
    pivot.add_child(cask)
    cask.scale=Vector3.ONE*.514
    cask.position=Vector3(.799,.52,-.216)
    cask.rotation.y=PI+.09
    koko.position=Vector3(.9,1.051,-.23)
    koko.rotation.y=PI-.27
    koko.scale=Vector3.ONE*.765
    duck=Loot.DUCK.instantiate()
    pivot.add_child(duck)
    duck.position=Vector3(.357,.153,.928)
    duck.rotation.y=PI-.74
    duck.scale=Vector3.ONE*.302

func open(value:bool) -> void:
    opened=value
    render_target_update_mode=SubViewport.UPDATE_ALWAYS if opened else SubViewport.UPDATE_DISABLED
    if value:cheers=1.83

func select(value:int) -> void:
    team=value
    for i in 2:captains[i].visible=i==team
    cheers=1.94

func step(dt:float,motion:bool) -> void:
    if not opened:return
    clock+=dt
    cheers=maxf(0.,cheers-dt)
    var u:=smoothstep(.0,.49,cheers)*smoothstep(0.,.39,1.94-cheers)
    captains[team].pose(clock,u,0.,0.,0.)
    koko.pose(clock,.04+u*.38)
    pivot.rotation.y=sin(clock*.65)*.149 if motion else 0.
    duck.get_node("Float/Face").rotation.y=.46*sin(clock*2.7)
