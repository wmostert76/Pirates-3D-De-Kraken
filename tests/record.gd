extends SceneTree
## Capture an uncut, reproducible WATCH duel. Only the random seed is selected.
## godot --write-movie /tmp/duel.avi --fixed-fps 30 -s tests/record.gd
const Game:=preload("res://scripts/lagoon.gd")
var g:=Game.new()
func _initialize():
    g.automated=true
    root.add_child(g)
    g.set_process_input(false)
    g.battle.input_enabled=false
    g.sound.rng.seed=1234
    call_deferred("record")
func record():
    for i in 112:
        if i==56 or i==78:
            g.hud.selected+=1
            g.sound.ui("tap")
        await process_frame
    g.sound.ui("select")
    g.start(g.Battle.Mode.WATCH,7723)
    var last:=-1
    while g.hud.page!=g.Page.RESULT and g.battle.elapsed<150.:
        var phase:=int(g.battle.beast.phase)
        if phase!=last:
            print("Time %.2f — phase %d / %s"%[g.battle.elapsed,phase,g.battle.escaped])
            last=phase
        await process_frame
    print("Final result ",g.battle.elapsed," ",g.battle.loser," ",g.battle.escaped)
    for i in 97:await process_frame
    g.shutdown()
