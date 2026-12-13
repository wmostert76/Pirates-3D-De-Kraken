extends Node3D
## The 8x16 skinned Blender bones are bent along live curves, with +Y along
## each segment and -Z on its sucker side. The hull stays free of bone physics.
const MODEL:=preload("res://models/kraken.glb")
const Sea:=preload("res://scripts/sea.gd")
const Ship:=preload("res://scripts/ship.gd")
enum Stage {DEEP, SHADOW, RISE, GRIP, RETREAT, DRAG}
const HOLD:=8.0
const APPROACH:=3.6
const SURFACE:=1.86
const ORDER:=[0,3,6]
const JOINTS:=16
signal sound(cue:String,where:Vector3)
signal spray(where:Vector3,amount:float)
signal freed(team:int)
signal grabbed(team:int)
var phase:=Stage.DEEP
var timer:=0.
var delay:=38.
var victim:Ship
var sea:Sea
var head:Node3D
var skeleton:Skeleton3D
var actor:Node3D
var hits:=0
var recoil: Array[float]=[]
var contacts: Array[Vector4]=[]
var weak_points: Array[Vector3]=[]
var shadow_start:=Vector3.ZERO
var head_dir:=Vector3.BACK
var spread:=0.
var head_side:=1.0
var head_offset:=Vector3.ZERO
var encounter_time:=0.
var spout_clock:=0.
signal bubbles(where:Vector3,pressure:float)
var pose_time:=0.
var round_id:=0
var last_target:=-1
var strength:=0.
var strength_when_leaving:=1.
var watched:=false

func prepare(water:Sea) -> void:
    sea=water
    actor=MODEL.instantiate()
    add_child(actor)
    head=actor.get_node("Crown")
    skeleton=actor.get_node("EightArms/Skeleton3D")
    var mesh:MeshInstance3D=skeleton.get_node("Coils")
    mesh.custom_aabb=AABB(Vector3(-20.,-22.,-20.),Vector3(40.,46.,40.))
    recoil.resize(8)
    contacts.resize(8)
    weak_points.resize(8)
    reset(40.)

func reset(cool:float) -> void:
    if is_instance_valid(victim):
        victim.trapped=false
        victim.pull=0.
    victim=null
    phase=Stage.DEEP
    visible=false
    timer=0.
    delay=cool
    hits=0
    strength=0.
    round_id+=1
    recoil.fill(0.)
    sea.set_beast(Vector4(200.,200.,0.,0.),Vector3.ZERO,[])

func begin(target:Ship, eye:Vector3) -> void:
    victim=target
    round_id+=1
    hits=0
    last_target=target.team
    timer=0.
    encounter_time=0.
    spout_clock=.0
    phase=Stage.SHADOW
    visible=false
    head_dir=(target.position-eye)*Vector3(1.,0.,1.)
    if head_dir.length()<.1:head_dir=Vector3.FORWARD
    head_dir=head_dir.normalized()
    shadow_start=target.position+head_dir*22.
    position=shadow_start
    recoil.fill(0.)
    strength=0.
    sound.emit("growl",target.position)

func enter_rise(eye:Vector3) -> void:
    phase=Stage.RISE
    timer=0.
    visible=true
    victim.trapped=true
    victim.recenter()
    victim.pull=0.
    victim.drift=Vector3.ZERO
    victim.speed=0.
    victim.rudder=0.
    head_dir=((victim.position-eye)*Vector3(1.,0.,1.)).normalized()
    var lateral:=head_dir.cross(Vector3.UP)
    head_side=-1. if victim.position.dot(lateral)>0 else 1.
    # Choose the clearer side of the hull and keep the head off dry land.
    var best:=-INF
    for side:float in [-1.,1.]:
        var aim_dir:=(head_dir*.53+lateral*side*.89).normalized()
        var at:=victim.position+aim_dir*9.88
        var distance:=20.
        for beach:Vector3 in Sea.BANKS:
            distance=minf(distance,Vector2(at.x-beach.x,at.z-beach.y).length()-beach.z)
        var score:=minf(8.,distance)+1.66*absf(aim_dir.dot(victim.right))-.06*at.length()
        if score>best:
            head_side=side
            best=score
    head_offset=(head_dir*.53+lateral*head_side*.89).normalized()
    position=victim.position
    spread=victim.heading
    sound.emit("surge",position)
    spray.emit(position+head_offset*9.5,2.1)

func enter_grip() -> void:
    phase=Stage.GRIP
    timer=0.
    victim.cooldown=0.
    victim.ai_fire=.57
    grabbed.emit(victim.team)
    sound.emit("growl",position)
    spray.emit(position,1.5)

func abort() -> void:
    if phase==Stage.DEEP or phase==Stage.RETREAT or phase==Stage.DRAG:return
    victim.trapped=false
    victim.pull=0.
    strength_when_leaving=strength
    phase=Stage.RETREAT
    timer=0.

func is_gripping(ship:Ship) -> bool:
    return phase==Stage.GRIP and victim==ship

func weak_index() -> int:
    return ORDER[mini(hits,2)]

func aim() -> Vector3:
    return position+weak_points[weak_index()]

func hit_tentacle(which:int,serial:int) -> bool:
    if serial!=round_id or phase!=Stage.GRIP or which!=weak_index():return false
    recoil[which]=1.
    hits+=1
    sound.emit("screech",aim_at(which))
    if hits>=3:
        victim.cooldown=.64
        victim.invulnerable=2.3
        victim.speed=5.
        victim.drift=-head_dir*2.83
        freed.emit(victim.team)
        abort()
    return true

func aim_at(which:int) -> Vector3:
    return position+weak_points[which]

func step(dt:float, eye:Vector3, rng:RandomNumberGenerator) -> void:
    pose_time+=dt
    if phase==Stage.DEEP:
        delay-=dt
        return
    timer+=dt
    encounter_time+=dt
    spout_clock-=dt
    if spout_clock<=0.:
        bubbles.emit(position,.34+strength if phase!=Stage.SHADOW else minf(1.,timer*.52))
        spout_clock=.06
    if phase==Stage.SHADOW:
        position=shadow_start.lerp(victim.position,smoothstep(.0,APPROACH,timer))
        var d:=smoothstep(0.,2.2,timer)
        sea.set_beast(Vector4(position.x,position.z,d,1.),position,[])
        if timer>=APPROACH:enter_rise(eye)
        else:return
    var sink:=0.
    if phase==Stage.RISE:
        strength=smoothstep(.0,SURFACE,timer)
        if timer>=SURFACE:enter_grip()
    if phase==Stage.GRIP:
        strength=1.
        victim.pull=pow(clampf(timer/HOLD,.0,1.),1.56)
        sink=victim.pull
        if timer>=HOLD:
            victim.sink(true)
            phase=Stage.DRAG
            timer=0.
            sound.emit("surge",position)
    if phase==Stage.RETREAT or phase==Stage.DRAG:
        var drag:=phase==Stage.DRAG
        strength=(1.-smoothstep(.24,3.55 if drag else 2.45,timer))*(1. if drag else strength_when_leaving)
        sink=1. if drag else 0.
        if timer>=(3.66 if drag else 2.5):
            reset(maxf(10.,rng.randf_range(26.,39.)-encounter_time))
            return
    for i in 8:
        recoil[i]=maxf(0.,recoil[i]-dt*.93)
    pose(strength,sink,dt)

func pose(amount:float,sink:float,dt:float) -> void:
    var now:=pose_time
    var crown:=head_offset*(9.88+.39*sin(now*1.95))
    crown.y=lerpf(-11.8,.25 if watched else 1.08,amount)+.39*sin(now*2.46)-sink*.75
    if watched:crown.y-=.91
    head.layers=2 if amount>.97 else 1
    head.position=crown
    head.rotation=Vector3(.158+.062*sin(now*2.),atan2(head_dir.x,head_dir.z)-head_side*.40,.089*cos(now*1.78))
    var body_height:=1.+.041*sin(now*3.1)
    head.scale=Vector3(1.19/body_height,1.16*body_height,1.19/body_height)
    if not watched:head.scale*=1.14
    var world_head:=position+crown
    var right:=Vector3(cos(spread),0.,sin(spread))
    var forward:=Vector3(sin(spread),0.,-cos(spread))
    # Pick up the hull in three places, all other arms move independently.
    var sites:=[Vector2(3.84,.93),Vector2(6.65,4.81),Vector2(1.36,8.17),Vector2(-3.95,2.76),
        Vector2(-7.48,-1.34),Vector2(-5.41,-5.7),Vector2(3.62,-3.28),Vector2(5.82,-6.27)]
    for i in 8:
        var site:Vector2=sites[i]
        var offset:=right*site.x+forward*site.y
        var tether:=i in ORDER
        var out:=right*signf(site.x) if tether else offset.normalized()
        if not tether and offset.distance_to(crown*Vector3(1,0,1))<5.7:
            # Frame the face instead of growing a limb right through an eye.
            var sign_side:=signf(head_offset.cross(offset).y)
            if sign_side==0.:sign_side=1.
            out=head_offset.rotated(Vector3.UP,sign_side*.71)
            offset=out*12.32
        var across:=Vector3.UP.cross(out)
        var phase_offset:=i*1.48
        var swing:=sin(now*1.81+phase_offset)
        var released:=tether and hits>ORDER.find(i)
        var lash:=smoothstep(.03,.91,amount) if tether else .0
        if released:lash=0.
        var emerge:=smoothstep(.122*(i%4),.84+.045*(i%4),amount)
        var back:=recoil[i]
        var down:=-12.5*(1.-emerge)-sink*(1.97 if tether else .56)
        if released:down-=6.9*(1.-back)
        if watched:
            var lateral:=head_dir.cross(Vector3.UP)
            if i in [2,5]:
                var sign_side:=1. if i==2 else -1.
                out=lateral*sign_side
                across=head_dir
                offset=out*4.6-head_dir*.78
            else:
                down-=15.
        offset+=out*(1.38*(1.-lash)+1.85*back)
        var points:=coil_path(offset+Vector3.UP*down,out,across,tether,i,lash,swing,back)
        weak_points[i]=points[9]
        var base_point:=Vector3(0.,-10.,0.)
        var parent_basis:=Basis.IDENTITY
        var last:=Vector3.ZERO
        var side:=across
        for j in JOINTS:
            var p:=points[j]
            var v:=points[j+1]-p
            var tangent:=v.normalized()
            side=(side-tangent*side.dot(tangent)).normalized()
            var basis_world:=Basis(side,tangent,side.cross(tangent))
            var inv:=parent_basis.transposed()
            var idx:=i*JOINTS+j
            skeleton.set_bone_pose_position(idx,inv*(p-last))
            skeleton.set_bone_pose_rotation(idx,(inv*basis_world).get_rotation_quaternion())
            parent_basis=basis_world
            last=p
            if p.y<=0. and points[j+1].y>0.:
                base_point=p.lerp(points[j+1],-p.y/v.y)
        var wet:=1. if base_point.y>=-.2 else 0.
        if wet>.5 and contacts[i].z<.5 and dt>0.:
            spray.emit(position+base_point,1.12)
        contacts[i]=Vector4(position.x+base_point.x,position.z+base_point.z,wet,.85 if i%2==0 else .7)
    var current:=amount if phase!=Stage.RISE else 1.
    var below:=(1.-amount) if phase==Stage.RISE else 0.
    sea.set_beast(Vector4(position.x,position.z,current,below),world_head,contacts)

# Cubic splines through hand-shaped profiles. Sample by arc length so even the
# small tips bend progressively rather than collapsing onto the same joint.
func coil_path(origin:Vector3,out:Vector3,side:Vector3,tether:bool,i:int,lash:float,swing:float,back:float) -> PackedVector3Array:
    var knots:PackedVector3Array
    var u:=pose_time*1.5+float(i)*1.375
    var wave:=cos(u)
    var side_tip:=sin(u*.76)*.91
    if tether:
        knots=PackedVector3Array([
            Vector3(.2,-4.2,0),Vector3(-.72,-1.7,-.32),
            Vector3(-.54,.36,.15),Vector3(.32+back*1.3,2.38,.33*wave),
            Vector3(.17+back,4.52+.46*swing,.56*wave),Vector3(-1.41,5.51+.29*swing-.78*lash,.72*wave),
            Vector3(-2.87,4.91+.28*swing-1.11*lash,side_tip),Vector3(-3.31,3.55-1.02*lash,side_tip+.67),
            Vector3(-2.6,2.47-.92*lash,side_tip+1.32),Vector3(-1.85,2.74-.9*lash,side_tip+1.51)])
    else:
        var peak:=7.16+.96*wave+1.28*sin(float(i)*4.3)
        if watched:peak=6.9+1.41*wave
        var twist:=-1. if i in [2,5,7] else 1.
        var sway:=.94*swing
        knots=PackedVector3Array([
            Vector3(.1,-3.22,.0),Vector3(.9,-1.43,-.82),
            Vector3(.42,.77,-.73),Vector3(-.91+.66*sway,peak*.5,.34),
            Vector3(-.79+sway,peak*.82,twist*1.31),
            Vector3(.48+sway,peak+.46,twist*1.94),
            Vector3(1.91+sway,peak+.78,twist*1.36),Vector3(2.81+sway,peak+.064,twist*.45),
            Vector3(2.38+sway,peak-1.14,twist*.043),Vector3(1.49+sway,peak-1.08,twist*.19),
            Vector3(1.12+sway,peak-.48,twist*.58)])
        if watched:
            out=out.rotated(Vector3.UP,.27*sin(.71*u))
        else:
            out=out.rotated(Vector3.UP,1.13*sin(1.879*i)+.45*sin(.71*u))
        side=Vector3.UP.cross(out)
    var dense:=PackedVector3Array()
    var lengths:=PackedFloat32Array([0.])
    dense.push_back(knots[0])
    var total:=0.
    for k in knots.size()-1:
        for j in range(1,6):
            var p:=knots[k].cubic_interpolate(knots[k+1],knots[maxi(0,k-1)],knots[mini(knots.size()-1,k+2)],j*.2)
            total+=p.distance_to(dense[-1])
            lengths.append(total)
            dense.append(p)
    var points:=PackedVector3Array()
    var index:=1
    for j in JOINTS+1:
        var f:=float(j)/JOINTS
        var dist:=total*(1.29-.29*f)*f
        while index<lengths.size()-1 and lengths[index]<dist:index+=1
        var p:=dense[index-1].lerp(dense[index],inverse_lerp(lengths[index-1],lengths[index],dist))
        points.append(origin+out*p.x+Vector3.UP*p.y+side*p.z)
    return points
