@tool
extends Node2D

signal struck(facing: Vector2, charged: bool)
signal silk_requested
signal health_changed(value: int)
signal dodged
signal breathed(intensity: float)

const MAX_HEALTH := 5
const CHARGE_TIME := 0.33
const Lineages := preload("res://actors/lineages.gd")
const SWING_TIME := 0.26
const SILK_CAST := 0.10
const SILK_LAND := 0.13
const DODGE_POSE_TIME := 0.38
const DODGE_TIME := 0.16
const PLANE := preload("res://rooms/battle_plane.gd")
const Finish := preload("res://actors/character_finish.gd")
var model: Node3D
var pose_root: Node3D
var rest_pose: Transform3D
var pose_left := 0.0
var effort := 0.0
var breath_wait := 0.0
var torso: Node3D
var sword_arm: Node3D
var legs: Array[Node3D] = []
var shins: Array[Node3D] = []
var race := Lineages.Kind.SPIDER
var assault := true
var max_health := MAX_HEALTH
var velocity := Vector2.ZERO
var dash_direction := Vector2.RIGHT
var dash_left := 0.0
var dash_wait := 0.0
var dash_scale := 1.0
var perfect_flash := 0.0
var quick_recovery := 1.0
var release_pending := false
var stride_weight := 0.0
var active := false
var health := MAX_HEALTH
var aim_locked := false
var facing := Vector2.RIGHT
var charge := -1.0
var attack_wait := 0.0
var swing := 0.0
var heavy_swing := false
var web_wait := 0.0
var web_recharge := 1.6
var filament := Node2D.new()
var wall_marker := Vector2.INF
var silk_world_anchor := Vector3.ZERO
var pull_start := Vector2.ZERO
var pull_end := Vector2.ZERO
var pull_duration := 0.0
var silk_time := -1.0
var grace := 0.0
var step_cycle := 0.0
var mobile_charge := false

func _unhandled_input(event: InputEvent) -> void:
	if not active or Engine.is_editor_hint():
		return
	if event.is_action_pressed("aim_lock") and event is InputEventMouseButton:
		toggle_aim()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("strike") and attack_wait <= 0 and charge < 0 and dash_left <= 0 and silk_time < 0:
		charge = 0
		release_pending = false
	elif event.is_action_released("strike") and charge >= 0:
		release_pending = true

func clear_aim() -> void:
	if aim_locked:
		aim_locked = false
		get_parent().get_parent().view.release()

func toggle_aim() -> void:
	if aim_locked:
		clear_aim()
	else:
		aim_locked = true
		get_parent().get_parent().view.capture(facing)

func aim_vector() -> Vector2:
	var room := get_parent().get_parent()
	if aim_locked:
		return room.view.movement(Vector2.UP)*100.0
	var camera := get_viewport().get_camera_3d()
	var torso_pixel := camera.unproject_position(PLANE.ground(position)+Vector3.UP*1.77)
	return get_canvas_transform().affine_inverse() * room.pointer - get_canvas_transform().affine_inverse() * torso_pixel

func _exit_tree() -> void:
	if aim_locked:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		clear_aim()
		charge = -1.0
		release_pending = false

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not active:
		return
	attack_wait = maxf(attack_wait - delta, 0)
	web_wait = maxf(web_wait - delta, 0)
	grace = maxf(grace - delta, 0)
	pose_left = maxf(pose_left - delta, 0.0)
	dash_wait = maxf(dash_wait - delta, 0)
	perfect_flash = maxf(perfect_flash - delta, 0)
	swing = maxf(swing - delta, 0)
	if silk_time < 0 and dash_left <= 0 and web_wait <= 0 and race == Lineages.Kind.SPIDER and Input.is_action_just_pressed("web"):
		silk_requested.emit()
	if silk_time >= 0:
		advance_grapple(delta)
		return
	# Aim from the visible torso, so pointing at another torso gives the same
	# direction as the combat plane between their feet.
	var aim := aim_vector()
	if aim.length() > 2 and swing == 0:
		facing = aim.normalized()
	var direction: Vector2 = get_parent().get_parent().view.movement(Input.get_vector("left", "right", "up", "down"))
	if Input.is_action_just_pressed("dodge") and dash_wait == 0 and dash_left <= 0:
		dash_direction = direction if direction.length_squared() > 0.01 else facing
		dash_left = DODGE_TIME
		pose_left = DODGE_POSE_TIME
		effort = minf(1.0, effort + 0.46)
		dash_wait = 0.84
		charge = -1
		release_pending = false
		swing = 0.0
		dodged.emit()
	if charge >= 0:
		if not release_pending:
			charge += delta
		if release_pending and attack_wait <= 0 and dash_left <= 0:
			if aim.length_squared() > 4.0:
				facing = aim.normalized()
			pose_left = 0.0
			heavy_swing = charge >= CHARGE_TIME
			charge = -1
			release_pending = false
			attack_wait = (0.72 if assault else 0.80) if heavy_swing else (0.48 if assault else 0.56) * quick_recovery
			swing = SWING_TIME
			effort = minf(1.0, effort + (0.38 if heavy_swing else 0.20))
			struck.emit(facing, heavy_swing)
			if not active:
				return
	var speed := 245.0 if assault else 200.0
	if charge >= 0 and not mobile_charge:
		speed *= 0.72
	velocity = velocity.move_toward(direction * speed, 3600.0 * delta)
	var travel := velocity * delta
	if dash_left > 0:
		var tick := minf(delta,dash_left)
		travel = dash_direction * (480.0 if assault else 430.0) * dash_scale * tick
		dash_left = maxf(0.0,dash_left-tick)
	position = get_parent().get_parent().clamp_ground(position + travel)
	stride_weight = move_toward(stride_weight, minf(travel.length()/maxf(speed*delta,0.01),1.0),delta*14.0)
	effort = clampf(effort + (0.16 if direction.length_squared() > 0.2 else -0.25) * delta, 0.0, 1.0)
	breath_wait = maxf(breath_wait - delta, 0.0)
	if effort >= 0.42 and breath_wait == 0.0:
		breathed.emit(effort)
		breath_wait = lerpf(2.2, 1.1, effort)
	step_cycle += travel.length() * 0.074
	sync_model(delta)
	queue_redraw()

func start_grapple(anchor: Vector3, landing: Vector2) -> void:
	if not active or race != Lineages.Kind.SPIDER or web_wait > 0 or dash_left > 0 or silk_time >= 0 or landing.distance_to(position) < 22.0:
		return
	silk_world_anchor = anchor
	pull_start = position
	pull_end = landing
	pull_duration = clampf(position.distance_to(landing) / 1480.0, 0.10, 0.49)
	silk_time = 0.0
	web_wait = web_recharge
	facing = position.direction_to(landing)
	velocity = Vector2.ZERO
	pose_left = 0.0
	stride_weight = 0.0
	charge = -1.0
	release_pending = false
	swing = 0.0
	effort = minf(1.0,effort + 0.35)

func advance_grapple(delta: float) -> void:
	silk_time += delta
	var progress := clampf((silk_time-SILK_CAST)/pull_duration,0,1)
	position = pull_start.lerp(pull_end,smoothstep(0.0,1.0,progress))
	if silk_time >= SILK_CAST + pull_duration + SILK_LAND:
		silk_time = -1.0
	sync_model(delta)
	queue_redraw()

func take_hit() -> void:
	if grace > 0 or dash_left > 0 or not active:
		return
	health -= 1
	grace = 0.95
	health_changed.emit(health)

func _ready() -> void:
	filament.top_level = true
	filament.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(filament)
	filament.global_position = Vector2.ZERO
	filament.draw.connect(draw_grapple)
	equip_race(race)

func equip_race(index: int) -> void:
	if is_instance_valid(model):
		if race == index:
			return
		remove_child(model)
		model.queue_free()
	race = index
	legs.clear()
	shins.clear()
	model = Lineages.MODELS[race].instantiate()
	add_child(model)
	pose_root = model.get_node("SpiderKnight" if race == Lineages.Kind.SPIDER else "Fighter")
	rest_pose = pose_root.transform
	torso = pose_root.get_node("Body")
	sword_arm = torso.get_node("SwordArm")
	Finish.apply_to(pose_root)
	for coat: MeshInstance3D in pose_root.find_children("*Coat*", "MeshInstance3D", true, false):
		# The body casts the silhouette shadow. Individual fibers receive light
		# without a second dense set of draw calls in the shadow pass.
		coat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if coat.name.begins_with("FineCoat"):
			coat.visibility_range_end = 35.0
			coat.visibility_range_end_margin = 2.0
	for side: String in ["L", "R"]:
		if race == Lineages.Kind.SPIDER:
			for i in range(4):
				legs.append(pose_root.get_node(side + str(i)))
		else:
			var leg := pose_root.get_node("Leg"+side)
			legs.append(leg)
			shins.append(leg.get_node("Shin"+side))
	sync_model()

func sync_model(delta: float = -1.0) -> void:
	if not is_instance_valid(model):
		return
	model.position = PLANE.ground(position)
	var bearing := PLANE.heading(dash_direction if pose_left > 0.10 else facing)
	if delta > 0 and swing <= 0 and pose_left < DODGE_POSE_TIME - 0.02:
		model.rotation.y = lerp_angle(model.rotation.y,bearing,1.0-exp(-24.0*delta))
	else:
		model.rotation.y = bearing
	pose_root.transform = rest_pose
	sword_arm.rotation.x = 0.0
	torso.rotation.z = 0.0
	var gait := stride_weight if active else 1.0
	torso.position.y = sin(step_cycle * 2.0) * 0.025 * gait
	sword_arm.rotation.y = -0.22
	if swing > 0:
		var stroke := 1.0 - swing / SWING_TIME
		var weight := 1.0 if heavy_swing else 0.62
		var cut_angle := lerpf(-1.10, 1.06, smoothstep(0.0,0.60,stroke))
		sword_arm.rotation.y = lerpf(cut_angle,-0.22,smoothstep(0.65,1.0,stroke))
		sword_arm.rotation.x = -0.46 * sin(PI * stroke) * weight
		torso.rotation.z = sin(TAU * stroke) * 0.20 * weight
	elif charge >= 0:
		sword_arm.rotation.y -= minf(charge / CHARGE_TIME, 1.0) * 1.0
	for i in legs.size():
		if race != Lineages.Kind.SPIDER:
			var stride := sin(step_cycle + PI*i)*gait
			legs[i].rotation.x = stride*0.51
			shins[i].rotation.x = maxf(0.0,-stride)*0.62
			continue
		var side := -1.0 if i < 4 else 1.0
		var stride := sin(step_cycle + (i % 4) * PI * 0.5 + side)
		legs[i].rotation.y = stride * 0.10
		legs[i].rotation.z = side * maxf(0, stride) * 0.09

	if silk_time >= 0.0:
		pose_grapple()
	elif pose_left > 0.0:
		pose_dodge(1.0 - pose_left / DODGE_POSE_TIME)

func pose_grapple() -> void:
	var wind := sin(PI * clampf(silk_time / SILK_CAST,0.0,1.0))
	var pull := clampf((silk_time-SILK_CAST)/pull_duration,0.0,1.0)
	var glide := sin(PI*pull)
	var catch := sin(PI*clampf((silk_time-SILK_CAST-pull_duration)/SILK_LAND,0.0,1.0))
	pose_root.position.y += -0.21*wind + 0.44*glide - 0.23*catch
	pose_root.rotate_object_local(Vector3.RIGHT,0.22*wind+0.29*glide-0.12*catch)
	sword_arm.rotation.x -= 0.59*wind + 0.82*glide
	for i in legs.size():
		var sign_side := -1.0 if i < 4 else 1.0
		var pair := float(i % 4) / 3.0
		legs[i].rotation.y += sign_side*((0.46-pair)*wind + 0.46*glide - (0.60-pair)*catch)
		legs[i].rotation.z += sign_side*(0.24*wind + 0.38*glide - 0.24*catch)

func pose_dodge(t: float) -> void:
	var coil := sin(PI * clampf(t / 0.24, 0.0, 1.0))
	var air := sin(PI * clampf((t - 0.10) / 0.67, 0.0, 1.0))
	var landing := sin(PI * clampf((t - 0.63) / 0.37, 0.0, 1.0))
	var rotation_x := 0.0
	var bank := 0.0
	var height := 0.0
	match race:
		Lineages.Kind.HUMAN:
			rotation_x = TAU * smoothstep(0.08, 0.87, t)
			bank = -0.32 * air
			height = 0.40 * air - 0.20 * coil - 0.13 * landing
			for i in legs.size():
				legs[i].rotation.x -= (1.0 + 0.23 * i) * air + 0.40 * coil
				shins[i].rotation.x += 1.4 * air + 0.55 * landing
		Lineages.Kind.ELF:
			rotation_x = 0.56 * air
			bank = 0.58 * air - 0.12 * landing
			height = -0.19 * coil + 0.22 * air - 0.15 * landing
			torso.rotation.z = -0.25 * air
			legs[0].rotation.x -= 1.20 * air
			legs[1].rotation.x += 0.80 * air
			shins[0].rotation.x += 1.18 * air + 0.5 * landing
		Lineages.Kind.SPIDER:
			height = -0.25 * coil + 0.53 * air - 0.26 * landing
			rotation_x = -0.14 * coil + 0.22 * air - 0.12 * landing
			for i in legs.size():
				var side := -1.0 if i < 4 else 1.0
				var pair := float(i % 4) / 3.0
				legs[i].rotation.z += side * (0.21 * coil + 0.37 * air - 0.20 * landing)
				legs[i].rotation.y += side * (0.5 - pair) * (0.65 * air - 0.38 * landing)
	sword_arm.rotation.x -= 0.87 * air + 0.30 * coil
	var turn := Basis(Vector3.RIGHT, rotation_x) * Basis(Vector3.BACK, bank)
	var pivot := Vector3(0.0, 1.34, 0.0)
	pose_root.transform = Transform3D(turn * rest_pose.basis, rest_pose.origin + pivot - turn * pivot + Vector3.UP * height)

func stop_motion() -> void:
	clear_aim()
	silk_time = -1.0
	wall_marker = Vector2.INF
	pose_left = 0.0
	effort = 0.0
	breath_wait = 0.0
	velocity = Vector2.ZERO
	stride_weight = 0.0
	dash_left = 0.0
	charge = -1.0
	swing = 0.0
	release_pending = false
	sync_model()
	queue_redraw()

func set_control(enabled: bool) -> void:
	active = enabled
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON if enabled else Node.PHYSICS_INTERPOLATION_MODE_OFF
	if not enabled:
		stop_motion()
	reset_physics_interpolation()

func _draw() -> void:
	filament.queue_redraw()
	# The cues are projected onto the same plane used by the hit tests.
	if swing > 0:
		var width := acos(0.20 if heavy_swing else 0.70)
		var radius := 86.0 if heavy_swing else 67.0
		draw_arc(Vector2.ZERO, radius, facing.angle()-width, facing.angle()+width, 36, Color(1,0.88,0.62,swing/SWING_TIME), 3.0, true)
	if dash_left > 0:
		draw_line(-dash_direction*31, -dash_direction*10, Color(0.78,0.94,0.85,0.65),3.0,true)
	if perfect_flash > 0:
		draw_arc(Vector2.ZERO,26,0,TAU,32,Color(0.55,1,0.8,perfect_flash*1.8),2.4,true)
	if charge >= 0:
		draw_arc(Vector2.ZERO, 18.0, -PI/2, -PI/2 + TAU * minf(charge / CHARGE_TIME, 1), 32, Color("#ffe19c"), 2.5, true)
	if grace > 0:
		draw_arc(Vector2.ZERO, 21, 0, TAU, 32, Color(1,0.55,0.41,grace), 2.0, true)

func draw_grapple() -> void:
	if not active or race != Lineages.Kind.SPIDER:
		return
	if silk_time < 0.0:
		if wall_marker.is_finite() and web_wait <= 0.0:
			filament.draw_arc(wall_marker,6,0,TAU,6,Color("#a2e1d0"),1.5,true)
		return
	var body := pose_root.get_global_transform_interpolated()
	var wrist := body * Vector3(-0.32,1.68,0.55)
	var pixel := get_viewport().get_camera_3d().unproject_position(wrist)
	var hand := get_viewport().canvas_transform.affine_inverse() * pixel
	var anchor := get_canvas_transform().affine_inverse()*get_viewport().get_camera_3d().unproject_position(silk_world_anchor)
	var tip := hand.lerp(anchor,clampf(silk_time/SILK_CAST,0.0,1.0))
	var release := clampf((silk_time-SILK_CAST-pull_duration)/SILK_LAND,0,1)
	var cord := tip-hand
	var normal := cord.orthogonal().normalized()
	var fade := 1.0 - release
	for strand in range(3):
		var path := PackedVector2Array()
		for i in range(17):
			var u := i/16.0
			var ripple := sin(u*TAU*2.0 - silk_time*26.0) * (1.0+3.0*(1.0-clampf(silk_time/SILK_CAST,0,1)))
			var spread := ripple + (strand-1)*1.7 + release*5.0
			path.append(hand+cord*u+normal*spread*sin(PI*u))
		filament.draw_polyline(path,Color(0.76,0.94,0.90,fade*(0.9 if strand==1 else 0.45)),1.35,true)
	if silk_time >= SILK_CAST:
		for i in range(6):
			var radial := Vector2.from_angle(TAU*i/6.0)
			filament.draw_line(anchor,anchor+radial*(5.0+i%3),Color(0.86,1,0.95,fade),1.3,true)
