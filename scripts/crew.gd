extends Node3D
## These figures ride the ship's visual transform, including pitch and roll.
## Their movement never changes the collision body or the aim.
const CAPTAINS:=[preload("res://models/bram.glb"),preload("res://models/zora.glb")]
const SAILORS:=[preload("res://models/maat.glb"),preload("res://models/matroos.glb")]
const BIRD:=preload("res://models/koko.glb")
const NAMES:=["Bram Brulbaard","Zora Zeeschuim"]
const SHORT:=["Bram","Zora"]
var actors:Array[Actor]=[]
var toast_time:=0.
var wave_time:=0.

class Actor extends Node3D:
    var head:Node3D
    var left:Node3D
    var right:Node3D
    var feet:Node3D
    var home:=Vector3.ZERO
    var bearing:=0.
    var phase:=0.
    var captain:=true

    func build(team:int,officer:bool,at:Vector3,angle:float,number:int) -> void:
        captain=officer
        home=at
        bearing=angle
        phase=team*2.7+number*2.1
        var model:Node3D=(CAPTAINS if officer else SAILORS)[team].instantiate()
        add_child(model)
        for part:MeshInstance3D in model.find_children("*","MeshInstance3D"):
            part.layers=2
        feet=model.get_node("Coat")
        head=feet.get_node("Face")
        left=feet.get_node("Left")
        right=feet.get_node("Right")
        position=at
        rotation.y=angle
        scale=Vector3.ONE*(1. if officer else .79)

    func pose(clock:float,cheer:float,wave:float,hurt:float,fear:float) -> void:
        var t:=clock+phase
        var lift:=maxf(wave,cheer)
        var jump:=maxf(0.,sin(8.7*t))*.153*lift
        var dodge:=hurt*.19+fear*.06
        position=home+Vector3.UP*(jump+.022*sin(t*3.6))
        rotation.y=bearing+.21*sin(t*1.61)+.33*cheer*sin(t*4.5)
        rotation.z=.033*sin(t*3.6)+.121*lift*sin(t*8.7)+.06*fear*sin(t*17.)
        rotation.x=-dodge-.09*cheer
        head.rotation.y=.35*sin(t*1.79)+.27*fear*sin(t*10.)
        head.rotation.x=.15+.081*sin(t*3.6)+.27*cheer-.2*hurt
        head.rotation.z=.093*cos(t*1.17)+.13*cheer*sin(t*6.)
        left.rotation.x=.081*sin(2.4*t)+cheer*(1.47+.28*cos(t*8.7))+fear*.77
        left.rotation.z=-.064-.46*maxf(cheer,fear)
        right.rotation.x=.06*cos(2.7*t)+lift*(1.86+.29*sin(t*7.9))+fear*.84
        right.rotation.z=.08+(.62+.37*sin(t*11.))*maxf(lift,fear)

class Parrot extends Node3D:
    var body:Node3D
    var head:Node3D
    var left:Node3D
    var right:Node3D
    func _init() -> void:
        var bird:Node3D=BIRD.instantiate()
        add_child(bird)
        body=bird.get_node("Bird")
        head=body.get_node("Face")
        left=body.get_node("Left")
        right=body.get_node("Right")
        for part:MeshInstance3D in bird.find_children("*","MeshInstance3D"):
            part.layers=2
    func pose(t:float,fly:float) -> void:
        var tilt:=lerpf(-1.06,sin(t*22.)*.93,fly)
        left.rotation.z=-tilt
        right.rotation.z=tilt
        head.rotation.y=.47*sin(t*2.39)
        head.rotation.x=.167*sin(t*5.61)
        head.rotation.z=.245*sin(t*2.07)
        body.rotation.x=fly*-.64
        body.position.y=maxf(0.,sin(t*3.63))*.051+fly*.094*sin(t*11.)

func board(team:int) -> void:
    var stations:=[Vector3(.899,3.105+team*.21,4.79),Vector3(-.903,1.66,-2.24),Vector3(1.073,1.601,1.24)]
    for i in stations.size():
        var sailor:=Actor.new()
        add_child(sailor)
        sailor.build(team,i==0,stations[i],[ -.81,1.11,-1.28 ][i],i)
        actors.append(sailor)

func reset() -> void:
    toast_time=0.
    wave_time=0.
    visible=true

func animate(dt:float,clock:float,struck:float,trapped:bool,sinking:float) -> void:
    toast_time=maxf(0.,toast_time-dt)
    wave_time=maxf(0.,wave_time-dt)
    visible=sinking<1.6
    if not visible:return
    var cheer:=smoothstep(.0,.53,toast_time)
    var wave:=smoothstep(.0,.32,wave_time)
    for sailor in actors:
        sailor.pose(clock,cheer,wave,struck,1. if trapped or sinking>0. else 0.)
