extends Control

# Brass tooling, ruled vellum and the sword seal used throughout the tribunal.
const BRASS := Color("#bf995e")
const EDGE := Color("#79603e")
const CREAM := Color("#f3e5c9")
const INK := Color("#19191d")
const WINE := Color("#6d313b")
var motif := "frame"
static var typeface: SystemFont

static func serif() -> Font:
	if not typeface:
		typeface = SystemFont.new()
		typeface.font_names = PackedStringArray(["Georgia","Noto Serif","serif"])
	return typeface

static func plate(color: Color, edge := EDGE) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color=color
	box.border_color=edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	box.corner_detail=2
	return box

static func button(b: Button, primary := false) -> void:
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",serif())
	for state: String in ["normal","hover","pressed","hover_pressed","focus","disabled"]:
		var fill := WINE if primary else Color("#292629")
		var edge := BRASS if primary else EDGE
		match state:
			"hover": fill=fill.lightened(.13); edge=CREAM
			"pressed","hover_pressed": fill=Color("#713e43"); edge=Color("#dfbe81")
			"disabled": fill=INK; edge=Color("#534c42")
		var box := plate(fill,edge)
		if state=="focus":
			box.draw_center=false
			box.border_color=Color("#ffe3a3")
			box.set_border_width_all(2)
			box.set_expand_margin_all(2)
		b.add_theme_stylebox_override(state,box)
	for state: String in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		b.add_theme_color_override(state,CREAM)

static func ornament(parent: Control,rect: Rect2,style: String = "frame") -> void:
	var art = new()
	art.motif=style
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	art.position=rect.position
	art.size=rect.size
	parent.add_child(art)

func diamond(c: Vector2,r: float,color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c+Vector2(0,-r),c+Vector2(r,0),c+Vector2(0,r),c+Vector2(-r,0)]),color)

func _draw() -> void:
	if motif=="seal":
		var c:=size/2
		for r in [34.,38.,44.]: draw_arc(c,r,0,TAU,96,EDGE if r==38. else BRASS,1,true)
		for i in 24:
			var ray:=Vector2.from_angle(i*TAU/24.)
			draw_line(c+ray*39,c+ray*(46 if i%3==0 else 42),BRASS,1,true)
		var sword:=PackedVector2Array([Vector2(0,-30),Vector2(4,-19),Vector2(2,8),Vector2(-2,8),Vector2(-4,-19)])
		for i in sword.size(): sword[i]+=c
		draw_colored_polygon(sword,CREAM)
		draw_polyline(PackedVector2Array([c+Vector2(-12,11),c+Vector2(-8,7),c+Vector2(8,7),c+Vector2(12,11)]),BRASS,2,true)
		draw_line(c+Vector2(0,8),c+Vector2(0,22),BRASS,3,true)
		diamond(c+Vector2(0,23),3.5,CREAM)
		for side in [-1.,1.]:
			for i in 4:
				var pos:=c+Vector2(side*(22-i*1.6),-7+i*7)
				draw_polyline(PackedVector2Array([pos+Vector2(-side*3,-5),pos,pos+Vector2(side*4,-3)]),BRASS,1,true)
		return
	if motif=="rule":
		var mid:=size*.5
		draw_line(Vector2(0,mid.y),mid-Vector2(13,0),EDGE,1)
		draw_line(mid+Vector2(13,0),Vector2(size.x,mid.y),EDGE,1)
		for x in [-7,0,7]: diamond(mid+Vector2(x,0),3 if x==0 else 1.6,BRASS)
		return
	for sx in [1.,-1.]:
		for sy in [1.,-1.]:
			var corner:=Vector2(0 if sx==1 else size.x,0 if sy==1 else size.y)
			var signv:=Vector2(sx,sy)
			var path:=PackedVector2Array()
			for pt: Vector2 in [Vector2(1,30),Vector2(1,1),Vector2(30,1),Vector2(24,5),Vector2(12,5),Vector2(5,12),Vector2(5,24),Vector2(1,30)]:
				path.append(corner+pt*signv)
			draw_polyline(path,BRASS,1,true)
			diamond(corner+Vector2(10,10)*signv,2,BRASS)
