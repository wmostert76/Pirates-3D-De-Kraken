extends Node3D
## Single draw batch for sparks, mist, flame and smoke. Clocks follow gameplay:
## the last blast slows down with the camera, and pause freezes every particle.
const Sea:=preload("res://scripts/sea.gd")
const Ship:=preload("res://scripts/ship.gd")
const PLUME:=preload("res://shaders/plumes.gdshader")
const TIMBER:=preload("res://models/timber.glb")
const LIMIT:=2600
const UP:=Vector3.UP
const WHITE:=Color(.89,.95,1.,.88)
const MIST:=Color(.65,.93,1.,.53)
const FIRE:=Color(4.3,1.14,.085,1.)
const EMBER:=Color(6.7,2.1,.08,1.)
const SOOT:=Color(.076,.067,.066,.671)
const DUST:=Color(.39,.335,.283,.58)
var particles:Array[Particle]=[]
var splinters:Array[Shard]=[]
var lights:Array[OmniLight3D]=[]
var fade:Array[float]=[]
var intensity:Array[float]=[]
var pool:=MultiMesh.new()
var sea:Sea
var rng:=RandomNumberGenerator.new()
var next_flash:=0
var crest_clock:=.0
var enabled:=true

class Particle:
    var p:Vector3
    var v:Vector3
    var life:float
    var age:float
    var scale:Vector2
    var growth:float
    var spin:float
    var angle:float
    var type:int
    var gravity:float
    var drag:float
    var color:Color
    var texture_seed:float

class Shard:
    var node:Node3D
    var v:Vector3
    var omega:Vector3
    var age:float

func prepare(water:Sea) -> void:
    sea=water
    rng.seed=491485
    var instance:=MultiMeshInstance3D.new()
    var plane:=QuadMesh.new()
    var shader:=ShaderMaterial.new()
    shader.shader=PLUME
    shader.set_shader_parameter("flow",preload("res://textures/flow.png"))
    plane.material=shader
    pool.transform_format=MultiMesh.TRANSFORM_3D
    pool.use_colors=true
    pool.use_custom_data=true
    pool.mesh=plane
    pool.instance_count=LIMIT
    pool.visible_instance_count=0
    pool.custom_aabb=AABB(Vector3(-100.,-15.,-100.),Vector3(200.,80.,200.))
    instance.multimesh=pool
    instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(instance)
    for i in 8:
        var l:=OmniLight3D.new()
        l.visible=false
        l.light_color=Color("ff9026")
        l.omni_attenuation=1.5
        add_child(l)
        lights.append(l)
        fade.append(0.)
        intensity.append(0.)

func clear() -> void:
    for s in splinters:s.node.queue_free()
    splinters.clear()
    particles.clear()
    pool.visible_instance_count=0
    for i in lights.size():
        fade[i]=0.
        lights[i].visible=false

func randv(h:float,low:float,high:float) -> Vector3:
    var a:=rng.randf_range(0.,TAU)
    var d:=h*sqrt(rng.randf())
    return Vector3(cos(a)*d,rng.randf_range(low,high),sin(a)*d)

func flash(p:Vector3,energy:float) -> void:
    if not enabled:return
    var l:=lights[next_flash]
    l.position=p
    l.omni_range=6.5*sqrt(energy)
    l.light_energy=energy*8.
    l.visible=true
    fade[next_flash]=1.
    intensity[next_flash]=energy
    next_flash=(next_flash+1)%lights.size()

func puff(kind:int,p:Vector3,v:Vector3,col:Color,size:float,life:float,growth:float,gravity:=0.,drag:=.52,stretch:=1.,angle:=-55.) -> void:
    if not enabled or particles.size()>=LIMIT:return
    var e:=Particle.new()
    e.type=kind
    e.p=p
    e.v=v
    e.color=col
    e.scale=Vector2(size,size*stretch)
    e.life=life
    e.growth=growth
    e.gravity=gravity
    e.drag=drag
    e.spin=rng.randf_range(-1.,1.)*(1.53 if kind>1 else .27)
    e.angle=rng.randf_range(-PI,PI) if angle< -50. else angle
    e.texture_seed=rng.randf()
    particles.append(e)

func bubbles(where:Vector3,pressure:float) -> void:
    if not enabled:return
    var centre:=where+randv(6.7,.06,.22)
    centre.y=sea.height(centre)+.04
    for i in 12:
        var p:=centre+randv(1.54,.0,.22)
        var v:=randv(.64,.36,2.1)*pressure
        puff(0,p,v,WHITE,rng.randf_range(.046,.18),.64,.01,4.87)
    puff(2,centre,UP*.66,MIST,.71,.64,.78)
    if rng.randf()<.21:sea.add_ring(centre,.33*pressure)

func plume(p:Vector3,scale_factor:float) -> void:
    if not enabled:return
    var s:=scale_factor
    sea.add_ring(p,minf(s,1.22))
    for j in int(62*s):
        var v:=randv(4.2*s,1.72,10.8*sqrt(s))
        puff(0,p+randv(.71*s,-.22,.28),v,WHITE,rng.randf_range(.047,.154),rng.randf_range(.46,1.21),.045,14.4,.327,rng.randf_range(1.0,2.6),.0)
    for j in int(15*s):
        puff(2,p+randv(.61*s,.0,.38),randv(3.48*s,1.59,6.18*s),MIST,rng.randf_range(.64,1.38)*s,rng.randf_range(.48,1.16),1.53*s,5.1,.77,1.4,.24)
    for i in int(14*s):
        var v:=randv(2.84,.93,4.41*s)
        puff(2,p+randv(.535,.04,.16),v,WHITE,rng.randf_range(.29,.92)*s,rng.randf_range(.41,.89),.86,5.,.66,1.96,.14)

func burst(p:Vector3,s:float,wood:bool) -> void:
    if not enabled:return
    flash(p,s*1.47)
    puff(1,p,UP,EMBER,8.27*s,.34,.78)
    puff(1,p,UP,Color(6.3,4.,1.),2.78*s,.225,1.93)
    for i in int(18*s):
        var v:=randv(4.83*s,-.52,5.68*s)
        puff(3,p+randv(.53*s,-.32,.42),v,Color.WHITE,rng.randf_range(1.36,3.83)*s,rng.randf_range(.42,.91),1.3,-1.7,2.71)
    for i in int(58*s):
        puff(0,p+randv(.55,0.,.26),randv(13.56*s,-2.,12.45*s),EMBER,rng.randf_range(.038,.109),rng.randf_range(.29,.92),.0,9.8,1.95,2.79)
    for i in int(12*s):
        puff(2,p+randv(.91*s,.08,1.18),randv(3.42*s,1.6,5.94),SOOT if i%2 else DUST,rng.randf_range(.8,2.2)*s,rng.randf_range(1.6,3.7),3.7*s,-.49,1.43)
    if wood:
        for i in int(14*s):
            if splinters.size()>=106:break
            var shard:=Shard.new()
            shard.node=TIMBER.instantiate()
            add_child(shard.node)
            shard.node.position=p+randv(.87,.0,.86)
            shard.node.scale=Vector3.ONE*rng.randf_range(.41,1.44)
            shard.v=randv(7.86*s,3.32,10.87*s)
            shard.omega=randv(9.72,-8.02,8.12)
            splinters.append(shard)

func muzzle(p:Vector3,direction:Vector3) -> void:
    if not enabled:return
    flash(p,1.48)
    # A short directional tongue of fire. Vent the slower smoke to the sides.
    for j in 6:
        var k:=float(j)/5.
        var center:=p+direction*(.12+1.41*k)
        puff(1,center,direction*(1.+3.*k),EMBER.lerp(FIRE,k),1.92-k*.91,.15-k*.047,.32)
        puff(3,center,direction*2.7,FIRE,1.13-.49*k,.123,.36)
    var side:=direction.cross(UP).normalized()
    for i in 12:
        var v:=side*(1. if i%2 else -1.)*rng.randf_range(.96,2.75)
        var at:=p+direction*.22+v*.19
        puff(2,at,v+UP*.9+direction*.49,Color(.75,.71,.64,.45),.51,.64,.91,-.76,1.9)
        puff(0,p,direction*9.1+randv(3.78,1.56,6.08),FIRE,.083,.32,.0,8.3,1.24,2.1)

func tracer(p:Vector3,dir:Vector3) -> void:
    # Sparks and smoke peel away behind the ball, leaving its silhouette clear.
    var behind:=p-dir*.64
    puff(0,behind,randv(1.,.21,2.2),EMBER,.112,.23,.0,5.,.93,1.53)
    puff(2,behind,randv(.31,.28,.97),Color(.234,.187,.134,.37),.42,.51,.75)

func wake(ship:Ship,dt:float) -> void:
    if not enabled or not ship.visible:return
    ship.foam_timer-=dt
    ship.fire_timer-=dt
    var pace:=absf(ship.speed)/Ship.MAX_SPEED
    if ship.foam_timer<=0. and pace>.12:
        ship.foam_timer=.036
        for sign_x:float in [-1.,1.]:
            for i in 4:
                var pos:=ship.position+ship.forward*rng.randf_range(3.9,5.23)+ship.right*sign_x*1.21
                pos.y=ship.model.position.y+.04
                var v:=ship.velocity*.357+ship.right*sign_x*rng.randf_range(.71,2.83)+randv(.77,1.1,3.82)*pace
                puff(0,pos,v,WHITE,rng.randf_range(.042,.114),.63,.02,9.8,.38,1.31)
            puff(2,ship.position+ship.forward*4.62+ship.right*sign_x*1.36,ship.velocity*.21+UP*pace*1.83,MIST,.46*pace,.61,.77,3.)
    if ship.hp<62 and ship.fire_timer<=0. and ship.model.position.y> -3.4:
        ship.fire_timer=.055
        var sources:Array[Vector3]=[Vector3(1.,2.,1.29),Vector3(-1.,2.46,4.65),Vector3(.013,2.12,-2.547)]
        var sites:=1+int(ship.hp<=32)+int(ship.sinking)
        for i in sites:
            var p:=ship.model.global_transform*sources[i]+randv(.33,.0,.27)
            var v:=ship.velocity*.73+Vector3(-.72,3.,.31)
            puff(3,p,v+randv(.89,.21,1.21),Color.WHITE,rng.randf_range(.71,1.19),.54,.38,0.,.61,1.61,.14)
            puff(1,p,v,FIRE,1.99,.34,.31)
            if rng.randf()<.56:
                puff(2,p+UP*.68,v*.67+Vector3(-.62,1.,.1),SOOT,.974,2.13,2.36,-.79,.65)
    if ship.sinking and ship.sinking_time<3.86 and rng.randf()<dt*4.01:
        plume(ship.position+randv(3.07,.0,.1),.85)
        if not ship.sunk_by_beast and ship.sinking_time<2.53 and rng.randf()<.52:
            burst(ship.position+randv(2.71,.4,2.74),.7,true)

# Ballistic droplets follow the same peeling wave clock as Strand's spray shader.
func shore_spray(dt:float) -> void:
    crest_clock+=dt
    if crest_clock<.041:return
    crest_clock=0.
    var t:=sea.clock
    for i in Sea.BANKS.size():
        var bank:Vector3=Sea.BANKS[i]
        for j in 9:
            var a:=(j+rng.randf())*TAU/9.
            var rad:=Vector2(cos(a),sin(a))
            var dist:=bank.z+4.41
            var x:=-dist*(rad.x*.93+rad.y*.37)+i*4.7
            var local:=t+.44*sin(.36*t)+.19*sin(.85*t)-.078*x+.25*sin(.41*x+.63*t)+.11*sin(1.22*x-.59*t)
            var launch:=fposmod(local+3.325,6.65)-3.325
            var phase:=launch-.29*sin(x*.69+t*.34)-.18*cos(x*1.47-t*.85)-.055*sin(x*3.5+t)
            if absf(phase-.22)>.36:continue
            var energy:=exp(-pow((phase-.22)/.34,2))
            var p:=Vector3(bank.x,0.,bank.y)+Vector3(rad.x,0.,rad.y)*(dist-3.28*launch)
            for k in 5:
                var v:=-Vector3(rad.x,0.,rad.y)*rng.randf_range(1.36,4.47)+randv(.85,.89,3.87)*energy
                puff(0,p+randv(.87,.32,.71),v,WHITE,rng.randf_range(.044,.094),.78,.0,9.8,.0,1.75)
            puff(2,p+UP*.45,-Vector3(rad.x,-1.,rad.y)*1.61,MIST,.41,.81,1.2,2.97)

func step(dt:float) -> void:
    if not enabled:return
    shore_spray(dt)
    for i in lights.size():
        if fade[i]<=0.:continue
        fade[i]=maxf(0.,fade[i]-dt*3.62)
        lights[i].light_energy=8.*intensity[i]*fade[i]*fade[i]
        lights[i].visible=fade[i]>0.
    for i in range(splinters.size()-1,-1,-1):
        var item:=splinters[i]
        item.age+=dt
        item.node.position+=item.v*dt
        item.v.y-=dt*12.7
        item.node.rotation+=item.omega*dt
        if item.node.position.y<-.3 or item.age>3.74:
            item.node.queue_free()
            splinters.remove_at(i)
    for i in range(particles.size()-1,-1,-1):
        var e:=particles[i]
        e.age+=dt
        if e.age>=e.life or e.p.y< -1.6:
            particles[i]=particles.back()
            particles.pop_back()
            continue
        e.v*=maxf(0.,1.-e.drag*dt)
        e.v.y-=e.gravity*dt
        e.p+=e.v*dt
        e.angle+=e.spin*dt
    pool.visible_instance_count=particles.size()
    for i in particles.size():
        var e:=particles[i]
        var u:=e.age/e.life
        var size:=e.scale+Vector2.ONE*e.growth*u
        var basis_g:=Basis.from_scale(Vector3(size.x,size.y,1.))
        pool.set_instance_transform(i,Transform3D(basis_g,e.p))
        pool.set_instance_custom_data(i,Color(u,e.angle,e.type,e.texture_seed))
        pool.set_instance_color(i,e.color)

func confetti(at:Vector3,speed:Vector3) -> void:
    if not enabled:return
    var colors:=[Color(2.4,.16,.03),Color(1.91,1.22,.025),Color(.06,.97,2.4),Color(.054,1.82,.38),Color(1.8,.046,.83)]
    for i in 64:
        var v:=randv(5.5,2.5,9.3)+speed*.31
        puff(4,at+randv(.71,.03,.61),v,colors[i%5],rng.randf_range(.078,.209),rng.randf_range(1.1,2.21),.09,7.7,.76,1.64)
    for i in 14:
        puff(1,at+randv(.83,.0,.82),randv(3.2,1.53,7.8),Color(4.,2.72,.47),.55,.94,.33,6.21)
