extends Control
## Painted in logical canvas coordinates so the same overlays fit 16:9, 16:10
## and narrower windows. Only the actual button shapes participate in picking.
const Battle:=preload("res://scripts/battle.gd")
const Ship:=preload("res://scripts/ship.gd")
const Beast:=preload("res://scripts/kraken.gd")
const Director:=preload("res://scripts/director.gd")
const Sound:=preload("res://scripts/sound.gd")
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
enum Page {HOME, HELP, READY, DUEL, BREAK, END, RESULT}
enum Action {SOLO, LOCAL, WATCH, HELP, EXIT, HOME, CONTINUE, REPLAY, MUTE, MUSIC, MOTION, FULLSCREEN, PAUSE, HUD}
const MODES:=["Eén speler","Twee spelers","Cinematic Battle"]
const MODES_DESC:=["Neem het op tegen de computer","Speel samen op één toetsenbord","Kijk toe terwijl twee kapiteins strijden"]
var battle:Battle
var camera:Director
var sound:Sound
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
var hp_display:Array[float]=[100.,100.]
signal action(id:int)

func prepare(state:Battle,view:Director,audio:Sound) -> void:
    battle=state
    camera=view
    sound=audio
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    battle.cue.connect(notify)

func go(next:Page) -> void:
    previous=page
    page=next
    age=0.
    hover=-1
    pressed=-1
    selected=0
    buttons.clear()
    toast_t=0.
    if page==Page.READY:
        hp_display=[100.,100.]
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
                if age<10. and battle.beast.phase==Beast.Stage.DEEP:controls(1.-smoothstep(8.,10.,age))
            if not clean_view or (is_instance_valid(battle.beast.victim) and battle.human(battle.beast.victim.team)):danger()
        Page.BREAK:pause_menu()
        Page.END:
            if not clean_view:letterbox()
        Page.RESULT:result()
    if page in [Page.HOME,Page.READY] and age<.315:
        draw_rect(Rect2(Vector2.ZERO,size),Color(INK,1.-smoothstep(.0,.315,age)))
    if toast_t>0.:
        var a:=minf(1.,toast_t*2.7)
        var v:=Vector2(size.x*.5,173. if page==Page.DUEL else size.y-112.)
        var w:=maxf(318.,BOLD.get_string_size(toast,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x+84.)
        panel(v,Vector2(w,53),Color(INK,a*.93),Color(GOLD,a*.62),12)
        label(toast,v,22,Color(PAPER,a),BOLD)
        if toast_team>=0:gem(v-R*(w*.5-25.),6.,Ship.TINT[toast_team])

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
    draw_texture_rect(CREST,Rect2(top-Vector2(98.,98.),Vector2(196.,196.)),false)
    draw_texture_rect(TITLE,Rect2(mid-Vector2(282.,240.),Vector2(564.,153.4)),false)
    spaced("DE KRAKEN",mid+U*100.,26,PALE,8.5,FACE)
    rule(mid+U*60.,189.,Color("ceaa68"))
    for i in 3:button(i,MODES[i],mid+Vector2(0,13.+i*86.),434.,71.,i+1)
    var mode:=selected if selected<3 else 0
    label(MODES_DESC[mode],mid-U*258.,19,SILVER,TEXT)
    var below:=mid-U*346.
    for i in 2:
        var id:=Action.HELP if i==0 else Action.EXIT
        var p:=below+R*(-109. if i==0 else 109.)
        var hot:=bind(id,p,Vector2(198,53))
        var tint:=GOLD if hot else PAPER
        icon(id,p-R*62.,tint,.87)
        label("Speluitleg" if i==0 else "Afsluiten",p+R*15.,20,tint,BOLD)
        if hot:draw_line(p+Vector2(-78.,21.),p+Vector2(75.,21.),GOLD,1.6,true)
    gem(below,3.8,Color(GOLD,.58))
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
    label("Mik vóór een varend schip. De gouden ruit voorspelt waar het uitkomt.",p+U*230.,21,PAPER)
    for i in 2:
        var c:=p+R*(i*435.-217.5)
        var tint:=Ship.TINT[i].lightened(.31)
        label(Ship.TITLE[i],c+U*174.,28,tint,FACE)
        var keys:=["W","X","Q","E","A","D","S","F","R","Spatie"] if i==0 else ["↑","↓","←","→","J","L","K","I","O","Enter"]
        for j in 6:
            var y:=-120.+j*44.
            if j<4:
                for k in 2:keycap(c+Vector2(-158.+46.*k,y),keys[2*j+k],39.,tint)
            else:keycap(c+Vector2(-135.,y),keys[j+4],85.,tint)
            label(["Vaart maken / remmen","Sturen naar links / rechts","Richten naar links / rechts","Richten omlaag / omhoog","Vizier terug op het schip","Salvo afvuren"][j],c+Vector2(-68.,y),19,PAPER,TEXT,-1)
    draw_line(p+U*190.,p-U*122.,Color(GOLD,.27),1.4)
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
    draw_texture_rect(CREST,Rect2(p-Vector2(67.,298.),Vector2(134,134)),false)
    label("Gepauzeerd",p+U*113.,49,PALE,FACE)
    rule(p+U*63.,148.)
    button(Action.CONTINUE,"Verder spelen",p+U*5.,404.,59.)
    button(Action.REPLAY,"Opnieuw",p-U*71.,404.,59.)
    button(Action.HELP,"Speluitleg",p-U*147.,404.,59.)
    button(Action.HOME,"Hoofdmenu",p-U*223.,404.,59.)
    settings(Vector2(size.x-54.,size.y-52.))
    label("Esc   Verder spelen",p-U*291.,17,SILVER)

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
    var ink:=Color(INK,.76)
    var center:=camera.unproject_position(target+Vector3.UP*.43)
    var projected:=(foe.position+foe.velocity*(battle.flight_time(s,target)+.07)).limit_length(Ship.LIMIT)
    var lead:=camera.unproject_position(projected+Vector3.UP*.43)
    var ready:=s.cooldown<=.0
    var radius:=24.+active*4.
    # Do not draw the next volley over the current muzzle flashes.
    var guide:=smoothstep(.41,.82,Ship.RELOAD-s.cooldown)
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
        draw_circle(end,5.,Color(ink,guide*.76),true,-1.,true)
        draw_circle(end,3.4,Color(tint,guide),true,-1.,true)
        edge_points.append(end)
    if edge_points.size()>1:
        draw_line(edge_points[0],edge_points[-1],Color(tint,.82*guide),2.,true)
    var col:=PALE if center.distance_to(lead)<radius and ready else tint
    for j in 4:
        var angle:=j*PI*.5
        var spoke:=Vector2.from_angle(angle)
        for width in [6.,3.]:
            var color:=ink if width>3. else col
            draw_arc(center,radius,angle+.16,angle+1.41,18,color,width,true)
            draw_line(center+spoke*(radius-6.),center+spoke*(radius+6.),color,width,true)
    draw_circle(center,4.7,ink,true,-1.,true)
    draw_circle(center,2.7,PAPER,true,-1.,true)
    if lead.distance_to(center)>radius*.75 and Rect2(Vector2(24,128),size-Vector2(48,165)).has_point(lead):
        gem(lead,13.,ink)
        gem(lead,10.,GOLD)
        gem(lead,6.,INK)
        gem(lead,3.,tint)

func sailing_strip(i:int,base:Vector2,dir:float) -> void:
    var ship:=battle.ships[i]
    var tint:=Ship.TINT[i].lightened(.45)
    var p:=base+R*dir*174.+Vector2.DOWN*68.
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
    if ship.trapped:info="Kraken"
    elif battle.ships[1-i].trapped:info="Wachten"
    label(info,p+R*77.,17,PAPER,BOLD)

func status() -> void:
    var width:=minf(419.,size.x*.29)
    quad(Rect2(0.,0.,size.x,138.),Color("02112286"),Color("01142100"),true)
    for i in 2:
        var ship:=battle.ships[i]
        var dir:=1. if i==0 else -1.
        var start:=Vector2(36. if i==0 else size.x-36.,65.)
        var p:=start+R*width*.5*dir
        var accent:=Ship.TINT[i]
        var edge:=start+R*dir*41.
        panel(p,Vector2(width,86.),Color("061a2bec"),Color("eac075bc"),16.,1.7)
        var name_pos:=start+R*dir*91.+U*21.
        var ship_name:=Ship.TITLE[i]
        label(ship_name,name_pos,23,PALE,FACE,-int(dir))
        var role:="Jij" if battle.mode==Battle.Mode.SOLO and i==0 else "Speler %d"%(i+1) if battle.human(i) else "CPU"
        var far:=start+R*(width-24.)*dir
        label(role,far+U*22.,16,accent.lightened(.47),BOLD,int(dir))
        draw_circle(edge,36.,Color("020e1a"),true,-1.,true)
        draw_circle(edge,35.,GOLD,false,1.68,true)
        draw_circle(edge,30.5,accent.darkened(.29),true,-1.,true)
        draw_arc(edge,30.,-.16,2.95,37,Color(INK,.32),5.,true)
        icon(Action.SOLO,edge+U*1.6,PAPER,1.21)
        var left:=Vector2(name_pos.x,p.y+5.)
        var span:=width-115.
        var bar:=Rect2(Vector2(minf(left.x,far.x),p.y-1.),Vector2(span,12.))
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
        var ctr:=left+Vector2(dir*6.,20.5)
        draw_circle(ctr,5.3,GOLD,true,-1.,true)
        draw_line(ctr+U*5.,ctr+U*8.+R*dir*3.,PALE,1.93,true)
        var fill:=1.-minf(1.,ship.cooldown/(Ship.ESCAPE_RELOAD if ship.trapped else Ship.RELOAD))
        var source:=ctr+R*dir*13.
        var len_x:=maxf(47.,span-90.)
        draw_line(source,source+R*dir*len_x,Color("425568"),4.,true)
        if fill>.0:draw_line(source,source+R*dir*len_x*fill,GOLD,4.,true)
        var ready:="Klaar" if fill>=1. else ("%.1f s"%(ceilf(ship.cooldown*10.)*.1)).replace(".",",")
        if battle.beast.phase==Beast.Stage.RISE or (battle.beast.phase==Beast.Stage.GRIP and not ship.trapped):
            ready="Wacht"
        label(ready,far-21.*U-R*dir*1.,15,PALE if fill>=1. else SILVER,BOLD,int(dir))
        if ship.struck>.0:draw_polyline(border(p,Vector2(width,86.),16.),Color(accent,ship.struck),3.7,true)
    for i in 2:
        if battle.human(i):sailing_strip(i,Vector2(36. if i==0 else size.x-36.,65.),1. if i==0 else -1.)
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
        var keys:=["Q W E X","A S D F","R","Spatie"] if i==0 else ["← ↑ → ↓","J K L I","O","Enter"]
        var tips:=["Varen","Richten","Herstel","Vuren"]
        for j in 4:
            var x:float=[-295.,-102.,66.,221.][j]
            var w:float=[92.,92.,37.,79.][j]
            keycap(p+R*x,keys[j],w,tint,alpha)
            label(tips[j],p+R*(x+w*.5+12.),18,Color(PAPER,alpha),BOLD,-1)

func countdown() -> void:
    controls(1.)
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
    var hint:="Druk opnieuw op "+("Spatie" if team==0 else "Enter") if me else "Drie treffers om te ontsnappen"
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
    if age>1.3:spaced("HET EINDE VAN HET DUEL",Vector2(size.x*.5,size.y-depth*.5),15,PALE,3.2)

func result() -> void:
    var p:=size*.5
    overlay(p,Vector2(736.,676.))
    draw_texture_rect(CREST,Rect2(p-Vector2(82.,311.),Vector2(164.,164.)),false)
    var loser:=battle.loser
    var title:="Gelijkspel" if loser==2 else Ship.TITLE[1-loser]+" wint!"
    var line:="Beide schepen zijn gezonken."
    if loser!=2:
        var ship:=battle.ships[loser]
        line="De Kraken trok de "+Ship.TITLE[loser]+" de diepte in." if ship.sunk_by_beast else "De "+Ship.TITLE[loser]+" is gezonken."
    spaced("EINDE VAN HET DUEL",p+U*121.,16,GOLD,4.)
    label(title,p+U*65.,47,PALE,FACE)
    label(line,p+U*15.,20,PAPER)
    rule(p-U*26.,211.)
    for i in 2:
        var center:=p+R*(i*312.-156.)
        label(Ship.TITLE[i],center-U*71.,25,Ship.TINT[i].lightened(.36),FACE)
        label("%d / %d treffers"%[battle.total_hits[i],battle.total_shots[i]],center-U*111.,19,PAPER,BOLD)
        label("%d× ontsnapt   ·   Ramschade %d"%[battle.escaped[i],battle.ram_damage[i]],center-U*143.,17,SILVER)
    label("Speeltijd   "+seconds(battle.elapsed),p-U*200.,19,GOLD,BOLD)
    button(Action.REPLAY,"Opnieuw",p-U*264.-R*162.,301.,64.)
    button(Action.HOME,"Hoofdmenu",p-U*264.+R*162.,301.,64.)
