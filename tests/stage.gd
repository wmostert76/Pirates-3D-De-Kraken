extends SceneTree
const Game:=preload("res://scripts/lagoon.gd")
var g:=Game.new()
func _initialize():
    g.automated=true
    root.add_child(g)
    call_deferred("run")
func run():
    g.set_process(false)
    var prefix:="stage"
    if OS.get_cmdline_user_args().size():prefix=OS.get_cmdline_user_args()[0]
    for k in 195:
        g.advance(.044)
        await process_frame
        if k in [12,69,150]:
            await RenderingServer.frame_post_draw
            root.get_texture().get_image().save_png("/tmp/kraken/"+prefix+str(k)+".png")
            if g.reflections and k==12:g.reflections.get_texture().get_image().save_png("/tmp/kraken/"+prefix+"reflect.png")
    g.shutdown()
