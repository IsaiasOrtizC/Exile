extends Control

signal story_closed
signal ending_chosen(mercy: bool)
signal picked(index: int)
signal restart_requested
signal exchange_requested(index: int)
const Lineages := preload("res://actors/lineages.gd")
const Profession := preload("res://actors/profession.gd")
const Art := preload("res://ui/illumination.gd")
const NIGHT := Color("#201c21")
const PAPER := Color("#f0e4cb")
const GOLD := Color("#d7b177")
const MOSS := Color("#a6d6c8")
const MUTED := Color("#aebdc1")
var overlay: ColorRect
var vitality: Label
var progress: Label
var rank_label: Label
var ability_label: Label
var chain_note: Label
var skill_label: Label
var hero
var race := Lineages.Kind.SPIDER
var status: Label
var choosing := false
var finished := false
var room_title: Label
var in_market := false
var crosshair := Control.new()
var nearby: Label
var ledger := preload("res://ui/stat_sheet.gd").new()
var impacts := preload("res://ui/impact_numbers.gd").new()
var health_bar: ColorRect
var boss_strips: Array[Label] = []
const RewardCard := preload("res://ui/reward_card.gd")
var cards: Array[RewardCard] = []
var health_tweens: Array[Tween] = [null,null]
signal evidence_requested
var boss_bars: Array[ProgressBar] = []

func _ready() -> void:
	_block(self, Rect2(0, 0, size.x, 66), NIGHT)
	Art.ornament(self,Rect2(4,3,size.x-8,60))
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
	chain_note = _label(self,"",Vector2(660,74),15,GOLD)
	chain_note.add_theme_constant_override("outline_size",4)
	chain_note.add_theme_color_override("font_outline_color",NIGHT)
	skill_label = _label(self,"",Vector2(660,23),16,GOLD)
	for i in 2:
		var x := 655.0+i*145
		var strip := _label(self,"",Vector2(x,9),13,GOLD)
		var bar := ProgressBar.new()
		add_child(bar)
		bar.position = Vector2(x,35)
		bar.size = Vector2(135,12)
		bar.show_percentage = false
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color("#ca755e")
		bar.add_theme_stylebox_override("fill",fill)
		bar.hide()
		strip.hide()
		boss_strips.append(strip)
		boss_bars.append(bar)
	_block(self,Rect2(size.x-200,54,164,3),Color("#384747"))
	health_bar = _block(self,Rect2(size.x-200,54,164,3),MOSS)
	_label(self,"" if OS.has_feature("android") else "TAB · Ficha",Vector2(size.x-121,32),12,MUTED)
	add_child(ledger)
	ledger.position = Vector2(size.x-246,88)
	ledger.hide()
	impacts.cooldown_label = ability_label
	add_child(impacts)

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
	if font_size>=22: label.add_theme_font_override("font", Art.serif())
	label.position = at
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",tint)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func set_lineage(index: int) -> void:
	race = index
	rank_label.text = "%s  /  %s" % [Lineages.NAMES[race],Profession.NAMES[hero.technique.kind]]

func update_status(health: int, maximum: int, level: int, defeated: int, total: int, upgrade: String) -> void:
	vitality.text = "%d / %d" % [maxi(health,0),maximum]
	health_bar.size.x = 164*clampf(float(health)/maxi(1,maximum),0,1)
	if is_instance_valid(hero): ledger.present(hero)
	progress.text = "Nivel %d    ·    Enemigos %d/%d" % [level, defeated, total]
	status.text = "Despeja el puesto para elegir tu primera mejora." if level == 1 else "%s equipada   ·   Derrota a los refuerzos." % upgrade
	if in_market:
		status.text = "%s equipada   ·   Despeja los puestos del mercado." % upgrade

func show_damage(point: Vector2, height: float, amount: int, incoming := false) -> void:
	impacts.add_hit(point,height,amount,incoming)

func set_market() -> void:
	in_market = true
	room_title.text = "El patio del mercado"

func _process(_delta: float) -> void:
	var pad = get_parent().get_parent().touch_controls
	ledger.visible = is_instance_valid(hero) and hero.active and (pad.stats_open if pad else Input.is_physical_key_pressed(KEY_TAB))
	if is_instance_valid(hero):
		skill_label.visible = hero.active and not (boss_bars[0].visible or boss_bars[1].visible)
		var skill: String = Profession.SKILLS[hero.technique.kind]
		skill_label.text = ("" if OS.has_feature("android") else "Q   ·   ") + (countdown(skill,hero.technique.cooldown) if hero.technique.cooldown > 0 else skill)
		skill_label.modulate = MUTED if hero.technique.cooldown > 0 else Color.WHITE
	crosshair.visible = is_instance_valid(hero) and hero.active and hero.aim_locked
	if not is_instance_valid(hero) or not hero.active or not is_visible_in_tree():
		ability_label.hide()
		return
	var timers := PackedStringArray()
	if hero.technique.cooldown > 0:
		timers.append(countdown(Profession.SKILLS[hero.technique.kind],hero.technique.cooldown))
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
		var head: Vector3 = hero.model.get_global_transform_interpolated().origin + Vector3.UP*3.38*hero.stature()
		var pixel := get_viewport().get_camera_3d().unproject_position(head)
		var at := get_global_transform_with_canvas().affine_inverse()*pixel
		ability_label.position = (at - Vector2(ability_label.size.x*0.5,ability_label.size.y+3)).round()

func countdown(word: String, left: float) -> String:
	return word + " " + ("%.1f" % (ceilf(left*10.0)*0.1)).replace(".",",") + " s"

func _new_panel() -> void:
	impacts.hide()
	overlay = _block(self, Rect2(Vector2.ZERO,size), Color("#18151af2"))
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	Art.ornament(overlay,Rect2(30,26,size.x-60,size.y-52))

func button(parent: Control, words: String, area: Rect2) -> Button:
	var item := Button.new()
	item.text = words
	item.position = area.position
	item.size = area.size
	Art.button(item)
	parent.add_child(item)
	return item

func show_cards(options: Array, can_exchange: bool = false, level: int = 2) -> void:
	_new_panel()
	choosing = true
	cards.clear()
	var left := (size.x-874.0)*0.5
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia","Constantia","serif"])
	_label(overlay,"NIVEL  %d" % level,Vector2(left,76),15,GOLD)
	_block(overlay,Rect2(left+87,88,787,1),Color("#716650"))
	var title := _label(overlay,"Elige tu mejora",Vector2(left-2,98),44,PAPER)
	title.add_theme_font_override("font",serif)
	for i in options.size():
		var data: Dictionary = options[i]
		var x := left+i*298
		var accent: Color = {"step":MOSS,"rune":Color("#b5b3ec"),"vitality":Color("#e0a08e"),"shield":Color("#a0c1d4")}.get(data.mark,GOLD)
		var card := RewardCard.new()
		overlay.add_child(card)
		card.deal(Vector2(x,185),i)
		cards.append(card)
		card.accessibility_name = "%s. %s" % [data.title,data.detail]
		Art.ornament(card,Rect2(3,3,272,324))
		Art.ornament(card,Rect2(87,141,104,8),"rule")
		_label(card,data.family,Vector2(18,15),13,accent)
		_label(card,"[ %d ]" % (i+1),Vector2(225,14),14,MUTED)
		var glyph := Control.new()
		glyph.position = Vector2(139,100)
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(glyph)
		glyph.draw.connect(_card_icon.bind(glyph,data.mark,accent))
		_block(card,Rect2(18,155,242,1),accent.darkened(0.55))
		var name_label := _label(card,data.title,Vector2(18,170),23,PAPER)
		name_label.add_theme_font_override("font",serif)
		var detail := _label(card,data.detail,Vector2(18,207),16,Color("#d3dedd"))
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.size = Vector2(242,78)
		detail.set_deferred("size",Vector2(242,78))
		_block(card,Rect2(18,284,242,1),accent.darkened(0.6))
		if is_instance_valid(hero):
			_label(card,preload("res://actors/upgrades.gd").comparison(hero,data.effect),Vector2(18,293),16,accent)
		card.pressed.connect(func(): picked.emit(i))
		if i == 0:
			card.grab_focus()
		if can_exchange:
			var replace := button(overlay,"Cambiar esta carta",Rect2(x,522,278,35))
			replace.pressed.connect(func(): exchange_requested.emit(i))
	_label(overlay,"Adaptabilidad · Puedes cambiar una carta antes de elegir." if can_exchange else ("Toca una carta para elegirla." if OS.has_feature("android") else "Elige con el ratón o con las teclas 1, 2 y 3."),Vector2(left,571 if can_exchange else 532),15,MUTED)

func seal_choice(index: int) -> void:
	choosing=false
	for i in cards.size(): cards[i].seal(i==index)

func _card_icon(glyph: Control, mark: String, accent: Color) -> void:
	var faint := Color(accent,0.38)
	var pennon := PackedVector2Array([Vector2(-31,-56),Vector2(31,-56),Vector2(31,30),Vector2(0,49),Vector2(-31,30)])
	glyph.draw_colored_polygon(pennon,Color("#562e38"))
	glyph.draw_polyline(PackedVector2Array([Vector2(-27,-54),Vector2(-27,28),Vector2(0,44),Vector2(27,28),Vector2(27,-54)]),faint,1,true)
	glyph.draw_line(Vector2(-37,-56),Vector2(37,-56),Art.BRASS,2,true)
	glyph.draw_circle(Vector2.ZERO,37,Color("#282328"))
	glyph.draw_arc(Vector2.ZERO,41,0,TAU,64,faint,1.2,true)
	glyph.draw_arc(Vector2.ZERO,35,0,TAU,48,faint,1,true)
	for i in 8:
		var ray := Vector2.from_angle(TAU*i/8)
		glyph.draw_line(ray*40,ray*(47 if i%2==0 else 43),accent,1.5,true)
	match mark:
		"web":
			for i in 6:
				glyph.draw_line(Vector2.ZERO,Vector2.from_angle(i*TAU/6)*23,accent,1.6,true)
			for radius: int in [10,18]:
				glyph.draw_arc(Vector2.ZERO,radius,0,TAU,6,accent,1.6,true)
		"vitality":
			glyph.draw_polyline(PackedVector2Array([Vector2(-17,-9),Vector2(-9,-16),Vector2(0,-10),Vector2(9,-16),Vector2(17,-9),Vector2(16,0),Vector2(0,17),Vector2(-16,0),Vector2(-17,-9)]),accent,2.4,true)
		"shield":
			glyph.draw_polyline(PackedVector2Array([Vector2(0,-20),Vector2(17,-13),Vector2(14,6),Vector2(0,20),Vector2(-14,6),Vector2(-17,-13),Vector2(0,-20)]),accent,2.5,true)
			glyph.draw_line(Vector2(0,-13),Vector2(0,13),accent,2,true)
		"blade":
			glyph.draw_polyline(PackedVector2Array([Vector2(-8,6),Vector2(12,-18),Vector2(20,-21),Vector2(17,-12),Vector2(-5,9)]),accent,2,true)
			glyph.draw_line(Vector2(-16,1),Vector2(-1,16),accent,3,true)
			glyph.draw_line(Vector2(-8,8),Vector2(-17,18),accent,4,true)
		"rune":
			glyph.draw_arc(Vector2.ZERO,21,0,TAU,4,accent,2,true)
			glyph.draw_arc(Vector2.ZERO,13,PI/4,PI/4+TAU,4,accent,1.8,true)
			glyph.draw_circle(Vector2.ZERO,4,accent)
		_:
			for i in 3:
				var x := i*11-16
				glyph.draw_polyline(PackedVector2Array([Vector2(x-5,-13),Vector2(x+4,0),Vector2(x-5,13)]),accent,2,true)

func boss_health(current: int, maximum: int, index: int) -> void:
	var bar := boss_bars[index]
	var strip := boss_strips[index]
	strip.text = "%s   %d/%d" % [["ALDREN I","ALDREN II"][index],current,maximum]
	strip.modulate = Color("#ffac8e") if current*2<=maximum else Color.WHITE
	bar.max_value = maximum
	if health_tweens[index]: health_tweens[index].kill()
	if current>0 and bar.visible and current<bar.value:
		health_tweens[index]=bar.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		health_tweens[index].tween_property(bar,"value",float(current),.28)
	else:
		bar.value=current
	strip.visible = current > 0
	bar.visible = current > 0

func narrative(title: String, words: String, choice := false, evidence := "") -> void:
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
		if not evidence.is_empty():
			var reply:=button(overlay,evidence,Rect2(182,375,580,49))
			reply.pressed.connect(func(): evidence_requested.emit())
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
	impacts.show()
	if is_instance_valid(overlay):
		overlay.hide()
		overlay.queue_free()

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if choosing and event.keycode >= KEY_1 and event.keycode <= KEY_3:
		get_viewport().set_input_as_handled()
		picked.emit(event.keycode - KEY_1)
