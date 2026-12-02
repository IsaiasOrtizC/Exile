extends Label

var elapsed:=0.0
var samples:=0
var slowest:=0.0
var room
var fibers:=true
var ribbons:=true
var spell_glow:=true

func configure(host) -> void:
	room=host
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	scale=host.hud.scale
	position=Vector2(18,125)*scale
	add_theme_font_size_override("font_size",14)
	add_theme_color_override("font_color",Color("#eadabe"))
	add_theme_stylebox_override("normal",preload("res://ui/illumination.gd").plate(Color("#172027ed")))
	hide()

func set_effect(which:int,on:bool) -> void:
	match which:
		0:
			fibers=on
			for hair:MeshInstance3D in room.player.pose_root.find_children("*Coat*","MeshInstance3D",true,false):
				if hair.name!="BeardCoat": hair.visible=on
		1: ribbons=on
		2: spell_glow=on

func _process(delta:float) -> void:
	if not visible: return
	elapsed+=delta
	samples+=1
	slowest=maxf(slowest,delta)
	if elapsed<.5: return
	text=" %d FPS   ·   %.1f ms por cuadro   ·   Pico %.1f ms \n %d llamadas de dibujo   ·   %d primitivas " % [Engine.get_frames_per_second(),1000*elapsed/samples,slowest*1000,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)]
	elapsed=0
	samples=0
	slowest=0
