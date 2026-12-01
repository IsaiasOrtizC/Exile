extends Node2D

const PlaneMap := preload("res://rooms/battle_plane.gd")
const BLAST_RADIUS := 57.0
const MAGIC_SPEED := 405.0
const ARROW_SPEED := 365.0
const BLAST_TIME := 0.24
var impact := Vector2.ZERO
var blast_left := 0.0
var direction := Vector2.RIGHT
var remaining := 0.0
var speed := 315.0
var magic := false
var target: Node2D
var spent := false

func threatens(point: Vector2, seconds: float) -> bool:
	if magic:
		return not spent and remaining <= speed*seconds and point.distance_to(impact) <= BLAST_RADIUS
	var offset := point - position
	var along := offset.dot(direction)
	return not spent and along >= 0.0 and along <= minf(remaining, speed * seconds) and absf(offset.cross(direction)) <= 11.0

func _physics_process(delta: float) -> void:
	if blast_left > 0.0:
		blast_left = maxf(0.0,blast_left-delta)
		queue_redraw()
		if blast_left == 0.0:
			queue_free()
		return
	if spent or not is_instance_valid(target) or not target.active:
		queue_free()
		return
	var distance := minf(remaining, speed * delta)
	var next := position + direction * distance
	if not magic and Geometry2D.get_closest_point_to_segment(target.position, position, next).distance_squared_to(target.position) <= 100.0:
		spent = true
		target.take_hit()
		queue_free()
		return
	position = next
	remaining -= distance
	queue_redraw()
	if remaining <= 0.001:
		spent = true
		if magic:
			position = impact
			blast_left = BLAST_TIME
			if target.position.distance_to(impact) <= BLAST_RADIUS:
				target.take_hit()
		else:
			queue_free()

static func draw_blast_mark(canvas: CanvasItem, center: Vector2, charge: float) -> void:
	var ink := Color(0.77,0.67,1.0,0.58+0.36*charge)
	canvas.draw_circle(center,BLAST_RADIUS,Color(0.39,0.20,0.67,0.12+0.10*charge),true,-1,true)
	canvas.draw_arc(center,BLAST_RADIUS,0,TAU,60,ink,1.9,true)
	for i in range(6):
		var axis := Vector2.from_angle(i*TAU/6.0)
		canvas.draw_line(center+axis*(BLAST_RADIUS-5.0),center+axis*(BLAST_RADIUS+2.0),ink,2.0,true)

func _draw() -> void:
	if magic:
		if spent:
			var fade := blast_left/BLAST_TIME
			draw_circle(Vector2.ZERO,BLAST_RADIUS,Color(0.77,0.68,1.0,0.36*fade),true,-1,true)
			draw_arc(Vector2.ZERO,BLAST_RADIUS*(1.0-0.65*fade),0,TAU,64,Color(0.86,0.91,1,fade),3,true)
			return
		draw_blast_mark(self,impact-position,1.0-remaining/435.0)
	var camera := get_viewport().get_camera_3d()
	var raised := camera.unproject_position(PlaneMap.ground(position)+Vector3.UP*1.22)
	var head := get_canvas_transform().affine_inverse()*raised-position
	var tail := head - direction * (19.0 if magic else 16.0)
	var side := direction.orthogonal()
	draw_line(Vector2.ZERO,-direction*12,Color(0.05,0.06,0.06,0.4),2.0,true)
	if magic:
		draw_line(tail,head,Color(0.48,0.40,1,0.55),5.0,true)
		draw_circle(head,6.0,Color(0.49,0.68,1,0.35),true,-1,true)
		draw_circle(head,3.2,Color("#d9f4ff"),true,-1,true)
	else:
		draw_line(tail,head,Color("#f1d29c"),2.1,true)
		draw_colored_polygon(PackedVector2Array([head+direction*3,head-direction*3+side*2.8,head-direction*3-side*2.8]),Color("#ffedbd"))
		for sign_value: float in [-1.0,1.0]:
			draw_line(tail+direction*4,tail+side*sign_value*2.4,Color("#c2e1c6"),1.4,true)
