extends Control
## Painted in logical canvas coordinates so the same overlays fit 16:9, 16:10
## and narrower windows. Only the actual button shapes participate in picking.
const Battle:=preload("res://scripts/battle.gd")
const Ship:=preload("res://scripts/ship.gd")
const Beast:=preload("res://scripts/kraken.gd")
const Director:=preload("res://scripts/director.gd")
const Sound:=preload("res://scripts/sound.gd")
const Banter:=preload("res://scripts/banter.gd")
const Cabin:=preload("res://scripts/cabin.gd")
const Logbook:=preload("res://scripts/logbook.gd")
const Crew:=Ship.Crew
const CAPTAINS:=preload("res://ui/captains.png")
const TREASURES:=preload("res://ui/koko.png")
const FACE:=preload("res://ui/Fraunces-600.ttf")
const TEXT:=preload("res://ui/Figtree-500.ttf")
const BOLD:=preload("res://ui/Figtree-700.ttf")
const CREST:=preload("res://ui/crest.svg")
const TITLE:=preload("res://ui/wordmark.svg")
const GOLD:=Color("f7cd78")
const PALE:=Color("fff1c4")
const PAPER:=Color("fff9e8")
const INK:=Color("061525")
const NAVY:=Color("0a2737")
const SILVER:=Color("b2d1d6")
const SHADOW:=Color("040e1cdd")
const BRONZE:=Color("985d2f")
const U:=Vector2.UP
const R:=Vector2.RIGHT
enum Page {HOME, HELP, READY, DUEL, BREAK, END, RESULT, CABIN}
enum Action {SOLO, LOCAL, WATCH, HELP, EXIT, HOME, CONTINUE, REPLAY, MUTE, MUSIC, MOTION, FULLSCREEN, PAUSE, HUD,
    CABIN, PARTY, MUSIC_DOWN, MUSIC_UP, NEXT_TUNE, VOICES, BANTER, KOKO, CAPTAIN, LEVEL, BRAM, ZORA, SUNSET}
const MODES:=["Eén speler","Twee spelers","Cinematic Battle"]
const MODES_DESC:=["Neem het op tegen de computer","Speel samen op één toetsenbord","Kijk toe terwijl twee kapiteins strijden"]
var battle:Battle
var camera:Director
var sound:Sound
var chat:=Banter.new()
var cabin:=Cabin.new()
var book:=Logbook.new()
var page:=Page.HOME
var previous:=Page.HOME
var time:=0.
var age:=0.
var selected:=0
var hover:=-1
var pressed:=-1
var buttons:Array[Dictionary]=[]
var toast:=""
var toast_t:=0.
var toast_team:=-1
var clean_view:=false
var intro_keys:=true
var hp_display:Array[float]=[100.,100.]
signal action(id:int)

func prepare(state:Battle,view:Director,audio:Sound) -> void:
    battle=state
    camera=view
    sound=audio
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    battle.cue.connect(notify)
    chat.prepare(state,audio)
    add_child(cabin)

func go(next:Page) -> void:
    previous=page
    page=next
    cabin.open(page==Page.CABIN)
    age=0.
    hover=-1
    pressed=-1
    selected=0
    buttons.clear()
    toast_t=0.
    if page==Page.READY and previous!=Page.BREAK:
        chat.reset(battle.rng.seed)
        hp_display=[100.,100.]
    if page==Page.DUEL and previous==Page.READY:chat.greet()
    if page==Page.HOME:chat.bird_left=0.
    if page==Page.HOME or page==Page.READY:clean_view=false
    Input.set_default_cursor_shape(Input.CURSOR_ARROW)
    queue_redraw()

func notify(message:String,team:=-1) -> void:
    if team>=0 and clean_view and not battle.human(team):return
    toast=message
    toast_t=2.24
    toast_team=team

func tick(dt:float) -> void:
    time+=dt
    age+=dt
    if page==Page.DUEL:
        chat.quiet=clean_view
        chat.tick(dt)
    if page==Page.HOME:chat.bird_left=maxf(0.,chat.bird_left-dt)
    cabin.step(dt,camera.motion)
    toast_t=maxf(0.,toast_t-dt)
    for i in 2:
        hp_display[i]=move_toward(hp_display[i],float(battle.ships[i].hp),dt*8.6)
    queue_redraw()

func pick(p:Vector2) -> int:
    for i in buttons.size():
        if buttons[i].area.has_point(p):return i
    return -1

func pointer(event:InputEvent) -> void:
    if event is InputEventMouseMotion:
        var idx:=pick(event.position)
        if idx!=hover:
            hover=idx
            Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if idx>=0 else Input.CURSOR_ARROW)
            if idx>=0:
                selected=idx
                sound.ui("tap")
    elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        var idx:=pick(event.position)
        if event.pressed:
            pressed=idx
            if idx>=0:selected=idx
        elif idx>=0 and idx==pressed:
            pressed=-1
            choose(idx)
        else:pressed=-1

func choose(i:int) -> void:
    if i<0 or i>=buttons.size():return
    sound.ui("select")
    action.emit(buttons[i].id)

func menu_input(key:Key) -> void:
    if buttons.is_empty():return
    if key in [KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT,KEY_TAB]:
        selected=posmod(selected+(-1 if key in [KEY_UP,KEY_LEFT] else 1),buttons.size())
        hover=-1
        sound.ui("tap")
    elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
        choose(selected)
    elif page==Page.HOME and key in [KEY_1,KEY_2,KEY_3]:
        choose(key-KEY_1)

func _draw() -> void:
    if not is_instance_valid(battle):return
    buttons.clear()
    match page:
        Page.HOME:home()
        Page.CABIN:cabin_menu()
        Page.HELP:help()
        Page.READY:
            status()
            countdown()
        Page.DUEL:
            if not clean_view:
                if battle.beast.phase not in [Beast.Stage.RISE,Beast.Stage.GRIP]:
                    for i in 2:
                        if battle.human(i):sight(i)
                status()
                if intro_keys and age<10. and battle.beast.phase==Beast.Stage.DEEP:controls(1.-smoothstep(8.,10.,age))
            if not clean_view or (is_instance_valid(battle.beast.victim) and battle.human(battle.beast.victim.team)):danger()
        Page.BREAK:pause_menu()
        Page.END:
            if not clean_view:letterbox()
        Page.RESULT:result()
    if page in [Page.HOME,Page.READY] and age<.315:
        draw_rect(Rect2(Vector2.ZERO,size),Color(INK,1.-smoothstep(.0,.315,age)))
    if toast_t>0.:
        var a:=minf(1.,toast_t*2.7)
        var v:=Vector2(size.x*.5,180. if page==Page.DUEL else size.y-114.)
        var w:=maxf(318.,BOLD.get_string_size(toast,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x+84.)
        panel(v,Vector2(w,53),Color(INK,a*.93),Color(GOLD,a*.62),12)
        label(toast,v,22,Color(PAPER,a),BOLD)
        if toast_team>=0:gem(v-R*(w*.5-25.),6.,Ship.TINT[toast_team])
    if page==Page.DUEL and not clean_view and battle.beast.phase not in [Beast.Stage.RISE,Beast.Stage.GRIP]:
        for i in 2:
            if battle.human(i):crosshair(i)

# Small 2D drawing vocabulary shared by the pause screen, HUD and home screen.
func label(s:String,p:Vector2,px:int,col:=PAPER,font:Font=TEXT,align:=0,outline:=0) -> void:
    var rect:=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
    var at:=p+Vector2(-rect.x*(align+1)*.5,(font.get_ascent(px)-font.get_descent(px))*.5)
    at=at.round()
    if outline>0:draw_string_outline(font,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,outline,SHADOW)
    draw_string(font,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func spaced(s:String,p:Vector2,px:int,col:Color,space:=4.,font:Font=BOLD) -> void:
    var width:=(s.length()-1)*space
    for ch in s:width+=font.get_string_size(ch,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
    var x:=p.x-width*.5
    for ch in s:
        label(ch,Vector2(x,p.y),px,col,font,-1)
        x+=font.get_string_size(ch,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+space

func quad(rect:Rect2,a:Color,b:Color,vertical:=false) -> void:
    var p:=rect.position
    var end:=rect.end
    draw_polygon(PackedVector2Array([p,Vector2(end.x,p.y),end,Vector2(p.x,end.y)]),PackedColorArray([a,a if vertical else b,b,b if vertical else a]))

func gem(p:Vector2,r:float,c:Color) -> void:
    draw_colored_polygon(PackedVector2Array([p+U*r,p+R*r,p-U*r,p-R*r]),c)

func border(center:Vector2,sz:Vector2,cut:=10.) -> PackedVector2Array:
    var l:=center.x-sz.x*.5
    var r:=center.x+sz.x*.5
    var top:=center.y-sz.y*.5
    var b:=center.y+sz.y*.5
    return PackedVector2Array([Vector2(l,top+cut),Vector2(l+cut,top),Vector2(r-cut,top),Vector2(r,top+cut),
        Vector2(r,b-cut),Vector2(r-cut,b),Vector2(l+cut,b),Vector2(l,b-cut),Vector2(l,top+cut)])

func panel(p:Vector2,sz:Vector2,fill:Color,line:Color,cut:=11.,stroke:=1.6) -> void:
    var points:=border(p,sz,cut)
    draw_colored_polygon(points.slice(0,8),fill)
    if line.a>.0:draw_polyline(points,line,stroke,true)

func rule(p:Vector2,w:float,c:=GOLD) -> void:
    for side:float in [-1.,1.]:
        var d:=R*side
        draw_line(p+d*11.,p+d*w,c,1.3,true)
        gem(p+d*w,3.,c)
    gem(p,6.,c)

func icon(id:int,p:Vector2,c:Color,scale_factor:=1.) -> void:
    draw_set_transform(p,0.,Vector2.ONE*scale_factor)
    match id:
        Action.SOLO,Action.LOCAL:
            var count:=1 if id==Action.SOLO else 2
            for i in count:
                var pos:=Vector2.ZERO if count==1 else Vector2(i*15.-7.5,4.-i*7.)
                var k:=1. if count==1 else .741
                draw_set_transform(p+pos*scale_factor,0.,Vector2.ONE*scale_factor*k)
                draw_colored_polygon(PackedVector2Array([Vector2(-16,7),Vector2(16,7),Vector2(10,14),Vector2(-9,14)]),c)
                draw_line(Vector2(-2,6),Vector2(-2,-16),c,2.,true)
                draw_colored_polygon(PackedVector2Array([Vector2(1,-13),Vector2(14,3),Vector2(1,3)]),c)
                draw_colored_polygon(PackedVector2Array([Vector2(-5,-9),Vector2(-5,3),Vector2(-14,3)]),c)
                draw_colored_polygon(PackedVector2Array([Vector2(-3,-16),Vector2(-14,-14),Vector2(-3,-11)]),c)
        Action.WATCH:
            var pts:=PackedVector2Array()
            for i in 33:
                var a:=i*PI/16.
                pts.append(Vector2(17.*cos(a),10.*sin(a)*absf(sin(a))))
            draw_polyline(pts,c,2.4,true)
            draw_circle(Vector2.ZERO,5.7,c,true,-1.,true)
        Action.HELP:
            for side:float in [-1.,1.]:
                var points:=PackedVector2Array([Vector2(0,10),Vector2(12*side,7),Vector2(12*side,-10),Vector2(0,-7),Vector2(0,10)])
                draw_polyline(points,c,2.,true)
        Action.CABIN:
            draw_arc(Vector2.ZERO,11.,0.,TAU,32,c,1.9,true)
            draw_circle(Vector2.ZERO,3.8,c,true,-1.,true)
            for i in 8:
                var ray:=Vector2.from_angle(PI*i*.25)
                draw_line(ray*3.,ray*16.,c,1.86,true)
                draw_circle(ray*16.,2.,c,true,-1.,true)
        Action.EXIT,Action.HOME:
            draw_polyline(PackedVector2Array([Vector2(1,-10),Vector2(-10,-10),Vector2(-10,10),Vector2(1,10)]),c,2.2,true)
            draw_line(Vector2(-3,0),Vector2(12,0),c,2.2,true)
            draw_polyline(PackedVector2Array([Vector2(6,-6),Vector2(12,0),Vector2(6,6)]),c,2.2,true)
        Action.MUTE:
            draw_colored_polygon(PackedVector2Array([Vector2(-12,-4),Vector2(-7,-4),Vector2(0,-11),Vector2(0,11),Vector2(-7,4),Vector2(-12,4)]),c)
            if not sound.muted:
                for r in [7,12]:draw_arc(Vector2(-1,0),r,-.84,.84,16,c,2.,true)
            else:
                draw_line(Vector2(5,-4),Vector2(13,4),c,2.6,true)
                draw_line(Vector2(5,4),Vector2(13,-4),c,2.6,true)
        Action.MUSIC:
            draw_circle(Vector2(-8,7),4.,c,true,-1.,true)
            draw_circle(Vector2(6,4),4.,c,true,-1.,true)
            draw_polyline(PackedVector2Array([Vector2(-5,7),Vector2(-5,-8),Vector2(9,-11),Vector2(9,4)]),c,2.6,true)
            if not sound.score_on:draw_line(Vector2(-11,-11),Vector2(12,11),c,3.,true)
        Action.FULLSCREEN:
            for i in 4:
                draw_set_transform(p,i*PI*.5,Vector2.ONE*scale_factor)
                draw_polyline(PackedVector2Array([Vector2(-10,-3),Vector2(-10,-10),Vector2(-3,-10)]),c,2.41,true)
        Action.MOTION:
            draw_arc(Vector2.ZERO,11.,.1,TAU-.671,31,c,2.,true)
            draw_line(Vector2(-4,1),Vector2(9,-10),c,3.,true)
            if not camera.motion:draw_line(Vector2(-12,-12),Vector2(12,12),c,2.5,true)
        Action.PAUSE:
            draw_rect(Rect2(-8,-10,5,20),c)
            draw_rect(Rect2(3,-10,5,20),c)
        Action.CONTINUE:
            draw_colored_polygon(PackedVector2Array([Vector2(-8,-13),Vector2(12,0),Vector2(-8,13)]),c)
        Action.REPLAY:
            draw_arc(Vector2.ZERO,11.,-.82,4.04,32,c,2.4,true)
            draw_polyline(PackedVector2Array([Vector2(-7,-14),Vector2(-7,-6),Vector2(1,-6)]),c,2.4,true)
    draw_set_transform(Vector2.ZERO)

func bind(id:int,p:Vector2,sz:Vector2) -> bool:
    var focused:=selected==buttons.size()
    buttons.append({"id":id,"area":Rect2(p-sz*.5,sz)})
    return focused

func button(id:int,text:String,center:Vector2,w:=416.,h:=69.,number:=0) -> void:
    var sz:=Vector2(w,h)
    var down:=buttons.size()==pressed
    var active:=bind(id,center,sz)
    var p:=center+Vector2(0,3 if down else 0)
    var ink:=INK if active else PAPER
    var tint:=Color("57331d") if active else GOLD
    panel(p+Vector2(0,5),sz,Color("02081497"),Color("050f17ad"),14.)
    if active:
        panel(p,sz,Color("ecc070"),Color("ffefb0"),12.,2.)
        var points:=border(p,sz-Vector2(5,5),10.)
        var light:=Color("ffe590")
        var shadow:=Color("e69e3f")
        draw_polygon(points.slice(0,8),PackedColorArray([light,light,light,light,shadow,shadow,shadow,shadow]))
        draw_polyline(border(p,sz-Vector2(11,11),9.),Color("97501eae"),1.,true)
        gem(p-R*(w*.5+14.),5.5,GOLD)
        gem(p+R*(w*.5+14.),5.5,GOLD)
    else:
        panel(p,sz,Color("082238ee"),Color("c69e5dce"),12.,1.64)
        draw_line(p+Vector2(-w*.5+15,-h*.5+4),p+Vector2(w*.5-15,-h*.5+4),Color("ffffff19"),1.)
    icon(id,p-R*(w*.5-42.),tint,.94)
    label(text,p,26,ink,FACE)
    if number:
        var at:=p+R*(w*.5-35.)
        draw_circle(at,13.,Color(tint,.54),false,1.64,true)
        label(str(number),at,16,tint,BOLD)
    else:gem(p+R*(w*.5-35.),4.,tint)

func round_button(id:int,p:Vector2,tag:String,small:=false) -> void:
    var active:=bind(id,p,Vector2(52.,52.))
    var col:=GOLD if active else PALE
    draw_circle(p,24.,Color("051928ed"),true,-1.,true)
    draw_circle(p,23.,Color(col,1. if active else .71),false,1.8,true)
    if active:draw_circle(p,19.,Color("b886413d"),true,-1.,true)
    icon(id,p,col,.88 if small else 1.)
    if active and not tag.is_empty():
        var w:=TEXT.get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+32.
        var at:=Vector2(minf(p.x,size.x-w*.5-17.),p.y-51.)
        panel(at,Vector2(w,35.),Color("031623ed"),Color("d4b57171"),7.)
        label(tag,at,17,PALE)

func compass(p:Vector2,r:float,a:float) -> void:
    var c:=Color(GOLD,a)
    for radius in [.68,.86,.92,1.]:draw_arc(p,r*radius,0.,TAU,144,c,1.35,true)
    for i in 72:
        var v:=Vector2.from_angle(PI*i/36.)
        draw_line(p+v*r*.86,p+v*r*(.919 if i%3==0 else .888),c,1.25,true)
    for i in 16:
        var v:=Vector2.from_angle(PI*i/8.)
        var tip:=r*(1.07 if i%4==0 else .82 if i%2==0 else .53)
        var cross:=v.orthogonal()*r*.065
        draw_colored_polygon(PackedVector2Array([p,p+v*tip,p+cross+v*r*.12]),c)
        draw_line(p+v*tip,p-cross+v*r*.12,c,1.,true)

func home() -> void:
    var x:=maxf(322.,size.x*.224)
    var y:=size.y*.5
    var mid:=Vector2(x,y)
    var h:=size.y
    quad(Rect2(0,0,x*1.41,h),Color("021626fe"),Color("042034f8"))
    quad(Rect2(x*1.41,0,x*1.36,h),Color("042034f8"),Color("02172500"))
    quad(Rect2(0,h-158,size.x,158.),Color("03132300"),Color("03132388"),true)
    compass(Vector2(x*.85,y*.765),x*.928,.069)
    for i in 8:
        var d:=Vector2.from_angle(i*PI/4.)
        draw_line(Vector2(x*.85,y*.765),Vector2(x*.85,y*.765)+d*1067.,Color("f8ce720c"),1.1,true)
    # A shield, custom lettering and twin points on the compass rose.
    var rise:=sin(time*1.47)*3.3
    var top:=mid+U*314.+Vector2(0,rise)
    for side:float in [-1.,1.]:
        var d:=R*side
        draw_line(top+d*105.,top+d*189.,GOLD,1.15,true)
        draw_line(top+d*108.+U*6.,top+d*153.+U*6.,Color(GOLD,.47),1.,true)
        gem(top+d*203.,5.,GOLD)
    for i in 2:
        var pose:=Banter.Mood.WINK
        if selected==1 or selected==2:
            if fmod(time+float(i)*.67,4.6)<1.17:pose=Banter.Mood.LAUGH
        var center:=top+Vector2(-148. if i==0 else 148.,6.+4.*sin(1.75*time+i*PI))
        var chosen:=battle.solo_team==i
        var featured:=chosen or (selected>=6 and selected==6+i)
        if chosen:draw_arc(center,68.,0.,TAU,55,Color(GOLD,.74),2.95,true)
        portrait(i,center,151. if featured else 134.,pose,-.12 if i==0 else .12,1. if featured else .87,true)
    draw_texture_rect(CREST,Rect2(top-Vector2(94.,93.),Vector2(188.,188.)),false)
    draw_texture_rect(TITLE,Rect2(mid-Vector2(282.,240.),Vector2(564.,153.4)),false)
    spaced("DE KRAKEN",mid+U*100.,26,PALE,8.5,FACE)
    rule(mid+U*60.,189.,Color("ceaa68"))
    for i in 3:button(i,MODES[i],mid+Vector2(0,3.+i*80.),434.,67.,i+1)
    var mode:=selected if selected<3 else 0
    var hint:String=MODES_DESC[mode] if mode!=0 else "Solo als %s    ·    Wissel met A of D"%Crew.SHORT[battle.solo_team]
    label(hint,mid-U*222.,18,SILVER,TEXT)
    var below:=mid-U*369.
    for i in 2:
        var id:=Action.HELP if i==0 else Action.EXIT
        var p:=below+R*(-109. if i==0 else 109.)
        var hot:=bind(id,p,Vector2(198,53))
        var tint:=GOLD if hot else PAPER
        icon(id,p-R*62.,tint,.87)
        label("Speluitleg" if i==0 else "Afsluiten",p+R*15.,20,tint,BOLD)
        if hot:draw_line(p+Vector2(-78.,21.),p+Vector2(75.,21.),GOLD,1.6,true)
    gem(below,3.8,Color(GOLD,.58))
    button(Action.CABIN,"Kapiteinshut",mid-U*289.,366.,59.)
    for i in 2:
        bind(Action.BRAM if i==0 else Action.ZORA,top+R*(i*296.-148.),Vector2(145.,144.))
    parrot_button(Vector2(size.x-117.,size.y-189.))
    settings(Vector2(size.x-54.,size.y-52.))

func settings(p:Vector2) -> void:
    round_button(Action.MUTE,p-R*186.,"Geluid  ·  M")
    round_button(Action.MUSIC,p-R*124.,"Muziek  ·  N")
    round_button(Action.MOTION,p-R*62.,"Camera  ·  V")
    round_button(Action.FULLSCREEN,p,"Volledig scherm  ·  F11")

func keycap(p:Vector2,s:String,w:float,c:=PALE,alpha:=1.) -> void:
    panel(p+Vector2(0,2.),Vector2(w,33.),Color(INK,alpha*.95),Color(c,alpha*.45),5.)
    panel(p,Vector2(w,32.),Color(NAVY,alpha*.98),Color(c,alpha*.82),5.)
    label(s,p,17,Color(c,alpha),BOLD)

func overlay(center:Vector2,sz:Vector2) -> void:
    draw_rect(Rect2(Vector2.ZERO,size),Color("03111f99"))
    compass(center,sz.y*.76,.09)
    panel(center+Vector2(0,8.),sz+Vector2(4,4),Color("00071786"),Color("000717a9"),30.)
    panel(center,sz,Color("051c2af9"),GOLD,30.,2.)
    draw_polyline(border(center,sz-Vector2(14,14),26.),Color("c49f605d"),1.25,true)
    for x:float in [-1.,1.]:
        for y:float in [-1.,1.]:
            gem(center+Vector2(x*(sz.x*.5-29.),y*(sz.y*.5-29.)),4.36,GOLD)

func help() -> void:
    var p:=size*.5
    overlay(p,Vector2(986.,828.))
    spaced("HANDLEIDING",p+U*363.,17,GOLD,4.)
    label("Zo win je het duel",p+U*311.,44,PAPER,FACE)
    rule(p+U*267.,249.)
    label("Vaar solo met de pijltjes. Beweeg het rode vizier vrij met WASD.",p+U*237.,21,PAPER)
    label("Houd Shift vast om fijn te richten. Speler 2 gebruikt U met IJKL.",p+U*207.,18,PALE,BOLD)
    for i in 2:
        var c:=p+R*(i*435.-217.5)
        var tint:=Ship.TINT[i].lightened(.31)
        label("Solo   ·   Speler 1" if i==0 else "Speler 2",c+U*166.,26,tint,FACE)
        var keys:=["Z","X","Q","E","A","D","W","S","R","Spatie"] if i==0 else ["↑","↓","←","→","J","L","I","K","O","Enter"]
        for j in 6:
            var y:=-120.+j*44.
            if j<4:
                for k in 2:keycap(c+Vector2(-158.+46.*k,y),keys[2*j+k],39.,tint)
            else:keycap(c+Vector2(-135.,y),keys[j+4],85.,tint)
            label(["Vaart maken / remmen","Sturen naar links / rechts","Richten naar links / rechts","Richten omhoog / omlaag","Vizier terug op het schip","Salvo afvuren"][j],c+Vector2(-68.,y),19,PAPER,TEXT,-1)
    draw_line(p+U*178.,p-U*122.,Color(GOLD,.27),1.4)
    if battle.loot.enabled:
        for i in 2:
            var x:=p+Vector2(-369.+i*412.,160.)
            atlas(TREASURES,1-i,1,x,62.)
            label("Rumvat" if i==0 else "Admiraal Kwak",x+Vector2(45,-13),21,PALE,BOLD,-1)
            label("Vaar erdoor voor sneller herladen." if i==0 else "Vaar erdoor voor +9 scheepsherstel.",x+Vector2(45,13),17,PAPER,TEXT,-1)
    else:
        label("Vuur drie bommen vanaf de zijkant of twee vanaf de boeg of achtersteven.",p-U*146.,18,SILVER)
        label("Ram met je boeg op snelheid. Hoe harder de botsing, hoe groter de schade.",p-U*177.,19,PALE,BOLD)
    panel(p-U*244.,Vector2(834,87),Color("321e3c"),Color("c282a5"),14.)
    label("Gegrepen door de Kraken?",p-U*226.,23,PALE,FACE)
    label("Raak drie armen in acht seconden. Druk voor elke bom opnieuw.",p-U*261.,20,PAPER)
    label("Esc   Pauze       ·       H   Spelmeters       ·       V   Camera       ·       M   Geluid       ·       F11   Volledig scherm",p-U*319.,17,SILVER)
    button(Action.HOME,"Terug",p-U*366.,268.,54.)

func pause_menu() -> void:
    var p:=size*.5
    overlay(p,Vector2(591,678))
    for i in 2:
        portrait(i,p+Vector2((i*2-1)*76.,-243.),139.,chat.look[i],(i*2-1)*.06)
    label("Gepauzeerd",p+U*113.,49,PALE,FACE)
    rule(p+U*63.,148.)
    button(Action.CONTINUE,"Verder spelen",p+U*5.,404.,59.)
    button(Action.REPLAY,"Opnieuw",p-U*71.,404.,59.)
    button(Action.HELP,"Speluitleg",p-U*147.,404.,59.)
    button(Action.HOME,"Hoofdmenu",p-U*223.,404.,59.)
    settings(Vector2(size.x-54.,size.y-52.))
    var at:=p-U*291.
    var on:=bind(Action.CABIN,at,Vector2(335,48))
    label("Kapiteinshut   ·   T",at,20,GOLD if on else SILVER,BOLD)

func seconds(t:float) -> String:
    return "%02d:%02d"%[floori(t/60.),floori(t)%60]

# Draw in canvas coordinates after projecting the same sockets and landing
# points used by the game. The outline stays readable across bright crests.
func sight(i:int) -> void:
    var s:=battle.ships[i]
    var foe:=battle.ships[1-i]
    var target:=s.aim_point(foe)
    var sockets:=s.muzzles(target)
    var active:=smoothstep(0.,.53,s.aim_focus)
    var tint:=Ship.TINT[i].lightened(.26)
    if s.aim_blocked():return
    var ready:=s.cooldown<=.0
    # Do not draw the next volley over the current muzzle flashes.
    var guide:=smoothstep(.41,.82,s.reload_span-s.cooldown)
    var strength:=((.79 if ready else .32)+.21*active)*guide
    # Project a broad translucent lane between the outermost ports and
    # the impact area. Each shot has its own moving dash line within it.
    var nose:=(target-s.position).normalized()
    var lateral:=nose.cross(Vector3.UP)
    var half_width:=3.92 if sockets.size()==3 else 2.67
    var a0:=sockets[0].global_position
    var a1:=sockets[-1].global_position
    if (a0-a1).dot(lateral)>0.:
        var swap:=a0
        a0=a1
        a1=swap
    var lanes:=[Vector2.ZERO,Vector2.ZERO]
    var fade:=(1. if battle.mode==Battle.Mode.SOLO else .63)*strength
    for m in 13:
        var frac:=float(m)/12.
        var left:Vector3=a0.lerp(target+Vector3.UP*.43-lateral*half_width,frac)
        var right:Vector3=a1.lerp(target+Vector3.UP*.43+lateral*half_width,frac)
        var l:=camera.unproject_position(left)
        var r:=camera.unproject_position(right)
        if m>0:
            var corner:=PackedVector2Array([lanes[0],lanes[1],r,l])
            var hull:=Geometry2D.convex_hull(corner)
            if hull.size()>=4 and absf((r-l).cross(lanes[0]-l))>.5:
                hull.resize(hull.size()-1)
                draw_colored_polygon(hull,Color(tint.lerp(PAPER,.43),fade*(.065+.24*frac)))
            for edge in 2:
                var dst:=l if edge==0 else r
                draw_line(lanes[edge],dst,Color(INK,fade*.56),4.3,true)
                draw_line(lanes[edge],dst,Color(PAPER,fade*.95),2.15,true)
        lanes[0]=l
        lanes[1]=r
    var across:Vector2=lanes[1]-lanes[0]
    for side in 2:
        var sign_dir:=1. if side==0 else -1.
        var end:Vector2=lanes[side]+sign_dir*across*.16
        draw_line(lanes[side],end,Color(INK,fade),7.,true)
        draw_line(lanes[side],end,Color(PALE,fade),4.,true)
    var edge_points:=PackedVector2Array()
    for socket in sockets:
        var dest:=battle.landing(s,target,socket)
        var start:=camera.unproject_position(socket.global_position)
        var end:=camera.unproject_position(dest+Vector3.UP*.43)
        var span:=end-start
        if span.length()<1.:continue
        var n:=span.normalized().orthogonal()
        var a:=start+n*2.
        var b:=end+n*9.
        draw_colored_polygon(PackedVector2Array([a,b,end-n*9.,start-n*2.]),Color(tint,.14*strength))
        draw_line(start,end,Color(INK,.55*strength),4.1,true)
        draw_dashed_line(start,end,Color(PAPER,strength),2.35,12.,true,true)
        var step:=fposmod(time*.89,.84)+.06
        draw_circle(start+span*step,3.,Color(PALE,strength),true,-1.,true)
        draw_circle(end,5.,Color(INK,guide*.76),true,-1.,true)
        draw_circle(end,3.4,Color(tint,guide),true,-1.,true)
        edge_points.append(end)
    if edge_points.size()>1:
        draw_line(edge_points[0],edge_points[-1],Color(tint,.82*guide),2.,true)
func crosshair(i:int) -> void:
    var ship:=battle.ships[i]
    var foe:=battle.ships[1-i]
    var center:=ship.sight_center(camera,foe)
    var future:=(foe.position+foe.velocity*(battle.flight_time(ship,ship.aim_point(foe))+.07)).limit_length(Ship.LIMIT)
    var lead:=camera.unproject_position(future)
    var radius:=22. if ship.fine_aim else 27. if ship.manual else 24.
    var shade:=Color("170d1ce6")
    var color:=Color("ff3034") if ship.controller==0 else Color("28bcff")
    # Keep the outline a constant screen thickness, even over sail cloth.
    for j in 4:
        var a:=j*PI*.5
        var spoke:=Vector2.from_angle(a)
        for width:float in [7.,4.]:
            var tint:=shade if width>5. else color
            draw_arc(center,radius,a+.14,a+PI*.5-.14,21,tint,width,true)
            draw_line(center+spoke*(radius-10.),center+spoke*(radius+6.),tint,width,true)
        if ship.fine_aim:
            draw_arc(center,radius+6.,a+.48,a+PI*.5-.48,12,shade,5.,true)
            draw_arc(center,radius+6.,a+.48,a+PI*.5-.48,12,GOLD,2.4,true)
        if ship.prev_move.dot(spoke)>.5:
            var tip:=center+spoke*(radius+6.)
            var across:=spoke.orthogonal()*6.
            var chevron:=PackedVector2Array([tip-spoke*6.+across,tip,tip-spoke*6.-across])
            draw_polyline(chevron,shade,6.6,true)
            draw_polyline(chevron,PALE,3.8,true)
    if ship.cooldown>0.:
        var progress:=clampf(1.-ship.cooldown/ship.reload_span,0.,1.)
        if progress>.001:draw_arc(center,radius-6.,-PI*.5,TAU*progress-PI*.5,45,PALE,2.1,true)
    if ship.aim_blocked():
        for angle:float in [PI*.25,-PI*.25]:
            var p:=Vector2.from_angle(angle)*10.
            draw_line(center-p,center+p,shade,6.,true)
            draw_line(center-p,center+p,PALE,3.,true)
        return
    draw_circle(center,5.1,shade,true,-1.,true)
    draw_circle(center,3.2,PALE if lead.distance_to(center)<radius else color,true,-1.,true)
    if lead.distance_to(center)>radius+9. and Rect2(Vector2(24,128),size-Vector2(48,165)).has_point(lead):
        gem(lead,13.,shade)
        gem(lead,10.,GOLD)
        gem(lead,6.,INK)
        gem(lead,3.,color)

func sailing_strip(i:int,base:Vector2,dir:float) -> void:
    var ship:=battle.ships[i]
    var tint:=Ship.TINT[i].lightened(.45)
    var p:=base+R*dir*287.+Vector2.DOWN*83.
    panel(p,Vector2(346.,37.),Color("041b2ce6"),Color("dac69399"),8.)
    label("Ram" if ship.speed>=4.3 else "Vaart",p-R*135.,16,GOLD if ship.speed>=4.3 else PALE,BOLD)
    var pace:=absf(ship.speed)/Ship.MAX_SPEED
    for k in 10:
        var rect:=Rect2(p+Vector2(-103.+k*8.6,-6.),Vector2(6.6,12.))
        draw_rect(rect,Color("3c5664"))
        rect.size.x*=clampf(pace*10.-k,0.,1.)
        draw_rect(rect,(GOLD if k>=5 else tint) if ship.speed>=0. else Ship.TINT[0])
    var dest:=ship.aim_point(battle.ships[1-i])
    var name_tag:String=Ship.BANK_NAMES[ship.battery(dest)]
    var count:=ship.muzzles(dest).size()
    var info:="%s  ×%d"%[name_tag,count]
    if ship.aim_blocked():info="Eigen schip"
    if ship.trapped:info="Kraken"
    elif battle.ships[1-i].trapped:info="Wachten"
    label(info,p+R*77.,17,PAPER,BOLD)

func status() -> void:
    var width:=456.
    quad(Rect2(0.,0.,size.x,162.),Color("02112292"),Color("01142100"),true)
    for i in 2:
        var ship:=battle.ships[i]
        var dir:=1. if i==0 else -1.
        var start:=Vector2(39. if i==0 else size.x-39.,69.)
        var p:=start+R*width*.5*dir
        var accent:=Ship.TINT[i]
        var edge:=start+R*dir*54.+Vector2.DOWN*14.
        panel(p,Vector2(width,94.),Color("061a2bf0"),Color("eac075ee"),16.,1.9)
        var name_pos:=start+R*dir*132.+U*22.
        label(Ship.TITLE[i],name_pos,23,PALE,FACE,-int(dir))
        var role:="Jij" if battle.mode==Battle.Mode.SOLO and battle.human(i) else "Speler %d"%(i+1) if battle.human(i) else "CPU"
        var far:=start+R*(width-21.)*dir
        label(role,far+U*22.,16,accent.lightened(.47),BOLD,int(dir))
        var bounce:=sin(time*2.35+i*1.52)*1.6
        var pose:=chat.look[i]
        if pose==Banter.Mood.LAUGH:bounce+=absf(sin(time*12.))*4.2
        var tilt:=.024*cos(time*2.+i)+.102*ship.struck*sin(time*31.)
        if not camera.motion:
            tilt=0.
            bounce=0.
        portrait(i,edge+U*bounce,146.+ship.struck*6.,pose,tilt)
        var left:=Vector2(name_pos.x,p.y+5.)
        var span:=width-195.
        var bar:=Rect2(Vector2(minf(left.x,left.x+span*dir),p.y-1.),Vector2(span,12.))
        draw_rect(bar.grow(2.),Color("020c14"))
        draw_rect(bar,Color("303948"))
        var max_hp:=span*hp_display[i]/100.
        draw_rect(Rect2(minf(left.x,left.x+max_hp*dir),p.y-1.,max_hp,12.),Color("ffdc91"))
        var hp:=span*ship.hp/100.
        if hp>0.:
            quad(Rect2(minf(left.x,left.x+hp*dir),p.y-1.,hp,12.),accent.lightened(.31),accent.darkened(.13),true)
        for k in range(1,10):
            var x:=left.x+span*k*.1*dir
            draw_line(Vector2(x,p.y-1.),Vector2(x,p.y+11.),Color("081727ad"),1.45)
        label(str(ship.hp),far-U*4.,18,PALE if ship.hp>=25 else Color("ff8264"),BOLD,int(dir))
        var ctr:=left+Vector2(dir*6.,26.5)
        draw_circle(ctr,5.3,GOLD,true,-1.,true)
        draw_line(ctr+U*5.,ctr+U*8.+R*dir*3.,PALE,1.93,true)
        var fill:=1.-minf(1.,ship.cooldown/(Ship.ESCAPE_RELOAD if ship.trapped else ship.reload_span))
        var source:=ctr+R*dir*13.
        var len_x:=maxf(47.,span-41.)
        draw_line(source,source+R*dir*len_x,Color("425568"),4.,true)
        if fill>.0:draw_line(source,source+R*dir*len_x*fill,GOLD,4.,true)
        var ready:="Klaar" if fill>=1. else ("%.1f s"%(ceilf(ship.cooldown*10.)*.1)).replace(".",",")
        if battle.beast.phase==Beast.Stage.RISE or (battle.beast.phase==Beast.Stage.GRIP and not ship.trapped):
            ready="Wacht"
        label(ready,far-26.*U-R*dir*1.,15,PALE if fill>=1. else SILVER,BOLD,int(dir))
        if ship.struck>.0:draw_polyline(border(p,Vector2(width,94.),16.),Color(accent,ship.struck),3.7,true)
    for i in 2:
        if battle.human(i):sailing_strip(i,Vector2(36. if i==0 else size.x-36.,57.),1. if i==0 else -1.)
        if chat.shown and chat.line_t[i]>.0:speech(i)
        bonus(i)
    var center:=Vector2(size.x*.5,51.)
    panel(center,Vector2(169.,53.),Color("051a29ed"),Color("e2be77ce"),16.)
    label(seconds(battle.elapsed),center-R*18.,24,PAPER,BOLD)
    var focus_icon:=center+R*49.
    var active:=bind(Action.PAUSE,focus_icon,Vector2(61.,53.))
    icon(Action.PAUSE,focus_icon,GOLD if active and hover==0 else PALE,.74)

func controls(alpha:float) -> void:
    var mode:=battle.mode
    quad(Rect2(0.,size.y-133.,size.x,133.),Color(INK,0.),Color(INK,alpha*.77),true)
    var c:=Vector2(size.x*.5,size.y-52.)
    if mode==Battle.Mode.WATCH:
        label("Cinematic Battle     ·     H   Beeld zonder interface     ·     Esc   Pauze",c,19,Color(PAPER,alpha),BOLD)
        return
    for i in (2 if mode==Battle.Mode.LOCAL else 1):
        var p:=c+R*(i*766.-383. if mode==Battle.Mode.LOCAL else 0.)
        var tint:=Ship.TINT[i].lightened(.49)
        panel(p,Vector2(736,67),Color(INK,.84*alpha),Color(tint,.66*alpha),13.)
        var keys:=["← ↑ → ↓" if mode==Battle.Mode.SOLO else "Q Z E X","W A S D","R","Spatie"] if i==0 else ["← ↑ → ↓","I J K L","O","Enter"]
        var tips:=["Varen","Richten","Volgen","Vuren"]
        for j in 4:
            var x:float=[-295.,-102.,66.,221.][j]
            var w:float=[92.,92.,37.,79.][j]
            keycap(p+R*x,keys[j],w,tint,alpha)
            label(tips[j],p+R*(x+w*.5+12.),18,Color(PAPER,alpha),BOLD,-1)

func countdown() -> void:
    if intro_keys:controls(1.)
    var p:=size*.5
    var u:=fmod(age,.75)/.75
    var k:=maxi(1,3-floori(age/.75))
    var a:=1.-smoothstep(.72,1.,u)
    draw_circle(p,62.,Color(INK,.84*a),true,-1.,true)
    draw_arc(p,55.,-PI*.5,TAU*(1.-u)-PI*.5,64,Color(GOLD,a),3.2,true)
    label(str(k),p,64,Color(PALE,a),FACE)

func danger() -> void:
    var kr:=battle.beast
    if kr.phase not in [Beast.Stage.SHADOW,Beast.Stage.RISE,Beast.Stage.GRIP]:return
    var p:=Vector2(size.x*.5,size.y-86.)
    var team:=kr.victim.team
    var me:=battle.human(team)
    var team_name:=Ship.TITLE[team]
    var box:=Color("21112dec")
    var pulse:=.65+.35*sin(time*6.)
    if kr.phase!=Beast.Stage.GRIP:
        panel(p,Vector2(526.,87.),box,Color("f7ad8a"),18.)
        spaced("DE KRAKEN",p+U*15.,23,PALE,5.,FACE)
        var line:="Onder de "+team_name+" beweegt iets…" if kr.phase==Beast.Stage.SHADOW else "De Kraken grijpt de "+team_name+"!"
        label(line,p-U*18.,19,PAPER,BOLD)
        for x:float in [-221.,221.]:gem(p+R*x,7.,Color(GOLD,pulse))
        return
    # The marker follows a bone, not the ship's centre. It remains readable
    # over sails and spray even in the final second of a dive.
    var v:=camera.unproject_position(kr.aim())
    var shade:=Color("ffda62")
    for j in 4:
        draw_arc(v,27.+pulse*3.,PI*.5*j+time*1.7,PI*.5*j+time*1.7+1.11,21,INK,6.,true)
        draw_arc(v,27.+pulse*3.,PI*.5*j+time*1.7,PI*.5*j+time*1.7+1.11,21,shade,3.8,true)
    gem(v,6.,INK)
    gem(v,3.6,PALE)
    panel(p,Vector2(696.,111.),box,Color("fab578"),18.,2.)
    var title:="Raak drie tentakels!" if me else team_name+" in de greep"
    label(title,p+U*22.,25,PAPER,FACE)
    var hint:="Druk opnieuw op "+("Spatie" if battle.ships[team].controller==0 else "Enter") if me else "Drie treffers om te ontsnappen"
    if me and kr.victim.cooldown>0.:hint="Herladen…"
    if me and battle.mode==Battle.Mode.LOCAL:hint=team_name+"   ·   "+hint
    label(hint,p-U*12.,19,PALE if kr.victim.cooldown<=0. else SILVER,BOLD)
    var left:=p-R*298.
    for i in 3:
        var at:=left+R*30.*i
        gem(at,11.,GOLD)
        gem(at,8.,PALE if i<kr.hits else box)
    var left_time:=maxf(0.,Beast.HOLD-kr.timer)
    label(("%.1f s"%left_time).replace(".",","),p+R*276.,25,Color("ff7975") if left_time<3. else PALE,BOLD)
    draw_rect(Rect2(p.x-271,p.y+33.,542.,6.),Color("683047"))
    draw_rect(Rect2(p.x-271,p.y+33.,542.*left_time/Beast.HOLD,6.),Color("ff6953") if left_time<3. else GOLD)

func letterbox() -> void:
    var depth:=size.y*.073*smoothstep(.0,.68,age)
    for py:float in [0.,size.y-depth]:
        draw_rect(Rect2(0.,py,size.x,depth),Color("020c16"))
    if age>1.3:
        var speaker:String="Koko" if battle.loser==2 else Crew.SHORT[1-battle.loser]
        var message:String=speaker+"   “"+chat.winner_line+"”" if chat.shown else "Einde van het duel"
        label(message,Vector2(size.x*.5,size.y-depth*.5),23,PALE,FACE)

func result() -> void:
    var p:=size*.5
    overlay(p,Vector2(824.,756.))
    var loser:=battle.loser
    var title:="Gelijkspel" if loser==2 else Ship.TITLE[1-loser]+" wint!"
    var line:="Beide schepen zijn gezonken."
    if loser!=2:
        var ship:=battle.ships[loser]
        line="De Kraken trok de "+Ship.TITLE[loser]+" de diepte in." if ship.sunk_by_beast else "De "+Ship.TITLE[loser]+" is gezonken."
    spaced("EINDE VAN HET DUEL",p+U*320.,16,GOLD,4.)
    label(title,p+U*261.,48,PALE,FACE)
    label(line,p+U*210.,20,PAPER)
    rule(p+U*168.,247.)
    for i in 2:
        var center:=p+R*(i*364.-182.)
        var won:=i==1-loser
        var y:=absf(sin(time*5.)) * 6. if won and camera.motion else 0.
        portrait(i,center+U*(65.+y),164.,Banter.Mood.LAUGH if won else Banter.Mood.GASP,.064 if won else -.053)
        label(Crew.NAMES[i],center-U*43.,26,Ship.TINT[i].lightened(.36),FACE)
        label("%d / %d treffers"%[battle.total_hits[i],battle.total_shots[i]],center-U*80.,19,PAPER,BOLD)
        label("%d× ontsnapt   ·   Ramschade %d"%[battle.escaped[i],battle.ram_damage[i]],center-U*110.,17,SILVER)
        if battle.loot.enabled:
            atlas(TREASURES,1,1,center+Vector2(-82,151),42.)
            label("× %d"%battle.loot.rum[i],center+Vector2(-38,151),19,PALE,BOLD)
            atlas(TREASURES,0,1,center+Vector2(29,151),42.)
            label("× %d"%battle.loot.ducks[i],center+Vector2(74,151),19,PALE,BOLD)
    var summary:="Speeltijd   "+seconds(battle.elapsed)
    if not book.recent.is_empty():
        summary=("Nieuwe medaille" if book.recent.size()==1 else "Nieuwe medailles")+"   ·   "+"  ·  ".join(book.recent.slice(0,3))
        if book.recent.size()>3:summary+="  +%d"%(book.recent.size()-3)
    label(summary,p-U*222.,20,GOLD,BOLD)
    button(Action.REPLAY,"Opnieuw",p-U*301.-R*165.,301.,64.)
    button(Action.HOME,"Hoofdmenu",p-U*301.+R*165.,301.,64.)

func atlas(sheet:Texture2D,x:int,y:int,p:Vector2,diam:float,angle:=0.,color:=Color.WHITE) -> void:
    draw_set_transform(p,angle)
    var rect:=Rect2(Vector2.ONE*(-diam*.5),Vector2.ONE*diam)
    # Both sheets consist of 3 x 2 square cells with their own alpha channel.
    var cell:=Vector2(sheet.get_width()/3.,sheet.get_height()*.5)
    var src:=Rect2(Vector2(x,y)*cell,cell).grow(-1.)
    draw_texture_rect_region(sheet,rect,src,color)
    draw_set_transform(Vector2.ZERO)

func portrait(team:int,p:Vector2,diam:float,mood:int,angle:=0.,alpha:=1.,small:=false) -> void:
    var r:=diam*.422
    var tone:=Ship.TINT[team]
    draw_circle(p-U*4.,r+5.,Color(INK,alpha*.8),true,-1.,true)
    draw_circle(p,r+3.1,Color(BRONZE,alpha),true,-1.,true)
    draw_circle(p,r+1.5,Color(GOLD,alpha),true,-1.,true)
    draw_circle(p,r-1.,Color(INK,alpha),true,-1.,true)
    draw_circle(p,r-4.,Color(tone.darkened(.44),alpha),true,-1.,true)
    draw_arc(p,r-6.,-.78,2.4,49,Color(tone,alpha*.56),2.3,true)
    if not small:
        for i in 12:
            var v:=Vector2.from_angle(PI*i/6.)
            draw_circle(p+v*r,1.76,Color(PALE,alpha),true,-1.,true)
    atlas(CAPTAINS,mood,team,p+Vector2(1.7,-.8),diam,angle,Color(1.,1.,1.,alpha))

func speech(team:int) -> void:
    var message:=chat.line[team]
    var span:=BOLD.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x
    var dir:=1. if team==0 else -1.
    var margin:=42.
    var w:=span+47.
    var height:=199. if battle.human(team) else 179.
    var p:=Vector2((margin+w*.5) if team==0 else size.x-margin-w*.5,height)
    var tone:=Ship.TINT[team]
    var alpha:=smoothstep(.0,.32,chat.line_t[team])
    var tail:=p-R*dir*(w*.5-51.)+U*19.
    panel(p-U*4.,Vector2(w,49.),Color(INK,alpha*.55),Color(INK,0.),13.)
    panel(p,Vector2(w,49.),Color("fff1c4",alpha),Color("452516",alpha),13.,2.55)
    draw_colored_polygon(PackedVector2Array([tail-U*1.,tail+U*22.+R*dir*4.,tail+R*dir*20.-U]),Color("fff1c4",alpha))
    draw_polyline(PackedVector2Array([tail+U*5.,tail+U*22.+R*dir*4.,tail+R*dir*17.+U*5.]),Color("452516",alpha),2.55,true)
    gem(p+R*dir*(w*.5-13.),3.8,Color(tone.darkened(.15),alpha))
    label(message,p,19,Color("3c2213",alpha),BOLD)

func bonus(team:int) -> void:
    var s:=battle.ships[team]
    var timer:=battle.loot.escorts[team]
    if s.rum_left<=0. and timer<=0.:return
    var rum:=s.rum_left>0.
    var dir:=-1. if team==0 else 1.
    var p:=Vector2(size.x*.5+dir*152.,114.)
    var c:=Ship.TINT[team].lightened(.28)
    panel(p,Vector2(264.,48.),Color("061a2bef"),c,12.,1.7)
    var txt:="Sneller laden" if rum else "Eendenparade"
    if not rum and timer>Battle.Loot.QUACK_TIME-2.7 and battle.loot.last_repair[team]>0:
        txt="+%d hersteld"%battle.loot.last_repair[team]
    var left:=s.rum_left if rum else timer
    atlas(TREASURES,1 if rum else 0,1,p-R*104.,50.,.073*sin(time*4.))
    label(txt,p-R*11.+U*3.,17,PALE,BOLD)
    label(("%.1f"%left).replace(".",",")+" s",p+R*96.+U*3.,15,PAPER,BOLD)
    var fill:=left/(Ship.RUM_TIME if rum else Battle.Loot.QUACK_TIME)
    draw_rect(Rect2(p.x-76.,p.y+11.,185.,3.),Color("405665"))
    draw_rect(Rect2(p.x-76.,p.y+11.,185.*fill,3.),Color("ffcc4a") if rum else Color("35efa5"))

func parrot_button(p:Vector2) -> void:
    var active:=bind(Action.KOKO,p,Vector2(160,166))
    var talking:=chat.bird_left>0.
    var tone:=PALE if active else GOLD
    var bob:=3.7*cos(time*2.7) if camera.motion else 0.
    var pose:=0
    if talking:pose=2 if chat.bird_gag%5==0 else 1
    elif active:pose=1
    var c:=p+U*bob
    draw_circle(c,62.,Color("082b32de"),true,-1.,true)
    draw_circle(c,62.,tone,false,2.,true)
    atlas(TREASURES,pose,0,c,157.,.08*sin(time*1.72) if camera.motion else 0.)
    var plaque:=p-U*70.
    panel(plaque,Vector2(148.,36.),Color("08232cf3"),tone,10.)
    label("Koko   ·   B",plaque,17,tone,BOLD)
    if not talking:return
    var txt:String="Kwak! Ik ben undercover." if chat.bird_gag%5==0 else Banter.BIRD_LINES[chat.bird_index]
    var span:=BOLD.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+51.
    var at:=p-R*(span*.5+81.)+U*43.
    panel(at,Vector2(span,56),PALE,BRONZE,16.,2.)
    draw_colored_polygon(PackedVector2Array([at+R*(span*.5-7.)+U*14.,at+R*(span*.5+22.)-U*14.,at+R*(span*.5-7.)-U*7.]),PALE)
    label(txt,at,20,Color("432811"),BOLD)

func cabin_choice(id:int,p:Vector2,sz:Vector2,caption:String,value:="",locked:=false) -> void:
    var hot:=bind(id,p,sz) if not locked else false
    var tint:=GOLD if hot else Color("8d805a")
    panel(p,sz,Color("2d4243") if hot else Color("061422"),tint,9.,2. if hot else 1.)
    if value.is_empty():
        label(caption,p,20,PALE if hot else PAPER,BOLD)
    else:
        label(caption,p-R*(sz.x*.5-16.),18,SILVER,TEXT,-1)
        label(value,p+R*(sz.x*.5-16.),18,PALE if not locked else SILVER,BOLD,1)

func cabin_menu() -> void:
    var p:=size*.5
    overlay(p,Vector2(1230.,834.))
    var left:=p-R*309.
    var right:=p+R*282.
    label("Kapiteinshut",p+U*361.,46,PALE,FACE)
    rule(p+U*315.,242.)
    draw_line(p-R*34.+U*277.,p-R*34.-U*289.,Color(GOLD,.3),1.2,true)
    label(Crew.NAMES[cabin.team],left+U*262.,30,PAPER,FACE)
    label(Ship.TITLE[cabin.team],left+U*225.,19,Ship.TINT[cabin.team].lightened(.47),BOLD)
    compass(left+U*27.,191.,.125)
    if DisplayServer.get_name()!="headless":
        draw_texture_rect(cabin.get_texture(),Rect2(left-Vector2(247.,210.),Vector2(494.,404.5)),false)
    var lock:=previous==Page.BREAK
    cabin_choice(Action.CAPTAIN,left-U*225.,Vector2(361.,48.),"Kies vóór het duel" if lock else "Wissel kapitein   ·   A / D","",lock)
    label("Solokapitein   ·   "+Crew.SHORT[battle.solo_team],left-U*273.,17,SILVER)
    var count:=book.earned()
    spaced("SCHEEPSLOGBOEK",right-R*59.+U*270.,17,GOLD,3.)
    label("%d / 6"%count,right+R*203.+U*270.,21,PALE,BOLD)
    for i in 6:
        var dx:=-142. if i%2==0 else 142.
        var row:=floorf(float(i)/2.)
        var c:=right+R*dx+U*(209.-row*61.)
        var earned:bool=book.stats[i]>=Logbook.GOALS[i]
        var stamp:=c-R*113.
        var ink:=GOLD if earned else Color("568391")
        draw_circle(stamp,17.,ink,false,1.9,true)
        gem(stamp,10.,ink)
        if earned:gem(stamp,4.,PALE)
        label(Logbook.TITLES[i],c-R*85.+U*10.,18,PALE if earned else PAPER,BOLD,-1)
        label("%d/%d"%[mini(book.stats[i],Logbook.GOALS[i]),Logbook.GOALS[i]],c+R*129.+U*10.,15,ink,BOLD,1)
        label(Logbook.TIPS[i],c-R*85.-U*11.,15,SILVER,TEXT,-1)
    draw_line(right-R*266.+U*52.,right+R*266.+U*52.,Color(GOLD,.34),1.3,true)
    var span:=Vector2(542,46)
    var song_name:String=Sound.TITLES[sound.tune] if sound.tune>=0 else "Automatisch"
    cabin_choice(Action.NEXT_TUNE,right+U*10.,span,"Muziek wisselen",song_name)
    var meter:=right-U*45.
    cabin_choice(Action.MUSIC_DOWN,meter-R*245.,Vector2(52,42),"−")
    cabin_choice(Action.MUSIC_UP,meter+R*245.,Vector2(52,42),"+")
    for j in 10:
        var rect:=Rect2(meter+Vector2(-94.+j*23.,-8.),Vector2(19.,16.))
        draw_rect(rect,GOLD if j<sound.level and sound.score_on else Color("334b56"))
    label("Volume",meter-R*157.,17,SILVER,TEXT)
    label("%d%%"%(sound.level*10 if sound.score_on else 0),meter+R*170.,18,PALE,BOLD)
    cabin_choice(Action.PARTY,right-U*102.,span,"Spelregels","Rum & eenden" if battle.loot.enabled else "Klassiek",lock)
    cabin_choice(Action.LEVEL,right-U*155.,span,"Tegenstander solo",Battle.LEVELS[battle.difficulty],lock)
    cabin_choice(Action.BANTER,right-U*208.,span,"Praatwolkjes","Aan" if chat.shown else "Uit")
    cabin_choice(Action.VOICES,right-U*261.,span,"Stemmen bemanning","Aan" if sound.voices else "Uit")
    label("Spelregels en tegenstander kies je vóór een duel." if lock else "Klik op een regel om je keuze te veranderen.",right-U*303.,16,SILVER)
    button(Action.HOME,"Terug",p-U*355.,270.,56.)
    cabin_choice(Action.SUNSET,p+Vector2(385.,354.),Vector2(332.,48.),"Zonlicht   ·   G","Avondrood" if battle.sea.sunset else "Tropenzon")
    atlas(TREASURES,2,1,p+Vector2(-514.,344.),88.,-.1)
    label("1 duel voltooid" if book.games==1 else "%d duels voltooid"%book.games,p+Vector2(-452,346.),18,PALE,BOLD,-1)
