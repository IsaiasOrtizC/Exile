extends RefCounted

# All indices in a snapshot are private to this pair of serializers.
const HERO_FIELDS = [&"position",&"velocity",&"health",&"facing",&"swing",&"heavy_swing",&"pose_left",&"dash_direction",&"step_cycle",&"stride_weight",&"charge",&"silk_time",&"pull_start",&"pull_end",&"silk_world_anchor",&"pull_duration",&"grace",&"backhand"]
const SKILL_FIELDS = [&"time",&"duration",&"active_span",&"heading",&"origin",&"tip"]
const ARCHER_FIELDS = [&"position",&"facing",&"windup",&"recovery",&"flash",&"walking",&"has_fired",&"health",&"cast_point"]
var shots := {}
var goal := Vector2.INF
var velocity := Vector2.ZERO
var age := 0.0

func pack_fields(object, fields:Array) -> Array:
	var values := []
	for field in fields: values.append(object.get(field))
	return values

func unpack_fields(object, fields:Array, values:Array) -> void:
	for i in fields.size(): object.set(fields[i],values[i])

func capture(net) -> Array:
	var arrows := []
	for shot in net.room.shots.get_children():
		if not shot.is_queued_for_deletion() and not shot.spent:
			arrows.append([shot.get_instance_id(),shot.position,shot.direction,shot.remaining])
	var host = net.room.player
	var guest = net.companion
	return [pack_fields(host,HERO_FIELDS),pack_fields(host.technique,SKILL_FIELDS),
		guest.position,guest.velocity,guest.health,guest.grace,pack_fields(net.archer,ARCHER_FIELDS),arrows]

func apply(net, frame:Array) -> void:
	var room=net.room
	var ally=net.companion
	var hero=room.player
	var previous_hp:int=ally.health
	var cut:float=ally.swing
	unpack_fields(ally,HERO_FIELDS,frame[0])
	unpack_fields(ally.technique,SKILL_FIELDS,frame[1])
	if ally.swing>cut+.03: room.sounds.cue(room.sounds.SWING_HEAVY if ally.heavy_swing else room.sounds.SWING,-12)
	if ally.health<=0 and ally.active:
		ally.set_control(false)
		ally.model.hide()
	ally.sync_model(.05)
	ally.queue_redraw()
	ally.filament.queue_redraw()
	goal=frame[2]
	velocity=frame[3]
	age=0
	var changed:bool=hero.health!=frame[4] or previous_hp!=ally.health
	if hero.health>frame[4]:
		room.hud.show_damage(hero.position,3.0*hero.stature(),hero.health-frame[4],true)
		room.sounds.cue(room.sounds.IMPACT,-9)
	hero.health=frame[4]
	hero.grace=frame[5]
	if hero.health<=0 and hero.active:
		hero.set_control(false)
		hero.model.hide()
	if changed: net.show_health()
	unpack_fields(net.archer,ARCHER_FIELDS,frame[6])
	net.archer.sync_model(.05)
	net.archer.queue_redraw()
	var alive:={}
	for record in frame[7]:
		var id:int=record[0]
		alive[id]=true
		if not shots.has(id):
			var fresh=room.EnemyShot.new()
			fresh.target=hero
			room.shots.add_child(fresh)
			fresh.set_physics_process(false)
			shots[id]=fresh
			room.sounds.cue(room.sounds.ENEMY[net.archer.role],-12)
		var arrow=shots[id]
		arrow.position=record[1]
		arrow.direction=record[2]
		arrow.remaining=record[3]
		arrow.queue_redraw()
	for id in shots.keys():
		if not alive.has(id):
			shots[id].queue_free()
			shots.erase(id)

func correct(net,delta:float) -> void:
	if not goal.is_finite(): return
	var hero=net.room.player
	age=minf(age+delta,.10)
	var target:=goal+velocity*age
	var distance:float=hero.position.distance_to(target)
	if distance>110: hero.position=target
	elif distance>2 and hero.silk_time<0:
		hero.position=hero.position.lerp(target,1.0-exp(-10.0*delta))
