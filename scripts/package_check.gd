extends RefCounted
## Opt-in verification inside the actual standalone release player.
## No editor scripting, network, preference writes or external game data needed.
static func _press(code:Key,state:bool) -> void:
    var key:=InputEventKey.new()
    key.keycode=code
    key.physical_keycode=code
    key.pressed=state
    Input.parse_input_event(key)
    Input.flush_buffered_events()

static func _aim(game:Node) -> bool:
    game.start(game.Battle.Mode.LOCAL,721)
    for k in 72:
        game.advance(1./30.)
        if k%12==0:await game.get_tree().process_frame
    var red:Node3D=game.battle.ships[0]
    var blue:Node3D=game.battle.ships[1]
    var passed:=true
    for cmd in [[KEY_A,Vector2.LEFT],[KEY_W,Vector2.UP],[KEY_D,Vector2.RIGHT],[KEY_S,Vector2.DOWN]]:
        var start:Vector2=red.sight_center(game.view,blue)
        _press(cmd[0],true)
        for k in 12:game.advance(1./30.)
        _press(cmd[0],false)
        var cursor:Vector2=red.sight_center(game.view,blue)
        var change:=cursor-start
        passed=passed and change.dot(cmd[1])>75. and absf(change.cross(cmd[1]))<.25
        passed=passed and game.view.unproject_position(red.aim_point(blue)).distance_to(cursor)<.25
        await game.get_tree().process_frame
    passed=passed and red.manual and is_zero_approx(red.speed)
    _press(KEY_R,true)
    _press(KEY_R,false)
    game.advance(1./30.)
    passed=passed and not red.manual
    _press(KEY_Z,true)
    _press(KEY_UP,true)
    for k in 108:
        game.advance(1./30.)
        if k%9==0:await game.get_tree().process_frame
    _press(KEY_Z,false)
    _press(KEY_UP,false)
    passed=passed and game.battle.loot.rum==[1,1]
    print("PIRATES | WASD + R + rum | ","OK" if passed else "FAIL")
    return passed

static func run(game:Node) -> void:
    game.set_process(false)
    print("PIRATES | ", OS.get_name(), " | ", RenderingServer.get_video_adapter_name())
    var failed:=not await _aim(game)
    game.set_process_input(false)
    game.battle.input_enabled=false
    for mode in [game.Battle.Mode.SOLO,game.Battle.Mode.LOCAL,game.Battle.Mode.WATCH]:
        game.start(mode,5528)
        for k in 225:
            game.advance(1.0/30.0)
            if k in [79,155]:
                game.battle.fire_press(0)
                game.battle.fire_press(1)
            if k%10==0:await game.get_tree().process_frame
        var valid:bool=game.battle.total_shots.min()>0 and game.hud.page==game.Page.DUEL
        failed=failed or not valid
        print("PIRATES | mode ",mode," | ",game.battle.total_shots," | ","OK" if valid else "FAIL")
    game.sound.shutdown()
    await game.get_tree().create_timer(.25).timeout
    print("PIRATES | ","FAIL" if failed else "PASS")
    game.get_tree().quit(1 if failed else 0)
