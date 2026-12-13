extends SceneTree
# Select native resolution on the command line. No screen captures during runs.
const Game:=preload("res://scripts/lagoon.gd")
var g:=Game.new()
var frames:Array[float]=[]
var fps:=0
var data:=PackedStringArray()
func _initialize():
    g.automated=true
    root.add_child(g)
    call_deferred("run")

func measure(label:String,count:int) -> void:
    frames.clear()
    var us:=Time.get_ticks_usec()
    for i in count:
        g.advance(1./60.)
        await process_frame
        var now:=Time.get_ticks_usec()
        frames.append((now-us)*.001)
        us=now
    var average:float=frames.reduce(func(a,b):return a+b)/count
    frames.sort()
    var p95:=frames[floori(.95*(count-1))]
    var p99:=frames[floori(.99*(count-1))]
    print(label,": %.2f fps  %.2f ms  p95 %.2f  p99 %.2f  worst %.2f ms   %d draws  %d tris  %d particles"%[1000./average,average,p95,p99,frames[-1],Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),g.fx.particles.size()])

func run():
    g.set_process(false)
    var args:=OS.get_cmdline_user_args()
    if "evening" in args:g.sea.set_sunset(true,true)
    if "noaa" in args:root.msaa_3d=Viewport.MSAA_DISABLED
    if "nofx" in args:g.fx.enabled=false
    if "nosky" in args:g.sea.env.sky.process_mode=Sky.PROCESS_MODE_QUALITY
    if "scale" in args:root.scaling_3d_scale=.80
    await measure("warmup",60)
    print("Device ", RenderingServer.get_video_adapter_name()," driver ", DisplayServer.get_name()," window ",root.size," image ",root.get_texture().get_image().get_size()," msaa ",root.msaa_3d," 3D scale ",root.scaling_3d_scale)
    await measure("menu",180)
    g.start(g.Battle.Mode.WATCH,6713)
    g.hud.age=2.3
    g.battle.beast.delay=7.
    await measure("duel-pre",120)
    await measure("duel",300)
    await measure("shadow",230)
    await measure("grip",360)
    await measure("release",270)
    g.shutdown()
