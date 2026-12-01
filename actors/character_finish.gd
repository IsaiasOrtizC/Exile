extends RefCounted

const SURFACE := preload("res://actors/knight_surface.gdshader")
const FINISHES := {
	"Banded setae": 1, "Blued chased steel": 2, "Worn bronze": 2,
	"Polished edge": 2, "Oiled leather": 3, "Weathered skin": 4,
	"Wool and linen": 5, "Dark chitin": 6
}
static var materials := {}

static func apply_to(rig: Node3D) -> void:
	for part: MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			var source := part.mesh.surface_get_material(i) as StandardMaterial3D
			if not source or source.emission_enabled:
				continue
			if not materials.has(source):
				var mat := ShaderMaterial.new()
				mat.shader = SURFACE
				mat.set_shader_parameter("finish", FINISHES.get(source.resource_name,0))
				mat.set_shader_parameter("metallicity",source.metallic)
				mat.set_shader_parameter("surface_roughness",source.roughness)
				materials[source] = mat
			part.set_surface_override_material(i,materials[source])
