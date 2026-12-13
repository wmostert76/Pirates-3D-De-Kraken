extends Node3D
## Authoritative game state. Both human players and both captains use the
## same steering, cooldown, projectile, damage and Kraken rules.
const Ship:=preload("res://scripts/ship.gd")
const Sea:=preload("res://scripts/sea.gd")
const Beast:=preload("res://scripts/kraken.gd")
const Effects:=preload("res://scripts/effects.gd")
const Loot:=preload("res://scripts/loot.gd")
const Comet:=preload("res://scripts/comet.gd")
const ORBS:=[preload("res://models/orb0.glb"),preload("res://models/orb1.glb")]
const RETICLE:=preload("res://shaders/reticle.gdshader")
enum Mode {SOLO, LOCAL, WATCH}
const LEVELS:=["Landrot","Zeebonk","Zeelegende"]
var difficulty:=1
var solo_team:=0
signal sound(cue:String,where:Vector3)
signal jolt(strength:float)
signal cue(title:String,team:int)
signal salvo(team:int)
signal defeated(loser:int,monster:bool)
var sea:Sea
var fx:Effects
var ships:Array[Ship]=[]
var beast:=Beast.new()
var loot:=Loot.new()
var rng:=RandomNumberGenerator.new()
var mode:=Mode.SOLO
var elapsed:=0.
var total_shots:Array[int]=[0,0]
var total_hits:Array[int]=[0,0]
var escaped:Array[int]=[0,0]
var pending:Array[float]=[0.,0.]
var loser:=-1
var bump:=0.
var touching:=false
var ram_damage:Array[int]=[0,0]
var camera:Camera3D
var last_grip:=-1
var orbs:Array[Shot]=[]
var input_enabled:=true
var lite_test:=false

class Shot:
    var model:Node3D
    var marker:MeshInstance3D
    var owner_id:int
    var from:Vector3
    var to:Vector3
    var at:Vector3
    var age:float
    var flight:float
    var trail:Comet
    var launch_vector:Vector3
    var next_smoke:float
    var tentacle:int
    var serial:int
    var socket:Node3D
    var axis:Vector3
    var delay:=0.
    var launched:=false
    var just_emitted:=true
    var damage:=2

func prepare(water:Sea,effects:Effects) -> void:
    sea=water
    fx=effects
    ships.assign([Ship.new(),Ship.new()])
    for i in 2:
        add_child(ships[i])
        ships[i].prepare(i,water)
    add_child(loot)
    loot.prepare(sea,fx,ships)
    loot.collected.connect(_collected)
    add_child(beast)
    beast.prepare(sea)
    beast.spray.connect(fx.plume)
    beast.bubbles.connect(fx.bubbles)
    beast.sound.connect(func(tag:String,p:Vector3):sound.emit(tag,p))
    beast.freed.connect(_freed)
    beast.grabbed.connect(_grabbed)

func begin(kind:Mode,seed_number:int) -> void:
    mode=kind
    loser=-1
    elapsed=0.
    bump=0.
    touching=false
    ram_damage.fill(0)
    last_grip=-1
    rng.seed=seed_number
    clear_shots()
    loot.reset(seed_number)
    fx.clear()
    beast.reset(rng.randf_range(17.,24.))
    for i in 2:
        ships[i].controller=i if kind!=Mode.SOLO else i^solo_team
        total_hits[i]=0
        total_shots[i]=0
        escaped[i]=0
        pending[i]=0.
    ships[0].reset(Vector3(-12.2,0.,4.7),1.01)
    ships[1].reset(Vector3(12.2,0.,-4.7),-2.13)

func clear_shots() -> void:
    for s in orbs:dispose(s)
    orbs.clear()

func dispose(s:Shot) -> void:
    if is_instance_valid(s.trail):s.trail.queue_free()
    if is_instance_valid(s.model):s.model.queue_free()
    if is_instance_valid(s.marker):s.marker.queue_free()

func human(i:int) -> bool:
    return mode==Mode.LOCAL or (mode==Mode.SOLO and i==solo_team)

func team_for(controller:int) -> int:
    return controller^solo_team if mode==Mode.SOLO else controller

func fire_press(team:int) -> void:
    if human(team):pending[team]=.24

func _collected(team:int,kind:int,_value:int) -> void:
    sound.emit("plop" if kind==Loot.Kind.RUM else "kwak",ships[team].position)
    if not human(team) and kind==Loot.Kind.RUM:
        ships[team].ai_fire=minf(ships[team].ai_fire,Ship.RUM_RELOAD+.17)

func _grabbed(team:int) -> void:
    pending[team]=0.
    jolt.emit(.41)
    sound.emit("strain",ships[team].position)

func _freed(team:int) -> void:
    escaped[team]+=1
    cue.emit("Ontsnapt!",team)
    sound.emit("escape",ships[team].position)
    jolt.emit(.35)

func _collide(dt:float) -> void:
    bump-=dt
    var a:=ships[0]
    var b:=ships[1]
    if a.position.distance_squared_to(b.position)>225.:
        touching=false
        return
    # Closest pair of points on the two keel segments, padded to the hull width.
    var closest:=Geometry3D.get_closest_points_between_segments(
        a.position-a.forward*4.44,a.position+a.forward*4.41,
        b.position-b.forward*4.44,b.position+b.forward*4.41)
    var d:=closest[1]-closest[0]
    var length:=d.length()
    if length>5.1:touching=false
    if length>=4.51:return
    var direction:=d/length if length>.014 else (b.position-a.position).normalized()
    if direction.length_squared()<.2:direction=Vector3.RIGHT
    var closing:=maxf(0.,(a.velocity-b.velocity).dot(direction))
    var push:=direction*(4.54-length)
    var share:=0. if a.trapped else 1. if b.trapped else .5
    a.position-=push*share
    b.position+=push*(1.-share)
    # Register a single bow impact until the hulls have separated again.
    var fresh:=not touching
    touching=true
    var point:=(closest[0]+closest[1])*.5
    if fresh and bump<=0. and closing>1.3 and not (a.trapped or b.trapped or a.sinking or b.sinking):
        var first:=_ram_power(a,b,direction,closing)
        var second:=_ram_power(b,a,-direction,closing)
        if first>0 or second>0:
            var attacker:=0 if first>=second else 1
            var amount:=maxi(first,second)
            if first>0:
                ram_damage[0]+=mini(first,b.hp)
                b.hit(first,point-b.position)
            if second>0:
                ram_damage[1]+=mini(second,a.hp)
                a.hit(second,point-a.position)
            cue.emit("Boeg tegen boeg!" if mini(first,second)>0 else "Ramtreffer  −%d"%amount,attacker)
            sound.emit("impact",point)
            fx.burst(point+Vector3.UP*1.14,.72,true)
            jolt.emit(.66)
    if closing>0.:
        a.drift-=direction*share*closing*1.4
        b.drift+=direction*(1.-share)*closing*1.4
        a.speed*=.85
        b.speed*=.85
    if bump<=0. and closing>.42:
        var p:=(closest[0]+closest[1])*.5
        bump=1.7
        fx.plume(p,1.12)
        sound.emit("strain",p)
        jolt.emit(.24)

func _ram_power(driver:Ship,victim:Ship,normal:Vector3,closing:float) -> int:
    if victim.invulnerable>0. or driver.speed<4.3:return 0
    var square:=driver.forward.dot(normal)
    if square<.58:return 0
    var speed_factor:=inverse_lerp(4.3,Ship.MAX_SPEED,driver.speed)
    var force:=clampf(closing/driver.speed,0.,1.)*square
    return roundi(lerpf(5.,29.,speed_factor)*force)

func ask_beast(eye:Vector3,forced:=-1) -> void:
    var target:=forced
    if target<0:
        if last_grip>=0:target=1-last_grip
        elif mode==Mode.SOLO:target=solo_team if rng.randf()<.68 else 1-solo_team
        else:target=rng.randi_range(0,1)
    last_grip=target
    beast.begin(ships[target],eye)
    sound.emit("bell",ships[target].position)

func step(dt:float,eye:Vector3) -> void:
    elapsed+=dt
    for ship in ships:ship.lightweight=lite_test
    beast.step(dt,eye,rng)
    if beast.phase==Beast.Stage.DEEP and beast.delay<=0.:ask_beast(eye)
    # On the first keypress, start at the last displayed position. The
    # other ship can already have moved by the time steering finishes.
    if input_enabled and beast.phase not in [Beast.Stage.RISE,Beast.Stage.GRIP]:
        for i in 2:
            if human(i):ships[i].adjust_aim(dt,camera,ships[1-i])
    for i in 2:
        var s:=ships[i]
        if human(i):
            if input_enabled:
                s.keys(dt,mode==Mode.SOLO)
            else:s.steer(dt,0.,0.)
        else:
            s.sail_ai(dt,ships[1-i],rng)
        s.animate(dt)
    _collide(dt)
    if not (ships[0].sinking or ships[1].sinking):
        loot.step(dt,eye,beast.phase!=Beast.Stage.DEEP,lite_test)
    # Aim the selected bank throughout the approach, including during reload.
    if not lite_test:
        for i in 2:
            var ship:=ships[i]
            var point:=ship.aim_point(ships[1-i])
            if beast.is_gripping(ship):point=beast.aim()
            if not ship.aim_blocked() or ship.trapped:ship.aim_bank(point)
    for i in 2:
        if ships[0].sinking or ships[1].sinking:break
        var s:=ships[i]
        var held:=false
        if input_enabled and human(i):
            held=Input.is_physical_key_pressed(Ship.INPUT[s.controller][4])
            if s.controller==1:held=held or Input.is_physical_key_pressed(KEY_KP_ENTER)
        if human(i):
            # During a grapple the pirate must deliberately fire again.
            if pending[i]>0. or (held and not s.trapped):launch(i)
            pending[i]=maxf(0.,pending[i]-dt)
        else:
            s.ai_fire-=dt
            if s.ai_fire<=0. and launch(i):
                s.ai_fire=rng.randf_range(1.86,4.27) if s.trapped else s.reload_span+rng.randf_range(.04,.67)
                if mode==Mode.SOLO and not s.trapped:
                    s.ai_fire=maxf(s.reload_span,s.ai_fire+[.46,0.,-.25][difficulty])
        fx.wake(s,dt)
    if not (ships[0].sinking or ships[1].sinking):_advance_shots(dt)
    if ships[0].sinking or ships[1].sinking:
        loser=0 if ships[0].sinking else 1
        if ships[0].sinking and ships[1].sinking:loser=2
        var fallen:=ships[mini(loser,1)]
        if beast.phase!=Beast.Stage.DRAG:beast.abort()
        clear_shots()
        loot.clear()
        sound.emit("wreck",fallen.position)
        jolt.emit(.77)
        defeated.emit(loser,fallen.sunk_by_beast)

func finale(dt:float,eye:Vector3) -> void:
    beast.step(dt,eye,rng)
    for s in ships:
        s.speed=move_toward(s.speed,0.,dt*2.)
        if not s.sinking:s.steer(dt,.42,0.)
        s.animate(dt)
        fx.wake(s,dt)

func update_water(dt:float) -> void:
    var a:=ships[0]
    var b:=ships[1]
    var wakes:=Vector4(absf(a.speed)/Ship.MAX_SPEED,absf(b.speed)/Ship.MAX_SPEED,
        1.-smoothstep(.72,2.1,a.sinking_time),1.-smoothstep(.72,2.1,b.sinking_time))
    sea.step(dt,a.frame(),b.frame(),wakes)
    fx.step(dt)

func flight_time(s:Ship,point:Vector3) -> float:
    return clampf(.54+.027*s.position.distance_to(point),.78,2.25)

func landing(s:Ship,point:Vector3,socket:Node3D) -> Vector3:
    var direction:=(point-s.position).normalized()
    var across:=direction.cross(Vector3.UP)
    var mount:Node3D=socket.get_parent()
    var base:Transform3D=s.mount_rest[mount]
    var anchor:Vector3=s.model.to_global(base.origin)
    var side:=clampf((anchor-s.position).dot(across)*.55,-2.36,2.36)
    return point+across*side

func launch(i:int) -> bool:
    var s:=ships[i]
    var foe:=ships[1-i]
    if s.sinking or foe.sinking or s.cooldown>0.:return false
    var special:=beast.is_gripping(s)
    if (s.trapped or foe.trapped or s.aim_blocked()) and not special:return false
    var target:=s.aim_point(foe)
    if special:
        target=beast.aim()
        s.cooldown=Ship.ESCAPE_RELOAD
    else:
        if not human(i):
            var distance:=s.position.distance_to(foe.position)
            var error:=1.42+distance*.062
            if mode==Mode.SOLO:error*=[1.54,1.,.75][difficulty]
            target=foe.position+foe.velocity*flight_time(s,foe.position)*.86
            target+=Vector3(rng.randf_range(-error,error),0.,rng.randf_range(-error,error))
            target=target.limit_length(Ship.LIMIT+2.)
        s.cooldown=Ship.RUM_RELOAD if s.rum_left>0. else Ship.RELOAD
        if not human(1-i) and rng.randf()<(.47 if mode==Mode.WATCH else .37):
            foe.ai_turn=-1. if rng.randf()<.5 else 1.
            foe.ai_evade=rng.randf_range(.61,1.61)
    s.reload_span=s.cooldown
    s.crew.wave_time=.63
    var ports:=s.muzzles(target)
    if special:
        # Pick the closest mouth to the marked arm on the grabbed side.
        var closest:Node3D=ports[0]
        for socket in ports:
            if socket.global_position.distance_squared_to(target)<closest.global_position.distance_squared_to(target):
                closest=socket
        ports=[closest]
    for index in ports.size():
        var orb:=Shot.new()
        orb.owner_id=i
        orb.tentacle=beast.weak_index() if special else -1
        orb.serial=beast.round_id
        orb.socket=ports[index]
        orb.to=target if special else landing(s,target,orb.socket)
        orb.flight=.53 if special else flight_time(s,target)
        orb.damage=3 if ports.size()==2 else 2
        orb.delay=.083*index
        orbs.append(orb)
        s.point_port(orb.socket,orb.to,false)
        if index==0:_emit_shot(orb)
    if not special:s.alternate=(s.alternate+1)%3
    pending[i]=0.
    jolt.emit(.13)
    salvo.emit(i)
    s.heel=-signf((target-s.position).dot(s.right))*.061
    return true

func _emit_shot(orb:Shot) -> void:
    # Sample the actual port pose on its own firing tick, after ship movement.
    ships[orb.owner_id].point_port(orb.socket,orb.to,true)
    orb.launched=true
    orb.from=orb.socket.global_position
    orb.axis=orb.socket.global_basis.y.normalized()
    orb.at=orb.from
    var span:=orb.from.distance_to(orb.to)
    orb.launch_vector=orb.axis*span*1.62
    if orb.tentacle<0:total_shots[orb.owner_id]+=1
    if not lite_test:
        orb.model=ORBS[orb.owner_id].instantiate()
        add_child(orb.model)
        # Keep the dark painted shell against the flash even if the importer
        # deduplicated the material of this single-colour surface.
        var body:MeshInstance3D=orb.model.get_node("Orb")
        for surface in body.mesh.get_surface_count():
            var pigment:StandardMaterial3D=body.mesh.surface_get_material(surface)
            if not pigment.vertex_color_use_as_albedo:pigment.vertex_color_use_as_albedo=true
        orb.model.position=orb.from
        orb.model.scale=Vector3.ONE*.44
        orb.trail=Comet.new()
        add_child(orb.trail)
        orb.trail.trace(orb.from,.21)
        if orb.tentacle<0:
            var marker:=MeshInstance3D.new()
            var disk:=PlaneMesh.new()
            disk.size=Vector2(4.15,4.15)
            var glint:=ShaderMaterial.new()
            glint.shader=RETICLE
            glint.set_shader_parameter("tint",Ship.TINT[orb.owner_id])
            disk.material=glint
            marker.mesh=disk
            marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            add_child(marker)
            orb.marker=marker
            marker.position=orb.to+Vector3.UP*.49
    fx.muzzle(orb.from,orb.axis)
    sound.emit("shot",orb.from)

func _advance_shots(dt:float) -> void:
    for i in range(orbs.size()-1,-1,-1):
        var shot:=orbs[i]
        if not shot.launched:
            shot.delay-=dt
            if shot.delay>0.:
                ships[shot.owner_id].point_port(shot.socket,shot.to,false)
                continue
            if ships[0].trapped or ships[1].trapped:
                orbs.remove_at(i)
                continue
            _emit_shot(shot)
        # Present the lip pose for one simulation tick for every port, including
        # the first one (which is fired immediately in launch()).
        if shot.just_emitted:
            shot.just_emitted=false
            continue
        shot.age+=dt
        var u:=minf(1.,shot.age/shot.flight)
        if shot.tentacle>=0:shot.to=beast.aim_at(shot.tentacle)
        # Start straight along the animated port. Join a low cubic arc with
        # the same tangent instead of cross-fading to a different flight path.
        var exit_u:=minf(.12,.066/shot.flight)
        if u<=exit_u:
            shot.at=shot.from+shot.launch_vector*u
        else:
            var exit_point:=shot.from+shot.launch_vector*exit_u
            var lead:=exit_point+shot.launch_vector*((1.-exit_u)/3.)
            var crest:=exit_point.lerp(shot.to,.69)+Vector3.UP*minf(3.1,shot.from.distance_to(shot.to)*.118)
            shot.at=exit_point.bezier_interpolate(lead,crest,shot.to,(u-exit_u)/(1.-exit_u))
        if is_instance_valid(shot.model):
            shot.model.position=shot.at
            shot.model.rotation=Vector3(shot.age*3.47,shot.age*5.,shot.age*4.49)
            var scale_factor:=.44+.81*smoothstep(.22,2.84,shot.at.distance_to(shot.from))+.14*sin(u*PI)
            shot.model.scale=Vector3.ONE*scale_factor
            shot.trail.trace(shot.at,.42*scale_factor)
            shot.next_smoke-=dt
            if shot.next_smoke<=0.:
                fx.tracer(shot.at,shot.axis)
                shot.next_smoke=.034
            if is_instance_valid(shot.marker):
                shot.marker.position.y=sea.height(shot.to)+.29
                shot.marker.scale=Vector3.ONE*(1.16-u*.38)
                shot.marker.mesh.material.set_shader_parameter("time",elapsed)
        if u>=1.:
            _impact(shot)
            dispose(shot)
            orbs.remove_at(i)

func _impact(shot:Shot) -> void:
    var p:=shot.to
    var target:=ships[1-shot.owner_id]
    if shot.tentacle>=0:
        if beast.hit_tentacle(shot.tentacle,shot.serial):
            fx.burst(p,.79,false)
            jolt.emit(.29)
        return
    var hit:=target.closest(p)
    var miss:=p.distance_to(hit)
    if miss<=4.32 and not target.trapped and target.invulnerable<=0. and not target.sinking:
        var direct:=miss<2.64
        var location:=hit.lerp(p,.5)+Vector3.UP*(1.39 if direct else .51)
        target.hit(shot.damage if direct else 1,p-target.position)
        total_hits[shot.owner_id]+=1
        fx.burst(location,1.62 if target.sinking else .82 if direct else .57,true)
        if not direct:fx.plume(p,.77)
        sea.add_ring(p,.86)
        sound.emit("impact",location)
        jolt.emit(.48 if direct else .28)
    else:
        fx.plume(p,1.06)
        sound.emit("splash",p)
