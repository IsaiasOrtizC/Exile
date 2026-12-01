extends Control

signal story_closed
signal ending_chosen(mercy: bool)
signal picked(index: int)
signal restart_requested
signal exchange_requested(index: int)
const Lineages := preload("res://actors/lineages.gd")
const NIGHT := Color("#151e27")
const PAPER := Color("#f0e4cb")
const GOLD := Color("#d7b177")
const MOSS := Color("#a6d6c8")
const MUTED := Color("#aebdc1")
var overlay: ColorRect
var vitality: Label
var progress: Label
var rank_label: Label
var ability_label: Label
var hero
var race := Lineages.Kind.SPIDER
var status: Label
var choosing := false
var finished := false
var room_title: Label
var in_market := false
var crosshair := Control.new()
var nearby: Label
var boss_strip: Label
var boss_life: ProgressBar

func _ready() -> void:
	_block(self, Rect2(0, 0, size.x, 66), NIGHT)
	_block(self, Rect2(0, 64, size.x, 2), GOLD.darkened(0.35))
	_label(self,"LA MURALLA BAJA",Vector2(26, 8), 12, GOLD)
	room_title = _label(self,"El puesto de guardia",Vector2(25, 23), 24, PAPER)
	rank_label = _label(self,"",Vector2(380, 12), 16, PAPER)
	progress = _label(self,"",Vector2(380, 35), 14, MUTED)
	_label(self,"VITALIDAD",Vector2(size.x-200, 10), 12, GOLD)
	vitality = _label(self,"",Vector2(size.x-200, 28), 20, MOSS)
	status = _label(self,"",Vector2(26,73),14,PAPER)
	status.add_theme_constant_override("outline_size",4)
	status.add_theme_color_override("font_outline_color",NIGHT)
	ability_label = _label(self,"",Vector2.ZERO,12,PAPER)
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color("#15202bf0")
	plate.set_corner_radius_all(4)
	plate.content_margin_left = 7
	plate.content_margin_right = 7
	plate.content_margin_top = 2
	plate.content_margin_bottom = 2
	ability_label.add_theme_stylebox_override("normal",plate)
	ability_label.hide()
	add_child(crosshair)
	crosshair.position = size*0.5
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair.draw.connect(func():
		crosshair.draw_arc(Vector2.ZERO,5,0,TAU,24,NIGHT,3.5,true)
		crosshair.draw_arc(Vector2.ZERO,5,0,TAU,24,PAPER,1.3,true)
		crosshair.draw_circle(Vector2.ZERO,1.25,GOLD))
	crosshair.hide()
	nearby = _label(self,"",Vector2(25,98),16,GOLD)
	nearby.add_theme_color_override("font_outline_color",NIGHT)
	nearby.add_theme_constant_override("outline_size",5)
	boss_strip = _label(self,"",Vector2(660,8),14,GOLD)
	boss_life = ProgressBar.new()
	add_child(boss_life)
	boss_life.position = Vector2(660,35)
	boss_life.size = Vector2(226,12)
	boss_life.show_percentage = false
	boss_life.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#ca755e")
	boss_life.add_theme_stylebox_override("fill",fill)
	boss_life.hide()

func _block(parent: Control, area: Rect2, color: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = color
	rect.position = area.position
	rect.size = area.size
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	return rect

func _label(parent: Control, words: String, at: Vector2, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = words
	label.position = at
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",tint)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func set_lineage(index: int) -> void:
	race = index
	rank_label.text = "%s  /  Guerrero" % Lineages.NAMES[race]

func update_status(health: int, maximum: int, level: int, defeated: int, total: int, upgrade: String) -> void:
	vitality.text = "◆ ".repeat(maxi(0,health)) + "◇ ".repeat(maxi(0,maximum-health))
	progress.text = "Nivel %d    ·    Enemigos %d/%d" % [level, defeated, total]
	status.text = "Despeja el puesto para elegir tu primera mejora." if level == 1 else "%s equipada   ·   Derrota a los refuerzos." % upgrade
	if in_market:
		status.text = "%s equipada   ·   Despeja los puestos del mercado." % upgrade

func set_market() -> void:
	in_market = true
	room_title.text = "El patio del mercado"

func _process(_delta: float) -> void:
	crosshair.visible = is_instance_valid(hero) and hero.active and hero.aim_locked
	if not is_instance_valid(hero) or not hero.active or not is_visible_in_tree():
		ability_label.hide()
		return
	var timers := PackedStringArray()
	if hero.attack_wait > 0.0:
		timers.append(countdown("Golpe",hero.attack_wait))
	if hero.dash_wait > 0.0:
		timers.append(countdown("Esquiva",hero.dash_wait))
	elif hero.perfect_flash > 0.0:
		timers.append("Esquiva perfecta")
	if race == Lineages.Kind.SPIDER and hero.web_wait > 0.0:
		timers.append(countdown("Seda",hero.web_wait))
	ability_label.visible = not timers.is_empty()
	if ability_label.visible:
		var words := "  ·  ".join(timers)
		if words != ability_label.text:
			ability_label.text = words
			ability_label.reset_size()
		var head: Vector3 = hero.model.get_global_transform_interpolated().origin + Vector3.UP*3.38
		var pixel := get_viewport().get_camera_3d().unproject_position(head)
		var at := get_global_transform_with_canvas().affine_inverse()*pixel
		ability_label.position = (at - Vector2(ability_label.size.x*0.5,ability_label.size.y+3)).round()

func countdown(word: String, left: float) -> String:
	return word + " " + ("%.1f" % (ceilf(left*10.0)*0.1)).replace(".",",") + " s"

func _new_panel() -> void:
	overlay = _block(self, Rect2(Vector2.ZERO,size), Color(0.045,0.065,0.09,0.92))
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP

func button(parent: Control, words: String, area: Rect2) -> Button:
	var item := Button.new()
	item.text = words
	item.position = area.position
	item.size = area.size
	for state: String in ["normal","hover","pressed","focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("#24343d") if state == "normal" else Color("#344b50")
		box.set_border_width_all(1 if state == "normal" else 2)
		box.border_color = Color("#607476") if state == "normal" else GOLD
		item.add_theme_stylebox_override(state,box)
	item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	parent.add_child(item)
	return item

func show_cards(options: Array, can_exchange: bool = false) -> void:
	_new_panel()
	choosing = true
	_label(overlay,"NIVEL 2",Vector2((size.x-820.0)*0.5, 112), 15, GOLD)
	_label(overlay,"Elige tu mejora",Vector2((size.x-820.0)*0.5-3, 137), 42, PAPER)
	for i in options.size():
		var x := (size.x-820.0)*0.5 + i * 279
		var card := button(overlay, "", Rect2(x,231,262,254))
		card.accessibility_name = options[i].title
		_label(card,options[i].family,Vector2(18,19),13,GOLD)
		var glyph := Control.new()
		glyph.position = Vector2(40, 84)
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(glyph)
		glyph.draw.connect(_card_icon.bind(glyph,options[i].mark))
		_label(card,options[i].title,Vector2(17,121),22,PAPER)
		var detail := _label(card,options[i].detail,Vector2(18,159),16,MUTED)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.size = Vector2(225,78)
		card.pressed.connect(func(): picked.emit(i))
	if can_exchange:
		for i in options.size():
			var replace := button(overlay, "Cambiar esta carta",Rect2((size.x-820.0)*0.5+i*279,492,262,35))
			replace.pressed.connect(func(): exchange_requested.emit(i))
	_label(overlay,"Adaptabilidad · Puedes cambiar una carta antes de elegir." if can_exchange else "Elige con el ratón o con las teclas 1, 2 y 3.",Vector2((size.x-820.0)*0.5,547 if can_exchange else 510),16,MUTED)

func _card_icon(glyph: Control, mark: String) -> void:
	if mark == "web":
		for i in range(6):
			glyph.draw_line(Vector2.ZERO,Vector2.from_angle(i*TAU/6)*22,MOSS,1.7,true)
		for radius: int in [10,17]:
			glyph.draw_arc(Vector2.ZERO,radius,0,TAU,6,MOSS,1.5,true)
	elif mark == "vitality":
		glyph.draw_line(Vector2(-14,0),Vector2(14,0),GOLD,4,true)
		glyph.draw_line(Vector2(0,-14),Vector2(0,14),GOLD,4,true)
	elif mark == "blade":
		glyph.draw_line(Vector2(-14,16),Vector2(15,-16),GOLD,4,true)
		glyph.draw_line(Vector2(-17,3),Vector2(-4,15),GOLD,2.5,true)
		glyph.draw_arc(Vector2(-5,0),23,-0.5,1.35,18,GOLD,1.5,true)
	else:
		for i in range(3):
			var x := i*11-16
			glyph.draw_polyline(PackedVector2Array([Vector2(x-5,-13),Vector2(x+4,0),Vector2(x-5,13)]),MOSS,2,true)

func boss_health(current: int, maximum: int) -> void:
	boss_strip.text = "ALDREN  ·  " + ("Ceniza viva" if current*2<=maximum else "Juez del Umbral")
	boss_life.max_value = maximum
	boss_life.value = current
	boss_life.visible = current>0
	boss_strip.visible = current>0

func narrative(title: String, words: String, choice := false) -> void:
	_new_panel()
	_label(overlay,"EL EXPEDIENTE DEL DESTIERRO",Vector2(180,142),15,GOLD)
	_label(overlay,title,Vector2(178,176),40,PAPER)
	var body := _label(overlay,words,Vector2(182,260),22,PAPER)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size = Vector2(790,150)
	body.set_deferred("size",Vector2(790,150))
	if choice:
		var mercy := button(overlay,"Entregarlo a juicio",Rect2(182,444,280,49))
		mercy.pressed.connect(func(): ending_chosen.emit(true))
		var vengeance := button(overlay,"Cumplir la venganza",Rect2(482,444,280,49))
		vengeance.pressed.connect(func(): ending_chosen.emit(false))
		mercy.grab_focus()
	else:
		var close := button(overlay,"Continuar",Rect2(182,444,212,49))
		close.pressed.connect(func(): story_closed.emit())
		close.grab_focus()

func show_result(won: bool, _upgrade: String, mercy := false, clues := 0) -> void:
	_new_panel()
	finished = true
	_label(overlay,"LA MURALLA BAJA",Vector2(190,183),15,GOLD)
	_label(overlay,("El primer juicio libre" if mercy else "La última sentencia") if won else "Caíste en el ascenso",Vector2(186,213),42,PAPER)
	var summary := "Aldren vivirá para responder ante las familias. Tu nombre vuelve al registro." if mercy else "El sello se quiebra bajo tu golpe. Nadie volverá a ser desterrado por Aldren."
	if won:
		summary += "\nTestimonios reunidos  %d/3" % clues
	else:
		summary = "Las marcas en el suelo anuncian el siguiente ataque. Busca una salida antes del impacto."
	_label(overlay,summary,Vector2(190,295),17,MUTED)
	var retry := button(overlay,"Volver al inicio",Rect2(190,365,224,48))
	retry.pressed.connect(func(): restart_requested.emit())
	retry.grab_focus()

func dismiss() -> void:
	choosing = false
	if is_instance_valid(overlay):
		overlay.hide()
		overlay.queue_free()

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if choosing and event.keycode >= KEY_1 and event.keycode <= KEY_3:
		get_viewport().set_input_as_handled()
		picked.emit(event.keycode - KEY_1)
