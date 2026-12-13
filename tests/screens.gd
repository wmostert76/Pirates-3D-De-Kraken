extends SceneTree
const Game:=preload("res://scripts/lagoon.gd")
var g:=Game.new()
func _initialize():
    g.automated=true
    root.add_child(g)
    call_deferred("run")

func capture(name:String):
    for i in 4:
        g.advance(.03333)
        await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("/tmp/kraken/"+name+".png")

func run():
    g.set_process(false)
    g.home_time=.4
    g.hud.age=.4
    await capture("home")
    print("canvas ",g.hud.size," viewport ",root.get_texture().get_image().get_size())
    g.home_time=13.
    await capture("home2")
    g.choose(g.Action.HELP)
    await capture("help")
    g.choose(g.Action.HOME)
    g.start(g.Battle.Mode.LOCAL,721)
    await capture("intro")
    g.hud.age=2.3
    g.advance(.03)
    for k in 86:
        if k%4==0:g.battle.fire_press(0)
        if k%7==0:g.battle.fire_press(1)
        g.advance(.03333)
        await process_frame
        if k==33:await capture("play")
    g.pause()
    await capture("pause")
    g.resume()
    g.battle.ask_beast(g.view.position,0)
    for k in 293:
        g.advance(.05)
        await process_frame
        if k==32:await capture("alert")
        if k==136:await capture("grip")
        if k==198:await capture("pull")
    await capture("end")
    for k in 149:
        g.advance(.05)
        await process_frame
    await capture("result")
    g.shutdown()
