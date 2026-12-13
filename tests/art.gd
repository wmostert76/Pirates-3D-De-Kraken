extends SceneTree

var base := Node3D.new()
var camera := Camera3D.new()

func _initialize():
    root.add_child(base)
    var env = Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("98dbe7")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("b2d8ff")
    env.ambient_light_energy = 0.71
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.ssao_enabled = true
    env.ssao_radius = 1.0
    var e=WorldEnvironment.new()
    e.environment = env
    base.add_child(e)
    var l = DirectionalLight3D.new()
    l.rotation_degrees = Vector3(-48,-34,0)
    l.light_color = Color("fff0d6")
    l.light_energy = 1.5
    l.shadow_enabled = true
    l.directional_shadow_max_distance = 55
    base.add_child(l)
    camera.fov = 34
    base.add_child(camera)
    call_deferred("inspect")

func inspect():
    for name in OS.get_cmdline_user_args():
        var obj=load("res://models/"+name+".glb").instantiate()
        base.add_child(obj)
        obj.print_tree_pretty()
        for child in obj.find_children("*","MeshInstance3D"):
            for i in child.mesh.get_surface_count():
                var mat=child.mesh.surface_get_material(i)
                print(child.name," / ",mat.resource_name," vertex ",mat.vertex_color_use_as_albedo)
        for i in 2:
            var target=Vector3(0,4.35,-.67)
            if name.begins_with("island"): target.y=2.5
            camera.position=target+[Vector3(-14.7,7,-13),Vector3(-13,10.8,12)][i] * (1.66 if name.begins_with("island") else 1.0)
            camera.look_at(target)
            for k in 6:await process_frame
            await RenderingServer.frame_post_draw
            root.get_texture().get_image().save_png("/tmp/kraken/"+name+str(i)+".png")
        obj.free()
    quit()
