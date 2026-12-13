extends SceneTree
## Render UHD stills independent of desktop scaling. Uses normal ships, AI,
## camera and UI visibility toggle. No repositioning for the screenshots.
const Game:=preload("res://scripts/lagoon.gd")
var g:=Game.new()
var destination:="/tmp/kraken/4k"
var canvas:=SubViewport.new()

func _initialize():
    g.automated=true
    canvas.size=Vector2i(3840,2160)
    canvas.size_2d_override=Vector2i(1600,900)
    canvas.size_2d_override_stretch=true
    canvas.msaa_3d=Viewport.MSAA_4X
    canvas.own_world_3d=true
    canvas.render_target_update_mode=SubViewport.UPDATE_ALWAYS
    root.add_child(canvas)
    canvas.add_child(g)
    var monitor:=TextureRect.new()
    monitor.texture=canvas.get_texture()
    monitor.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    monitor.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    root.add_child(monitor)
    monitor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    g.battle.input_enabled=false
    call_deferred("run")

func capture(title:String):
    await RenderingServer.frame_post_draw
    var image:=canvas.get_texture().get_image()
    var path:=destination.path_join(title+".jpg")
    var err:=image.save_jpg(path,.97)
    print("Capture ",snappedf(g.battle.elapsed,.01)," ",path," size ",image.get_size()," ",error_string(err))

func run():
    g.set_process(false)
    g.set_process_input(false)
    if "evening" in OS.get_cmdline_user_args():
        g.sea.set_sunset(true,true)
        destination+="-evening"
    DirAccess.make_dir_recursive_absolute(destination)
    for k in 112:
        g.advance(1./30.)
        await process_frame
        if k==28:await capture("menu")
    g.start(g.Battle.Mode.WATCH,7723)
    var moments:={1.04:"two",3.17:"splash",7.01:"salvo",9.1:"fire",12.92:"blast",
        15.14:"watch",16.88:"ducklings",19.1:"ram",23.47:"rise",25.04:"coil",27.06:"kraken",29.47:"escape",
        36.87:"close",39.05:"damage",41.16:"surf",43.11:"second",44.45:"under",
        46.6:"shadow",49.84:"end",51.66:"end2",53.64:"turn",54.68:"victory"}
    var points:=moments.keys()
    var t:=0.
    for k in 3080:
        g.advance(1./30.)
        if g.hud.page==g.Page.DUEL and not g.hud.clean_view:g.choose(g.Action.HUD)
        t+=1./30.
        if k%3==0 or t>=points[0]+1.92:await process_frame
        if t>=points[0]+2.25:
            await capture(moments[points.pop_front()])
            if points.is_empty():break
    g.shutdown()
