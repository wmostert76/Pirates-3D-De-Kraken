extends SceneTree
var scene:=Node3D.new()
var sea:=preload("res://scripts/sea.gd").new()
var camera:=Camera3D.new()
var beast:=preload("res://scripts/kraken.gd").new()
var ship:=preload("res://scripts/ship.gd").new()
var rng:=RandomNumberGenerator.new()
func _initialize():
    root.add_child(scene)
    scene.add_child(sea)
    scene.add_child(camera)
    camera.fov=43.
    scene.add_child(ship)
    ship.prepare(0,sea)
    ship.reset(Vector3.ZERO,2.4)
    scene.add_child(beast)
    beast.prepare(sea)
    call_deferred("inspect")

func inspect():
    camera.position=Vector3(0,22.,25.)
    camera.look_at(Vector3(0,2.1,-.82))
    beast.begin(ship,camera.position)
    for k in 145:
        beast.step(.1,camera.position,rng)
        sea.step(.1,ship.frame(),Vector4(-90,90,0,1),Vector4(0.,0.,1.,0.))
        ship.animate(.1)
        if k==90:
            camera.position=Vector3(16,12.,22.)
            camera.look_at(Vector3(0,2.1,-.82))
        if k==96:beast.hit_tentacle(beast.weak_index(),beast.round_id)
        if k==108:beast.hit_tentacle(beast.weak_index(),beast.round_id)
        if k==122:beast.hit_tentacle(beast.weak_index(),beast.round_id)
        await process_frame
        if k in [42,68,94,119,135]:
            await RenderingServer.frame_post_draw
            root.get_texture().get_image().save_png("/tmp/kraken/beast"+str(k)+".png")
    quit()
