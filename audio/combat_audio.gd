extends Node

const IMPACT := preload("res://audio/armor_hit.wav")
const SWING := preload("res://audio/swing.wav")
const SWING_HEAVY := preload("res://audio/swing_heavy.wav")
const ENEMY := [preload("res://audio/guard_cut.wav"), preload("res://audio/bow_loose.wav"), preload("res://audio/spell_cast.wav")]
const DODGE := [preload("res://audio/dodge_spider.wav"), preload("res://audio/dodge_human.wav"), preload("res://audio/dodge_elf.wav")]
const BREATH := [preload("res://audio/breath_spider.wav"), preload("res://audio/breath_human.wav"), preload("res://audio/breath_elf.wav")]
var voices: Array[AudioStreamPlayer] = []
var cursor := 0
var breath := AudioStreamPlayer.new()

func _ready() -> void:
	for i in range(10):
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)
	add_child(breath)

func cue(stream: AudioStream, gain: float) -> void:
	var voice := voices[cursor]
	cursor = (cursor + 1) % voices.size()
	voice.stream = stream
	voice.volume_db = gain
	voice.pitch_scale = randf_range(0.95, 1.05)
	voice.play()

func breathe(race: int, intensity: float) -> void:
	breath.stream = BREATH[race]
	breath.volume_db = lerpf(-22.0, -12.0, intensity)
	breath.pitch_scale = randf_range(0.96,1.04)
	breath.play()
