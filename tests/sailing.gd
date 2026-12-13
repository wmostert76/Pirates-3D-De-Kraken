extends "res://tests/aim_demo.gd"
## Play both captains against all three CPU levels using the same scripted
## keyboard pilot as the solo video. Do not mix in the probability of hits
## of a stationary player. No reward or preference writes in automated mode.
func run():
    g.set_process(false)
    var b:=g.battle
    b.lite_test=true
    g.fx.enabled=false
    var dt:=1./60.
    var args:=OS.get_cmdline_user_args()
    var repeats:=int(args[0]) if not args.is_empty() else 6
    var failed:=0
    for level in 3:
        b.difficulty=level
        for team in 2:
            b.solo_team=team
            var player:=b.ships[team]
            var wins:=0
            var shots:=0
            var hits:=0
            var rum:=0
            var ducks:=0
            var grips:=0
            for j in repeats:
                var number:=j*137+51
                g.start(b.Mode.SOLO,number)
                g.hud.go(g.Page.DUEL)
                var n:=0
                var errors:=0
                while b.loser<0 and b.elapsed<180.:
                    drive()
                    b.step(dt,g.view.position)
                    if b.loser<0:b.step(dt,g.view.position)
                    g.sea.clock+=dt*1.84
                    g.view.duel(dt*2.)
                    if player.manual and not player.trapped:
                        var px:=g.view.unproject_position(player.aim_point(b.ships[1-team]))
                        if px.distance_to(player.sight_center(g.view,b.ships[1-team]))>.25:errors+=1
                    if g.view.distance>180. or not is_finite(g.view.distance):errors+=1
                    n+=1
                    if n%320==0:await process_frame
                for k in held:press(k,false)
                if b.loser==1-team:wins+=1
                shots+=b.total_shots[team]
                hits+=b.total_hits[team]
                rum+=b.loot.rum[team]
                ducks+=b.loot.ducks[team]
                grips+=b.escaped[team]
                if b.loser<0 or errors>0 or b.total_shots[team]==0:
                    failed+=1
                    printerr("FAIL level ",level," captain ",team," seed ",number," errors ",errors)
            print("level ",level," captain ",team," wins ",wins,"/",repeats," hits ",hits,"/",shots," rum ",rum," ducks ",ducks," escapes ",grips)
    print(repeats*6," sailing duels / ",failed," failures")
    quit(1 if failed>0 else 0)
