extends Node3D
## Strand's moving water with the crest lines mapped around a ring of islands.
## All positions are in metres. XZ is the chart plane, Y is the height.

const WATER := preload("res://shaders/lagoon.gdshader")
const MEMORY := preload("res://shaders/foam.gdshader")
const SKY := preload("res://shaders/sky.gdshader")
const GULL := preload("res://models/gull.glb")
const ISLANDS := [
    preload("res://models/island0.glb"),
    preload("res://models/island1.glb"),
    preload("res://models/island2.glb")
]
# X, Z, radius. Keep the navigable circle entirely inside the reefs.
const BANKS := [
    Vector3(-30.0,-43.0,13.55), Vector3(14.0,-54.0,14.4),
    Vector3(48.5,-19.0,12.58), Vector3(48.0,25.0,13.26),
    Vector3(8.5,53.0,13.4), Vector3(-36.0,41.0,13.80),
    Vector3(-54.0,-3.0,14.1)
]
const SUN := Vector3(-.43,.715,-.55)
const EVENING_SUN := Vector3(.527,.058,-.846)
var light:=DirectionalLight3D.new()
var sunset:=false
var dusk:=0.
var crossing:=0.
const SURF_SEC := 6.65
const SURF_SPEED := 3.28
const CLOCK_RATE := .92
var clock := 0.0
var env: Environment
var mat := ShaderMaterial.new()
var sky_mat := ShaderMaterial.new()
var surface: MeshInstance3D
var passes: Array[SubViewport]=[]
var feedback: Array[ShaderMaterial]=[]
var latest := 0
var birds: Array[Node3D]=[]
var bird_wings: Array[Node3D]=[]
var ring_data := PackedVector4Array()
var ring_next := 0
var kraken := Vector4(300,300,0,0)
var foam_dt := 0.0
var cloth: Array[ShaderMaterial]=[]
var leaves:=ShaderMaterial.new()

func _ready() -> void:
    _lighting()
    _land()
    _ocean()
    set_beast(Vector4(200,200,0,0),Vector3.ZERO,[])
    step(.01,Vector4(90,90,1,0),Vector4(-90,90,1,0),Vector4.ZERO)

func _lighting() -> void:
    var world := WorldEnvironment.new()
    env=Environment.new()
    env.background_mode=Environment.BG_SKY
    env.sky=Sky.new()
    sky_mat.shader=SKY
    sky_mat.set_shader_parameter("sky_map",preload("res://textures/sky.jpg"))
    sky_mat.set_shader_parameter("sun", SUN.normalized())
    env.sky.sky_material=sky_mat
    env.sky.radiance_size=Sky.RADIANCE_SIZE_256
    env.sky.process_mode=Sky.PROCESS_MODE_REALTIME
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color("cbe4ff")
    env.ambient_light_energy=.73
    env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure=1.04
    env.tonemap_white=4.5
    env.ssao_enabled=true
    env.ssao_radius=1.26
    env.ssao_intensity=2.1
    env.ssao_detail=.65
    env.glow_enabled=true
    env.glow_intensity=.54
    env.glow_bloom=.027
    env.glow_hdr_threshold=1.1
    env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
    env.fog_enabled=true
    env.fog_light_color=Color("b1edf6")
    env.fog_light_energy=1.04
    env.fog_mode=Environment.FOG_MODE_DEPTH
    env.fog_depth_begin=41.
    env.fog_depth_end=197.
    env.fog_depth_curve=1.17
    env.fog_density=.78
    env.fog_sky_affect=.07
    world.environment=env
    add_child(world)
    light.light_energy=1.54
    light.light_color=Color("fff1d8")
    light.shadow_enabled=true
    light.directional_shadow_max_distance=107.
    light.directional_shadow_blend_splits=true
    light.directional_shadow_split_1=.21
    light.directional_shadow_split_2=.43
    light.directional_shadow_split_3=.68
    light.shadow_bias=.046
    light.shadow_normal_bias=.92
    light.shadow_blur=1.0
    add_child(light)
    light.look_at(-SUN)

# The two skies share the same surf, island bathymetry and reflected boats.
# Only the illumination changes. The deck lights use this same interpolation.
func set_sunset(on:bool,snap:=false) -> void:
    sunset=on
    if snap:
        crossing=1. if on else 0.
        _light_at(crossing)

func _light_at(u:float) -> void:
    dusk=smoothstep(.0,1.,u)
    var direction:=SUN.normalized().slerp(EVENING_SUN.normalized(),dusk)
    for surface_material:ShaderMaterial in [mat,sky_mat]:
        surface_material.set_shader_parameter("sun",direction)
        surface_material.set_shader_parameter("dusk",dusk)
    # Keep the low light just above the rocks so sails still catch the sun.
    light.look_at(-(direction+Vector3.UP*.15*dusk))
    light.light_energy=lerpf(1.54,2.25,dusk)
    light.light_color=Color("fff1d8").lerp(Color("ff9552"),dusk)
    light.shadow_normal_bias=.92+.51*dusk
    light.shadow_blur=1.+1.06*dusk
    env.ambient_light_color=Color("cbe4ff").lerp(Color("c2b6f2"),dusk)
    env.ambient_light_energy=lerpf(.73,.486,dusk)
    env.glow_intensity=.54+.298*dusk
    env.glow_bloom=.027+.018*dusk
    env.fog_light_color=Color("b1edf6").lerp(Color("ff977c"),dusk)
    env.fog_light_energy=lerpf(1.04,.924,dusk)
    env.fog_sky_affect=.07-.051*dusk
    env.tonemap_exposure=lerpf(1.04,1.08,dusk)

func _land() -> void:
    leaves.shader=preload("res://shaders/fronds.gdshader")
    var stone:=ShaderMaterial.new()
    stone.shader=preload("res://shaders/limestone.gdshader")
    stone.set_shader_parameter("grain",preload("res://textures/grain.jpg"))
    stone.set_shader_parameter("flow",preload("res://textures/flow.png"))
    for i in BANKS.size():
        var bank:Vector3=BANKS[i]
        var island:Node3D=ISLANDS[[0,1,0,2,0,1,0][i]].instantiate()
        for mesh in island.find_children("*","MeshInstance3D",true,false):
            mesh.layers=2
            if mesh.name in ["Fronds","Jungle"]:mesh.material_override=leaves
            if mesh.name=="Limestone":mesh.material_override=stone
        add_child(island)
        island.position=Vector3(bank.x,0,bank.y)
        island.rotation.y=atan2(bank.x,bank.y)+(.17 if i%2 else .74)
        island.scale=Vector3.ONE*(bank.z/14.)
    for i in 12:
        var bird:Node3D=GULL.instantiate()
        add_child(bird)
        bird.scale=Vector3.ONE*(.53+.12*(i%4))
        birds.append(bird)
        bird_wings.append(bird.get_node("Left"))
        bird_wings.append(bird.get_node("Right"))

func _common(material:ShaderMaterial) -> void:
    material.set_shader_parameter("islands",PackedVector3Array(BANKS))
    material.set_shader_parameter("flow",preload("res://textures/flow.png"))
    material.set_shader_parameter("ripples",preload("res://textures/ripples.png"))

func _ocean() -> void:
    surface=MeshInstance3D.new()
    var plane:=PlaneMesh.new()
    plane.size=Vector2(180.,180.)
    plane.subdivide_width=599
    plane.subdivide_depth=599
    surface.mesh=plane
    surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    surface.custom_aabb=AABB(Vector3(-460,-5,-460),Vector3(920,12,920))
    mat.shader=WATER
    _common(mat)
    mat.set_shader_parameter("sun",SUN.normalized())
    mat.set_shader_parameter("sand",preload("res://textures/sand.jpg"))
    mat.set_shader_parameter("grit",preload("res://textures/grit.jpg"))
    mat.set_shader_parameter("grain",preload("res://textures/grain.jpg"))
    mat.set_shader_parameter("foamTex",preload("res://textures/foam.png"))
    mat.set_shader_parameter("sky_map",preload("res://textures/sky.jpg"))
    ring_data.resize(8)
    mat.set_shader_parameter("rings",ring_data)
    surface.material_override=mat
    add_child(surface)
    for i in 2:
        var panel:=SubViewport.new()
        panel.name="FoamHistory%d"%i
        panel.disable_3d=true
        panel.size=Vector2i(1024,1024)
        panel.transparent_bg=true
        panel.use_hdr_2d=true
        panel.render_target_update_mode=SubViewport.UPDATE_DISABLED
        var rect:=ColorRect.new()
        rect.size=Vector2(panel.size)
        var memory:=ShaderMaterial.new()
        memory.shader=MEMORY
        _common(memory)
        rect.material=memory
        panel.add_child(rect)
        add_child(panel)
        passes.append(panel)
        feedback.append(memory)

func add_ring(center:Vector3, intensity:=1.) -> void:
    ring_data[ring_next]=Vector4(center.x,center.z,.14,intensity)
    ring_next=(ring_next+1)%ring_data.size()

func set_beast(state:Vector4, head:Vector3, arms:Array) -> void:
    kraken=state
    mat.set_shader_parameter("head",Vector4(head.x,head.y,head.z,0.))
    var tips:=PackedVector4Array(arms)
    tips.resize(8)
    mat.set_shader_parameter("ripples_arms",tips)

func step(dt:float,a:Vector4,b:Vector4,speeds:Vector4) -> void:
    var end:=1. if sunset else 0.
    if crossing!=end:
        crossing=move_toward(crossing,end,dt*.63)
        _light_at(crossing)
    clock+=dt*CLOCK_RATE
    leaves.set_shader_parameter("time",clock)
    for i in birds.size():
        var bird:=birds[i]
        var angle:=clock*(.16+.037*(i%3))+i*1.391
        var r:=21.+18.*sin(.057*clock+i*.9)
        bird.position=Vector3(cos(angle)*r,11.+1.2*sin(2.*angle)+.43*i,sin(angle)*r)
        bird.rotation.y=-angle+PI
        bird.rotation.z=.21*sin(.4*angle)+.23
        var flap:=.41*sin(clock*7.7+i)*smoothstep(-.4,.4,sin(angle*3.1))+.12
        bird_wings[2*i].rotation.z=-flap
        bird_wings[2*i+1].rotation.z=flap
    for i in ring_data.size():
        if ring_data[i].w>0.:
            ring_data[i].z+=dt*4.7
            ring_data[i].w=maxf(0.,ring_data[i].w-dt*.72)
    mat.set_shader_parameter("rings",ring_data)
    mat.set_shader_parameter("bound_warning",smoothstep(27.,33.,maxf(Vector2(a.x,a.y).length(),Vector2(b.x,b.y).length())))
    sky_mat.set_shader_parameter("time",clock)
    for fabric in cloth:fabric.set_shader_parameter("time",clock)
    var next:=1-latest
    for material in [mat,feedback[next]]:
        material.set_shader_parameter("time",clock)
        material.set_shader_parameter("hull_a",a)
        material.set_shader_parameter("hull_b",b)
        material.set_shader_parameter("wakes",speeds)
        material.set_shader_parameter("monster",kraken)
    foam_dt+=dt
    if foam_dt>=.024:
        # Only the target is active. Break the reverse sampler dependency first.
        feedback[latest].set_shader_parameter("previous",null)
        feedback[next].set_shader_parameter("previous",passes[latest].get_texture())
        feedback[next].set_shader_parameter("stepTime",minf(.084,foam_dt))
        foam_dt=0.
        passes[latest].render_target_update_mode=SubViewport.UPDATE_DISABLED
        passes[next].render_target_update_mode=SubViewport.UPDATE_ONCE
        latest=next
        mat.set_shader_parameter("trace",passes[latest].get_texture())

# Analytical deep-water branch of Strand's ocean() without sub-decimetre ripples.
# Sample the waterline at bow, stern and beam to drive pitch and roll.
func height(p:Vector3) -> float:
    var x:=p.x*.83
    var z:=p.z*.83-125.
    var t:=clock
    var local:=t+.44*sin(.36*t)+.19*sin(.85*t)-.078*x+.25*sin(.41*x+.63*t)+.11*sin(1.22*x-.59*t)
    var q:=-(fposmod(local-(z+4.65)/SURF_SPEED+SURF_SEC*.5,SURF_SEC)-SURF_SEC*.5)*SURF_SPEED
    var band:=exp(-pow(q/(1.05 if q>0. else 2.5),2))
    var h:=.91*(1.16+.15*cos(t*.46)+.085*sin(t*.25-.16*x)+.15*sin(t*.83+x*.45)+.11*sin(t*.52-x*1.22))
    var y:=.095*cos(q*.288)-.09+band*h*.49
    var phase:=z*.78+x*.25-2.27*t+.38*sin(.7*x+.43*z-.9*t)
    y+=(.147*sin(phase)+.044*sin(phase*2.-1.4))*.977*(1.-.7*band)
    y+=.14*sin(z*.30-.15*x-1.42*t)
    return y*.83
