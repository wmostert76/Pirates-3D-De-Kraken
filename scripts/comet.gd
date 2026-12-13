extends MeshInstance3D
## Each pair of vertices is laid down on the bomb's measured path.
## The oldest sample starts at the animated lip. Pause freezes this mesh too.
const TRAIL:=preload("res://shaders/comet.gdshader")
const COUNT:=15
var points:=PackedVector3Array()
var strip:=ImmediateMesh.new()
var paint:=ShaderMaterial.new()

func _init() -> void:
    mesh=strip
    paint.shader=TRAIL
    cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func trace(p:Vector3,width:float) -> void:
    points.append(p)
    if points.size()>COUNT:points.remove_at(0)
    if points.size()<2:return
    var cam:=get_viewport().get_camera_3d()
    if not cam:return
    var last:=points.size()-1
    strip.clear_surfaces()
    strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,paint)
    for j in points.size():
        var tangent:=points[mini(j+1,last)]-points[maxi(j-1,0)]
        var span:=tangent.cross(cam.global_position-points[j]).normalized()
        var u:=float(j)/last
        var side:=span*width*(.15+.85*u)
        strip.surface_set_uv(Vector2(u,0.))
        strip.surface_add_vertex(points[j]-side)
        strip.surface_set_uv(Vector2(u,1.))
        strip.surface_add_vertex(points[j]+side)
    strip.surface_end()
