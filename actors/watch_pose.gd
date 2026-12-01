extends Node3D

enum Role { GUARD, ARCHER, MAGE }
const Finish := preload("res://actors/character_finish.gd")
const MODELS := [preload("res://actors/watch_guard.glb"),preload("res://actors/watch_archer.glb"),preload("res://actors/watch_mage.glb")]
var body: Node3D
var weapon: Node3D
var upper: Array[Node3D] = []
var lower: Array[Node3D] = []
var legs: Array[Node3D] = []
var shins: Array[Node3D] = []
var walk_cycle := 0.0

func assemble(role: int) -> void:
	var rig: Node3D = MODELS[role].instantiate()
	add_child(rig)
	Finish.apply_to(rig)
	body = rig.get_node("Watch/Body")
	weapon = body.get_node("Weapon")
	for suffix in ["L","R"]:
		upper.append(body.get_node("Upper"+suffix))
		lower.append(body.get_node("Lower"+suffix))
		legs.append(body.get_node("Leg"+suffix))
		shins.append(legs.back().get_node("Shin"+suffix))

# Both articulated arm segments follow a hand target in body space.
func aim_segment(part: Node3D, start: Vector3, end: Vector3) -> void:
	var direction := end-start
	if direction.length_squared()<0.000001:
		return
	part.position = start
	part.basis = Basis(Quaternion(Vector3.DOWN,direction.normalized())).scaled_local(Vector3(1,direction.length()/0.42,1))

func place_hand(index: int, hand: Vector3) -> void:
	var shoulder := upper[index].position
	var axis := shoulder.direction_to(hand)
	var outward := Vector3(-1.0 if index == 0 else 1.0,-0.72,-0.32)
	var bend := (outward-axis*axis.dot(outward)).normalized()
	var half_length := shoulder.distance_to(hand)*0.5
	var elbow := (shoulder+hand)*0.5 + bend*sqrt(maxf(0.015,0.46*0.46-half_length*half_length))
	aim_segment(upper[index],shoulder,elbow)
	aim_segment(lower[index],elbow,hand)

func pose(enemy, delta: float) -> void:
	var draw := clampf(1.0-enemy.windup/enemy.tell_time,0.0,1.0) if enemy.windup>=0 else 0.0
	var elapsed: float = enemy.attack_interval-enemy.recovery if enemy.has_fired else 10.0
	var recoil := 1.0-smoothstep(0.0,0.23,elapsed)
	if enemy.walking:
		walk_cycle += delta*9.0
	var gait := sin(walk_cycle) if enemy.walking else 0.0
	body.position.y = 0.055*absf(gait)-0.045*recoil
	body.rotation = Vector3(0.08*absf(gait)+0.12*recoil,0.0,0.11*enemy.flash/0.15)
	for i in range(2):
		var step := gait if i == 0 else -gait
		legs[i].rotation.x = 0.43*step
		shins[i].rotation.x = maxf(0.0,-step)*0.56
	body.get_node("Mantle").rotation.x = -0.045*absf(gait)-0.045*recoil
	match enemy.role:
		Role.ARCHER:
			pose_bow(draw,elapsed,enemy.attack_interval)
		Role.MAGE:
			pose_staff(draw,recoil,delta)
		Role.GUARD:
			pose_spear(draw,recoil)

func pose_bow(draw: float, elapsed: float, interval: float) -> void:
	var reload := clampf(elapsed/interval,0,1)
	var fetch := smoothstep(0.10,0.42,reload)*(1.0-smoothstep(0.48,0.87,reload))
	var lower_bow := sin(PI*reload)
	body.rotation.y = -0.22*draw+0.32*fetch
	weapon.position = Vector3(-0.39,1.88-0.33*lower_bow+0.16*draw,0.77)
	weapon.rotation = Vector3(0.15*lower_bow,0,-0.22-0.67*lower_bow)
	var nock := Vector3(0.44*draw,0,-0.17-0.58*draw)
	var hand := weapon.transform*nock
	for i in range(2):
		var tip := Vector3(0,1.14 if i==0 else -1.14,-0.17)
		aim_segment(weapon.get_node("CordUpper" if i==0 else "CordLower"),tip,nock)
	var retrieve := Vector3(0.53,2.57,-0.15)
	hand = hand.lerp(retrieve,fetch)
	place_hand(0,weapon.position)
	place_hand(1,hand)
	var arrow: Node3D = body.get_node("Arrow")
	arrow.visible = reload >= 0.40
	arrow.position = hand
	arrow.rotation = Vector3(1.48*fetch, -0.36*draw,-0.48*fetch)

func pose_staff(draw: float, recoil: float, delta: float) -> void:
	var focus: Node3D = weapon.get_node("Focus")
	weapon.position = Vector3(0.64,1.87+0.37*draw,0.46+0.26*recoil)
	weapon.rotation = Vector3(-0.24*draw + 0.86*recoil,0,-0.24-0.11*draw)
	place_hand(1,weapon.position)
	place_hand(0,Vector3(-0.50-0.16*draw,1.68+0.66*draw,0.42+0.32*recoil))
	body.rotation.y += 0.24*draw-0.20*recoil
	focus.rotate_y(delta*(1.8+draw*9.0))
	focus.scale = Vector3.ONE*(1.0+0.63*draw-0.19*recoil)

func pose_spear(draw: float, recoil: float) -> void:
	weapon.position = Vector3(0.50,1.66+0.10*draw,0.36-0.48*draw+0.68*recoil)
	weapon.rotation.x = -0.11+0.27*draw
	body.rotation.y = 0.22*draw-0.40*recoil
	var shield: Node3D = body.get_node("Shield")
	shield.position = Vector3(-0.47,1.67+0.18*draw,0.47+0.1*draw)
	shield.rotation.y = -0.3+0.18*draw
	place_hand(0,shield.position)
	place_hand(1,weapon.position)
