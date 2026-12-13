@tool
extends EditorScenePostImport
## Blender exports all pigment in the Paint layer (glTF COLOR_0), even when
## the mesh only has metal/roughness values and no base texture.
func _post_import(scene:Node) -> Object:
    for piece in scene.find_children("*","MeshInstance3D",true,false):
        for i in piece.mesh.get_surface_count():
            var material=piece.mesh.surface_get_material(i)
            if material is StandardMaterial3D:
                material.vertex_color_use_as_albedo=true
    return scene
