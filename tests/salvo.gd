extends SceneTree
## Four views of nominal launches. Shoot using the ordinary battle input
## and 60 Hz simulation. Only the test camera and playback rate vary.
const Game:=preload("res://scripts/lagoon.gd")
var g:=Game.new()
func _initialize():
    g.automated=true
    root.add_child(g)
    call_deferred("run")

func run():
    g.set_process(false)
    g.set_process_input(false)
    g.battle.input_enabled=false
    g.sound.rng.seed=1234
    var movie:="movie" in OS.get_cmdline_user_args()
    var path:="/tmp/kraken/salvo"
    if not movie:DirAccess.make_dir_recursive_absolute(path)
    for take in 4:
        g.start(g.Battle.Mode.LOCAL,1247)
        g.hud.go(g.Page.DUEL)
        g.hud.clean_view=true
        var team:=1 if take==2 else 0
        var actor:=g.battle.ships[team]
        var enemy:=g.battle.ships[1-team]
        var heading:=0. if take!=3 else 1.01
        actor.reset(Vector3(-12.,0.,0.),heading)
        enemy.reset(Vector3(12.,0.,-3.),PI)
        if take==2:actor.speed=1.84
        for k in 103:
            var u:=float(k)/102.
            if k==18:g.battle.fire_press(team)
            var slow:=take<3 and k<47
            var dt:=1./60. if slow else 1./30.
            g.advance(dt)
            if take==0 or take==2:
                var side:=1. if take==0 else -1.
                var dist:=smoothstep(.26,.86,u)
                var base:=actor.position
                g.view.fov=38.
                var eye:=base+Vector3(10.-u*3.,5.+4.*u,side*(9.+u*2.))
                var target:=base+Vector3(3.21,1.56,0.)
                var final_eye:=base+Vector3(16.,21.,side*25.)
                g.view.position=eye.lerp(final_eye,dist)
                g.view.look_at(target.lerp(enemy.position+Vector3.UP*3.1,dist))
                g.reflections.sync()
            await process_frame
            if not movie and k in [17,18,19,21,24,27,30,34,41,52,70]:
                await RenderingServer.frame_post_draw
                root.get_texture().get_image().save_jpg(path+"/view%d-%02d.jpg"%[take,k],.97)
        print("View ",take," totals ",g.battle.total_shots," hits ",g.battle.total_hits)
    g.shutdown()
