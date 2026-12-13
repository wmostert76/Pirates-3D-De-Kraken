extends SceneTree
## An input demonstration. The panel only visualizes real InputEventKeys.
## No teleporting, modified aim vectors or altered simulation state.
const Game:=preload("res://scripts/lagoon.gd")
var g:=Game.new()
var held:=KEY_NONE
var display:=Control.new()
var phase:=-1
var target_dir:=Vector2.ZERO
var failure_count:=0
var start_pixel:=Vector2.ZERO
var start_yaw:=0.
var end_pixel:=Vector2.ZERO
const STEPS:=[
    [KEY_NONE,79,"Het vizier volgt de Blauwe Storm",0,0],
    [KEY_A,21,"Naar links",-1,0],
    [KEY_NONE,12,"",0,0],
    [KEY_W,18,"Omhoog",0,-1],
    [KEY_NONE,12,"",0,0],
    [KEY_D,26,"Naar rechts",1,0],
    [KEY_NONE,12,"",0,0],
    [KEY_S,22,"Omlaag",0,1],
    [KEY_NONE,46,"Het vizier blijft op dezelfde plek",0,0],
    [KEY_A,26,"Shift + A    ·    Fijn naar links",-1,0,true],
    [KEY_NONE,12,"",0,0],
    [KEY_R,8,"Terug naar het schip",0,0],
    [KEY_NONE,16,"Het vizier volgt de Blauwe Storm",0,0],
    [KEY_SPACE,10,"Salvo!",0,0],
    [KEY_NONE,52,"",0,0],
    [KEY_UP,73,"Met de pijltjes vaar je",0,0],
    [KEY_NONE,38,"",0,0]]
var caption:=""
func _initialize():
    g.automated=true
    root.add_child(g)
    call_deferred("run")

func press(code:Key,value:bool):
    if code==KEY_NONE:return
    var e:=InputEventKey.new()
    e.physical_keycode=code
    e.keycode=code
    e.pressed=value
    Input.parse_input_event(e)
    Input.flush_buffered_events()

func paint():
    var h:=g.hud
    var p:=Vector2(h.size.x*.5,h.size.y-50.)
    display.draw_set_transform(p,0.)
    var box:=StyleBoxFlat.new()
    box.bg_color=Color("001320e8")
    box.border_color=Color("f6c971")
    box.set_border_width_all(2)
    box.set_corner_radius_all(14)
    display.draw_style_box(box,Rect2(-282,-32,564,64))
    var x:=-256.
    for key in [KEY_W,KEY_A,KEY_S,KEY_D]:
        var hi:bool=key==held
        display.draw_rect(Rect2(x,-18,36,36),Color("ff5245") if hi else Color("144353"))
        display.draw_string(h.BOLD,Vector2(x,7),OS.get_keycode_string(key),HORIZONTAL_ALIGNMENT_CENTER,36,21,Color("fff9e8"))
        x+=43.
    display.draw_string(h.BOLD,Vector2(-78.,7),caption,HORIZONTAL_ALIGNMENT_CENTER,339,20,Color("ffeaad"))
    display.draw_set_transform(Vector2.ZERO)

func run():
    g.set_process(false)
    g.hud.intro_keys=false
    var layer:=CanvasLayer.new()
    layer.layer=5
    root.add_child(layer)
    layer.add_child(display)
    display.mouse_filter=Control.MOUSE_FILTER_IGNORE
    display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    display.draw.connect(paint)
    g.sound.rng.seed=1234
    g.start(g.Battle.Mode.SOLO,364)
    var vessel:=g.battle.ships[0]
    var enemy:=g.battle.ships[1]
    for i in STEPS.size():
        var step:Array=STEPS[i]
        phase=i
        held=step[0]
        if not step[2].is_empty():caption=step[2]
        target_dir=Vector2(step[3],step[4])
        start_pixel=vessel.sight_center(g.view,enemy)
        start_yaw=g.view.yaw
        var fine:=step.size()==6
        if fine:press(KEY_SHIFT,true)
        press(held,true)
        for k in step[1]:
            g.advance(1./30.)
            display.queue_redraw()
            await process_frame
        press(held,false)
        if fine:press(KEY_SHIFT,false)
        end_pixel=vessel.sight_center(g.view,enemy)
        if target_dir.length()>.5:
            var delta:=end_pixel-start_pixel
            print("TRACE ",step[2]," ",start_pixel," to ",end_pixel," change ",delta)
            if absf(delta.cross(target_dir))>.4:failure_count+=1
            if fine:
                if absf(delta.dot(target_dir)-103.*step[1]/30.)>.25:failure_count+=1
            elif delta.dot(target_dir)<100.:failure_count+=1
        if i==8 and (absf(start_yaw-g.view.yaw)<.0001 or end_pixel.distance_to(start_pixel)>.4):failure_count+=1
        if held==KEY_R and vessel.manual:failure_count+=1
    if g.battle.total_shots[0]==0 or vessel.speed<1.:failure_count+=1
    print("SIGHT failures ",failure_count)
    if failure_count>0:quit(1)
    else:g.shutdown()
