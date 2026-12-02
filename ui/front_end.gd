extends Control

signal play_requested
signal music_requested
signal class_requested(index: int)
signal race_requested(index: int)
signal pace_requested(assault: bool)

const Lineages := preload("res://actors/lineages.gd")
const Profession := preload("res://actors/profession.gd")
const Art := preload("res://ui/illumination.gd")
signal preview_changed(close: bool, angle: float)
var look_page := Control.new()
var gear_page := Control.new()
var tabs: Array[Button] = []
var body_buttons: Array[Button] = []
var style_text := {}
var chips := {}
var chip_labels := {}
var turn_bar := Control.new()
var portrait_button := Button.new()
var close_up := false
var angle := -.30
var looks_open := true
const GOLD := Color("#d9b77c")
const IVORY := Color("#f2e7d3")
const INK := Color("#17212b")
signal character_opened(open: bool)
var hero
var sheet := preload("res://ui/stat_sheet.gd").new()
var menu := Control.new()
var home := Control.new()
var character := Control.new()
var page_fade: Tween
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
var class_buttons: Array[Button] = []
var skill_title: Label
var skill_detail: Label
var trait_label: Label
var pace_label: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(menu)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.28, 0.63, 1.0])
	gradient.colors = PackedColorArray([Color("#181419ff"), Color("#1d171bef"), Color("#1e191d72"), Color("#19171914")])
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
	var serif := Art.serif()
	Art.ornament(home,Rect2(72,70,328,462))
	Art.ornament(home,Rect2(181,88,110,100),"seal")
	var title_word := label(home,"EXILE",Vector2(78,174),81,IVORY)
	title_word.add_theme_font_override("font",serif)
	title_word.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title_word.size.x=316
	var subtitle := label(home,"P R O T O T Y P E",Vector2(78,273),13,GOLD)
	subtitle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	subtitle.size.x=316
	Art.ornament(home,Rect2(108,304,256,12),"rule")
	configure_button(play_button,"Jugar",Rect2(98,345,276,74),true)
	play_button.reparent(home,false)
	play_button.add_theme_font_size_override("font_size",39)
	play_button.pressed.connect(func(): play_requested.emit())
	configure_button(character_button,"Personaje",Rect2(151,438,170,43),false)
	character_button.reparent(home,false)
	character_button.pressed.connect(func(): open_character(true))
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel",Art.plate(Color("#201c20f6")))
	panel.position=Vector2(32,18)
	panel.size=Vector2(505,624)
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	character.add_child(panel)
	Art.ornament(character,Rect2(panel.position,panel.size))
	var title := label(character,"Personaje",Vector2(60,34),38,IVORY)
	title.add_theme_font_override("font",serif)
	Art.ornament(character,Rect2(263,52,244,14),"rule")
	label(character,"LINAJE",Vector2(61,95),13,GOLD)
	var race_group := ButtonGroup.new()
	for i in Lineages.NAMES.size():
		var item := choice_button(Lineages.NAMES[i],Rect2(60+i*90,120,86,39),race_group)
		item.pressed.connect(func(): race_requested.emit(i))
		race_buttons.append(item)
	var tab_group:=ButtonGroup.new()
	for i in 2:
		var item:=choice_button(["Aspecto","Clase y equipo"][i],Rect2(60+i*225,179,221,41),tab_group)
		item.pressed.connect(func(): show_page(i==0))
		tabs.append(item)
	for page in [look_page,gear_page]:
		character.add_child(page)
		page.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var body_group:=ButtonGroup.new()
	label(look_page,"Figura",Vector2(61,252),18,IVORY)
	for i in 2:
		var item:=choice_button(["Hombre","Mujer"][i],Rect2(221+i*144,244,137,40),body_group)
		item.reparent(look_page,false)
		item.pressed.connect(func(): choose_look("body",i))
		body_buttons.append(item)
	for i in 2:
		var key: String=["hair","beard"][i]
		var y:=296+i*49
		label(look_page,["Cabello","Barba"][i],Vector2(61,y+6),18,IVORY)
		var value_label:=label(look_page,"",Vector2(260,y+4),18,Art.CREAM)
		value_label.size.x=203
		value_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		style_text[key]=value_label
		for side in [-1,1]:
			var arrow:=Button.new()
			configure_button(arrow,"‹" if side==-1 else "›",Rect2(221 if side==-1 else 465,y,38,37),false)
			arrow.reparent(look_page,false)
			arrow.accessibility_name=("Anterior " if side==-1 else "Siguiente ")+["peinado","barba"][i]
			arrow.pressed.connect(func(): cycle_look(key,side))
	Art.ornament(look_page,Rect2(62,388,441,12),"rule")
	for i in 3:
		var key: String=["hair_color","skin","cloth"][i]
		var y:=408+i*51
		label(look_page,["Pelo y barba","Piel","Vestimenta"][i],Vector2(61,y-2),15,IVORY)
		chip_labels[key]=label(look_page,"",Vector2(61,y+17),13,GOLD)
		chips[key]=[]
		for j in (5 if key=="skin" else 6):
			var chip:=Button.new()
			configure_button(chip,"",Rect2(221+j*47,y,40,35),false)
			chip.reparent(look_page,false)
			chip.pressed.connect(func(): choose_look(key,j))
			chips[key].append(chip)
	trait_label=label(gear_page,"",Vector2(61,235),16,IVORY)
	trait_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	trait_label.size=Vector2(442,49)
	label(gear_page,"CLASE",Vector2(61,299),13,GOLD)
	var class_group:=ButtonGroup.new()
	for i in Profession.NAMES.size():
		var item:=choice_button(Profession.NAMES[i],Rect2(60+i*150,325,145,40),class_group)
		item.reparent(gear_page,false)
		item.pressed.connect(func(): class_requested.emit(i))
		class_buttons.append(item)
	skill_title=label(gear_page,"",Vector2(61,375),19,GOLD)
	skill_detail=label(gear_page,"",Vector2(61,405),15,IVORY)
	skill_detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	skill_detail.size=Vector2(444,50)
	label(gear_page,"RITMO",Vector2(61,470),13,GOLD)
	var pace_group:=ButtonGroup.new()
	for i in 2:
		var item:=choice_button(["Clásico","Asalto"][i],Rect2(152+i*133,458,126,38),pace_group)
		item.reparent(gear_page,false)
		item.pressed.connect(func(): pace_requested.emit(i==1))
		pace_buttons.append(item)
	pace_label=label(gear_page,"",Vector2(61,517),14,IVORY)
	Art.ornament(character,Rect2(61,559,444,9),"rule")
	configure_button(back_button,"Volver",Rect2(60,579,146,42),true)
	back_button.pressed.connect(func(): open_character(false))
	configure_button(music_button,"",Rect2(351,579,153,42),false)
	music_button.pressed.connect(func(): music_requested.emit())
	gear_page.add_child(sheet)
	sheet.position=Vector2(927,168)
	character.add_child(turn_bar)
	turn_bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for side in [-1,1]:
		var turn:=Button.new()
		configure_button(turn,"‹  Girar" if side==-1 else "Girar  ›",Rect2(684 if side==-1 else 952,580,72,42),false)
		turn.reparent(turn_bar,false)
		turn.accessibility_name="Girar a la izquierda" if side==-1 else "Girar a la derecha"
		turn.pressed.connect(func(): angle+=side*PI/4; preview_changed.emit(close_up,angle))
	configure_button(portrait_button,"Retrato",Rect2(765,580,177,42),false)
	portrait_button.reparent(turn_bar,false)
	portrait_button.pressed.connect(func():
		close_up=not close_up
		portrait_button.text="Cuerpo entero" if close_up else "Retrato"
		preview_changed.emit(close_up,angle))
	show_page(true)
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
	item.toggle_mode=true
	item.button_group=group
	return item

func show_page(looks: bool) -> void:
	looks_open=looks
	look_page.visible=looks
	gear_page.visible=not looks
	turn_bar.visible=looks
	tabs[0].set_pressed_no_signal(looks)
	tabs[1].set_pressed_no_signal(not looks)
	if is_instance_valid(hero) and character.is_visible_in_tree():
		preview_changed.emit(close_up and looks,angle if looks else -.30)

func cycle_look(key: String,step: int) -> void:
	var options: Array=hero.appearance.options(key,hero.race)
	choose_look(key,posmod(hero.appearance.value(hero.race,key)+step,options.size()))

func choose_look(key: String,index: int) -> void:
	if not character.is_visible_in_tree(): return
	hero.appearance.choose(hero.race,key,index)
	hero.appearance.apply(hero)
	refresh_look(hero.race)

func refresh_look(race: int) -> void:
	if not is_instance_valid(hero): return
	var appearance=hero.appearance
	var body: int=appearance.value(race,"body")
	for i in body_buttons.size(): body_buttons[i].set_pressed_no_signal(body==i)
	for key: String in style_text:
		style_text[key].text=appearance.options(key,race)[appearance.value(race,key)]
	for key: String in chips:
		var chosen: int=appearance.value(race,key)
		var names: Array=appearance.options(key,race)
		var colors: Array=appearance.palette(key,race)
		chip_labels[key].text=names[chosen]
		for i in chips[key].size():
			var chip: Button=chips[key][i]
			chip.tooltip_text=names[i]
			chip.accessibility_name=key.capitalize()+" · "+names[i]
			var color:=Color(colors[i])
			var box:=Art.plate(color,Art.CREAM if chosen==i else Art.EDGE)
			box.set_border_width_all(3 if chosen==i else 1)
			chip.add_theme_stylebox_override("normal",box)
			var hover:=Art.plate(color.lightened(.12),Art.CREAM)
			hover.set_border_width_all(2)
			chip.add_theme_stylebox_override("hover",hover)
			chip.text="◆" if chosen==i else ""
			chip.add_theme_color_override("font_color",Color("#211921") if color.get_luminance()>.46 else Art.CREAM)

func show_loadout(race: int, assault: bool, profession: int = 0) -> void:
	refresh_look(race)
	if character.is_visible_in_tree(): preview_changed.emit(close_up and looks_open,angle if looks_open else -.30)
	for i in race_buttons.size():
		race_buttons[i].set_pressed_no_signal(i == race)
	for i in pace_buttons.size():
		pace_buttons[i].set_pressed_no_signal(i == int(assault))
	for i in class_buttons.size():
		class_buttons[i].set_pressed_no_signal(i == profession)
	skill_title.text = ("" if OS.has_feature("android") else "Q   ·   ") + "%s     /     %s s" % [Profession.SKILLS[profession],str(Profession.COOLDOWNS[profession]).replace(".",",")]
	skill_title.add_theme_color_override("font_color",Profession.COLORS[profession])
	skill_detail.text = Profession.DETAILS[profession]
	if is_instance_valid(hero): sheet.present(hero)
	trait_label.text = Lineages.TRAITS[race]
	if OS.has_feature("android") and race == Lineages.Kind.SPIDER:
		trait_label.text = "Hilo de anclaje · Toca una pared y luego Seda para impulsarte hacia ella."
	pace_label.text = "Movimiento rápido · 24 enemigos antes de los dos jefes." if assault else "Movimiento pausado · 15 enemigos antes de los dos jefes."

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
	Art.button(item,primary)
	character.add_child(item)

func open_character(open: bool) -> void:
	character_opened.emit(open)
	home.visible = not open
	character.visible = open
	if page_fade: page_fade.kill()
	var page:=character if open else home
	page.modulate.a=.35
	page_fade=page.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	page_fade.tween_property(page,"modulate:a",1.0,.18)
	if open:
		show_page(looks_open)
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
	music_button.text = ("Música OFF" if muted else "Música ON") + ("" if OS.has_feature("android") else " · M")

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
