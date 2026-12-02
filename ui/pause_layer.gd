extends Control

const Art := preload("res://ui/illumination.gd")

var room
var heading:Label
var resume: Button
var ledger:Label
var settings:VBoxContainer
var cards_button:Button
var previous_focus: WeakRef
var captured := false

func configure(host) -> void:
	room = host
	process_mode = Node.PROCESS_MODE_ALWAYS
	size = room.hud.size
	scale = room.hud.scale
	mouse_filter = Control.MOUSE_FILTER_STOP
	var veil := ColorRect.new()
	veil.color = Color("#0a1019da")
	veil.size = size
	add_child(veil)
	var panel := Panel.new()
	panel.position = size/2 - Vector2(320,218)
	panel.size = Vector2(640,436)
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color("#262025")
	plate.border_color = Color("#a38a60")
	plate.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel",plate)
	add_child(panel)
	Art.ornament(panel,Rect2(3,3,634,430))
	Art.ornament(panel,Rect2(120,76,400,10),"rule")
	var title := Label.new()
	heading=title
	title.text = "Partida en pausa"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0,30)
	title.size.x = 640
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia","serif"])
	title.add_theme_font_override("font",serif)
	title.add_theme_font_size_override("font_size",34)
	panel.add_child(title)
	resume = room.hud.button(panel,"Continuar",Rect2(216,366,208,47))
	resume.pressed.connect(toggle)
	var leave:Button=room.hud.button(panel,"Salir de la sala",Rect2(433,366,166,47))
	leave.name="SalirCoop"
	leave.hide()
	leave.pressed.connect(room.restart)
	visibility_changed.connect(func(): leave.visible = room.coop.playing if is_instance_valid(room) else false)
	cards_button=room.hud.button(panel,"Mejoras elegidas",Rect2(44,96,260,42))
	var diagnostics:Button=room.hud.button(panel,"Rendimiento",Rect2(336,96,260,42))
	ledger=Label.new()
	ledger.position=Vector2(54,153)
	ledger.size=Vector2(538,194)
	ledger.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	ledger.add_theme_font_size_override("font_size",18)
	panel.add_child(ledger)
	settings=VBoxContainer.new()
	settings.position=Vector2(72,150)
	panel.add_child(settings)
	for i in 4:
		var toggle_box:=CheckButton.new()
		toggle_box.text=["Mostrar medidor durante la partida","Fibras de Aracne","Estelas de las armas","Resplandor de proyectiles mágicos"][i]
		toggle_box.button_pressed=i!=0
		toggle_box.toggled.connect(func(on:bool):
			if i==0: room.monitor.visible=on
			else: room.monitor.set_effect(i-1,on))
		settings.add_child(toggle_box)
	cards_button.pressed.connect(show_ledger)
	diagnostics.pressed.connect(func(): ledger.hide(); settings.show())
	show_ledger()
	hide()
	if OS.has_feature("android"):
		get_tree().quit_on_go_back = false

func show_ledger() -> void:
	settings.hide()
	ledger.show()
	var entries:=PackedStringArray()
	for i in room.taken.size():
		var card:Dictionary=room.Upgrades.record(room.taken[i])
		var captions:Dictionary={"grace":"Protección tras recibir daño","tempo":"Recuperación del golpe","dodge":"Recarga de esquiva","reel":"Recarga de seda","windup":"Preparación del golpe","focus":"Recarga de técnica","mobile":"Movimiento al cargar","speed":"Movimiento"}
		var caption:String=captions.get(card.effect,"")
		var change:String=room.chronicle[i]
		entries.append("Nivel %d    %s\n%s"%[i+2,card.title,(caption+"   " if not caption.is_empty() else "")+change])
	ledger.text="Tu primera carta llegará al despejar esta sala." if entries.is_empty() else "\n\n".join(entries)

func available() -> bool:
	return is_instance_valid(room) and room.phase not in [room.Phase.MENU,room.Phase.LOST,room.Phase.WON]

func toggle() -> void:
	if not available(): return
	if visible:
		hide()
		get_tree().paused = false
		if captured and room.player.aim_locked:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if previous_focus and is_instance_valid(previous_focus.get_ref()):
			previous_focus.get_ref().grab_focus()
	else:
		var focus := get_viewport().gui_get_focus_owner()
		previous_focus = weakref(focus) if focus else null
		captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		heading.text="Menú de la partida" if room.coop.playing else "Partida en pausa"
		show_ledger()
		if room.coop.guest_match() and room.player.charge>=0: room.coop.cancel_sword.rpc_id(1)
		room.player.clear_combo()
		room.player.charge = -1.0
		room.player.release_pending = false
		if room.touch_controls: room.touch_controls.clear_touches()
		get_tree().paused = not room.coop.playing
		show()
		resume.grab_focus()

func _input(event: InputEvent) -> void:
	if available() and event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		toggle()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and OS.has_feature("android"):
		if available(): toggle()
		elif is_instance_valid(room) and room.phase == room.Phase.MENU:
			var front = room.get_node("Interface/FrontEnd")
			if room.coop.lobby.visible: room.coop.lobby.back()
			elif front.character.visible: front.open_character(false)
			else: get_tree().quit()
		elif is_instance_valid(room): room.restart()
	elif what == NOTIFICATION_APPLICATION_PAUSED and available() and not visible:
		toggle()
