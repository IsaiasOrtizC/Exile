extends Node2D

const SNARE := preload("res://actors/silk_snare.tscn")
const PLANE := preload("res://rooms/battle_plane.gd")

func _ready() -> void:
	var snare := SNARE.instantiate() as Node3D
	add_child(snare)
	snare.position = PLANE.ground(position)
