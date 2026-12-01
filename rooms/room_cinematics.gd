extends Node

@onready var camera: Camera3D = $"../GateCamera"
@onready var player = $"../Actors/Exile"
@onready var hud = $"../Interface/HUD"
@onready var front = $"../Interface/FrontEnd"
@onready var grating: Node3D = $"../Courtyard/CrownGate/Grating"
@onready var score: AudioStreamPlayer = $"../Music"
@onready var chain: AudioStreamPlayer = $"../Chain"
var play_camera: Transform3D
var play_size: float
var music_bus: int
var hud_fade: Tween

func _ready() -> void:
	play_camera = camera.transform
	play_size = camera.size
	music_bus = AudioServer.get_bus_index("Score")
	if music_bus < 0:
		AudioServer.add_bus()
		music_bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(music_bus, "Score")
	score.bus = "Score"
	score.play()
	front.music_requested.connect(toggle_music)
	front.music_state(AudioServer.is_bus_mute(music_bus))

func _exit_tree() -> void:
	if is_instance_valid(score):
		score.stop()
	if is_instance_valid(chain):
		chain.stop()

func toggle_music() -> void:
	var muted := not AudioServer.is_bus_mute(music_bus)
	AudioServer.set_bus_mute(music_bus, muted)
	front.music_state(muted)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		toggle_music()
		get_viewport().set_input_as_handled()

func frame_title() -> void:
	hud.hide()
	player.position = Vector2(541,386)
	player.facing = Vector2(-0.76,0.82)
	player.sync_model()
	var focus: Vector3 = player.model.position + Vector3(-1.65,1.29,-0.42)
	camera.look_at_from_position(focus + Vector3(2.2,4.8,15), focus)
	camera.size = 6.35

func walk(tween: Tween, destination: Vector2, seconds: float) -> void:
	var start: Vector2 = player.position
	var distance := start.distance_to(destination)
	var cycle: float = player.step_cycle
	if distance > 0.1:
		player.facing = start.direction_to(destination)
	tween.tween_method(func(weight: float):
		player.position = start.lerp(destination,weight)
		player.step_cycle = cycle + distance * 0.075 * weight
		player.sync_model(), 0.0, 1.0, seconds)

func enter_play() -> void:
	front.leave_menu()
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(camera,"position",play_camera.origin,1.55)
	tween.tween_property(camera,"quaternion",play_camera.basis.get_rotation_quaternion(),1.55)
	tween.tween_property(camera,"size",play_size,1.55)
	tween.tween_property(score,"volume_db",-14.0,1.55)
	walk(tween,Vector2(336,396),1.55)
	await tween.finished
	camera.transform = play_camera
	hud.modulate.a = 0.0
	hud.show()
	hud_fade = create_tween()
	hud_fade.tween_property(hud,"modulate:a",1.0,0.28)

func leave_gate() -> void:
	var gate_target := Vector2(519,172)
	var time := clampf(player.position.distance_to(gate_target)/235.0,1.45,2.8)
	if hud_fade and hud_fade.is_valid():
		hud_fade.kill()
	var travel := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	travel.tween_property(hud,"modulate:a",0.0,0.24)
	# The portcullis retracts inside the lintel as its lower edge rises.
	travel.tween_property(grating,"position:y",4.35,1.2)
	travel.tween_property(grating,"scale:y",0.06,1.2)
	travel.tween_property(camera,"position",play_camera.origin + Vector3(0,-2.3,-6.1),time)
	travel.tween_property(camera,"size",18.5,time)
	chain.play()
	walk(travel,gate_target,time)
	await travel.finished
	hud.hide()
	front.chapter.text = "El patio del mercado"
	var curtain := create_tween()
	curtain.tween_property(front.shade,"modulate:a",1.0,0.38)
	await curtain.finished

func cross_to(title: String, lift_gate := false) -> void:
	if hud_fade and hud_fade.is_valid():
		hud_fade.kill()
	hud.hide()
	front.chapter.text = title
	chain.play()
	var depart := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	depart.tween_property(camera,"position",camera.position+Vector3(0,-0.45,-2.2),.55)
	depart.tween_property(camera,"size",camera.size*0.91,.55)
	if lift_gate:
		depart.tween_property(grating,"position:y",4.35,.64)
	await depart.finished
	var fade := create_tween()
	fade.tween_property(front.shade,"modulate:a",1.0,0.42)
	await fade.finished

func reveal_room() -> void:
	await get_tree().create_timer(.45).timeout
	var fade := create_tween()
	fade.tween_property(front.shade,"modulate:a",0.0,.48)
	await fade.finished
	hud.show()
	hud.modulate.a = 1.0

func enter_market() -> void:
	player.position = Vector2(505,544)
	player.facing = Vector2.UP
	player.sync_model()
	camera.transform = play_camera
	camera.position.z += 2.8
	camera.size = 23.1
	await get_tree().create_timer(0.55).timeout
	var arrival := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	arrival.tween_property(front.shade,"modulate:a",0.0,0.8)
	arrival.tween_property(camera,"position",play_camera.origin,1.0)
	arrival.tween_property(camera,"size",play_size,1.0)
	walk(arrival,Vector2(505,472),1.0)
	await arrival.finished
	camera.transform = play_camera
	hud.show()
	create_tween().tween_property(hud,"modulate:a",1.0,0.25)
