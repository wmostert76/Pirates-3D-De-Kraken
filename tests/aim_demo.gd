extends SceneTree
## Record a full solo demonstration at 30 fps. Inputs pass through the same
## keyboard code as normal play. The game positions and damage are untouched.
const Game:=preload("res://scripts/lagoon.gd")
var g:=Game.new()
var held:Dictionary={}

func _initialize():
    g.automated=true
    root.add_child(g)
    call_deferred("run")

func press(code:Key,value:bool):
    if held.get(code,false)==value:return
    var e:=InputEventKey.new()
    e.physical_keycode=code
    e.keycode=code
    e.pressed=value
    held[code]=value
    Input.parse_input_event(e)
    Input.flush_buffered_events()

func drive():
    var b:=g.battle
    var a:=b.ships[0]
    var c:=b.ships[1]
    var t:=b.elapsed
    var delta:=c.position-a.position
    var angle:=atan2(delta.x,-delta.z)
    if t>5. and delta.length()<21.:angle+=1.38
    var turn:=angle_difference(a.heading,angle)
    press(KEY_W,a.speed<8.25)
    press(KEY_Q,turn<-.14)
    press(KEY_E,turn>.14)
    var aim:=b.screen_right
    var error:=c.velocity*(b.flight_time(a,a.aim_point(c))+.07)-a.correction
    if t<1.3:error=Vector3(-6.,0.,-4.)-a.correction
    var dx:=error.dot(aim)
    var dy:=error.dot(Vector3.UP.cross(aim))
    press(KEY_A,dx<-.78)
    press(KEY_D,dx>.78)
    press(KEY_S,dy<-.78)
    press(KEY_F,dy>.78)
    if a.trapped:
        press(KEY_SPACE,b.beast.is_gripping(a) and b.beast.timer>.69 and a.cooldown<=0.)
    else:press(KEY_SPACE,t>1.92)

func run():
    g.set_process(false)
    g.sound.rng.seed=1234
    var args:=OS.get_cmdline_user_args()
    var number:=int(args[0]) if args.size() else 364
    for frame in 44:
        g.advance(1./30.)
        await process_frame
    g.start(g.Battle.Mode.SOLO,number)
    var last:=-1
    var ram:=0
    var start_result:=0
    for frame in 3400:
        if g.hud.page==g.Page.DUEL:drive()
        g.advance(1./30.)
        var phase:=int(g.battle.beast.phase)
        if phase!=last or ram!=g.battle.ram_damage[0]:
            print("Time %.2f — phase %d / %s / ram %s / hp %d %d"%[g.battle.elapsed,phase,g.battle.escaped,g.battle.ram_damage,g.battle.ships[0].hp,g.battle.ships[1].hp])
            last=phase
            ram=g.battle.ram_damage[0]
        if g.hud.page==g.Page.RESULT:
            start_result+=1
            if start_result>75:break
        await process_frame
    print("Final result ",g.battle.elapsed," ",g.battle.loser," ",g.battle.escaped," / ",g.battle.ram_damage)
    for k in held:press(k,false)
    g.shutdown()
