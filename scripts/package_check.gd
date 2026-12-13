extends RefCounted
## Opt-in verification inside the actual standalone release player.
## No editor scripting, network, preference writes or external game data needed.
static func run(game:Node) -> void:
    game.set_process(false)
    game.set_process_input(false)
    game.battle.input_enabled=false
    print("PIRATES | ", OS.get_name(), " | ", RenderingServer.get_video_adapter_name())
    var failed:=false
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
