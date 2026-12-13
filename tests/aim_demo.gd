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
    var a:=b.ships[b.solo_team]
    var c:=b.ships[1-b.solo_team]
    var t:=b.elapsed
    var delta:=c.position-a.position
    var angle:=atan2(delta.x,-delta.z)
    if t>5. and delta.length()<21.:angle+=1.38
    var turn:=angle_difference(a.heading,angle)
    press(KEY_UP,a.speed<8.25)
    press(KEY_Q,turn<-.14)
    press(KEY_E,turn>.14)
    var aim:=(c.position+c.velocity*(b.flight_time(a,a.aim_point(c))+.07)).limit_length(Game.Ship.LIMIT)
    var diff:=g.view.unproject_position(aim)-a.sight_center(g.view,c)
    if t<1.32:diff=g.view.unproject_position(c.position)+Vector2(-141.,-79.)-a.sight_center(g.view,c)
    press(KEY_A,diff.x< -9.)
    press(KEY_D,diff.x>9.)
    press(KEY_S,diff.y>9.)
    press(KEY_W,diff.y< -9.)
    if a.trapped:
        press(KEY_SPACE,b.beast.is_gripping(a) and b.beast.timer>.69 and a.cooldown<=0.)
    else:press(KEY_SPACE,t>1.92)

func run():
    g.set_process(false)
    g.sound.rng.seed=1234
    var args:=OS.get_cmdline_user_args()
    var number:=int(args[0]) if args.size() else 75
    var tour:="tour" in args
    var welcome:={39:KEY_B,109:KEY_T,174:KEY_D,249:KEY_A,282:KEY_T}
    for frame in (312 if tour else 44):
        if tour and frame in welcome:
            var button:Key=welcome[frame]
            press(button,true)
            press(button,false)
        g.advance(1./30.)
        await process_frame
    g.start(g.Battle.Mode.SOLO,number)
    var last:=-1
    var ram:=0
    var start_result:=0
    for frame in 3400:
        if tour and frame==383:
            press(KEY_G,true)
            press(KEY_G,false)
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
    print("End health ",g.battle.ships[0].hp,", ",g.battle.ships[1].hp," rum ",g.battle.loot.rum," ducks ",g.battle.loot.ducks)
    print("Final result ",g.battle.elapsed," ",g.battle.loser," ",g.battle.escaped," / ",g.battle.ram_damage)
    for k in held:press(k,false)
    g.shutdown()
