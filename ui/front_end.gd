extends Control

signal play_requested
signal music_requested
signal race_requested(index: int)
signal pace_requested(assault: bool)

const Lineages := preload("res://actors/lineages.gd")
const GOLD := Color("#d9b77c")
const IVORY := Color("#f2e7d3")
const INK := Color("#17212b")
var menu := Control.new()
var home := Control.new()
var character := Control.new()
var character_button := Button.new()
var back_button := Button.new()
var shade := ColorRect.new()
var chapter := Label.new()
var play_button := Button.new()
var music_button := Button.new()
var dust := Control.new()
var elapsed := 0.0
var race_buttons: Array[Button] = []
var pace_buttons: Array[Button] = []
var trait_label: Label
var pace_label: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(menu)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.28, 0.63, 1.0])
	gradient.colors = PackedColorArray([Color("#101b24fa"), Color("#101b24ef"), Color("#101b2472"), Color("#101b2414")])
	var image := GradientTexture2D.new()
	image.gradient = gradient
	image.width = 512
	image.height = 4
	image.fill_to = Vector2(1,0)
	var backdrop := TextureRect.new()
	backdrop.texture = image
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(backdrop)
	dust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(dust)
	dust.draw.connect(draw_dust)
	for page in [home, character]:
		menu.add_child(page)
		page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "Constantia", "serif"])
	var title_word := label(home,"EXILE",Vector2(79,129),78,IVORY)
	title_word.add_theme_font_override("font",serif)
	title_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_word.size.x = 306
	var subtitle := label(home,"P R O T O T Y P E",Vector2(80,226),14,GOLD)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.size.x = 306
	configure_button(play_button,"Jugar",Rect2(80,294,306,82),true)
	play_button.reparent(home, false)
	play_button.add_theme_font_override("font",serif)
	play_button.add_theme_font_size_override("font_size",44)
	play_button.pressed.connect(func(): play_requested.emit())
	configure_button(character_button,"Personaje",Rect2(141,397,184,42),false)
	character_button.reparent(home, false)
	character_button.pressed.connect(func(): open_character(true))
	var title := label(character,"Personaje",Vector2(71,130),48,IVORY)
	title.add_theme_font_override("font",serif)
	label(character,"Clic derecho · Alternar cámara al hombro",Vector2(74,204),15,IVORY)
	label(character,"RAZA",Vector2(73,257),13,GOLD)
	var race_group := ButtonGroup.new()
	for i in Lineages.NAMES.size():
		var item := choice_button(Lineages.NAMES[i],Rect2(73+i*122,282,117,40),race_group)
		item.pressed.connect(func(): race_requested.emit(i))
		race_buttons.append(item)
	trait_label = label(character,"",Vector2(73,332),15,IVORY)
	trait_label.size = Vector2(380,46)
	trait_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var locked := Button.new()
	configure_button(locked,"Guerrero    ·    Selección próximamente",Rect2(132,390,302,34),false)
	label(character,"CLASE",Vector2(73,397),13,GOLD)
	locked.disabled = true
	locked.mouse_default_cursor_shape = Control.CURSOR_ARROW
	locked.add_theme_color_override("font_disabled_color",Color("#aebbbc"))
	label(character,"RITMO",Vector2(73,441),13,GOLD)
	var pace_group := ButtonGroup.new()
	for i in range(2):
		var item := choice_button(["Clásico","Asalto"][i],Rect2(73+i*103,466,99,34),pace_group)
		item.pressed.connect(func(): pace_requested.emit(i == 1))
		pace_buttons.append(item)
	pace_label = label(character,"",Vector2(73,507),14,IVORY)
	configure_button(back_button,"Volver",Rect2(73,552,165,48),true)
	back_button.pressed.connect(func(): open_character(false))
	configure_button(music_button,"",Rect2(282,552,152,48),false)
	music_button.pressed.connect(func(): music_requested.emit())
	open_character(false)
	shade.color = Color("#0c141c")
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.modulate.a = 0.0
	chapter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chapter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chapter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chapter.add_theme_font_override("font",serif)
	chapter.add_theme_font_size_override("font_size",42)
	chapter.add_theme_color_override("font_color",IVORY)
	shade.add_child(chapter)
	chapter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func choice_button(words: String, area: Rect2, group: ButtonGroup) -> Button:
	var item := Button.new()
	configure_button(item,words,area,false)
	item.toggle_mode = true
	item.button_group = group
	var selected := StyleBoxFlat.new()
	selected.bg_color = Color("#334843")
	selected.border_color = GOLD
	selected.set_border_width_all(1)
	item.add_theme_stylebox_override("pressed",selected)
	item.add_theme_stylebox_override("hover_pressed",selected)
	return item

func show_loadout(race: int, assault: bool) -> void:
	race_buttons[race].set_pressed_no_signal(true)
	pace_buttons[int(assault)].set_pressed_no_signal(true)
	trait_label.text = Lineages.TRAITS[race]
	pace_label.text = "Movimiento rápido y 24 enemigos y un jefe." if assault else "Movimiento pausado y 15 enemigos y un jefe."

func label(parent: Control, words: String, at: Vector2, font_size: int, tint: Color) -> Label:
	var item := Label.new()
	item.text = words
	item.position = at
	item.add_theme_font_size_override("font_size",font_size)
	item.add_theme_color_override("font_color",tint)
	parent.add_child(item)
	return item

func configure_button(item: Button, words: String, bounds: Rect2, primary: bool) -> void:
	item.text = words
	item.position = bounds.position
	item.size = bounds.size
	item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	item.add_theme_font_size_override("font_size",22 if primary else 15)
	for style: String in ["normal","hover","pressed","focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = GOLD if primary else Color("#192630")
		if style == "hover" or style == "pressed":
			box.bg_color = box.bg_color.lightened(0.13)
		if style == "focus":
			box.draw_center = false
			box.border_color = IVORY
			box.set_border_width_all(1)
			box.set_expand_margin_all(3)
		item.add_theme_stylebox_override(style,box)
	for state: String in ["font_color","font_focus_color","font_hover_color","font_pressed_color"]:
		item.add_theme_color_override(state,INK if primary else IVORY)
	character.add_child(item)

func open_character(open: bool) -> void:
	home.visible = not open
	character.visible = open
	if open:
		for button in race_buttons:
			if button.button_pressed:
				button.grab_focus()
				return
		race_buttons[0].grab_focus()
	else:
		play_button.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if character.is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		open_character(false)
		get_viewport().set_input_as_handled()

func music_state(muted: bool) -> void:
	music_button.text = "Música OFF · M" if muted else "Música ON · M"

func leave_menu() -> void:
	play_button.disabled = true
	character_button.disabled = true
	music_button.disabled = true
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(menu,"modulate:a",0.0,0.65)
	tween.tween_property(menu,"position:x",-26.0,0.65)
	tween.chain().tween_callback(menu.hide)

func _process(delta: float) -> void:
	if menu.visible:
		elapsed += delta
		dust.queue_redraw()

func draw_dust() -> void:
	for i in range(24):
		var t := fmod(elapsed * (0.055 + (i % 5)*0.009) + i * 0.378, 1.0)
		var x := fmod(283.0 + i * 67.13, 1000.0) + 14 * sin(TAU*t+i)
		var y := 630.0 - t*500.0
		dust.draw_circle(Vector2(x,y), 1.1 + (i%3)*0.35, Color(0.98,0.78,0.46,sin(PI*t)*0.43))
