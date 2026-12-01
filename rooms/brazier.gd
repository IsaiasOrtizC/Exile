extends Node3D

@onready var light: OmniLight3D = $Firelight
var elapsed := 0.0

func _ready() -> void:
	elapsed = global_position.x * 1.73
	visibility_changed.connect(func(): set_process(is_visible_in_tree()))

func _process(delta: float) -> void:
	elapsed += delta
	light.light_energy = 4.3 + 0.29*sin(elapsed*8.7) + 0.22*sin(elapsed*13.1+1.2) + 0.15*sin(elapsed*3.4)
