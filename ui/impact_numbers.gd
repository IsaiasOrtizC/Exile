extends Control

const PLANE := preload("res://rooms/battle_plane.gd")
const DURATION := 0.78
var hits: Array[Dictionary] = []
var serial := 0
var cooldown_label: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 2
	set_process(false)

func add_hit(point: Vector2, height: float, amount: int, incoming: bool) -> void:
	var label := Label.new()
	label.text = "−%d" % amount
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color",Color("#ff9882") if incoming else Color("#ffe7ad"))
	label.add_theme_color_override("font_outline_color",Color("#171716"))
	label.add_theme_constant_override("outline_size",5)
	label.add_theme_font_size_override("font_size",26 if amount >= 3 else 21)
	add_child(label)
	label.size = Vector2(64,38)
	label.pivot_offset = label.size*.5
	var lane: float = [-17.0,13.0,0.0][serial%3]
	serial += 1
	hits.append({"label":label,"world":PLANE.ground(point)+Vector3.UP*height,"age":0.0,"lane":lane,"incoming":incoming})
	set_process(true)
	place(hits.back(),0.0)

func place(hit: Dictionary, t: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var label: Label = hit.label
	label.visible = camera != null and not camera.is_position_behind(hit.world)
	if not label.visible: return
	var point := get_global_transform_with_canvas().affine_inverse()*camera.unproject_position(hit.world)
	var center := point+Vector2(hit.lane*(0.65+t),-12.0-43.0*t)
	if is_instance_valid(cooldown_label) and cooldown_label.visible:
		var obstacle := cooldown_label.get_rect().grow(4)
		if Rect2(center-Vector2(16,12),Vector2(32,24)).intersects(obstacle):
			if hit.incoming:
				center.x = obstacle.position.x-15
			else:
				center.y = obstacle.position.y-14
	label.position = (center-label.size*.5).round()
	label.scale = Vector2.ONE*(1.0+0.22*(1.0-smoothstep(0,0.25,t)))
	label.modulate.a = 1.0-smoothstep(.55,1.0,t)

func _process(delta: float) -> void:
	for i in range(hits.size()-1,-1,-1):
		var hit := hits[i]
		hit.age += delta
		if hit.age >= DURATION:
			hit.label.queue_free()
			hits.remove_at(i)
		else:
			place(hit,hit.age/DURATION)
	set_process(not hits.is_empty())
