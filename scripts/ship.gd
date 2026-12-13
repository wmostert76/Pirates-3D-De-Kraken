extends Node3D
## Horizontal navigation stays independent from visible heave, pitch and damage.
const FLEET := [preload("res://models/dragon.glb"),preload("res://models/storm.glb")]
const CLOTH := preload("res://shaders/cloth.gdshader")
const Sea := preload("res://scripts/sea.gd")
const FULL := 100
const RELOAD := 2.15
const ESCAPE_RELOAD := 1.33
const MAX_SPEED := 8.6
const LIMIT := 34.
const TITLE: Array[String] = ["Rode Draak","Blauwe Storm"]
const TINT: Array[Color] = [Color("ff5245"),Color("3ab8ff")]
const INPUT := [[KEY_W,KEY_X,KEY_Q,KEY_E,KEY_SPACE],[KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_ENTER]]
const AIM := [[KEY_A,KEY_D,KEY_S,KEY_F],[KEY_J,KEY_L,KEY_K,KEY_I]]
const BANK_NAMES := {"R":"Stuurboord", "L":"Bakboord", "Bow":"Boeg", "Aft":"Achtersteven"}
var ports:Dictionary={}
var mount_rest:Dictionary={}
var kickback:Dictionary={}
var aimed:Array[Node3D]=[]
var correction:=Vector3.ZERO
var aim_hold:=0.
var aim_focus:=0.
var alternate:=0
var thrust_time:=0.
var team:int
var model:Node3D
var sea:Sea
var sails:Array[ShaderMaterial]=[]
var hp:=FULL
var heading:=0.
var rudder:=0.
var speed:=0.
var drift:=Vector3.ZERO
var cooldown:=0.
var struck:=0.
var heel:=0.
var pull:=0.
var trapped:=false
var sinking:=false
var sinking_time:=0.
var sunk_by_beast:=false
var fire_timer:=0.
var foam_timer:=0.
var flip:=1.
var invulnerable:=0.
var ai_timer:=0.
var ai_fire:=0.
var ai_desired:=0.
var ai_side:=1.
var ai_sail:=0.
var ai_evade:=0.
var ai_turn:=0.
var sway:=0.
var forward:Vector3:
    get:return Vector3(sin(heading),0.,-cos(heading))
var right:Vector3:
    get:return Vector3(cos(heading),0.,sin(heading))
var velocity:Vector3:
    get:return forward*speed+drift

func prepare(which:int, water:Sea) -> void:
    team=which
    sea=water
    model=FLEET[team].instantiate()
    add_child(model)
    # Keep the exported Blender empties attached to the rocking hull.
    for bank:String in BANK_NAMES:
        var sockets:Array[Node3D]=[]
        for n in (9 if bank in ["L","R"] else 2):
            var id:="%s_%d"%[bank,n]
            var mount:Node3D=model.get_node("Mount_"+id)
            mount_rest[mount]=mount.transform
            sockets.append(mount.get_node("Port_"+id))
        ports[bank]=sockets
    var fabrics:Dictionary={}
    for part in model.get_children():
        if not part is MeshInstance3D:continue
        part.layers=2
        for i in part.mesh.get_surface_count():
            var mat:StandardMaterial3D=part.mesh.surface_get_material(i)
            if not mat.resource_name.begins_with("Sail"):continue
            if not fabrics.has(mat):
                var fabric:=ShaderMaterial.new()
                fabric.shader=CLOTH
                fabric.set_shader_parameter("canvas_tex",mat.albedo_texture)
                fabric.set_shader_parameter("banner",1. if mat.resource_name=="SailBanner" else 0.)
                fabric.set_shader_parameter("seed",team*4.31+fabrics.size()*.8)
                fabrics[mat]=fabric
                sails.append(fabric)
                sea.cloth.append(fabric)
            part.set_surface_override_material(i,fabrics[mat])

func reset(p:Vector3,angle:float) -> void:
    position=p
    heading=angle
    rotation=Vector3(0,-heading,0)
    speed=0.
    thrust_time=0.
    alternate=0
    recenter()
    hp=FULL
    trapped=false
    sinking=false
    sinking_time=0.
    sunk_by_beast=false
    fire_timer=0.
    foam_timer=0.
    rudder=0.
    drift=Vector3.ZERO
    cooldown=0.
    struck=0.
    heel=0.
    pull=0.
    invulnerable=0.
    ai_timer=0.
    ai_fire=.82+team*.35
    ai_side=1. if team==0 else -1.
    ai_evade=0.
    sway=0.
    model.transform=Transform3D.IDENTITY
    kickback.clear()
    aimed=[]  # Bow and aft may reference a permanent port list.
    for part in model.get_children():
        if part is MeshInstance3D:part.transform=mount_rest.get(part,Transform3D.IDENTITY)
    for sail in sails:sail.set_shader_parameter("damage",0.)
    visible=true

func steer(dt:float, turn:float, throttle:float) -> void:
    if sinking or trapped:
        thrust_time=0.
        speed=move_toward(speed,0.,dt*19.)
        rudder=move_toward(rudder,0.,dt*5.)
        return
    var prev:=speed
    # Sails fill progressively. Releasing the controls holds the chosen pace.
    thrust_time=move_toward(thrust_time,1. if throttle>0. else 0.,dt*(.76 if throttle>0. else 1.65))
    var accel:=lerpf(.44,1.74,smoothstep(0.,1.,thrust_time))
    if throttle<0.:accel=3.12 if speed>0. else .87
    if speed<0. and throttle>0.:accel=2.15
    speed=clampf(speed+dt*throttle*accel,-2.55,MAX_SPEED)
    if throttle==0. and absf(speed)<.36:speed=0.
    if signf(speed)!=signf(prev) and throttle<0. and prev>0.:speed=0.
    var distance:=position.length()
    if distance>LIMIT-4.:
        var radial:=position.normalized()
        var outward:=forward.dot(radial)
        if outward*speed>0.:
            var towards:=right.dot(-radial)
            var force:=smoothstep(LIMIT-4.,LIMIT,distance)
            var away_turn:=signf(towards) if absf(towards)>.07 else signf(turn) if absf(turn)>.1 else 1.
            turn=lerpf(turn,away_turn,force)
            speed=move_toward(speed,0.,force*dt*6.4)
            drift-=radial*force*dt*10.
    rudder=move_toward(rudder,turn,dt*4.7)
    heading=wrapf(heading+rudder*dt*(.69+.38*minf(1.,absf(speed)*.233)),-PI,PI)
    rotation.y=-heading
    position+=velocity*dt
    drift*=exp(-dt*2.7)
    position=position.limit_length(LIMIT)

func recenter() -> void:
    correction=Vector3.ZERO
    aim_hold=0.
    aim_focus=0.

func adjust_aim(dt:float,screen_right:Vector3) -> void:
    var k:Array=AIM[team]
    var stick:=Vector2(float(Input.is_physical_key_pressed(k[1]))-float(Input.is_physical_key_pressed(k[0])),
        float(Input.is_physical_key_pressed(k[3]))-float(Input.is_physical_key_pressed(k[2])))
    if stick==Vector2.ZERO:
        aim_hold=0.
        aim_focus=maxf(0.,aim_focus-dt)
        return
    aim_hold+=dt
    aim_focus=1.35
    var screen_up:=Vector3.UP.cross(screen_right)
    var direction:=screen_right*stick.x+screen_up*stick.y
    var rate:=lerpf(6.,19.,smoothstep(.06,.45,aim_hold))
    correction=(correction+direction.normalized()*rate*dt).limit_length(22.)

func aim_point(foe:Node3D) -> Vector3:
    var p:Vector3=(foe.position+correction).limit_length(LIMIT+2.)
    var relative:=p-position
    # Keep the cursor out of our own hull in close quarters.
    if relative.length()<.05:relative=(foe.position-position).normalized()
    var minimum:=5. if battery(position+relative) in ["L","R"] else 7.5
    if relative.length()<minimum:relative=relative.normalized()*minimum
    return position+relative

func battery(point:Vector3) -> String:
    var d:=point-position
    if absf(d.dot(right))>=absf(d.dot(forward))*.78:
        return "R" if d.dot(right)>0. else "L"
    return "Bow" if d.dot(forward)>0. else "Aft"

func muzzles(point:Vector3) -> Array[Node3D]:
    var row:Array[Node3D]=ports[battery(point)]
    if row.size()==2:return row
    # Cycle through all nine ports on a flank.
    return [row[alternate],row[alternate+3],row[alternate+6]]

func aim_bank(point:Vector3) -> void:
    var next:=muzzles(point)
    for port in aimed:
        if port not in next:
            var mount:=port.get_parent_node_3d()
            if not kickback.has(mount):mount.transform=mount_rest[mount]
    for port in next:point_port(port,point,false)
    aimed=next

func point_port(socket:Node3D,destination:Vector3,firing:bool) -> void:
    var mount:Node3D=socket.get_parent()
    if not firing and kickback.has(mount):return
    var rest:Transform3D=mount_rest[mount]
    var offset:=model.to_local(destination)-rest.origin
    var range_flat:=Vector2(offset.x,offset.z).length()
    # Pose the animated prop before sampling the exit. Stay on the outside
    # of the hull even when a tentacle has wrapped around the rail.
    offset.y=maxf(.21*range_flat,.31*range_flat+offset.y)
    var axis:=offset.normalized()
    var turn:=rest.basis.y.angle_to(axis)
    if turn>1.10:axis=rest.basis.y.slerp(axis,1.10/turn).normalized()
    var pose:=Basis(Quaternion(rest.basis.y,axis))*rest.basis
    mount.transform=Transform3D(pose,rest.origin)
    if firing:kickback[mount]=0.

func _recoil(dt:float) -> void:
    for mount:Node3D in kickback.keys():
        var t:float=kickback[mount]+dt
        var slide:=smoothstep(0.,.068,t)*(1.-smoothstep(.10,.48,t))
        var rest:Transform3D=mount_rest[mount]
        mount.position=rest.origin-mount.basis.y*(.38*slide)
        if t>=.48:
            kickback.erase(mount)
            mount.transform=rest
        else:kickback[mount]=t

func keys(dt:float) -> void:
    var k:Array=INPUT[team]
    var thrust:=float(Input.is_physical_key_pressed(k[0]))-float(Input.is_physical_key_pressed(k[1]))
    var turn:=float(Input.is_physical_key_pressed(k[3]))-float(Input.is_physical_key_pressed(k[2]))
    steer(dt,turn,thrust)

func sail_ai(dt:float, enemy:Node3D, rng:RandomNumberGenerator) -> void:
    ai_timer-=dt
    ai_evade-=dt
    if ai_timer<=0.:
        ai_timer=rng.randf_range(.41,1.12)
        var toward:Vector3=enemy.position-position
        var distance:=toward.length()
        var bearing:=atan2(toward.x,-toward.z)
        if rng.randf()<.095:ai_side*=-1.
        # Close up at range, then turn across the other ship and vary the tack.
        var flank:=lerpf(2.12,.52,smoothstep(9.,34.,distance))
        ai_desired=bearing+ai_side*flank+rng.randf_range(-.29,.29)
        ai_sail=rng.randf_range(4.5,8.35)
        if distance<12.:
            ai_desired=bearing+PI-ai_side*.75
        if position.length()>23.5:
            ai_desired=atan2(-position.x,position.z)+ai_side*.35
        if enemy.trapped:
            # Stay with the action but leave room for the eight arms.
            ai_desired=bearing+ai_side*lerpf(2.4,.15,smoothstep(12.,24.,distance))
            ai_sail=lerpf(3.21,MAX_SPEED,smoothstep(15.,25.,distance))
            if position.length()>28.:ai_desired=atan2(-position.x,position.z)
    var delta_angle:=angle_difference(heading,ai_desired)
    var wheel:=clampf(delta_angle*1.55,-1.,1.)
    if ai_evade>0. and position.length()<27.:wheel=ai_turn
    steer(dt,wheel,clampf(ai_sail-speed,-1.,1.))

func closest(p:Vector3) -> Vector3:
    return position+forward*clampf((p-position).dot(forward),-4.47,4.52)

func frame() -> Vector4:
    var f:=forward
    return Vector4(position.x,position.z,f.x,f.z)

func hit(points:int,offset:Vector3) -> void:
    if sinking or invulnerable>0.:return
    hp=maxi(0,hp-points)
    struck=1.
    flip=-1. if offset.dot(right)>0. else 1.
    heel=flip*.19
    drift-=offset.normalized()*1.7
    drift.y=0.
    var damage:=clampf((76.-hp)/69.,0.,1.)
    for sail in sails:sail.set_shader_parameter("damage",damage)
    if hp<=0:sink(false)

func sink(by_beast:bool) -> void:
    hp=0
    sunk_by_beast=by_beast
    sinking=true
    sinking_time=0.
    trapped=false

func animate(dt:float) -> void:
    if not kickback.is_empty():_recoil(dt)
    cooldown=maxf(0.,cooldown-dt)
    invulnerable=maxf(0.,invulnerable-dt)
    struck=maxf(0.,struck-dt*1.92)
    heel=move_toward(heel,0.,dt*.27)
    var f:=forward
    var r:=right
    var bow:=sea.height(position+f*4.4)
    var aft:=sea.height(position-f*4.4)
    var port:=sea.height(position-r*1.79)
    var stbd:=sea.height(position+r*1.79)
    var heave:=(bow+aft+port+stbd+sea.height(position)*2.)/6.
    var pitch:=atan2(bow-aft,8.8)
    var roll:=atan2(stbd-port,3.58)
    var t:=sea.clock+team*11.1
    var level:=clampf(1.-float(hp)*.01,0.,1.)
    var low:=smoothstep(.72,1.,level)
    sway=lerpf(sway,-rudder*speed*.013,1.-exp(-dt*3.1))
    roll+=sin(t*1.74)*.036+sway+heel*cos(struck*9.5)+low*.135
    pitch+=.013*sin(t*1.21)-.04*low
    heave-=.225*low
    if trapped:
        heave-=pull*1.46
        roll+=.13*sin(t*5.2)+pull*.23
        pitch+=.13*pull*cos(t*4.08)
    if sinking:
        sinking_time+=dt
        var v:=smoothstep(0.,4.6,sinking_time)
        heave-=v*13.+pull*1.45
        pitch+=.41*v
        roll+=flip*v*1.52
        if sinking_time>4.65:visible=false
    var k:=1.-exp(-dt*6.45)
    model.position.y=lerpf(model.position.y,heave,k)
    model.rotation.x=lerpf(model.rotation.x,pitch,k)
    model.rotation.z=lerpf(model.rotation.z,roll,k)
    # The mizzen breaks off first. Other spars tilt as the ship founders.
    if hp<=36:
        var bend:=smoothstep(37.,9.,float(hp))
        model.get_node("Mizzen").rotation.z=lerpf(model.get_node("Mizzen").rotation.z,.404*bend,k)
        if sinking:
            model.get_node("Foremast").rotation.z=flip*smoothstep(.35,2.38,sinking_time)*1.24
            model.get_node("Mainmast").rotation.z=-flip*smoothstep(.79,3.45,sinking_time)*1.18
            model.get_node("Mizzen").position.y=-smoothstep(.42,2.55,sinking_time)*4.
