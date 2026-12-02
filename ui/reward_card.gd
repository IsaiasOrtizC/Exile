extends Button

const Art := preload("res://ui/illumination.gd")
var home := Vector2.ZERO
var delay := 0.0
var age := 0.0
var lift := 0.0
var committed := false
var selected := false
var order := 0

func deal(at: Vector2,index: int) -> void:
	home=at
	order=index
	delay=.065*index
	size=Vector2(278,330)
	pivot_offset=size*.5
	position=home+Vector2(0,28)
	modulate.a=0
	Art.button(self)

func _process(delta: float) -> void:
	age+=delta
	var t:=clampf((age-delay)/.23,0,1)
	var drop:=1.0-smoothstep(0,1,t)
	var highlighted:=selected if committed else (has_focus() or is_hovered())
	lift=lerpf(lift,1.0 if highlighted else 0.0,1-exp(-18*delta))
	position=home+Vector2(0,28*drop-8*lift)
	rotation=deg_to_rad((order-1)*3.5*drop)
	scale=Vector2.ONE*(1.0-.055*drop+.015*lift)
	modulate.a=t*(.38 if committed and not selected else 1.)

func seal(chosen: bool) -> void:
	committed=true
	selected=chosen
	age=maxf(age,.5)
	disabled=true
	if not chosen: return
	var wax:=Label.new()
	wax.text="ELEGIDA"
	wax.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	wax.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	wax.mouse_filter=Control.MOUSE_FILTER_IGNORE
	wax.add_theme_font_override("font",Art.serif())
	wax.add_theme_font_size_override("font_size",18)
	wax.add_theme_color_override("font_color",Art.CREAM)
	wax.add_theme_stylebox_override("normal",Art.plate(Art.WINE,Art.BRASS))
	wax.position=Vector2(153,96)
	wax.size=Vector2(104,37)
	wax.pivot_offset=wax.size*.5
	wax.rotation=-.14
	wax.scale=Vector2.ONE*1.35
	add_child(wax)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(wax,"scale",Vector2.ONE,.17)
