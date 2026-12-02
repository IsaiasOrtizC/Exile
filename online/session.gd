extends Node

const PORT:=29472
const Hero=preload("res://actors/exile.gd")
const Lobby=preload("res://online/lobby.gd")
const Snapshot=preload("res://online/replica.gd")
var room
var lobby:=Lobby.new()
var peer:ENetMultiplayerPeer
var hosting:=false
var ticket:=""
var other:=0
var playing:=false
var completed:=false
var companion
var archer
var ready_to_play:=false
var pending:={}
var handshake_left:=0.0
var input_age:=0.0
var snapshot_time:=0.0
var command_time:=0.0
var remote_ray:=[]
var action_age:=0.0
var replica:=Snapshot.new()
var hands:={}
var choices:={}
var submitted:=false
var ally_status:Label

func configure(host_room) -> void:
	room=host_room
	lobby.setup(self,room.get_node("Interface/FrontEnd"))
	ally_status=room.hud._label(room.hud,"",Vector2(26,135),16,room.hud.PAPER)
	ally_status.add_theme_constant_override("outline_size",4)
	ally_status.add_theme_color_override("font_outline_color",room.hud.NIGHT)
	ally_status.hide()
	multiplayer.connected_to_server.connect(connected)
	multiplayer.connection_failed.connect(failed.bind("No se pudo conectar. Comprueba la invitación y la red."))
	multiplayer.server_disconnected.connect(departed)
	multiplayer.peer_disconnected.connect(peer_left)
	multiplayer.peer_connected.connect(peer_arrived)

func guest_match() -> bool:
	return playing and not hosting

func host(ip:String) -> void:
	if peer or not ip.is_valid_ip_address(): return
	var socket:=ENetMultiplayerPeer.new()
	socket.set_bind_ip(ip)
	var error:=socket.create_server(PORT,4,3)
	if error!=OK:
		lobby.update_state("No se pudo abrir la sala en esa red. Prueba otra dirección.")
		return
	hosting=true
	multiplayer.server_relay=false
	ticket="EX1/"+ip+"/"+Crypto.new().generate_random_bytes(5).hex_encode().to_upper()
	peer=socket
	multiplayer.multiplayer_peer=peer
	lobby.update_state("Sala abierta. Comparte la invitación con tu compañero.")

func join(invite:String) -> void:
	if peer: return
	var parts:=invite.strip_edges().split("/")
	if parts.size()!=3 or parts[0]!="EX1" or not parts[1].is_valid_ip_address() or parts[1].contains(":") or parts[2].length()!=10 or not parts[2].is_valid_hex_number():
		lobby.update_state("Pega la invitación completa que empieza por EX1/.")
		return
	var socket:=ENetMultiplayerPeer.new()
	if socket.create_client(parts[1],PORT,3)!=OK:
		lobby.update_state("No se pudo iniciar la conexión.")
		return
	ticket=invite.strip_edges()
	peer=socket
	multiplayer.multiplayer_peer=peer
	handshake_left=10
	lobby.update_state("Conectando con el anfitrión…")

func close() -> void:
	ready_to_play=false
	playing=false
	hosting=false
	ticket=""
	other=0
	pending.clear()
	handshake_left=0
	if peer:
		var old:=peer
		peer=null
		multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
		old.close()

func _exit_tree() -> void:
	if peer: close()

func connected() -> void:
	if peer and not hosting: knock.rpc_id(1,ticket,loadout())

func peer_arrived(id:int) -> void:
	if hosting: pending[id]=Time.get_ticks_msec()+5000

func peer_left(id:int) -> void:
	pending.erase(id)
	if hosting and id==other: departed()

func failed(message:String) -> void:
	if not peer: return
	close()
	lobby.update_state(message)

func departed() -> void:
	if not peer: return
	if playing:
		var keep:=completed
		close()
		if not keep: finish("Compañero desconectado","La conexión se cerró. Puedes volver a crear una sala.")
	else:
		failed("La sala se ha cerrado. Comprueba la invitación.")

func loadout() -> PackedInt32Array:
	var h=room.player
	var data:=PackedInt32Array([h.race,h.technique.kind])
	for key in h.appearance.KEYS: data.append(h.appearance.value(h.race,key))
	return data

func valid_look(d:PackedInt32Array) -> bool:
	if d.size()!=2+room.player.appearance.KEYS.size() or d[0]<0 or d[0]>=room.Lineages.NAMES.size() or d[1]<0 or d[1]>=room.Profession.NAMES.size(): return false
	var model=room.player.appearance
	for i in model.KEYS.size():
		if d[i+2]<0 or d[i+2]>=model.options(model.KEYS[i],d[0]).size(): return false
	return true

@rpc("any_peer","call_remote","reliable")
func knock(code:String,look:PackedInt32Array) -> void:
	var id:=multiplayer.get_remote_sender_id()
	if not hosting or not pending.has(id): return
	if other!=0 or code!=ticket or not valid_look(look):
		rejected.rpc_id(id)
		return
	pending.erase(id)
	other=id
	start(look,true)
	welcome.rpc_id(id,loadout())

@rpc("authority","call_remote","reliable")
func rejected() -> void:
	failed("La invitación ha caducado o la sala ya tiene dos jugadores.")

@rpc("authority","call_remote","reliable")
func welcome(look:PackedInt32Array) -> void:
	if hosting or playing or not peer or not valid_look(look): return
	other=1
	handshake_left=0
	start(look,false)
	ready_to_play=true
	arrived.rpc_id(1)

@rpc("any_peer","call_remote","reliable")
func arrived() -> void:
	if from_guest() and not ready_to_play:
		ready_to_play=true
		archer.set_physics_process(true)

func from_guest() -> bool:
	return hosting and playing and multiplayer.get_remote_sender_id()==other

func start(look:PackedInt32Array,authority:bool) -> void:
	playing=true
	completed=false
	submitted=false
	lobby.hide()
	room.get_node("Interface/FrontEnd").menu.hide()
	room.get_node("Cinematics").portrait_key.hide()
	var cam=room.get_node("GateCamera")
	cam.transform=room.get_node("Cinematics").play_camera
	cam.size=room.get_node("Cinematics").play_size
	cam.environment=null
	room.setup_stage(0)
	room.phase=room.Phase.COMBAT
	room.assault=true
	room.player.assault=true
	room.player.fitting=false
	room.get_node("Music").volume_db=-14
	room.player.position=Vector2(430,400) if authority else Vector2(518,400)
	room.player.facing=Vector2.UP
	room.player.set_control(true)
	room.player.sync_model()
	companion=Hero.new()
	companion.name="Companero"
	companion.remote_pilot=true
	room.get_node("Actors").add_child(companion)
	companion.equip_race(look[0])
	companion.technique.kind=look[1]
	for i in companion.appearance.KEYS.size():
		var key:String=companion.appearance.KEYS[i]
		companion.appearance.config.set_value(companion.Lineages.NAMES[look[0]],companion.appearance.preference_key(look[0],key),look[i+2])
	companion.appearance.apply(companion)
	companion.fit_shield()
	companion.position=Vector2(518,400) if authority else Vector2(430,400)
	companion.set_control(true)
	companion.sync_model()
	companion.set_process_unhandled_input(false)
	companion.set_physics_process(authority)
	if authority:
		companion.struck.connect(room._on_strike.bind(companion))
		companion.silk_requested.connect(remote_web)
		companion.health_changed.connect(func(hp:int): hurt(companion,hp))
		companion.dodged.connect(room._on_dodge.bind(companion))
	archer=room.Watchman.new()
	archer.configure(room.Watchman.Role.ARCHER,true)
	archer.position=Vector2(490,280)
	archer.target=room.player
	archer.speed=105
	archer.health=9
	archer.max_health=9
	archer.recovery=1.65
	room.get_node("Actors").add_child(archer)
	archer.set_physics_process(false)
	if authority:
		archer.attacked.connect(room._on_enemy_attack)
		archer.damaged.connect(enemy_damage)
		archer.fell.connect(rewards)
	room.wave_size=1
	room.remaining=1
	room.hud.show()
	room.hud.modulate.a=1
	room.refresh_hud()
	room.hud.room_title.text="El puesto de los dos exiliados"
	room.hud.progress.text="Cooperativo   ·   Enemigos 0/1"
	room.hud.status.text="Derrotad al arquero del puesto."
	room.hud.nearby.text=""
	ally_status.show()
	show_health()

func show_health() -> void:
	ally_status.text="Compañero   %s · %s     %d/%d PV"%[companion.Lineages.NAMES[companion.race],companion.Profession.NAMES[companion.technique.kind],maxi(0,companion.health),companion.max_health]
	room.hud.update_status(room.player.health,room.player.max_health,room.level,room.wave_size-room.remaining,room.wave_size,room.chosen)
	room.hud.progress.text="Cooperativo   ·   Enemigos %d/1"%(1-room.remaining)
	if room.phase==room.Phase.COMBAT:
		room.hud.status.text="Derrotad al arquero del puesto." if room.player.health>0 else "Has caído. Tu compañero sigue luchando."

func _physics_process(delta:float) -> void:
	if not peer: return
	if hosting:
		for id:int in pending.keys():
			if Time.get_ticks_msec()>int(pending[id]):
				pending.erase(id)
				peer.disconnect_peer(id)
	elif handshake_left>0:
		handshake_left-=delta
		if handshake_left<=0:
			failed("La sala no responde. Comprueba que ambos dispositivos estén en la misma red local o Tailscale.")
			return
	if not ready_to_play or room.phase!=room.Phase.COMBAT: return
	if hosting:
		action_age+=delta
		if action_age>.12: companion.remote_actions.clear()
		input_age+=delta
		if input_age>.38: companion.remote_direction=Vector2.ZERO
		if companion.health>0 and (room.player.health<=0 or archer.position.distance_to(companion.position)+12<archer.position.distance_to(room.player.position)):
			if archer.windup<0 or archer.target.health<=0: archer.target=companion
		elif room.player.health>0 and archer.windup<0: archer.target=room.player
		snapshot_time+=delta
		if snapshot_time>=.05:
			snapshot_time=fmod(snapshot_time,.05)
			state.rpc_id(other,replica.capture(self))
	else:
		command_time+=delta
		if command_time>=.033:
			command_time=0
			var dir:Vector2=room.view.movement(Input.get_vector("left","right","up","down"))
			steer.rpc_id(1,Vector2.ZERO if room.pause_layer.visible else dir,room.player.aim_vector().normalized())
		replica.correct(self,delta)

@rpc("any_peer","call_remote","unreliable_ordered",1)
func steer(dir:Vector2,aim:Vector2) -> void:
	if not from_guest() or not dir.is_finite() or not aim.is_finite(): return
	input_age=0
	companion.remote_direction=dir.limit_length(1)
	if aim.length_squared()>.01: companion.remote_aim=aim.normalized()

func send_strike(pressed:bool) -> void:
	if ready_to_play: sword.rpc_id(1,pressed,room.player.aim_vector().normalized())

@rpc("any_peer","call_remote","reliable")
func sword(pressed:bool,aim:Vector2) -> void:
	if not from_guest() or room.phase!=room.Phase.COMBAT or not aim.is_finite(): return
	if not aim.is_zero_approx(): companion.remote_aim=aim.normalized()
	companion.strike_input(pressed)

@rpc("any_peer","call_remote","reliable")
func cancel_sword() -> void:
	if from_guest():
		companion.clear_combo()
		companion.charge=-1
		companion.release_pending=false

func send_action(action:StringName) -> void:
	if not ready_to_play: return
	var cam:Camera3D=room.get_node("GateCamera")
	var pixel:Vector2=room.aim_pixel()
	action_request.rpc_id(1,String(action),room.player.aim_vector().normalized(),cam.project_ray_origin(pixel),cam.project_ray_normal(pixel))

@rpc("any_peer","call_remote","reliable")
func action_request(action:String,aim:Vector2,origin:Vector3,ray:Vector3) -> void:
	if not from_guest() or room.phase!=room.Phase.COMBAT or not companion.active: return
	if action not in ["web","technique","dodge"] or not aim.is_finite(): return
	if action=="web":
		if not origin.is_finite() or not ray.is_finite() or origin.length()>220 or origin.y<=0 or ray.y>=-.05: return
		remote_ray=[origin,ray.normalized()]
	if not aim.is_zero_approx(): companion.remote_aim=aim.normalized()
	action_age=0
	companion.remote_actions[StringName(action)]=true

func remote_web() -> void:
	if remote_ray.is_empty(): return
	var hit:Vector3=room.walls.hit_ray(remote_ray[0],remote_ray[1])
	remote_ray.clear()
	if hit.is_finite(): room.grapple_to(companion,hit,room.walls.hit_normal)

@rpc("authority","call_remote","unreliable_ordered",2)
func state(frame:Array) -> void:
	if guest_match() and room.phase==room.Phase.COMBAT: replica.apply(self,frame)

func enemy_damage(point:Vector2,height:float,amount:int) -> void:
	room.hud.show_damage(point,height,amount)
	impact.rpc_id(other,point,height,amount)

@rpc("authority","call_remote","reliable")
func impact(point:Vector2,height:float,amount:int) -> void:
	if guest_match() and room.phase==room.Phase.COMBAT:
		room.hud.show_damage(point,height,amount)
		room.sounds.cue(room.sounds.IMPACT,-11)

func hurt(hero,hp:int) -> void:
	if not hosting: return
	room.hud.show_damage(hero.position,3.0*hero.stature(),1,true)
	room.sounds.cue(room.sounds.IMPACT,-9)
	if hp<=0:
		hero.set_control(false)
		hero.model.hide()
	show_health()
	if room.player.health<=0 and companion.health<=0:
		result.rpc_id(other,false,"","")
		finish("Ambos habéis caído","El arquero conserva el puesto.")

func rewards() -> void:
	if not hosting or room.phase!=room.Phase.COMBAT: return
	for id:int in [1,other]:
		var h=room.player if id==1 else companion
		hands[id]=room.Upgrades.deal(h.race,h.technique.kind,[],1)
	var ids:=PackedStringArray()
	for card in hands[other]: ids.append(card.effect)
	offer.rpc_id(other,ids)
	show_hand(hands[1])

func show_hand(cards:Array) -> void:
	room.phase=room.Phase.CHOOSING
	room.remaining=0
	room.clear_shots()
	if not hosting and is_instance_valid(archer): archer.queue_free()
	room.player.set_control(false)
	companion.set_control(false)
	room.hand=cards
	show_health()
	room.hud.status.text="Elegid una mejora cada uno."
	room.hud.show_cards(cards,false,2)

@rpc("authority","call_remote","reliable")
func offer(effects:PackedStringArray) -> void:
	if not guest_match() or room.phase!=room.Phase.COMBAT: return
	var cards:Array=[]
	for effect in effects: cards.append(room.Upgrades.record(effect))
	show_hand(cards)

func choose(index:int) -> void:
	if submitted or room.phase!=room.Phase.CHOOSING or index<0 or index>=room.hand.size(): return
	submitted=true
	var card:Dictionary=room.hand[index]
	room.chronicle.append(room.Upgrades.comparison(room.player,card.effect))
	room.Upgrades.apply(card.effect,room)
	room.taken.append(card.effect)
	room.chosen=card.title
	room.level+=1
	room.hud.seal_choice(index)
	room.hud.status.text="Carta elegida. Esperando a tu compañero…"
	if hosting: accept_choice(1,index)
	else: select_card.rpc_id(1,index)

@rpc("any_peer","call_remote","reliable")
func select_card(index:int) -> void:
	if from_guest(): accept_choice(other,index)

func accept_choice(id:int,index:int) -> void:
	if room.phase!=room.Phase.CHOOSING or choices.has(id) or not hands.has(id) or index<0 or index>=hands[id].size(): return
	choices[id]=hands[id][index].title
	if id==other: room.Upgrades.apply(hands[id][index].effect,room,companion)
	if choices.size()!=2: return
	result.rpc_id(other,true,choices[other],choices[1])
	finish("Puesto conquistado","Tu carta: %s\nCarta de tu compañero: %s"%[choices[1],choices[other]])

@rpc("authority","call_remote","reliable")
func result(won:bool,mine:String,theirs:String) -> void:
	if not guest_match(): return
	finish("Puesto conquistado" if won else "Ambos habéis caído","Tu carta: %s\nCarta de tu compañero: %s"%[mine,theirs] if won else "El arquero conserva el puesto.")

func finish(title:String,detail:String) -> void:
	completed=true
	ready_to_play=false
	room.phase=room.Phase.WON
	room.hud.dismiss()
	room.clear_shots()
	room.player.set_control(false)
	if is_instance_valid(companion): companion.set_control(false)
	if is_instance_valid(archer): archer.set_physics_process(false)
	room.pause_layer.hide()
	room.hud._new_panel()
	room.hud._label(room.hud.overlay,title,Vector2(190,214),37,room.hud.PAPER)
	room.hud._label(room.hud.overlay,detail,Vector2(190,298),19,room.hud.PAPER)
	var back=room.hud.button(room.hud.overlay,"Volver al inicio",Rect2(190,423,258,54))
	back.pressed.connect(room.restart)
	back.grab_focus()
