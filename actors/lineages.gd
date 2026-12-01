extends RefCounted

enum Kind { SPIDER, HUMAN, ELF }
const NAMES := ["Aracne", "Humano", "Elfo"]
const TRAITS := [
	"Hilo de anclaje · Apunta a una pared y pulsa E para impulsarte hacia ella.",
	"Adaptabilidad · Una vez por partida puedes cambiar una de las tres cartas.",
	"Reflejos · Una esquiva de último instante recupera la esquiva al momento."
]
const MODELS := [
	preload("res://actors/spider_knight.tscn"),
	preload("res://actors/human_warrior.glb"),
	preload("res://actors/elf_warrior.glb")
]
const RACIAL_CARDS := [
	{"effect":"reel", "family":"RAZA", "title":"Seda veloz", "detail":"Reduce la recarga del hilo de anclaje de 1,6 a 1 segundo.", "mark":"web"},
	{"effect":"vitality", "family":"RAZA", "title":"Entereza", "detail":"Gana un punto de vitalidad máxima y recupera un punto de vida.", "mark":"vitality"},
	{"effect":"stride", "family":"RAZA", "title":"Paso de viento", "detail":"Recorre un 30 % más de distancia con cada esquiva.", "mark":"step"}
]
