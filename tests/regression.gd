extends SceneTree
## Run with godot --headless -s res://tests/regression.gd after importing.
const Game:=preload("res://scripts/lagoon.gd")
const Page:=Game.Page
const Battle:=Game.Battle
const Beast:=Game.Beast
const Action:=Game.Action
var g:=Game.new()
var checks:=0
var failures:=0
var b:Battle

func _initialize():
    g.automated=true
    root.add_child(g)
    call_deferred("run")

func verify(success:bool,what:String):
    checks+=1
    if not success:
        failures+=1
        printerr("FAIL: ",what)
    else:print("  OK  ",what)

func key(code:Key,down:bool):
    var e:=InputEventKey.new()
    e.physical_keycode=code
    e.keycode=code
    e.pressed=down
    Input.parse_input_event(e)
    Input.flush_buffered_events()
    await process_frame

func tap(code:Key):
    await key(code,true)
    await key(code,false)

func click(p:Vector2):
    for on in [true,false]:
        var e:=InputEventMouseButton.new()
        e.position=p
        e.button_index=MOUSE_BUTTON_LEFT
        e.pressed=on
        g._input(e)
        await process_frame

func wait_seconds(secs:float):
    for j in roundi(secs*30):g.advance(1./30.)
    await process_frame

func run():
    g.set_process(false)
    g.rng.seed=1777
    g.fx.enabled=false
    b=g.battle
    await process_frame
    verify(g.hud.page==Page.HOME,"Main menu")
    await tap(KEY_1)
    verify(g.hud.page==Page.READY and b.mode==Battle.Mode.SOLO,"1 selects solo")
    await wait_seconds(2.4)
    verify(g.hud.page==Page.DUEL,"Countdown leads to play")
    verify(b.beast.delay>16.5 and b.beast.delay<=24.,"First Kraken encounter is earlier")
    var red:=b.ships[0]
    var blue:=b.ships[1]
    verify(red.speed==0.,"Solo starts at rest")
    var start:=red.position
    var course:=red.heading
    await key(KEY_W,true)
    await key(KEY_Q,true)
    await key(KEY_SPACE,true)
    await wait_seconds(.52)
    verify(red.speed>.2 and red.speed<.65 and red.position.distance_to(start)>.05,"Throttle and movement")
    verify(red.heading<course-.1,"Q turns port")
    verify(b.total_shots[0]==2 and red.cooldown>1.,"One two-port SPACE volley, then recharge")
    await key(KEY_W,false)
    await key(KEY_Q,false)
    await tap(KEY_ESCAPE)
    var paused:=b.elapsed
    await wait_seconds(1.46)
    verify(g.hud.page==Page.BREAK and b.elapsed==paused,"Esc freezes the duel")
    g.choose(Action.HELP)
    await tap(KEY_ESCAPE)
    verify(g.hud.page==Page.BREAK,"Instructions return to pause")
    await tap(KEY_P)
    await wait_seconds(2.0)
    verify(g.hud.page==Page.DUEL and b.total_shots[0]>=4,"Held SPACE repeats normal shots after resume")
    await key(KEY_SPACE,false)
    verify(b.total_shots[1]>0 and blue.position.distance_to(Vector3(12.2,0,-4.7))>4.,"CPU sails and fires")
    await tap(KEY_H)
    verify(g.hud.clean_view,"Cinematic UI toggle")
    await tap(KEY_V)
    verify(not g.view.motion,"Calm camera")
    await tap(KEY_V)
    await tap(KEY_M)
    await tap(KEY_N)
    verify(g.sound.muted and not g.sound.score_on,"Both sound switches")
    await tap(KEY_M)
    await tap(KEY_N)
    g.home()
    await process_frame
    await tap(KEY_2)
    await wait_seconds(2.35)
    verify(b.mode==Battle.Mode.LOCAL and b.human(0) and b.human(1),"2 selects local multiplayer")
    var original:=blue.heading
    for k in [KEY_W,KEY_UP,KEY_RIGHT,KEY_SPACE,KEY_ENTER]:await key(k,true)
    await wait_seconds(.47)
    verify(blue.speed>.18 and blue.speed<.65 and blue.heading>original+.1 and red.speed>.18,"Independent local ship controls")
    verify(b.total_shots==[2,2],"Dual firing with SPACE and ENTER")
    for k in [KEY_W,KEY_UP,KEY_RIGHT,KEY_SPACE,KEY_ENTER]:await key(k,false)
    await wait_seconds(1.85)
    verify(b.orbs.is_empty(),"Both shots land")
    b.ask_beast(g.view.position,0)
    await wait_seconds(3.75)
    verify(red.trapped and b.beast.phase==Beast.Stage.RISE,"Shadow leads to rising arms")
    await key(KEY_SPACE,true)
    await wait_seconds(2.41)
    verify(b.beast.is_gripping(red) and b.beast.hits==0,"Must release and tap to escape")
    await key(KEY_SPACE,false)
    var before:=b.total_shots[1]
    await tap(KEY_ENTER)
    await wait_seconds(.28)
    verify(b.total_shots[1]==before and b.orbs.is_empty(),"Other ship cannot fire during a grapple")
    var marked:=b.beast.weak_index()
    verify(not b.beast.hit_tentacle(marked,b.beast.round_id-1),"Stale projectiles cannot unlock an arm")
    verify(not b.beast.hit_tentacle((marked+1)%8,b.beast.round_id),"Only the marked arm counts")
    var timer:=b.beast.timer
    await tap(KEY_P)
    await wait_seconds(1.34)
    verify(b.beast.timer==timer and g.hud.page==Page.BREAK,"Pause freezes the escape timer")
    await tap(KEY_P)
    for i in 3:
        await tap(KEY_SPACE)
        await wait_seconds(1.47)
        verify(b.beast.hits==i+1,"Hit arm %d"%(i+1))
    verify(red.hp>0 and not red.trapped and b.escaped[0]==1,"Escape after three hits")
    await wait_seconds(3.1)
    verify(not b.beast.visible and b.beast.delay>=7. and b.beast.delay<=40.,"Kraken submerges and resets")
    b.ask_beast(g.view.position,1)
    await wait_seconds(5.61)
    verify(b.beast.is_gripping(blue),"Blue can be caught")
    await tap(KEY_ENTER)
    await wait_seconds(.78)
    verify(b.beast.hits==1,"Blue fights the Kraken with ENTER")
    await wait_seconds(6.76)
    verify(blue.hp>0 and b.loser==-1,"No early timeout")
    await wait_seconds(.43)
    verify(blue.sunk_by_beast and b.loser==1 and g.hud.page==Page.END,"Eight-second failure sinks the ship")
    await wait_seconds(7.43)
    verify(g.hud.page==Page.RESULT and not blue.visible,"Final slow motion and result")
    await tap(KEY_ENTER)
    verify(g.hud.page==Page.READY and blue.visible and blue.hp==100 and b.loser==-1,"Replay resets the fleet")
    await wait_seconds(2.42)
    b.clear_shots()
    red.reset(Vector3(-10.,0.,0.),PI*.5)
    blue.reset(Vector3(10.,0.,0.),-PI*.5)
    red.speed=0.
    blue.speed=0.
    blue.hp=5
    await tap(KEY_SPACE)
    await wait_seconds(1.61)
    verify(b.loser==1 and not blue.sunk_by_beast,"A direct hit wins the duel")
    await tap(KEY_ESCAPE)
    await tap(KEY_ESCAPE)
    verify(g.hud.page==Page.HOME,"Return to home after results")
    await tap(KEY_3)
    await wait_seconds(5.91)
    verify(b.mode==Battle.Mode.WATCH and b.total_shots.min()>0 and not b.human(0),"3 starts an autonomous battle")
    await tap(KEY_H)
    g.hud.notify("Ontsnapt!",1)
    verify(g.hud.clean_view and g.hud.toast_t==0.,"Clean spectator view has no escape notifications")
    await tap(KEY_ESCAPE)
    await process_frame
    if g.hud.buttons.size()>=4:
        await click(g.hud.buttons[3].area.get_center())
        verify(g.hud.page==Page.HOME,"Mouse selects home in pause menu")
    else:verify(false,"Menu hit targets available")
    g.start(Battle.Mode.LOCAL,1984)
    await wait_seconds(2.42)
    red.reset(Vector3(-10.,0.,0.),PI*.5)
    blue.reset(Vector3(10.,0.,0.),-PI*.5)
    for ship in b.ships:
        ship.speed=0.
        ship.hp=5
    await tap(KEY_SPACE)
    await tap(KEY_ENTER)
    await wait_seconds(1.61)
    verify(b.loser==2 and red.sinking and blue.sinking,"Simultaneous final hits give a draw")
    await tap(KEY_ESCAPE)
    verify(g.hud.page==Page.RESULT,"A draw can show the result")
    g.start(Battle.Mode.LOCAL,555)
    await wait_seconds(2.35)
    verify(not red.sinking and not blue.sinking and red.hp==100 and blue.hp==100,"Rematch restores both ships after a draw")
    await handling(red,blue)
    print(checks," checks / ",failures," failures")
    quit(1 if failures>0 else 0)

func handling(red:Game.Ship,blue:Game.Ship):
    red.reset(Vector3(-12.,0.,0.),0.)
    blue.reset(Vector3(12.,0.,0.),0.)
    var win_mode:=root.mode
    var course:=red.heading
    for cmd in [[KEY_A,-1,0],[KEY_D,1,0],[KEY_S,0,-1],[KEY_F,0,1]]:
        var right:=Vector3(cos(g.view.yaw),0.,-sin(g.view.yaw))
        await key(cmd[0],true)
        await wait_seconds(.38)
        await key(cmd[0],false)
        var desired:=right*float(cmd[1])+Vector3.UP.cross(right)*float(cmd[2])
        verify(red.correction.dot(desired)>2. and red.correction.normalized().dot(desired)>.98,"Screen-space aim "+OS.get_keycode_string(cmd[0]))
        await tap(KEY_R)
        verify(red.correction==Vector3.ZERO,"R recenters after "+OS.get_keycode_string(cmd[0]))
    verify(red.heading==course and red.speed==0. and root.mode==win_mode,"ASDF does not steer, brake or enter fullscreen")
    await key(KEY_I,true)
    await key(KEY_D,true)
    await wait_seconds(.4)
    for k in [KEY_D,KEY_I]:await key(k,false)
    verify(blue.correction.length()>2. and absf(blue.correction.normalized().dot(red.correction.normalized()))<.01,"Two independent sights")
    await tap(KEY_O)
    verify(blue.correction==Vector3.ZERO and red.correction.length()>2.,"O only resets blue")
    # Leave room to coast before the automatic turn at the edge of the reef.
    red.reset(Vector3(-10.,0.,20.),0.)
    await tap(KEY_R)
    await key(KEY_W,true)
    await wait_seconds(1.)
    var slow:=red.speed
    await wait_seconds(2.)
    var half:=red.speed
    await wait_seconds(2.95)
    await key(KEY_W,false)
    verify(slow>0. and slow<1.6 and half>3. and half<5. and is_equal_approx(red.speed,Game.Ship.MAX_SPEED),"Smooth acceleration through intermediate speeds")
    await wait_seconds(.21)
    verify(is_equal_approx(red.speed,Game.Ship.MAX_SPEED),"Cruise holds speed")
    await key(KEY_X,true)
    await wait_seconds(.41)
    await key(KEY_X,false)
    verify(red.speed>5. and red.speed<8.,"X applies a gradual brake")

    g.start(Battle.Mode.LOCAL,7)
    await wait_seconds(2.4)
    red.reset(Vector3(-12.,0.,0.),0.)
    blue.reset(Vector3(12.,0.,0.),0.)
    # Move the sight past the hull using real key events, then freeze the aim.
    await key(KEY_F,true)
    await wait_seconds(.96)
    await key(KEY_F,false)
    var intended:=red.aim_point(blue)
    await tap(KEY_SPACE)
    await wait_seconds(.21)
    verify(b.orbs.size()==3 and b.total_shots[0]==3,"Broadside has three projectiles")
    var fixed:=true
    for shot in b.orbs:
        fixed=fixed and shot.to.distance_to(intended)<2.5 and shot.socket.name.begins_with("Port_R")
    verify(fixed,"Every landing point follows the manually placed sight")
    await tap(KEY_R)
    await wait_seconds(1.7)
    verify(blue.hp==100 and b.orbs.is_empty(),"A manual miss stays a miss after recentering")
    await wait_seconds(.54)
    await tap(KEY_SPACE)
    await wait_seconds(1.75)
    verify(blue.hp==94 and b.total_hits[0]==3,"Centered broadside lands all three on the stationary ship")
    for ship in b.ships:
        var sockets:Dictionary={}
        var accurate:=true
        ship.reset(Vector3.ZERO,0.)
        var foe:=b.ships[1-ship.team]
        for direction:Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
            foe.reset(direction*20.,0.)
            for volley in 3:
                ship.cooldown=0.
                ship.model.rotation.z=.14
                ship.model.position.y=.35
                b.launch(ship.team)
                for shot in b.orbs:
                    if not shot.launched:
                        ship.position+=Vector3(.1,0.,0.)
                        b._advance_shots(.09)
                    sockets[shot.socket.name]=1
                    accurate=accurate and shot.launched and shot.from.distance_to(shot.socket.global_position)<.001 and shot.axis.dot(direction)>.65
                b.clear_shots()
        verify(sockets.size()==22 and accurate,"All 22 moving Blender mouths are used by "+Game.Ship.TITLE[ship.team])
    for ship in b.ships:
        var foe:=b.ships[1-ship.team]
        var exits:=true
        var straight:=true
        var recoils:=true
        for direction:Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
            for volley in 3:
                ship.reset(Vector3.ZERO,0.)
                foe.reset(direction*23.+direction.cross(Vector3.UP)*4.,0.)
                ship.alternate=volley
                ship.model.rotation.x=.18
                ship.model.rotation.z=-.13
                b.launch(ship.team)
                for frame in 17:
                    # Match battle.step, where animate runs before launch.
                    if frame>0:ship._recoil(1./60.)
                    b._advance_shots(1./60.)
                    for shot in b.orbs:
                        if not shot.launched:continue
                        if shot.age==0.:
                            exits=exits and shot.model.position.distance_to(shot.socket.global_position)<.001
                            exits=exits and shot.trail.points[0].distance_to(shot.from)<.001
                        elif shot.age<.061:
                            var travel:=shot.model.position-shot.from
                            straight=straight and travel.length()>.12 and travel.normalized().dot(shot.axis)>.999
                            recoils=recoils and shot.socket.global_position.distance_to(shot.from)>.02
                ship._recoil(.5)
                for shot in b.orbs:
                    var mount:=shot.socket.get_parent_node_3d()
                    recoils=recoils and mount.transform.is_equal_approx(ship.mount_rest[mount])
                b.clear_shots()
        verify(exits,"First shell frame and trail meet the Blender lip on "+Game.Ship.TITLE[ship.team])
        verify(straight,"Initial motion follows all 22 animated mouths on "+Game.Ship.TITLE[ship.team])
        verify(recoils,"Recoil and return on "+Game.Ship.TITLE[ship.team])
    var glancing:=ram(2.,0.)
    var middle:=ram(5.,0.)
    var fast:=ram(8.6,0.)
    verify(glancing==0 and middle>0 and fast>middle and fast==29,"Ramming damage scales from a soft touch to a full-speed bow hit")
    b.bump=0.
    red.position=Vector3(-8.8,0.,0.)
    red.speed=8.6
    red.drift=Vector3.ZERO
    blue.position=Vector3.ZERO
    blue.drift=Vector3.ZERO
    b._collide(1./60.)
    verify(blue.hp==100-fast,"Sustained contact does not deal repeated damage")
    verify(ram(8.6,8.35,true)==0,"No damage when nearly matching the leading ship")
    verify(ram(8.6,0.,false,true)==0,"Trapped ship protected against ramming")
    ram(8.6,0.,false,false,10)
    b.step(1./60.,g.view.position)
    verify(b.loser==1 and blue.sinking,"Ramming can win a duel")
    b.begin(Battle.Mode.LOCAL,791)
    verify(b.ram_damage==[0,0] and not b.touching and red.correction==Vector3.ZERO,"Rematch clears ramming and aim")

func ram(speed:float,other_speed:float,following:=false,protected_ship:=false,hp:=100) -> int:
    b.begin(Battle.Mode.LOCAL,564)
    var a:=b.ships[0]
    var c:=b.ships[1]
    a.reset(Vector3(-13.25 if following else -8.8,0.,0.),PI*.5)
    c.reset(Vector3.ZERO,PI*.5 if following else 0.)
    c.trapped=protected_ship
    c.hp=hp
    a.speed=speed
    c.speed=other_speed
    b._collide(1./60.)
    return hp-c.hp
