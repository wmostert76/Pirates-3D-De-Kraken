extends SceneTree
# Fixed seeds permit comparisons across AI and camera changes.
const Game:=preload("res://scripts/lagoon.gd")
const Battle:=Game.Battle
var g:=Game.new()
var b:Battle
var failures:=0
func _initialize():
    g.automated=true
    root.add_child(g)
    call_deferred("run")

func run():
    g.set_process(false)
    var args:=OS.get_cmdline_user_args()
    var count:=int(args[0]) if args.size() else 12
    b=g.battle
    b.input_enabled=false
    b.lite_test=true
    g.fx.enabled=false
    b.loot.enabled=not "classic" in args
    var once:=true
    for j in count:
        var solo:bool=j%4==3
        g.start(Battle.Mode.SOLO if solo else Battle.Mode.WATCH,137*j+51)
        var frames:=0
        var distance:=0.
        var max_distance:=0.
        var avg_sep:=0.
        var boundary:=0
        var traps:=0
        var clips:=0
        var overlap:=0
        var lap:=true
        var dt:=1./60.
        while b.loser<0 and b.elapsed<265.:
            if solo:
                if not b.ships[0].trapped or b.ships[0].cooldown<=0.:b.fire_press(0)
            b.step(dt,g.view.position)
            g.sea.clock+=dt*.92
            g.view.duel(dt)
            frames+=1
            if b.beast.phase==Game.Beast.Stage.GRIP and lap:
                traps+=1
                lap=false
            if b.beast.phase==Game.Beast.Stage.DEEP:lap=true
            max_distance=maxf(max_distance,g.view.distance)
            distance+=g.view.distance
            avg_sep+=b.ships[0].position.distance_to(b.ships[1].position)
            if b.ships[0].position.length()>30. or b.ships[1].position.length()>30.:boundary+=1
            if frames%6==0:
                var canvas:=g.view.get_viewport().get_visible_rect().size
                var red:=g.view.unproject_position(b.ships[0].position)
                var blue:=g.view.unproject_position(b.ships[1].position)
                if red.distance_to(blue)<canvas.y*.244:overlap+=1
                for ship in b.ships:
                    if not ship.position.is_finite() or ship.position.length()>35.5:
                        failures+=1
                        printerr("Invalid position ",ship.position)
                    for spot:Vector3 in [ship.position,ship.position+Vector3.UP*10.48,ship.position-ship.forward*6.,ship.position+ship.forward*8.46+Vector3.UP*3.91]:
                        var uv:=g.view.unproject_position(spot)/canvas
                        if uv.x<.0 or uv.x>1. or uv.y<.0 or uv.y>1.:
                            clips+=1
                            if once:
                                print("First clipping: ",j,"/",b.elapsed," at ",uv)
                                once=false
            if frames%480==0:await process_frame
        print("round ",j," solo=",solo," t=%.1f"%b.elapsed," hp=",b.ships[0].hp,",",b.ships[1].hp," shots=",b.total_shots," hits=",b.total_hits," ram=",b.ram_damage," traps=",traps," escaped=",b.escaped," rum=",b.loot.rum," ducks=",b.loot.ducks," repairs=",b.loot.repairs," dist=%.1f/%.1f"%[distance/frames,max_distance]," sep=%.1f"%(avg_sep/frames)," edges=%d%%"%(100.*boundary/frames)," overlap=%.1f%%"%(600.*overlap/frames)," clips=",clips)
        if b.loser<0 or clips>0:failures+=1
    print(count," rounds / ",failures," failures")
    quit(1 if failures>0 else 0)
