extends Node3D
## A pair of floating prizes. No extra physics bodies and no random draws
## from the captains' decision stream. A keel reaching a prize wins it.
const Ship:=preload("res://scripts/ship.gd")
const Sea:=preload("res://scripts/sea.gd")
const Effects:=preload("res://scripts/effects.gd")
const Crew:=preload("res://scripts/crew.gd")
const CASK:=preload("res://models/rum.glb")
const DUCK:=preload("res://models/kwak.glb")
const HALO:=preload("res://shaders/bounty.gdshader")
const QUACK_TIME:=8.
const REPAIR:=9
enum Kind {RUM, DUCKLING}
signal collected(team:int,kind:int,value:int)
signal appeared(kind:int)
var enabled:=true
var sea:Sea
var fx:Effects
var ships:Array[Ship]
var prizes:Array[Prize]=[]
var ducklings:Array[Node3D]=[]
var escorts:Array[float]=[0.,0.]
var rum:Array[int]=[0,0]
var ducks:Array[int]=[0,0]
var repairs:Array[int]=[0,0]
var last_repair:Array[int]=[0,0]
var cooldown:=.85
var round_no:=0
var roll:=RandomNumberGenerator.new()
var clock:=0.
var visuals:=true
var live:=false
var sparkle:=0.

class Prize extends Node3D:
    var kind:=0
    var cask:Node3D
    var bird:Crew.Parrot
    var duck:Node3D
    var ring:=MeshInstance3D.new()
    var anchor:=Vector3.ZERO
    var available:=false
    var age:=0.
    var fly_time:=0.
    var phase:=0.

    func build(index:int) -> void:
        phase=index*2.74
        cask=CASK.instantiate()
        add_child(cask)
        duck=DUCK.instantiate()
        add_child(duck)
        bird=Crew.Parrot.new()
        add_child(bird)
        bird.scale=Vector3.ONE*.99
        for mesh:MeshInstance3D in find_children("*","MeshInstance3D"):
            mesh.layers=2
        ring.mesh=PlaneMesh.new()
        ring.mesh.size=Vector2(5.54,5.54)
        ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ring.material_override=ShaderMaterial.new()
        ring.material_override.shader=HALO
        add_child(ring)
        hide()

    func place(spawn:Vector3,item:int) -> void:
        anchor=spawn
        position=anchor
        kind=item
        available=true
        age=0.
        fly_time=0.
        var is_rum:=kind==Kind.RUM
        cask.visible=is_rum
        bird.visible=is_rum
        duck.visible=not is_rum
        ring.visible=true
        ring.material_override.set_shader_parameter("tint",Color("ffb52e") if is_rum else Color("50ffb5"))
        show()

    func taken() -> void:
        available=false
        fly_time=1.48 if kind==Kind.RUM else 0.
        cask.hide()
        ring.hide()
        duck.hide()
        if fly_time<=0.:hide()

    func clear() -> void:
        available=false
        fly_time=0.
        hide()

    func pose(dt:float,water:Sea,eye:Vector3) -> void:
        var t:=age+phase
        var face:=atan2(position.x-eye.x,position.z-eye.z)
        var buoyancy:=water.height(position)
        if fly_time>0.:
            fly_time=maxf(0.,fly_time-dt)
            var k:=1.48-fly_time
            bird.position=Vector3(-k*k*4.,1.61+5.8*k+1.41*sin(k*2.2),k*k*2.)
            bird.rotation.y=1.93
            bird.pose(t,1.)
            bird.scale=Vector3.ONE*maxf(.001,smoothstep(.0,.44,fly_time))
            if fly_time<=0.:hide()
            return
        var reveal:=smoothstep(.0,.43,age)
        position.y=buoyancy+(.5+.124*sin(t*3.) if kind==Kind.RUM else .15)-1.9*(1.-reveal)
        ring.position.y=buoyancy+.23-position.y
        ring.material_override.set_shader_parameter("time",t)
        if kind==Kind.RUM:
            cask.rotation=Vector3(.107*sin(t*2.8),face+.16*cos(t*1.9),.145*sin(t*1.8))
            cask.scale=Vector3.ONE*1.11
            bird.position=cask.basis*Vector3(-.2,1.14,.033)
            bird.rotation.y=face+.42*sin(t*1.94)
            bird.scale=Vector3.ONE*.976
            bird.pose(t,.076+.31*pow(maxf(0.,sin(t*3.1)),4.))
        else:
            duck.rotation=Vector3(.09*cos(t*2.4),face+.69*sin(t*1.78),.133*sin(t*2.93))
            duck.get_node("Float/Face").rotation.y=.37*sin(t*3.9)
            duck.scale=Vector3.ONE*1.27

func prepare(water:Sea,effects:Effects,fleet:Array[Ship]) -> void:
    sea=water
    fx=effects
    ships=fleet
    for i in 2:
        var item:=Prize.new()
        add_child(item)
        item.build(i)
        prizes.append(item)
        for k in 3:
            var duck:Node3D=DUCK.instantiate()
            add_child(duck)
            duck.hide()
            ducklings.append(duck)

func reset(seed_number:int) -> void:
    clear()
    roll.seed=seed_number^0x57abb9
    clock=0.
    cooldown=.85
    round_no=0
    rum.fill(0)
    ducks.fill(0)
    repairs.fill(0)
    last_repair.fill(0)
    sparkle=0.

func clear() -> void:
    for item in prizes:item.clear()
    for duck in ducklings:duck.hide()
    escorts.fill(0.)
    live=false

func _spawn() -> void:
    var kind:=round_no%2
    for i in 2:
        var s:=ships[i]
        # Ensure at least a ship's length clear from both captains. The first
        # pair is reachable just by letting the sails fill from the start.
        if round_no==0:
            # Mirror the two lanes. Either human can reach their barrel by
            # filling the sails without touching the rudder.
            var lane:=s.position+s.forward*10.+s.right*2.5
            prizes[i].place(lane,kind)
            if visuals:
                sea.add_ring(lane,.51)
                fx.plume(lane,.44)
            continue
        var anchor:=Vector3.ZERO
        var best:=-INF
        var side:=-1. if roll.randf()<.5 else 1.
        var distance:=roll.randf_range(12.3,16.9)
        for attempt in 14:
            var angle:=side*.233+floorf(float(attempt+1)*.5)*.41*(-1. if attempt%2==0 else 1.)
            var candidate:=(s.position+s.forward.rotated(Vector3.UP,-angle)*distance).limit_length(30.)
            var clearance:=minf(candidate.distance_to(s.position),candidate.distance_to(ships[1-i].position))
            if i==1:clearance=minf(clearance,candidate.distance_to(prizes[0].anchor))
            var value:=minf(clearance,9.)-.88*absf(angle)-.36*maxf(0.,candidate.length()-25.)
            if value>best:
                best=value
                anchor=candidate
            if clearance>=9. and candidate.length()<=25.:break
        prizes[i].place(anchor,kind)
        if visuals:
            sea.add_ring(anchor,.51)
            fx.plume(anchor,.44)
    live=true
    round_no+=1
    cooldown=12.4
    appeared.emit(kind)

func _take(prize:Prize,i:int) -> void:
    var ship:=ships[i]
    var amount:=0
    if prize.kind==Kind.RUM:
        ship.celebrate()
        rum[i]+=1
    else:
        amount=ship.repair(REPAIR)
        repairs[i]+=amount
        last_repair[i]=amount
        ducks[i]+=1
        escorts[i]=QUACK_TIME
        ship.crew.wave_time=2.3
        for k in 3:
            var baby:=ducklings[3*i+k]
            baby.position=prize.anchor
            baby.scale=Vector3.ONE*.01
    if visuals:
        fx.confetti(prize.position+Vector3.UP*1.4,ship.velocity)
        sea.add_ring(prize.anchor,.78)
    prize.taken()
    collected.emit(i,prize.kind,amount)

func _parade(i:int,dt:float) -> void:
    if escorts[i]<=0.:return
    escorts[i]=maxf(0.,escorts[i]-dt)
    if not visuals:return
    var s:=ships[i]
    var goal:=s.position-s.forward*7.3
    for k in 3:
        var baby:=ducklings[i*3+k]
        var age:=QUACK_TIME-escorts[i]-k*.18
        baby.visible=age>0. and escorts[i]>0. and not s.trapped
        if not baby.visible:continue
        var path:=goal-baby.position
        path.y=0.
        if path.length()>.04:baby.rotation.y=atan2(-path.x,-path.z)
        baby.position+=path*(1.-exp(-dt*(5.2-k*.4)))
        baby.position.y=sea.height(baby.position)+.104+.082*sin(age*7.)
        baby.rotation.z=.173*sin(age*8.)
        baby.scale=Vector3.ONE*(.67-.081*k)*maxf(.01,smoothstep(0.,.42,age)*smoothstep(0.,.63,escorts[i]))
        goal=baby.position-s.forward*.99+s.right*sin(age*4.6)*.61

func step(dt:float,eye:Vector3,kraken:bool,lite:bool) -> void:
    if not enabled:return
    visuals=not lite
    clock+=dt
    for i in 2:_parade(i,dt)
    if kraken:
        if live:
            for prize in prizes:prize.clear()
            live=false
        cooldown=2.5
        return
    cooldown-=dt
    sparkle-=dt
    if cooldown<=0.:_spawn()
    if not live:return
    var any_left:=false
    for item in prizes:
        item.age+=dt
        if item.available:
            var winner:=-1
            var best:=3.48
            for i in 2:
                var s:=ships[i]
                if s.sinking or s.trapped:continue
                var sep:=s.closest(item.anchor).distance_to(item.anchor)
                if sep<best:
                    best=sep
                    winner=i
            if winner>=0 and item.age>.43:_take(item,winner)
            elif item.age>=10.8:
                if visuals:fx.plume(item.anchor,.46)
                item.clear()
            elif visuals and sparkle<=0.:
                var origin:=item.position+fx.randv(1.48,.57,1.61)
                fx.puff(1,origin,Vector3.UP,Color(4.,2.46,.46),.57,.79,.18)
        if item.available or item.fly_time>0.:
            any_left=true
            if visuals:item.pose(dt,sea,eye)
            elif not item.available:item.fly_time=maxf(0.,item.fly_time-dt)
    if not any_left:live=false
    if sparkle<=0.:sparkle=.092
