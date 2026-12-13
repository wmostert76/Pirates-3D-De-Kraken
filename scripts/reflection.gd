extends SubViewport
## Reduced-resolution planar pass for the sails, arms and palm trees. Only
## silhouettes on layer two enter this viewport, never the sea or particles.
var mirror:=Camera3D.new()
var source:Camera3D
var sea_material:ShaderMaterial
var ratio:=0.

func setup(camera:Camera3D,mat:ShaderMaterial) -> void:
    source=camera
    sea_material=mat
    transparent_bg=true
    use_hdr_2d=true
    render_target_update_mode=SubViewport.UPDATE_ALWAYS
    var ambient:=Environment.new()
    ambient.background_mode=Environment.BG_COLOR
    ambient.background_color=Color(0,0,0,0)
    ambient.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    ambient.ambient_light_color=Color("c4e3fd")
    ambient.ambient_light_energy=.81
    ambient.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
    mirror.environment=ambient
    mirror.cull_mask=2
    mirror.near=.3
    mirror.far=147.
    add_child(mirror)
    sea_material.set_shader_parameter("reflection_view",get_texture())
    sea_material.set_shader_parameter("mirrors",true)
    sync()

func sync() -> void:
    var aspect:=source.get_viewport().get_visible_rect().size.aspect()
    if not is_equal_approx(ratio,aspect):
        ratio=aspect
        size=Vector2i(roundi(486*aspect),486)
    mirror.fov=source.fov
    var reflect:=Vector3(1.,-1.,1.)
    var eye:=source.global_position*reflect
    mirror.look_at_from_position(eye,eye-source.global_basis.z*reflect,-source.global_basis.y*reflect)
    var vp:=mirror.get_camera_projection()*Projection(mirror.get_camera_transform().affine_inverse())
    sea_material.set_shader_parameter("reflection_matrix",vp)
