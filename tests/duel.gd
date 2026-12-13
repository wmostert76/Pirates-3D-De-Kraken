extends SceneTree
var scene:=Node3D.new()
var sea:=preload("res://scripts/sea.gd").new()
var fx:=preload("res://scripts/effects.gd").new()
var battle:=preload("res://scripts/battle.gd").new()
var camera:=preload("res://scripts/director.gd").new()
func _initialize():
    root.add_child(scene)
    for n in [sea,fx,battle,camera]:scene.add_child(n)
    call_deferred("inspect")

func inspect():
    fx.prepare(sea)
    battle.prepare(sea,fx)
    battle.begin(battle.Mode.WATCH,777)
    battle.input_enabled=false
    camera.prepare(battle)
    camera.reset()
    battle.beast.delay=6.2
    var dt:=.05
    for k in 430:
        if battle.loser>=0:break
        battle.step(dt,camera.position)
        battle.update_water(dt)
        camera.duel(dt)
        await process_frame
        if k in [12,35,49,56,112,154,192,209,231,247,261,274,340,399]:
            await RenderingServer.frame_post_draw
            root.get_texture().get_image().save_png("/tmp/kraken/duel"+str(k)+".png")
            print(k," hp ", battle.ships[0].hp," ",battle.ships[1].hp," ",camera.distance," count ",fx.particles.size())
    quit()
