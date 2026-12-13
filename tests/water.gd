extends SceneTree
var scene:=Node3D.new()
var sea:=preload("res://scripts/sea.gd").new()
var camera:=Camera3D.new()
var boats: Array[Node3D]=[]
func _initialize():
    root.add_child(scene)
    scene.add_child(sea)
    scene.add_child(camera)
    camera.fov=43.
    for i in 2:
        var boat=load(["res://models/dragon.glb","res://models/storm.glb"][i]).instantiate()
        scene.add_child(boat)
        boats.append(boat)
    call_deferred("inspect")

func inspect():
    for k in 130:
        var t:=k/48.
        var f:Array[Vector4]=[]
        for i in 2:
            var ship:=boats[i]
            ship.rotation.y=1.0+PI*i
            var front:=-ship.basis.z
            ship.position=Vector3(-8.+i*16.,0.,1.5-i*5.)+front*(t-1.3)*2.65
            ship.position.y=sea.height(ship.position)
            f.append(Vector4(ship.position.x,ship.position.z,front.x,front.z))
        sea.step(1./48.,f[0],f[1],Vector4(1.,1.,1.,1.))
        camera.position=Vector3(0,21,28)
        camera.look_at(Vector3(0,2.1,0))
        if k>=68:
            camera.position=Vector3(-20.,8,18.)
            camera.look_at(Vector3(-7.,3.55,-4.))
        if k>=95:
            camera.position=Vector3(-18,8.,-15.)
            camera.look_at(Vector3(-32.,1.,-40.))
        await process_frame
        if k in [66,93,123]:
            await RenderingServer.frame_post_draw
            root.get_texture().get_image().save_png("/tmp/kraken/water"+str(k)+".png")
    quit()
