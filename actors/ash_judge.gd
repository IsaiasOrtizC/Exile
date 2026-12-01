extends "res://actors/watchman.gd"

signal vitality_changed(current: int, maximum: int)
enum Verdict { SWEEP, LEAP, CHARGE }
const Regalia := preload("res://actors/judge_harness.glb")
const Maul := preload("res://actors/tribunal_hammer.tscn")
var pattern := 0
var verdict := Verdict.SWEEP
var impact_time := 0.0
var rush_left := 0.0
var rush_hit := false
var jump_origin := Vector2.ZERO
var furious := false

func _ready() -> void:
	super._ready()
	model.scale = Vector3(2.05,1.98,2.05)
	var harness := Regalia.instantiate()
	model.body.add_child(harness)
	preload("res://actors/character_finish.gd").apply_to(harness)
	model.weapon.mesh = null
	model.weapon.add_child(Maul.instantiate())
	var hand := model.body.get_node("Shield") as MeshInstance3D
	hand.mesh = null
	hand.add_child(preload("res://actors/judge_weights.tscn").instantiate())
	health = 27 if target.assault else 21
	max_health = health
	recovery = 1.35

func _physics_process(delta: float) -> void:
	if not active or not target.active:
		return
	var room := get_parent().get_parent()
	flash = maxf(0,flash-delta)
	impact_time = maxf(0,impact_time-delta)
	walking = false
	if rush_left > 0:
		var previous := position
		position = room.clamp_ground(position+facing*630.0*minf(delta,rush_left))
		rush_left = maxf(0,rush_left-delta)
		var nearest := previous if position.is_equal_approx(previous) else Geometry2D.get_closest_point_to_segment(target.position,previous,position)
		if not rush_hit and nearest.distance_to(target.position) < 34.0:
			rush_hit = true
			target.take_hit()
	elif windup >= 0:
		windup -= delta
		if verdict == Verdict.LEAP:
			var travel := smoothstep(0.34,1.0,1.0-maxf(0,windup)/tell_time)
			position = jump_origin.lerp(cast_point,travel)
		if windup < 0:
			impact_time = .32
			attacked.emit(self)
			if verdict == Verdict.CHARGE:
				rush_left = reach/630.0
				rush_hit = false
			elif threatens(target.position):
				target.take_hit()
			recovery = 0.94 if furious else 1.25
	else:
		recovery = maxf(recovery-delta,0)
		var offset: Vector2 = target.position-position
		if offset.length()>1.0:
			facing = offset.normalized()
		if offset.length()>69:
			position = room.clamp_ground(position+facing*(140 if furious else 106)*delta)
			walking = true
		if recovery == 0 and offset.length()<430:
			verdict = [Verdict.SWEEP,Verdict.LEAP,Verdict.CHARGE][pattern%3]
			if verdict == Verdict.SWEEP and offset.length()>118:
				verdict = Verdict.LEAP
			pattern += 1
			tell_time = (0.75 if furious else 0.95) if verdict != Verdict.SWEEP else (0.48 if furious else 0.64)
			windup = tell_time
			reach = 120 if verdict == Verdict.SWEEP else minf(offset.length()+45.0,335.0)
			jump_origin = position
			cast_point = room.clamp_ground(position+offset.limit_length(290))
	update_pose(delta)
	queue_redraw()

func threatens(point: Vector2) -> bool:
	var offset := point-position
	match verdict:
		Verdict.LEAP: return point.distance_to(cast_point) <= (96 if furious else 78)
		Verdict.CHARGE: return offset.dot(facing)>=0 and offset.dot(facing)<=reach and absf(offset.cross(facing))<34
	return offset.length()<=reach and offset.normalized().dot(facing)>-0.15

func update_pose(delta: float) -> void:
	sync_model(delta)
	var charge := 1.0-clampf(windup/tell_time,0.0,1.0) if windup>=0 else 0.0
	var lift := smoothstep(0.0,.66,charge)
	model.weapon.rotation.x += -1.75*lift + 0.68*impact_time/.32
	model.body.rotation.y += .58*lift if verdict==Verdict.SWEEP else 0.0
	if verdict==Verdict.LEAP and windup>=0:
		model.position.y += 3.4*sin(PI*smoothstep(.34,1.0,charge))
	model.place_hand(1,model.weapon.position)

func hit(damage: int, _impulse: Vector2) -> void:
	if not active: return
	super.hit(damage,Vector2.ZERO)
	furious = health*2 <= max_health
	vitality_changed.emit(maxi(0,health),max_health)

func _draw() -> void:
	if windup<0 and impact_time<=0: return
	var color := Color("#ffb25f") if not furious else Color("#ff7462")
	var center := cast_point-position
	if windup<0 and verdict==Verdict.LEAP:
		var ring := 1.0-impact_time/0.32
		var radius := (96.0 if furious else 78.0)*ring
		draw_arc(Vector2.ZERO,radius,0,TAU,60,Color(color,1.0-ring),3.5,true)
		for i in range(14):
			var ray := Vector2.from_angle(TAU*i/14.0)
			draw_circle(ray*radius,2.0+2.0*ring,Color(0.84,0.71,0.55,(1.0-ring)*.62),true,-1,true)
		return
	match verdict:
		Verdict.LEAP:
			var radius := 96.0 if furious else 78.0
			draw_circle(center,radius,Color(color,0.13),true,-1,true)
			draw_arc(center,radius,0,TAU,64,color,2.6,true)
			draw_arc(center,radius*(1.0-clampf(windup/tell_time,0,1)),0,TAU,56,Color(color,0.65),2,true)
		Verdict.CHARGE:
			var side := facing.orthogonal()*34
			draw_colored_polygon(PackedVector2Array([-side,side,side+facing*reach,-side+facing*reach]),Color(color,0.16))
			for sign_value: float in [-1.0,1.0]:
				draw_line(side*sign_value,facing*reach+side*sign_value,color,2,true)
		Verdict.SWEEP:
			var a := facing.angle()
			draw_arc(Vector2.ZERO,reach,a-1.72,a+1.72,48,color,4,true)
