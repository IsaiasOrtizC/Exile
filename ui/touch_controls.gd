extends Control

const STICK := Vector2(100,546)
const RADIUS := 64.0
const CENTERS := {"strike":Vector2(1060,548),"dodge":Vector2(927,568),"technique":Vector2(1008,436),
	"web":Vector2(1122,425),"interact":Vector2(820,486),"pause":Vector2(1139,98),"stats":Vector2(1041,97)}
const WORDS := {"strike":"Golpe","dodge":"Esquiva","technique":"Técnica","web":"Seda","interact":"Interactuar","stats":"Ficha","pause":"Ⅱ"}
var room
var fingers := {}
var stick := Vector2.ZERO
var stick_origin := STICK
var safe_rect := Rect2()
var web_origin := Vector2.ZERO
var web_dragged := false
var manual_left := 0.0
var stats_open := false
var queued := {}


func configure(host) -> void:
	room = host
	size = host.hud.size
	scale = host.hud.scale
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	update_safe_area()
	get_viewport().size_changed.connect(update_safe_area)

func update_safe_area() -> void:
	safe_rect=Rect2(Vector2.ZERO,size)
	if OS.has_feature("android"):
		var physical:=DisplayServer.get_display_safe_area()
		var screen_to_local:Transform2D=(get_viewport().get_screen_transform()*get_global_transform_with_canvas()).affine_inverse()
		var converted:=screen_to_local*Rect2(physical)
		var common:=safe_rect.intersection(converted)
		if common.size.x>300 and common.size.y>220: safe_rect=common
	stick_origin=home_stick()
	queue_redraw()

func home_stick() -> Vector2:
	return STICK+Vector2(safe_rect.position.x,safe_rect.end.y-size.y)

func button_center(action:String) -> Vector2:
	var anchor:Vector2=CENTERS[action]
	return anchor+Vector2(safe_rect.end.x-size.x,safe_rect.position.y if anchor.y<200 else safe_rect.end.y-size.y)

func playing() -> bool:
	return room.phase in [room.Phase.COMBAT,room.Phase.VERDICT] and room.player.active

func enabled(action: String) -> bool:
	if action == "pause": return room.pause_layer.available()
	if not playing(): return false
	match action:
		"web": return room.player.race == room.Lineages.Kind.SPIDER
		"interact": return not room.coop.playing and room.player.position.distance_to(room.landmark_point)<=87
		"technique","strike": return room.phase==room.Phase.COMBAT
	return true

func radius(action: String) -> float:
	if action in ["pause","stats"]: return 31.0
	return 58.0 if action=="strike" else 43.0

func _draw() -> void:
	if not is_instance_valid(room): return
	if playing():
		draw_circle(stick_origin,RADIUS,Color("#121d29ac"))
		draw_arc(stick_origin,RADIUS,0,TAU,40,Color("#c1b594bb"),2,true)
		draw_circle(stick_origin+stick*38,24,Color("#a8b9bab9"))
	for action: String in CENTERS:
		if not enabled(action): continue
		var center: Vector2 = button_center(action)
		var r := radius(action)
		var on := fingers.values().has(action) or (action=="stats" and stats_open)
		draw_circle(center,r,Color("#506758d9") if on else Color("#11202bc5"))
		draw_arc(center,r,0,TAU,42,Color("#dac691ce"),2,true)
		draw_string(ThemeDB.fallback_font,center+Vector2(-r,6),WORDS[action],HORIZONTAL_ALIGNMENT_CENTER,r*2,16,Color("#f2e7d0"))

func clear_touches() -> void:
	for action in ["left","right","up","down","technique","web","dodge"]:
		Input.action_release(action)
	fingers.clear()
	queued.clear()
	stick = Vector2.ZERO
	stick_origin = home_stick()
	web_dragged=false
	stats_open = false
	manual_left = 0
	if room:
		room.player.charge = -1
		room.player.release_pending = false
	queue_redraw()

func move_stick(at: Vector2) -> void:
	stick = ((at-stick_origin)/RADIUS).limit_length()
	for action in ["left","right","up","down"]:
		var strength: float = {"left":-stick.x,"right":stick.x,"up":-stick.y,"down":stick.y}[action]
		if strength > .08: Input.action_press(action,strength)
		else: Input.action_release(action)

func _input(event: InputEvent) -> void:
	if not room or get_tree().paused or room.pause_layer.visible: return
	if event is InputEventScreenDrag and fingers.has(event.index):
		match fingers[event.index]:
			"stick": move_stick(get_global_transform_with_canvas().affine_inverse()*event.position)
			"web":
				if event.position.distance_to(web_origin)>12: web_dragged=true
				if web_dragged:
					room.pointer=event.position
					manual_left=2.5
			"aim":
				room.pointer = event.position
				manual_left = 2.5
		get_viewport().set_input_as_handled()
		return
	if not event is InputEventScreenTouch: return
	var id: int = event.index
	if not event.pressed:
		if not fingers.has(id): return
		var action: String = fingers[id]
		fingers.erase(id)
		if action=="stick":
			move_stick(stick_origin)
			stick_origin=home_stick()
		if action=="web" and not event.canceled:
			if web_dragged: room.pointer=event.position
			manual_left=2.5
			queued["web"]=true
		if action=="strike": room.player.strike_input(false)
		get_viewport().set_input_as_handled()
		return
	var at: Vector2 = get_global_transform_with_canvas().affine_inverse()*event.position
	var selected := ""
	for action: String in CENTERS:
		if enabled(action) and at.distance_to(button_center(action))<=radius(action):
			selected = action
			break
	if selected.is_empty() and playing():
		selected = "stick" if safe_rect.has_point(at) and at.x<safe_rect.position.x+safe_rect.size.x*.38 and at.y>safe_rect.position.y+safe_rect.size.y*.52 else "aim"
	if selected.is_empty(): return
	get_viewport().set_input_as_handled()
	if fingers.values().has(selected): return
	fingers[id] = selected
	match selected:
		"pause": room.pause_layer.toggle()
		"stick":
			stick_origin=home_stick() if at.distance_to(home_stick())<=RADIUS else at.clamp(safe_rect.position+Vector2.ONE*RADIUS,safe_rect.end-Vector2.ONE*RADIUS)
			move_stick(at)
		"web":
			web_origin=event.position
			web_dragged=false
		"strike": room.player.strike_input(true)
		"stats": stats_open = not stats_open
		"interact": room.try_interact()
		"dodge","technique": queued[selected] = true
		"aim":
			room.pointer = event.position
			manual_left = 2.5

func take_action(action: StringName) -> bool:
	return queued.erase(String(action))

func _physics_process(delta: float) -> void:
	if not playing():
		if not fingers.is_empty() or not queued.is_empty() or stats_open: clear_touches()
	else:
		# Ignore a tap that could not start during the current physics tick.
		queued.clear()
		manual_left = maxf(0,manual_left-delta)
		if manual_left==0 and not fingers.values().has("aim"):
			var nearest
			var best := INF
			for foe in room.guards():
				var dist: float = foe.position.distance_squared_to(room.player.position)
				if dist<best:
					best=dist
					nearest=foe
			if nearest:
				room.pointer = get_viewport().get_camera_3d().unproject_position(room.PLANE.ground(nearest.position)+Vector3.UP*1.77*room.player.stature())
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(room):
		clear_touches()
