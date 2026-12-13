extends SceneTree
## Run from the release directory using the external script by absolute path.
var game
func _initialize():
    call_deferred("test")
func test():
    DirAccess.make_dir_recursive_absolute("/tmp/kraken")
    game=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
    game.automated=true
    root.add_child(game)
    game.set_process(false)
    game.set_process_input(false)
    print("Scene from pack: ",game.scene_file_path,", ",game.get_window().title)
    print("Menu and GPU: ",game.hud.page," / ", RenderingServer.get_video_adapter_name())
    for mode in [game.Battle.Mode.SOLO,game.Battle.Mode.LOCAL,game.Battle.Mode.WATCH]:
        game.start(mode,5528)
        for i in 200:
            game.advance(1./30.)
            if i%5==0:await process_frame
            if i==79 or i==155:
                game.battle.fire_press(0)
                game.battle.fire_press(1)
        await process_frame
        await RenderingServer.frame_post_draw
        var output:=root.get_texture().get_image()
        print("Mode ",mode," / shots ",game.battle.total_shots," / ship status ",game.battle.ships[0].hp,",",game.battle.ships[1].hp," / frame ",output.get_size())
        output.save_jpg("/tmp/kraken/pack%s.jpg"%mode,.92)
        if game.battle.total_shots.min()==0 or game.hud.page!=game.Page.DUEL:
            push_error("No exchange in game mode %s"%mode)
            quit(2)
            return
    print("PASS 3 game modes in exported PCK.")
    game.shutdown()
