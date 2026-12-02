extends Panel

const Art=preload("res://ui/illumination.gd")
var session
var front
var address:=OptionButton.new()
var invitation:=LineEdit.new()
var notice:=Label.new()
var create:Button
var join:Button
var copy:Button

func setup(net,menu) -> void:
	session=net
	front=menu
	name="SalaPrivada"
	position=Vector2(70,90)
	size=Vector2(594,465)
	add_theme_stylebox_override("panel",Art.plate(Art.INK,Art.BRASS))
	Art.ornament(self,Rect2(4,4,586,457))
	var entry:=Button.new()
	menu.configure_button(entry,"Cooperativo",Rect2(151,487,170,37),false)
	entry.reparent(menu.home,false)
	entry.pressed.connect(open)
	menu.menu.add_child(self)
	menu.label(self,"Sala para dos",Vector2(32,20),31,Art.CREAM)
	menu.label(self,"Crea una sala o pega la invitación de tu compañero.",Vector2(32,72),17,Art.CREAM)
	menu.label(self,"Red del anfitrión",Vector2(32,117),14,Art.BRASS)
	address.position=Vector2(32,143)
	address.size=Vector2(290,42)
	add_child(address)
	create=button("Crear sala",Rect2(344,143,216,42))
	create.pressed.connect(func(): session.host(address.get_item_metadata(address.selected)))
	invitation.position=Vector2(32,215)
	invitation.size=Vector2(528,45)
	invitation.placeholder_text="Invitación EX1/…"
	invitation.max_length=120
	add_child(invitation)
	join=button("Unirse",Rect2(32,271,255,42))
	copy=button("Copiar invitación",Rect2(305,271,255,42))
	join.pressed.connect(func(): session.join(invitation.text))
	copy.pressed.connect(func():
		DisplayServer.clipboard_set(invitation.text)
		notice.text="Invitación copiada. Esperando al segundo jugador…")
	notice.position=Vector2(32,325)
	notice.size=Vector2(535,69)
	notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	notice.add_theme_font_size_override("font_size",16)
	add_child(notice)
	button("Volver",Rect2(32,397,150,40)).pressed.connect(back)
	hide()

func button(words:String,area:Rect2) -> Button:
	var b:=Button.new()
	b.text=words
	b.position=area.position
	b.size=area.size
	Art.button(b)
	add_child(b)
	return b

func open() -> void:
	front.home.hide()
	show()
	address.clear()
	var preferred:=-1
	for ip:String in IP.get_local_addresses():
		if not ip.is_valid_ip_address() or ip.contains(":") or ip.begins_with("127.") or ip.begins_with("169.254.") or ip=="0.0.0.0": continue
		var octets:=ip.split(".")
		var private_vpn:=octets[0]=="100" and int(octets[1])>=64 and int(octets[1])<=127
		address.add_item(("Red privada · " if private_vpn else "Red local · ")+ip)
		var i:=address.item_count-1
		address.set_item_metadata(i,ip)
		if private_vpn: preferred=i
	if preferred>=0: address.select(preferred)
	update_state("En redes distintas, conecta ambos equipos por Tailscale. En el mismo Wi-Fi basta la red local.")
	invitation.text=""
	join.grab_focus()

func update_state(words:String) -> void:
	notice.text=words
	var idle:bool=session.peer==null
	address.disabled=not idle
	create.disabled=not idle or address.item_count==0
	join.disabled=not idle
	copy.disabled=session.ticket.is_empty() or not session.hosting
	invitation.editable=idle
	if session.hosting: invitation.text=session.ticket

func back() -> void:
	session.close()
	hide()
	front.home.show()
	front.play_button.grab_focus()

func _input(event:InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back()
