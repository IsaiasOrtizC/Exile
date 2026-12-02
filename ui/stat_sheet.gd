extends Panel

const Art := preload("res://ui/illumination.gd")
const TITLES := ["Vitalidad","Golpe rápido","Golpe cargado","Carga del golpe","Recup. rápida","Velocidad","Recarga esquiva","Daño de técnica","Recarga técnica"]
var numbers: Array[Label] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(222,321)
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color("#221d20f6")
	plate.border_color = Color("#746955")
	plate.set_border_width_all(1)
	add_theme_stylebox_override("panel",plate)
	Art.ornament(self,Rect2(2,2,218,317))
	var title := line("Estadísticas",Vector2(16,12),24,Color("#eadfc9"))
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia","Constantia","serif"])
	title.add_theme_font_override("font",serif)
	for i in TITLES.size():
		var y := 55 + 28*i
		line(TITLES[i],Vector2(15,y),14,Color("#b8c2c1"))
		var value := line("",Vector2(126,y-1),15,Color("#f2e8d1"))
		value.size.x = 79
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		numbers.append(value)
		var rule := ColorRect.new()
		rule.color = Color("#a29b802d")
		rule.position = Vector2(16,y+25)
		rule.size = Vector2(190,1)
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(rule)

func line(words: String, at: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = at
	label.text = words
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",color)
	add_child(label)
	return label

static func seconds(value: float) -> String:
	return ("%.2f s" % value).replace(".",",")

func present(hero) -> void:
	var skill = hero.technique
	var skill_damage := str(skill.damage())
	if skill.kind == skill.Kind.BERSERKER:
		skill_damage = "%d × %d" % [skill.pulse_count(),skill.damage()]
	var values := ["%d / %d" % [hero.health,hero.max_health],str(hero.melee_damage(false)),str(hero.melee_damage(true)),
		seconds(hero.charge_time),seconds(hero.recovery_time(false)),"%d u/s" % roundi(hero.move_speed()),
		seconds(hero.dodge_recharge),skill_damage,seconds(skill.recharge_time())]
	for i in values.size():
		numbers[i].text = values[i]
