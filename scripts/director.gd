extends Camera3D
## Continuous orbital director. The required distance is solved in view space,
## including flag tips and the long bowsprits, at the actual window aspect.
const Battle:=preload("res://scripts/battle.gd")
const Ship:=preload("res://scripts/ship.gd")
const Beast:=preload("res://scripts/kraken.gd")
var battle:Battle
var yaw:=0.
var elevation:=.74
var distance:=40.
var focus:=Vector3.ZERO
var trauma:=0.
var time:=0.
var end_yaw:=0.
var end_focus:=Vector3.ZERO
var shake_factor:=1.
var motion:=true
var aspect:=1.6
var orbit_speed:=1.
var impulse:=0.
var rng:=RandomNumberGenerator.new()
var lower_margin:=.831
var formation_distance:=0.

func prepare(state:Battle) -> void:
    battle=state
    battle.camera=self
    battle.jolt.connect(kick)
    rng.seed=7234
    near=.38
    far=462.
    current=true

func kick(amount:float) -> void:
    trauma=minf(1.,trauma+amount)
    if amount>.17:impulse=maxf(impulse,amount)

func _place(dt:float) -> void:
    var flat:=Vector3(sin(yaw),0.,cos(yaw))
    var eye:=flat*cos(elevation)+Vector3.UP*sin(elevation)
    var shake:=trauma*trauma*shake_factor if motion else 0.
    var jiggle:=Vector3(rng.randf_range(-1.,1.),rng.randf_range(-.7,.7),rng.randf_range(-1.,1.))*shake*.56
    # As the ships separate, keep haze beyond the play area rather than
    # looking through a white veil at the more distant ship.
    var haze_start:=maxf(41.,distance-6.)
    battle.sea.env.fog_depth_begin=haze_start
    battle.sea.env.fog_depth_end=haze_start+156.
    var radius:=distance*(1.-impulse*.031)
    position=focus+eye*radius+jiggle
    look_at(focus-jiggle*.167)
    rotate_object_local(Vector3.FORWARD,jiggle.x*.018)
    trauma=maxf(0.,trauma-dt*1.72)
    impulse=maxf(0.,impulse-dt*.76)

func menu(dt:float,t:float) -> void:
    time=t
    trauma=0.
    impulse=0.
    # A slow dolly with the title area left clear of the red ship.
    var side:=.131*sin(t*.17) if motion else 0.
    var frame:=get_viewport().get_visible_rect().size
    aspect=frame.aspect()
    yaw=-.32+side
    elevation=.312+(.026*cos(t*.256) if motion else .01)
    elevation-=.121*battle.sea.dusk
    fov=38.8
    distance=maxf(26.77,42.4/aspect)+(.76*cos(t*.204) if motion else 0.)
    var right:=Vector3(cos(yaw),0.,-sin(yaw))
    var aim:=battle.ships[battle.solo_team].position+Vector3.UP*5.08
    focus=aim-right*distance*tan(deg_to_rad(fov*.5))*aspect*.282
    _place(dt)

func reset() -> void:
    yaw=.09
    elevation=.72
    distance=37.
    focus=Vector3.UP*3.
    trauma=.0
    impulse=.0
    time=0.
    fov=43.
    lower_margin=.831
    duel(.0,true)
    formation_distance=distance

func countdown(dt:float,t:float) -> void:
    if not motion:return
    var u:=1.-smoothstep(.0,2.25,t)
    elevation=.716+.294*u
    yaw=.09-.465*u
    distance=formation_distance+10.2*u
    _place(dt)

func _required(p:Vector3,right:Vector3,up:Vector3,eye:Vector3,ty:float) -> float:
    var q:=p-focus
    var y:=q.dot(up)
    var side:=absf(q.dot(right))/(aspect*.914)
    var x:=absf(q.dot(right))
    var off_center:=smoothstep(.42,.56,x/maxf(1.,distance*ty*aspect))
    var bottom:=lerpf(lower_margin,.831,off_center)
    var vertical:=absf(y)/(.733 if y>0. else bottom)
    return q.dot(eye)+maxf(side,vertical)/ty

func duel(dt:float,snap:=false) -> void:
    time+=dt
    aspect=get_viewport().get_visible_rect().size.aspect()
    var a:=battle.ships[0]
    var b:=battle.ships[1]
    var kr:=battle.beast
    var vector:=b.position-a.position
    var spectator:=battle.mode==Battle.Mode.WATCH
    var steady:=smoothstep(.0,.97,maxf(a.aim_focus,b.aim_focus))
    var terror:=kr.strength
    # Reserve the bottom band during an encounter. This also keeps an
    # approaching bow clear while the eight-second escape display is active.
    var reserved:=kr.phase in [Beast.Stage.SHADOW,Beast.Stage.RISE,Beast.Stage.GRIP]
    var band:=.70 if not spectator and battle.elapsed<10. else .831
    lower_margin=move_toward(lower_margin,.608 if reserved else band,dt*.882)
    var tight:=clampf(1.-vector.length()/37.,0.,1.)
    var speed:=.18 if spectator else .112
    var fire:=.0
    var target:=(a.position+b.position)*.5+Vector3.UP*3.68
    if battle.orbs.size()>0:
        var shot:=battle.orbs[-1]
        for n in range(battle.orbs.size()-1,-1,-1):
            if battle.orbs[n].launched:
                shot=battle.orbs[n]
                break
        var phase:=shot.age/shot.flight
        fire=sin(PI*clampf(phase,0.,1.))*(1.-steady)
        target+=((shot.at-target)*Vector3(1.,.28,1.)).limit_length(2.17)*fire*(.68 if spectator else .19)
    if kr.visible:
        target=target.lerp((kr.position+kr.head.global_position)*.5+Vector3.UP*3.7,terror*.255)
    if reserved:
        target-=global_basis.y*distance*.018
    var factor:=1. if snap else 1.-exp(-dt*3.74)
    focus=focus.lerp(target,factor)
    var turn:=(speed+.035*sin(time*.61)+fire*.066)*(.8+tight*.51)
    if not motion:turn=0.
    yaw+=dt*turn*orbit_speed*(1.-.86*terror)*(1.-.97*steady)
    var flat:=Vector3(sin(yaw),0.,cos(yaw))
    var overlap:=absf(flat.dot(vector.normalized()))
    var height:=.716+.102*sin(time*.395)+.302*smoothstep(.55,.995,overlap)
    if spectator:height-=.107+.059*fire
    height=lerpf(height,.79,terror*.84)
    height=lerpf(height,1.04,steady*.67)
    if not motion:height=.964
    if focus.length()>16.:height=maxf(.762,height)
    elevation=lerpf(elevation,height,factor*.63 if not snap else 1.)
    var eye:=flat*cos(elevation)+Vector3.UP*sin(elevation)
    var right:=Vector3(cos(yaw),0.,-sin(yaw))
    var up:=eye.cross(right)
    fov=lerpf(fov,42.7+(.84 if spectator else .42)*sin(time*.51),factor)
    var ty:=tan(deg_to_rad(fov*.5))
    var fit:=27.
    for ship in battle.ships:
        var c:=ship.position
        var f:=ship.forward
        var r:=ship.right
        for p:Vector3 in [c+f*8.6+Vector3.UP*3.89,c+f*6.,c-f*6.28,c-f*6.+Vector3.UP*5.8,
            c+Vector3.UP*10.88,c-f*4.6+Vector3.UP*9.15,c+f*3.7+Vector3.UP*8.6,
            c+f*4.+r*2.,c+f*4.-r*2.,c-f*4.2+r*2.,c-f*4.2-r*2.,
            c+Vector3.UP*7.9-r*3.,c+Vector3.UP*7.9+r*3.]:
            fit=maxf(fit,_required(p,right,up,eye,ty))
    if not spectator and not reserved:
        for i in 2:
            if not battle.human(i):continue
            var ship:=battle.ships[i]
            var foe:=battle.ships[1-i]
            var aim:=ship.aim_point(foe)
            # A screen cursor cannot be used to frame the camera that projects
            # it. Fitting the shot to the edge of its own frame causes runaway zoom.
            if not ship.manual:fit=maxf(fit,_required(aim,right,up,eye,ty)+2.5)
            if ship.aim_focus>0.:
                var future:=(foe.position+foe.velocity*battle.flight_time(ship,aim)).limit_length(Ship.LIMIT)
                fit=lerpf(fit,maxf(fit,_required(future,right,up,eye,ty)+2.),steady)
    if kr.visible:
        var more:=fit
        var c:=kr.head.global_position
        for p:Vector3 in [c+Vector3.UP*9.65,c+right*5.+Vector3.UP*4.,c-right*5.+Vector3.UP*4.,
                kr.position+flat*12.,kr.position-flat*11.+Vector3.UP*7.,kr.position+right*13.,kr.position-right*13.]:
            more=maxf(more,_required(p,right,up,eye,ty))
        fit=lerpf(fit,more,smoothstep(.03,.52,terror))
    fit+=1.36+(1.-fire)*.7+1.86*terror
    distance=lerpf(distance,fit,1. if snap else 1.-exp(-dt*(5.2 if fit>distance else 2.45)))
    distance=maxf(distance,fit*.972)
    _place(dt)
    for ship in battle.ships:ship.sync_cursor(self)

func begin_finale() -> void:
    end_yaw=yaw
    end_focus=focus

func finale(dt:float,t:float) -> void:
    var loser:=battle.loser
    var subject:=battle.ships[mini(1,loser)]
    var target:=subject.position+Vector3.UP*1.74
    if loser==2:target=(subject.position+battle.ships[0].position)*.5
    var finish:=smoothstep(3.83,6.61,t)
    if loser!=2:
        target=target.lerp(battle.ships[1-loser].position+Vector3.UP*3.1,finish)
    var ease:=smoothstep(.0,1.67,t)
    focus=end_focus.lerp(target,ease)
    if motion:yaw=end_yaw+.256*t+.23*ease
    distance=lerpf(distance,maxf(27.,39./aspect)+1.4*sin(t*1.2),1.-exp(-dt*1.86))
    elevation=lerpf(elevation,.61-.204*finish,1.-exp(-dt*1.17))
    _place(dt)
