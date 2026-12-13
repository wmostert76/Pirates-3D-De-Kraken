extends Node3D
## Pirates 3D – De Kraken. One scene, one game clock. Menu, pausing and the
## slow-motion ending all drive the same sea, simulation and sound resources.
const Reflection:=preload("res://scripts/reflection.gd")
var reflections:Reflection
const Sea:=preload("res://scripts/sea.gd")
const Ship:=preload("res://scripts/ship.gd")
const Beast:=preload("res://scripts/kraken.gd")
const Battle:=preload("res://scripts/battle.gd")
const Director:=preload("res://scripts/director.gd")
const Effects:=preload("res://scripts/effects.gd")
const Interface:=preload("res://scripts/interface.gd")
const Sound:=preload("res://scripts/sound.gd")
const Page:=Interface.Page
const Action:=Interface.Action
var sea:=Sea.new()
var fx:=Effects.new()
var battle:=Battle.new()
var view:=Director.new()
var hud:=Interface.new()
var sound:=Sound.new()
var home_time:=0.
var paused_from:=Page.DUEL
var pause_clock:=0.
var previous_count:=0
var rng:=RandomNumberGenerator.new()
var history:=ConfigFile.new()
var automated:=false
var closing:=false
var play_limit:=90
var accumulator:=0.
var idle_mouse:=0.
var gallery_fill:=DirectionalLight3D.new()
const TICK:=1./60.
const CONFIG:="user://preferences.cfg"

func _ready() -> void:
    var package_check:="--test-duels" in OS.get_cmdline_user_args()
    if package_check:automated=true
    rng.randomize()
    play_limit=Engine.max_fps
    get_window().title="Pirates 3D – De Kraken"
    get_window().min_size=Vector2i(956,598)
    if not automated:get_tree().auto_accept_quit=false
    for n in [sea,fx,battle,view,sound]:add_child(n)
    fx.prepare(sea)
    battle.prepare(sea,fx)
    battle.sound.connect(sound.spatial)
    battle.defeated.connect(_finish)
    view.prepare(battle)
    gallery_fill.light_cull_mask=2
    gallery_fill.light_color=Color("ffedce")
    gallery_fill.light_energy=.78
    gallery_fill.rotation_degrees=Vector3(-29.,-11.,0.)
    add_child(gallery_fill)
    if DisplayServer.get_name()!="headless":
        reflections=Reflection.new()
        add_child(reflections)
        reflections.setup(view,sea.mat)
    var overlay:=CanvasLayer.new()
    add_child(overlay)
    overlay.add_child(hud)
    hud.prepare(battle,view,sound)
    hud.action.connect(choose)
    if not automated and history.load(CONFIG)==OK:
        sound.silence(history.get_value("game","mute",false))
        sound.score_on=history.get_value("game","music",true)
        view.motion=history.get_value("game","camera",true)
    home()
    if package_check:preload("res://scripts/package_check.gd").run.call_deferred(self)

func _save() -> void:
    if automated:return
    history.set_value("game","mute",sound.muted)
    history.set_value("game","music",sound.score_on)
    history.set_value("game","camera",view.motion)
    history.save(CONFIG)

func home() -> void:
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    sound.freeze(false)
    battle.begin(Battle.Mode.SOLO,rng.randi())
    gallery_fill.visible=true
    hud.go(Page.HOME)
    home_time=0.
    battle.ships[0].reset(Vector3(3.,0.,1.5),-2.03)
    battle.ships[1].reset(Vector3(-.78,0.,-19.),2.29)
    battle.ships[0].speed=2.31
    battle.ships[1].speed=3.12
    view.menu(0.,0.)

func _showroom(dt:float) -> void:
    home_time+=dt
    var t:=home_time
    var a:=battle.ships[0]
    var b:=battle.ships[1]
    a.heading=-2.03+.165*sin(t*.211)
    a.rotation.y=-a.heading
    a.position=Vector3(3.+sin(t*.19),0.,1.5+.66*cos(t*.27))
    b.heading=2.29+.34*sin(t*.26)
    b.rotation.y=-b.heading
    view.menu(dt,t)
    var axis:=Vector3(cos(view.yaw),0.,-sin(view.yaw))
    var depth:=Vector3(sin(view.yaw),0.,cos(view.yaw))
    b.position=a.position-axis*(9.25+3.04*cos(.18*t))-depth*(20.65+3.7*sin(t*.23))
    for s in battle.ships:
        s.animate(dt)
        fx.wake(s,dt)
    var k:=battle.beast
    var moment:=fmod(t+6.3,25.)
    var amount:=smoothstep(.0,3.8,moment)*(1.-smoothstep(10.,14.,moment))
    if amount>.0:
        k.visible=true
        k.position=a.position+axis*(15.24+.52*cos(t*.4))-depth*(19.5+1.6*cos(t*.2))
        k.head_dir=(k.position-view.position)*Vector3(1.,0.,1.)
        k.head_dir=k.head_dir.normalized()
        k.head_side=.04
        k.head_offset=Vector3.ZERO
        k.spread=.65
        k.watched=true
        k.pose_time+=dt*.67
        k.pose(amount,0.,0.)
    elif k.visible:
        k.visible=false
        sea.set_beast(Vector4(200.,200.,0.,0.),Vector3.ZERO,[])
    battle.update_water(dt)

func start(kind:Battle.Mode,seed_number:=-1) -> void:
    sound.freeze(false)
    battle.beast.watched=false
    battle.begin(kind,rng.randi() if seed_number<0 else seed_number)
    gallery_fill.visible=false
    hud.go(Page.READY)
    previous_count=4
    accumulator=0.
    view.reset()
    view.countdown(0.,0.)
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    idle_mouse=0.

func pause() -> void:
    if hud.page not in [Page.DUEL,Page.READY]:return
    paused_from=hud.page
    pause_clock=hud.age
    hud.go(Page.BREAK)
    sound.freeze(true)
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func resume() -> void:
    if hud.page!=Page.BREAK:return
    hud.go(paused_from)
    hud.age=pause_clock
    sound.freeze(false)
    idle_mouse=0.

func _finish(_loser:int,_kraken:bool) -> void:
    hud.go(Page.END)
    view.begin_finale()

func choose(id:int) -> void:
    match id:
        Action.SOLO:start(Battle.Mode.SOLO)
        Action.LOCAL:start(Battle.Mode.LOCAL)
        Action.WATCH:start(Battle.Mode.WATCH)
        Action.HELP:hud.go(Page.HELP)
        Action.EXIT:shutdown()
        Action.HOME:
            if hud.page==Page.HELP and hud.previous==Page.BREAK:hud.go(Page.BREAK)
            else:home()
        Action.CONTINUE:resume()
        Action.REPLAY:start(battle.mode)
        Action.PAUSE:pause()
        Action.MUTE:
            sound.silence(not sound.muted)
            hud.notify("Geluid uit" if sound.muted else "Geluid aan")
            _save()
        Action.MUSIC:
            sound.score_on=not sound.score_on
            hud.notify("Muziek aan" if sound.score_on else "Muziek uit")
            _save()
        Action.MOTION:
            view.motion=not view.motion
            hud.notify("Dynamische camera" if view.motion else "Rustige camera")
            _save()
        Action.FULLSCREEN:
            var win:=get_window()
            var full:=win.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]
            win.mode=Window.MODE_WINDOWED if full else Window.MODE_FULLSCREEN
        Action.HUD:
            if hud.page in [Page.DUEL,Page.END]:
                hud.clean_view=not hud.clean_view
                hud.toast_t=0.

func _input(event:InputEvent) -> void:
    if not is_node_ready() or closing:return
    if event is InputEventMouse:
        idle_mouse=0.
        Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
        hud.pointer(event)
        return
    if not event is InputEventKey or not event.pressed or event.echo:return
    var key:Key=event.keycode
    if key==KEY_NONE:key=event.physical_keycode
    match key:
        KEY_ESCAPE:
            match hud.page:
                Page.DUEL,Page.READY:pause()
                Page.BREAK:resume()
                Page.RESULT,Page.HELP:choose(Action.HOME)
                Page.END:_result()
                Page.HOME:
                    hud.selected=4
                    hud.hover=-1
            return
        KEY_F11:choose(Action.FULLSCREEN)
        KEY_R,KEY_O:
            var i:=0 if key==KEY_R else 1
            if hud.page==Page.DUEL and battle.human(i):battle.ships[i].recenter()
        KEY_M:choose(Action.MUTE)
        KEY_N:choose(Action.MUSIC)
        KEY_V:choose(Action.MOTION)
        KEY_H:choose(Action.HUD)
        KEY_P:
            if hud.page==Page.BREAK:resume()
            else:pause()
        _:
            if hud.page in [Page.HOME,Page.HELP,Page.BREAK,Page.RESULT]:
                hud.menu_input(key)
            elif hud.page==Page.DUEL:
                if key==KEY_SPACE:battle.fire_press(0)
                if key in [KEY_ENTER,KEY_KP_ENTER]:battle.fire_press(1)

func _notification(what:int) -> void:
    if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready() and not automated:
        shutdown()
    if automated or not is_node_ready():return
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
        # Keep the film running in another window, but spare the laptop GPU.
        Engine.max_fps=mini(30,play_limit) if play_limit>0 else 30
        if battle.mode!=Battle.Mode.WATCH:pause()
    elif what==NOTIFICATION_APPLICATION_FOCUS_IN:
        Engine.max_fps=play_limit

func _result() -> void:
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    hud.go(Page.RESULT)
    sound.ui("victory")

func _process(real_delta:float) -> void:
    advance(minf(real_delta,.067))

func advance(dt:float) -> void:
    hud.tick(dt)
    sound.step(dt,battle.beast.strength,hud.page in [Page.DUEL,Page.END],battle.ships[0].position)
    match hud.page:
        Page.HOME:_showroom(dt)
        Page.HELP:
            if hud.previous!=Page.BREAK:_showroom(dt)
        Page.READY:
            var n:=3-floori(hud.age/.75)
            if n!=previous_count:
                sound.ui("tap" if n>0 else "bell")
                previous_count=n
            view.countdown(dt,hud.age)
            for s in battle.ships:s.animate(dt)
            battle.update_water(dt)
            if hud.age>=2.25:hud.go(Page.DUEL)
        Page.DUEL:
            idle_mouse+=dt
            if idle_mouse>2.65 and not automated:Input.mouse_mode=Input.MOUSE_MODE_HIDDEN
            battle.screen_right=Vector3(cos(view.yaw),0.,-sin(view.yaw))
            accumulator+=dt
            while accumulator>=TICK and battle.loser<0:
                battle.step(TICK,view.position)
                accumulator-=TICK
            battle.update_water(dt)
            view.duel(dt)
        Page.END:
            var scaled:=dt*lerpf(.26,1.,smoothstep(.68,2.1,hud.age))
            battle.finale(scaled,view.position)
            battle.update_water(scaled)
            view.finale(dt,hud.age)
            if hud.age>7.23:_result()
        Page.RESULT:
            if battle.loser>=0:
                battle.finale(dt*.31,view.position)
                battle.update_water(dt*.31)
    if reflections:reflections.sync()

func shutdown() -> void:
    if closing:return
    closing=true
    set_process(false)
    sound.shutdown()
    # Let the audio mixer release active streaming voices before freeing resources.
    await get_tree().process_frame
    await get_tree().process_frame
    await get_tree().create_timer(.22).timeout
    get_tree().quit()
