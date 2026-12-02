extends RefCounted

const PlaneMap := preload("res://rooms/battle_plane.gd")
var yaw := 0.0
var pitch := deg_to_rad(45.0)
var locked := false
var return_camera: Transform3D

func capture(direction: Vector2) -> void:
	locked = true
	yaw = PlaneMap.heading(direction) + PI
	pitch = deg_to_rad(35.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func release() -> void:
	if locked:
		locked = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func orbit(relative: Vector2) -> void:
	yaw = wrapf(yaw-relative.x*0.003,-PI,PI)
	pitch = clampf(pitch+relative.y*0.002,deg_to_rad(22),deg_to_rad(68))

func movement(keys: Vector2) -> Vector2:
	if not locked or keys.is_zero_approx():
		return keys
	var world := Vector3(keys.x,0,keys.y).rotated(Vector3.UP,yaw)
	return Vector2(world.x,world.z*sin(PlaneMap.CAMERA_PITCH)).normalized()*keys.length()

func follow(camera: Camera3D, point: Vector2, delta: float, opponents: Array = []) -> void:
	var ground := PlaneMap.ground(point)
	if locked:
		var forward := Vector3.FORWARD.rotated(Vector3.UP,yaw)
		var right := Vector3.RIGHT.rotated(Vector3.UP,yaw)
		var look_ahead := lerpf(10.5,2.3,inverse_lerp(deg_to_rad(22),deg_to_rad(68),pitch))
		var focus := ground + forward*look_ahead + right*1.18 + Vector3.UP*1.4
		camera.look_at_from_position(focus-forward*42*cos(pitch)+Vector3.UP*42*sin(pitch),focus)
		camera.size = 16.9
	else:
		var dest := return_camera
		var framing:=26.4
		var focus:=ground*.84
		if not opponents.is_empty():
			var bounds:=AABB(ground,Vector3.ZERO)
			for foe in opponents:
				if is_instance_valid(foe) and not foe.is_queued_for_deletion():
					bounds=bounds.expand(PlaneMap.ground(foe.position))
			focus=ground.lerp(bounds.get_center(),.78)
			framing=clampf(maxf(26.4,maxf(bounds.size.x*.76,bounds.size.z*.92)+11.0),26.4,58.0)
		dest.origin += focus
		var blend := 1.0-exp(-9.0*delta)
		camera.transform = camera.transform.interpolate_with(dest,blend)
		camera.size = lerpf(camera.size,framing,blend)
	align_canvas(camera)

func align_canvas(camera: Camera3D) -> void:
	var origin := camera.unproject_position(PlaneMap.ground(Vector2.ZERO))
	var right := camera.unproject_position(PlaneMap.ground(Vector2(100,0)))
	var down := camera.unproject_position(PlaneMap.ground(Vector2(0,100)))
	camera.get_viewport().canvas_transform = Transform2D((right-origin)/100.0,(down-origin)/100.0,origin)
