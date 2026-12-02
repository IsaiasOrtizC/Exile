extends RefCounted

# Only nearby ray candidates need a triangle test. Roofs and props mask walls
# behind them, so pointing at an awning does not select the house beyond it.
var surfaces: Array[Dictionary] = []
var triangles := {}
var hit_normal := Vector3.ZERO

func collect(root: Node3D, side_wall := false) -> void:
	for part: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		if not part.mesh:
			continue
		var path := str(root.get_path_to(part))
		var wall := side_wall or root.name in [&"CurtainWall",&"CrownGate"] or path.begins_with("MerchantHouses/")
		if path.contains("OathStandard") or path.contains("Roof") or part.name in [&"Finial",&"Tiles"]:
			wall = false
		surfaces.append({"mesh":part.mesh, "transform":part.global_transform,
			"inverse":part.global_transform.affine_inverse(), "bounds":part.global_transform*part.get_aabb(), "wall":wall})

func hit_at(camera: Camera3D, pixel: Vector2) -> Vector3:
	return hit_ray(camera.project_ray_origin(pixel),camera.project_ray_normal(pixel))

func hit_ray(origin:Vector3,ray:Vector3) -> Vector3:
	var ground_distance := -origin.y / ray.y
	var end := origin + ray * ground_distance
	var nearest := ground_distance
	var anchor := Vector3.INF
	hit_normal=Vector3.ZERO
	for surface in surfaces:
		var box: AABB = surface.bounds
		if box.intersects_segment(origin,end) == null:
			continue
		var mesh: Mesh = surface.mesh
		if not triangles.has(mesh):
			triangles[mesh] = mesh.get_faces()
		var inv: Transform3D = surface.inverse
		var a := inv * origin
		var b := inv * end
		var faces: PackedVector3Array = triangles[mesh]
		for i in range(0,faces.size(),3):
			var local = Geometry3D.segment_intersects_triangle(a,b,faces[i],faces[i+1],faces[i+2])
			if local == null:
				continue
			var world: Vector3 = surface.transform * local
			var distance := (world-origin).dot(ray)
			if distance < nearest:
				nearest = distance
				anchor = world if surface.wall else Vector3.INF
				var normal: Vector3=(faces[i+1]-faces[i]).cross(faces[i+2]-faces[i])
				hit_normal=(inv.basis.transposed()*normal).normalized() if surface.wall else Vector3.ZERO
	return anchor
