extends RefCounted

# The orthographic camera maps the existing combat coordinates exactly onto XZ.
# Controls, hit distances and card effects all use the same 1000 × 660 frame.
const CENTER := Vector2(500, 330)
const UNITS_PER_PIXEL := 0.04
const CAMERA_PITCH := PI * 48.0 / 180.0

static func ground(point: Vector2) -> Vector3:
	var offset := (point - CENTER) * UNITS_PER_PIXEL
	return Vector3(offset.x, 0, offset.y / sin(CAMERA_PITCH))

static func from_world(world: Vector3) -> Vector2:
	return CENTER + Vector2(world.x, world.z * sin(CAMERA_PITCH)) / UNITS_PER_PIXEL

static func heading(direction: Vector2) -> float:
	return atan2(direction.x, direction.y / sin(CAMERA_PITCH))
