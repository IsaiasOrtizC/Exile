extends Node2D

signal fell
signal attacked(attacker)

enum Role { GUARD, ARCHER, MAGE }
const WatchPose := preload("res://actors/watch_pose.gd")
const Shot := preload("res://actors/enemy_shot.gd")
var cast_point := Vector2.ZERO
var has_fired := false
var role := Role.GUARD
var reach := 43.0
var formation_radius := 25.0
var attack_interval := 0.66
var speed := 78.0
var tell_time := 0.61
var formation_angle := 0.0
var stagger := 0.0
const PLANE := preload("res://rooms/battle_plane.gd")
var model: WatchPose
var walking := false
var target
var active := true
var health := 3
var max_health := 3
var trapped := 0.0
var windup := -1.0
var recovery := 0.45
var flash := 0.0
var push := Vector2.ZERO
var facing := Vector2.LEFT

func configure(kind: Role, assault: bool) -> void:
	role = kind
	match role:
		Role.GUARD:
			tell_time = 0.35 if assault else 0.45
		Role.ARCHER:
			reach = 285.0
			formation_radius = 213.0
			tell_time = 0.32 if assault else 0.42
			attack_interval = 2.15 if assault else 2.40
		Role.MAGE:
			reach = 435.0
			formation_radius = 320.0
			tell_time = 0.58 if assault else 0.70
			attack_interval = 1.62 if assault else 1.85

func threatens(point: Vector2) -> bool:
	var offset := point - position
	if role == Role.GUARD:
		return offset.length() <= reach and facing.dot(offset.normalized()) > 0.20
	if role == Role.MAGE:
		return point.distance_to(cast_point) <= Shot.BLAST_RADIUS
	var along := offset.dot(facing)
	return along >= 0 and along <= reach and absf(offset.cross(facing)) <= 12.0

func _physics_process(delta: float) -> void:
	if not active or not is_instance_valid(target):
		return
	walking = false
	flash = maxf(0, flash - delta)
	position += push * delta
	push = push.move_toward(Vector2.ZERO, 1150 * delta)
	var room := get_parent().get_parent()
	position = room.clamp_ground(position)
	if trapped > 0:
		trapped -= delta
		sync_model(delta)
		queue_redraw()
		return
	stagger = maxf(stagger-delta,0.0)
	var offset: Vector2 = target.position - position
	if windup >= 0:
		windup -= delta
		if windup < 0:
			has_fired = true
			attacked.emit(self)
			if role == Role.GUARD and threatens(target.position):
				target.take_hit()
			recovery = attack_interval
	elif stagger == 0:
		recovery = maxf(0.0, recovery - delta)
		facing = offset.normalized()
		var destination := offset + Vector2.from_angle(formation_angle)*formation_radius
		var separation := Vector2.ZERO
		for other in get_parent().get_children():
			if other == self or other == target or other.is_queued_for_deletion():
				continue
			var gap: Vector2 = position - other.position
			var distance := gap.length()
			if distance > 0.01 and distance < 30:
				separation += gap.normalized()*(1.0-distance/30.0)
		var approach := destination.limit_length(24.0)/24.0
		var previous := position
		position = room.clamp_ground(position+(approach+separation*1.75).limit_length(1.0)*speed*delta)
		walking = position.distance_squared_to(previous) > 0.01
		if offset.length() <= reach - 3.0 and recovery == 0 and get_parent().get_parent().can_wind_up():
			windup = tell_time
			cast_point = target.position
	sync_model(delta)
	queue_redraw()

func hit(damage: int, impulse: Vector2) -> void:
	if not active:
		return
	health -= damage
	flash = 0.15
	push = impulse
	stagger = 0.10
	if health <= 0:
		active = false
		model.hide()
		hide()
		queue_free()
		fell.emit()

func catch_in_silk() -> void:
	trapped = 1.8
	windup = -1.0
	recovery = 0.45
	push = Vector2.ZERO

func _ready() -> void:
	model = WatchPose.new()
	add_child(model)
	model.assemble(role)
	sync_model(0)
	reset_physics_interpolation()

func sync_model(delta: float) -> void:
	model.position = PLANE.ground(position)
	model.rotation.y = PLANE.heading(facing)
	model.pose(self,delta)

func _draw() -> void:
	if windup >= 0:
		var alpha := 1.0 - windup / tell_time
		if role == Role.GUARD:
			draw_arc(Vector2.ZERO, reach, facing.angle()-1.15, facing.angle()+1.15, 24, Color(1,0.48,0.31,0.4 + alpha * 0.6), 3.2, true)
		else:
			var color := Color("#f4c872") if role == Role.ARCHER else Color("#a7b1ff")
			color.a = 0.35 + alpha * 0.55
			if role == Role.ARCHER:
				draw_dashed_line(facing*12, facing*reach, color, 1.8, 5.0, true)
			else:
				Shot.draw_blast_mark(self,cast_point-position,alpha)
				draw_arc(Vector2.ZERO,14.0 + 8.0*alpha,0,TAU,6,color,1.8,true)
	if trapped > 0:
		for i in range(3):
			draw_arc(Vector2(0,-4), 15+i*3, 0, TAU, 8, Color("#b8f5df"),1.5,true)
	if health < max_health:
		var camera := get_viewport().get_camera_3d()
		var head := camera.unproject_position(PLANE.ground(position)+Vector3.UP*3.16)
		var scale_ui := get_viewport_rect().size.y/660.0
		var upright := Transform2D(Vector2.RIGHT*scale_ui,Vector2.DOWN*scale_ui,head)
		draw_set_transform_matrix(get_global_transform_with_canvas().affine_inverse()*upright)
		draw_rect(Rect2(-12,-3,24,3),Color("#202830"))
		draw_rect(Rect2(-12,-3,24.0*health/max_health,3),Color("#e8a389"))
