extends Node3D

const Watchman := preload("res://actors/watchman.gd")
const EnemyShot := preload("res://actors/enemy_shot.gd")
const CombatAudio := preload("res://audio/combat_audio.gd")
const FORMATION := [Watchman.Role.GUARD, Watchman.Role.ARCHER, Watchman.Role.MAGE, Watchman.Role.GUARD, Watchman.Role.ARCHER, Watchman.Role.GUARD, Watchman.Role.MAGE]
const WallPicker := preload("res://rooms/wall_picker.gd")
const PLANE := preload("res://rooms/battle_plane.gd")
const Lineages := preload("res://actors/lineages.gd")
const Judge := preload("res://actors/ash_judge.gd")
const View := preload("res://rooms/ascension_camera.gd")
const Archive := preload("res://rooms/archive.tscn")
const Tribunal := preload("res://rooms/tribunal.tscn")
const Lectern := preload("res://rooms/lectern.tscn")
const STAGE_SCALE := [1.16,1.46,1.78,2.12]
const STAGE_NAMES := ["La puerta del destierro","El archivo de los sellos","El mercado de las cenizas","El Tribunal del Umbral"]
const STORIES := [
	["El edicto raspado","Bajo tu nombre asoma una línea que alguien intentó borrar. «Abrió la poterna para dejar pasar a trece civiles». El tribunal cambió una palabra. Donde decía civiles, ahora dice traidores."],
	["Inés, archivera del Umbral","«Yo raspé el registro. Aldren tenía a mi hermano en una celda. Guardé la página original dentro del lomo». Inés corta la costura con una llave. Por primera vez tienes en las manos la orden que te convirtió en desterrado."],
	["Tomás, último campanero","«Me acuerdo de tu mano en la reja. Mi hija iba conmigo». Tomás te entrega el badajo de la campana del tribunal. «Si vuelves a colgarlo, la ciudad entera oirá lo que decidas arriba»."],
	["La balanza sin fiel","En el pedestal queda la marca de una campana arrancada. Desde este estrado Aldren leyó tu condena sin admitir testigos. Hoy te espera en persona."]
]
const PLAY_AREA := Rect2(42, 148, 916, 401)
const PATROL := [Vector2(700,358),Vector2(792,462),Vector2(207,238),Vector2(897,280),Vector2(105,518),Vector2(538,232)]
const REINFORCEMENTS := [Vector2(491,229),Vector2(714,461),Vector2(244,297),Vector2(900,398),Vector2(143,530),Vector2(619,242),Vector2(70,334),Vector2(824,522)]
const MARKET := preload("res://rooms/market_3d.tscn")
const MARKET_WATCH := [Vector2(210,265),Vector2(405,291),Vector2(639,243),Vector2(826,330),Vector2(105,436),Vector2(927,450),Vector2(70,270),Vector2(535,235),Vector2(250,498),Vector2(785,510)]
const COMMON_CARDS := [
	{"effect":"push", "family":"GUERRERO", "title":"Barrido de hierro", "detail":"El golpe cargado empuja a todos los enemigos alcanzados.", "mark":"blade"},
	{"effect":"mobile", "family":"MOVIMIENTO", "title":"Paso firme", "detail":"Muévete a toda velocidad mientras cargas el barrido.", "mark":"step"}
]
const RESERVE_CARDS := [
	{"effect":"tempo", "family":"ESPADA", "title":"Réplica veloz", "detail":"El golpe rápido se recupera un 25 % antes.", "mark":"blade"},
	{"effect":"stride", "family":"MOVIMIENTO", "title":"Zancada larga", "detail":"Recorre un 30 % más de distancia con cada esquiva.", "mark":"step"}
]
enum Phase { MENU, TRAVEL, COMBAT, CHOOSING, WON, LOST, DIALOGUE, VERDICT }
var view := View.new()
var stage := 0
var landmark: Node3D
var landmark_point := Vector2.ZERO
var witnesses := {}
var bell_restored := false
const BellTone := preload("res://audio/tribunal_bell.wav")
var dialogue_chooses := false
var dialogue_return := Phase.COMBAT
var stage_scenery: Node3D
var judge
var shots := Node2D.new()
var sounds := CombatAudio.new()
var phase := Phase.MENU
var in_market := false
var level := 1
var remaining := 0
var wave_size := 0
var walls := WallPicker.new()
var pointer := Vector2.ZERO
var last_aim := Vector2.INF
var wall_hit := Vector3.INF
var sweep_push := false
var chosen := ""
var hand: Array = []
var exchanged := false
var assault := true
@onready var player = $Actors/Exile
@onready var hud = $Interface/HUD

func _ready() -> void:
	view.return_camera = $Cinematics.play_camera
	hud.hero = player
	hud.story_closed.connect(close_story)
	hud.ending_chosen.connect(finish_story)
	pointer = get_viewport().get_mouse_position()
	var viewport_size := get_viewport().get_visible_rect().size
	var factor := viewport_size.y / 660.0
	get_viewport().canvas_transform = Transform2D(Vector2.RIGHT*factor, Vector2.DOWN*factor, viewport_size*0.5 - PLANE.CENTER*factor)
	add_child(shots)
	add_child(sounds)
	player.breathed.connect(func(intensity: float): sounds.breathe(player.race,intensity))
	player.struck.connect(_on_strike)
	player.silk_requested.connect(_on_web)
	player.health_changed.connect(_on_health)
	player.dodged.connect(_on_dodge)
	hud.picked.connect(choose_card)
	hud.exchange_requested.connect(exchange_card)
	hud.restart_requested.connect(restart)
	$Interface/FrontEnd.play_requested.connect(start_game)
	$Interface/FrontEnd.race_requested.connect(select_race)
	$Interface/FrontEnd.pace_requested.connect(select_pace)
	select_pace(get_tree().get_meta("exile_assault",true))
	select_race(get_tree().get_meta("exile_lineage",Lineages.Kind.SPIDER))
	$Cinematics.frame_title()

func select_race(index: int) -> void:
	if phase != Phase.MENU or index < 0 or index >= Lineages.NAMES.size():
		return
	player.equip_race(index)
	get_tree().set_meta("exile_lineage",index)
	hud.set_lineage(index)
	$Interface/FrontEnd.show_loadout(index,assault)

func select_pace(fast: bool) -> void:
	if phase != Phase.MENU:
		return
	assault = fast
	player.assault = fast
	get_tree().set_meta("exile_assault",fast)
	$Interface/FrontEnd.show_loadout(player.race,fast)

func start_game() -> void:
	if phase != Phase.MENU:
		return
	phase = Phase.TRAVEL
	await $Cinematics.enter_play()
	setup_stage(0)
	phase = Phase.COMBAT
	player.set_control(true)
	last_aim = Vector2.INF
	spawn_wave(PATROL if assault else PATROL.slice(0,4))

func collect_gate_walls() -> void:
	# Exclude paving from the pick list. The ray already stops at ground height.
	walls.collect($Courtyard/CurtainWall)
	walls.collect($Courtyard/CrownGate)
	walls.collect($Courtyard/YardDetails)

func clamp_ground(point: Vector2) -> Vector2:
	var size_factor: float = STAGE_SCALE[stage]
	var result := (PLANE.CENTER+(point-PLANE.CENTER)/size_factor).clamp(PLAY_AREA.position,PLAY_AREA.end)
	var front := (163.0 if stage>=2 else 197.0) + (result.x - 500.0) * (0.04 if in_market else 0.065)
	if stage<2 and (absf(result.x-400.0) < 47.0 or absf(result.x-640.0) < 47.0):
		front += 12.0
	result.y = maxf(result.y,front)
	return stage_point(result)

func stage_point(point: Vector2) -> Vector2:
	return PLANE.CENTER + (point-PLANE.CENTER)*float(STAGE_SCALE[stage])

func get_play_area() -> Rect2:
	return Rect2(stage_point(PLAY_AREA.position), PLAY_AREA.size*float(STAGE_SCALE[stage]))

func spawn_wave(points: Array) -> void:
	remaining = points.size()
	wave_size = remaining
	var occupied: Array[Vector2] = []
	for i in points.size():
		var point: Vector2 = stage_point(points[i])
		if point.distance_to(player.position) < 132:
			# Choose an empty edge position when a wave starts over the player.
			var best := -1.0
			for x: float in [66.0,265.0,501.0,735.0,933.0]:
				for y: float in [226.0,536.0]:
					var candidate := stage_point(Vector2(x,y))
					var clearance := candidate.distance_to(player.position)
					for taken in occupied:
						clearance = minf(clearance, candidate.distance_to(taken))
					for planned: Vector2 in points:
						clearance = minf(clearance,candidate.distance_to(stage_point(planned)))
					if clearance > best and candidate.distance_to(player.position) >= 132:
						best = clearance
						point = candidate
		occupied.append(point)
		var guard := Watchman.new()
		guard.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
		guard.position = point
		guard.target = player
		guard.formation_angle = i*TAU/points.size()
		guard.speed = (103.0 if assault else 77.0) + (i%3)*4.0
		guard.configure(FORMATION[i % FORMATION.size()], assault)
		guard.attacked.connect(_on_enemy_attack)
		guard.recovery += (i%4)*0.09
		guard.fell.connect(_on_guard_fell)
		$Actors.add_child(guard)
	refresh_hud()

func guards() -> Array:
	return $Actors.get_children().filter(func(actor): return actor is Watchman and not actor.is_queued_for_deletion())

func can_wind_up() -> bool:
	var busy := 0
	for guard in guards():
		if guard.windup >= 0:
			busy += 1
	return busy < (3 if assault else 2)

func _on_enemy_attack(enemy: Watchman) -> void:
	if phase != Phase.COMBAT:
		return
	var distance := enemy.position.distance_to(player.position)
	if enemy is Judge:
		sounds.cue(sounds.IMPACT,-3.5)
		if enemy.verdict==Judge.Verdict.LEAP: sounds.cue(BellTone,-13.0)
		return
	sounds.cue(sounds.ENEMY[enemy.role], -9.0 - minf(distance / 45.0, 6.0))
	if enemy.role == Watchman.Role.GUARD:
		return
	var shot := EnemyShot.new()
	shot.magic = enemy.role == Watchman.Role.MAGE
	shot.speed = EnemyShot.MAGIC_SPEED if shot.magic else EnemyShot.ARROW_SPEED
	shot.direction = enemy.facing
	shot.remaining = enemy.reach - 10.0
	shot.position = enemy.position + enemy.facing * 10.0
	if shot.magic:
		shot.impact = enemy.cast_point
		shot.position = enemy.position
		shot.direction = shot.position.direction_to(shot.impact)
		shot.remaining = shot.position.distance_to(shot.impact)
	shot.target = player
	shots.add_child(shot)

func clear_shots() -> void:
	for shot in shots.get_children():
		shots.remove_child(shot)
		shot.queue_free()
	sounds.breath.stop()

func _on_dodge() -> void:
	if phase != Phase.COMBAT:
		return
	sounds.cue(sounds.DODGE[player.race], -7.0)
	if player.race != Lineages.Kind.ELF:
		return
	for guard in guards():
		var flight := 0.0
		if guard.role != Watchman.Role.GUARD:
			if guard.role == Watchman.Role.MAGE:
				flight = guard.position.distance_to(guard.cast_point)/EnemyShot.MAGIC_SPEED
			else:
				flight = maxf(guard.position.distance_to(player.position)-20.0,0.0)/EnemyShot.ARROW_SPEED
		if guard.windup >= 0 and guard.windup + flight <= 0.16 and guard.threatens(player.position):
			player.dash_wait = 0.0
			player.perfect_flash = 0.52
			return

	for shot in shots.get_children():
		if shot.threatens(player.position, 0.16):
			player.dash_wait = 0.0
			player.perfect_flash = 0.52
			return

func _on_strike(facing: Vector2, charged: bool) -> void:
	if phase != Phase.COMBAT:
		return
	sounds.cue(sounds.SWING_HEAVY if charged else sounds.SWING, -6.5)
	var reach := 86.0 if charged else 67.0
	var connected := false
	var angle_limit := 0.20 if charged else 0.70
	for guard in guards():
		var offset: Vector2 = guard.position - player.position
		if offset.length() > reach + (22.0 if guard is Judge else 0.0) or (offset.length() > 5 and facing.dot(offset.normalized()) < angle_limit):
			continue
		var impulse := Vector2.ZERO
		if charged and sweep_push:
			impulse = facing * 440.0
		guard.hit(2 if charged else 1, impulse)
		connected = true
	if connected:
		sounds.cue(sounds.IMPACT, -10.5)

func _input(event: InputEvent) -> void:
	if phase == Phase.DIALOGUE and not dialogue_chooses and (event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel")):
		close_story()
		get_viewport().set_input_as_handled()
		return
	if phase in [Phase.COMBAT,Phase.VERDICT] and event.is_action_pressed("interact") and not event.is_echo():
		if try_interact():
			get_viewport().set_input_as_handled()
			return
	if view.locked:
		if event.is_action_pressed("ui_cancel"):
			player.clear_aim()
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseMotion:
			view.orbit(event.relative)
	elif event is InputEventMouse:
		pointer = event.position

func aim_pixel() -> Vector2:
	return get_viewport().get_visible_rect().size*0.5 if view.locked else pointer

func update_wall_aim(pixel: Vector2) -> void:
	if pixel == last_aim:
		return
	last_aim = pixel
	wall_hit = walls.hit_at($GateCamera,pixel) if pixel.y > 66.0 * hud.scale.y else Vector3.INF
	player.wall_marker = get_viewport().canvas_transform.affine_inverse() * pixel if wall_hit.is_finite() else Vector2.INF

func _on_web() -> void:
	if phase not in [Phase.COMBAT,Phase.VERDICT] or player.race != Lineages.Kind.SPIDER:
		return
	update_wall_aim(aim_pixel())
	if wall_hit.is_finite():
		var foot := PLANE.from_world(wall_hit)
		var landing := clamp_ground(foot + foot.direction_to(player.position)*12.0)
		player.start_grapple(wall_hit,landing)

func _physics_process(delta: float) -> void:
	if phase not in [Phase.COMBAT,Phase.VERDICT]:
		return
	var before: Transform2D = get_viewport().canvas_transform
	view.follow($GateCamera,player.position,delta)
	if not before.is_equal_approx(get_viewport().canvas_transform): last_aim = Vector2.INF
	update_prompt()
	if player.race == Lineages.Kind.SPIDER:
		update_wall_aim(aim_pixel())

func _on_guard_fell() -> void:
	if phase != Phase.COMBAT:
		return
	remaining -= 1
	refresh_hud()
	if remaining > 0:
		return
	clear_shots()
	player.set_control(false)
	player.grace = 0.0
	player.queue_redraw()
	if stage == 0:
		phase = Phase.CHOOSING
		hand = [Lineages.RACIAL_CARDS[player.race]] + COMMON_CARDS
		hud.show_cards(hand,player.race == Lineages.Kind.HUMAN and not exchanged)
	elif stage < 3:
		change_stage(stage+1)
	else:
		phase = Phase.VERDICT
		player.set_control(true)
		hud.status.text = "Acércate a la balanza y dicta sentencia."
		place_landmark(clamp_ground(judge.position+Vector2(0,42)))
		update_prompt()

func change_stage(next: int) -> void:
	phase = Phase.TRAVEL
	player.set_control(false)
	hud.nearby.text = ""
	await $Cinematics.cross_to(STAGE_NAMES[next],next==2)
	setup_stage(next)
	player.position = stage_point(Vector2(500,465))
	player.facing = Vector2.UP
	player.sync_model()
	player.reset_physics_interpolation()
	player.health = mini(player.health+1,player.max_health)
	player.web_wait = 0
	player.dash_wait = 0
	view.follow($GateCamera,player.position,2.0)
	if stage == 3:
		spawn_judge()
		judge.facing = Vector2.DOWN
		judge.sync_model(0)
		var focus: Vector3 = PLANE.ground(judge.position)+Vector3.UP*3.42
		$GateCamera.look_at_from_position(focus+Vector3(3.0,3.5,15),focus)
		$GateCamera.size = 8.9
		await $Cinematics.reveal_room()
		await get_tree().create_timer(1.15).timeout
		var pan := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		pan.tween_property($GateCamera,"quaternion",view.return_camera.basis.get_rotation_quaternion(),0.86)
		pan.tween_property($GateCamera,"position",view.return_camera.origin+PLANE.ground(player.position)*0.84,0.86)
		pan.tween_property($GateCamera,"size",26.4,0.86)
		await pan.finished
	else:
		await $Cinematics.reveal_room()
	phase = Phase.COMBAT
	player.set_control(true)
	player.attack_wait = .20
	if stage == 3:
		judge.recovery = 1.1
	elif stage == 2:
		spawn_wave(MARKET_WATCH if assault else MARKET_WATCH.slice(0,6))
	else:
		spawn_wave(REINFORCEMENTS if assault else REINFORCEMENTS.slice(0,5))

func setup_stage(next: int) -> void:
	stage = next
	in_market = stage==2
	var stretch := Vector3(STAGE_SCALE[stage],1.0,STAGE_SCALE[stage])
	for part in [$Courtyard,$Margins,$SideWalls,$UpperWard,$OuterPaving]:
		part.scale = stretch
	for part in [$Courtyard/CrownGate,$Courtyard/CurtainWall,$Courtyard/YardDetails,$Margins]:
		part.visible = stage<2
	if is_instance_valid(stage_scenery):
		stage_scenery.hide()
		stage_scenery.queue_free()
		stage_scenery = null
	walls = WallPicker.new()
	if stage<2:
		collect_gate_walls()
	if stage>0:
		var packed: PackedScene = [Archive,MARKET,Tribunal][stage-1]
		stage_scenery = packed.instantiate()
		add_child(stage_scenery)
		stage_scenery.scale = stretch
		walls.collect(stage_scenery,stage==3)
	walls.collect($SideWalls,true)
	last_aim = Vector2.INF
	$Sun.light_color = [Color("#ffe6c8"),Color("#f0dbc7"),Color("#ffd5ac"),Color("#f6bd9e")][stage]
	hud.room_title.text = STAGE_NAMES[stage]
	place_landmark(player.position+Vector2(40,18) if stage==0 else stage_point(Vector2(500,465))+Vector2(45,-22))
	refresh_hud()

func place_landmark(point: Vector2) -> void:
	if is_instance_valid(landmark):
		landmark.hide()
		landmark.queue_free()
	landmark_point = point
	var prop: PackedScene = [Lectern,Lectern,preload("res://rooms/witness_bell.tscn"),preload("res://rooms/verdict_scales.tscn")][stage]
	landmark = prop.instantiate()
	add_child(landmark)
	landmark.position = PLANE.ground(point)
	if stage==3 and bell_restored:
		hang_bell()
	if stage in [1,2]:
		var witness: Node3D = preload("res://actors/human_warrior.glb").instantiate()
		landmark.add_child(witness)
		witness.position = Vector3(1.15,0,-0.58)
		if stage==2: witness.scale=Vector3(.94,.94,.94)
		witness.rotation.y = -0.46
		var sword := witness.get_node_or_null("Fighter/Body/SwordArm") as Node3D
		if sword: sword.hide()
		preload("res://actors/character_finish.gd").apply_to(witness)

func hang_bell() -> void:
	var bell := preload("res://rooms/witness_bell.tscn").instantiate() as Node3D
	landmark.add_child(bell)
	bell.position = Vector3(-1.85,0,-.32)
	bell.rotation.y = .24

func update_prompt() -> void:
	if player.position.distance_to(landmark_point) <= 87.0:
		var title: String = STORIES[stage][0]
		if stage==3 and witnesses.has(2):
			title = "Tocar la campana" if bell_restored else "Reponer el badajo"
		hud.nearby.text = "F   ·   " + ("Dictar sentencia" if phase==Phase.VERDICT else title)
	else:
		hud.nearby.text = ""

func try_interact() -> bool:
	if player.position.distance_to(landmark_point)>87 or player.silk_time>=0: return false
	dialogue_return = phase
	dialogue_chooses = phase==Phase.VERDICT
	phase = Phase.DIALOGUE
	player.set_control(false)
	hud.nearby.text = ""
	for guard in guards(): guard.set_physics_process(false)
	shots.process_mode = Node.PROCESS_MODE_DISABLED
	if dialogue_chooses:
		var line := "Aldren cae de rodillas. «La orden lleva mi firma». Afuera, las familias esperan oír la campana."
		if witnesses.has(1): line += " Inés despliega la orden original ante los testigos."
		if witnesses.has(2): line += " Tomás espera junto a la campana, dispuesto a convocar a la plaza."
		hud.narrative("La sentencia es tuya",line,true)
	else:
		if stage==3 and witnesses.has(2):
			var first_time := not bell_restored
			if first_time:
				bell_restored = true
				hang_bell()
			sounds.cue(BellTone,-7.0)
			hud.narrative("La campana vuelve a sonar","Encajas la pieza que te dio Tomás y tiras de la cuerda. Tras años de silencio, las ventanas de la plaza se abren una a una." if first_time else "La llamada cruza los tejados. Esta vez hay testigos al pie del tribunal.")
		else:
			if stage<3: witnesses[stage] = true
			hud.narrative(STORIES[stage][0],STORIES[stage][1])
	return true

func close_story() -> void:
	if phase!=Phase.DIALOGUE or dialogue_chooses: return
	hud.dismiss()
	phase = dialogue_return
	for guard in guards(): guard.set_physics_process(true)
	shots.process_mode = Node.PROCESS_MODE_INHERIT
	player.set_control(true)
	player.grace = maxf(player.grace,.35)

func finish_story(mercy: bool) -> void:
	if phase!=Phase.DIALOGUE or not dialogue_chooses: return
	phase = Phase.WON
	if mercy and witnesses.has(2): sounds.cue(BellTone,-7)
	hud.dismiss()
	hud.show_result(true,chosen,mercy,witnesses.size())

func spawn_judge() -> void:
	judge = Judge.new()
	judge.target = player
	judge.position = stage_point(Vector2(500,308))
	judge.attacked.connect(_on_enemy_attack)
	judge.fell.connect(_on_guard_fell)
	judge.vitality_changed.connect(hud.boss_health)
	remaining = 1
	wave_size = 1
	$Actors.add_child(judge)
	hud.boss_health(judge.health,judge.max_health)
	refresh_hud()

func exchange_card(index: int) -> void:
	if phase != Phase.CHOOSING or player.race != Lineages.Kind.HUMAN or exchanged or index < 0 or index >= hand.size():
		return
	exchanged = true
	hand[index] = RESERVE_CARDS.pick_random()
	hud.dismiss()
	hud.show_cards(hand,false)

func choose_card(index: int) -> void:
	if phase != Phase.CHOOSING or index < 0 or index >= hand.size():
		return
	match hand[index].effect:
		"reel": player.web_recharge = 1.0
		"push": sweep_push = true
		"mobile": player.mobile_charge = true
		"vitality":
			player.max_health += 1
			player.health += 1
		"stride": player.dash_scale = 1.3
		"tempo": player.quick_recovery = 0.75
	chosen = hand[index].title
	level = 2
	hud.dismiss()
	change_stage(1)

func _on_health(value: int) -> void:
	sounds.cue(sounds.IMPACT, -7.0)
	refresh_hud()
	if value <= 0:
		hud.nearby.text = ""
		phase = Phase.LOST
		clear_shots()
		player.set_control(false)
		for guard in guards():
			guard.active = false
		hud.show_result(false, chosen)

func refresh_hud() -> void:
	hud.update_status(player.health,player.max_health,level,wave_size-remaining,wave_size,chosen)
	hud.progress.text = "Ronda %d / 4    ·    Enemigos %d/%d" % [stage+1,wave_size-remaining,wave_size]
	hud.status.text = ["Abre paso entre la patrulla. Examina el edicto con F.","Inés custodia la orden original. Derrota a los refuerzos.","El último campanero sigue en la plaza. Despeja el mercado.","Aldren te espera en el estrado."][stage]

func restart() -> void:
	get_tree().reload_current_scene.call_deferred()
