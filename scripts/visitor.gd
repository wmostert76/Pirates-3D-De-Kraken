extends Node3D
## A private joke between the parrot and a certain admiral, in the harbour only.
const Loot:=preload("res://scripts/loot.gd")
const Effects:=preload("res://scripts/effects.gd")
const Sea:=preload("res://scripts/sea.gd")
const Sound:=preload("res://scripts/sound.gd")
const DURATION:=6.35
var duck:Node3D=Loot.DUCK.instantiate()
var head:Node3D
var time:=0.
var active:=false

func _ready() -> void:
    add_child(duck)
    head=duck.get_node("Float/Face")
    duck.scale=Vector3.ONE*5.31
    for part in duck.find_children("*","MeshInstance3D",true,false):part.layers=2
    hide()

func enter() -> void:
    time=0.
    active=true
    hide()

func leave() -> void:
    active=false
    hide()

func step(dt:float,anchor:Vector3,view:Camera3D,sea:Sea,fx:Effects,sound:Sound,motion:bool) -> float:
    if not active:return 0.
    var last:=time
    time+=dt
    if time>=DURATION:
        leave()
        return 0.
    var u:=smoothstep(.0,.56,time)*(1.-smoothstep(5.43,DURATION,time))
    var rise:=smoothstep(.37,1.14,time)*(1.-smoothstep(4.72,5.63,time))
    visible=rise>.034
    position=anchor
    var t:=time if motion else 0.
    var direction:=position-view.position
    rotation=Vector3(.069*sin(t*3.1),atan2(direction.x,direction.z)-.29+.28*sin(t*1.8),.103*sin(t*2.7))
    var surf:=sea.height(anchor)
    var bob:=.309*sin(3.21*t)+.64*exp(-pow((t-1.19)*4.,2.))
    position.y=surf+.41+bob-13.2*(1.-rise)
    var chirp:=smoothstep(1.43,1.58,time)*(1.-smoothstep(2.07,2.4,time))
    head.rotation=Vector3(.077*sin(5.*t)-.124*chirp,.211*cos(3.54*t),.27*chirp)
    if last<.76 and time>=.76:
        fx.plume(anchor,2.24)
        if sound.voices:sound.ui("kwak")
    if last<1.53 and time>=1.53:
        fx.confetti(anchor+Vector3.UP*9.3,Vector3.ZERO)
        if sound.voices:sound.ui("kwak")
    if last<4.2 and time>=4.2:sea.add_ring(anchor,1.21)
    if last<5.04 and time>=5.04:
        fx.plume(anchor,1.64)
        sound.spatial("plop",anchor)
    return u
