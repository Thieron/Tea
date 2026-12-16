extends Node3D
## Gently rocks this node back and forth, like a tree canopy in a breeze.

@export var amount_degrees: float = 2.0
@export var speed: float = 0.8

var _time: float = 0.0
var _phase: float = 0.0


func _ready() -> void:
	_phase = randf() * TAU  # So neighbouring trees don't sway in sync.


func _process(delta: float) -> void:
	_time += delta
	rotation.z = deg_to_rad(amount_degrees) * sin(_time * speed + _phase)
	rotation.x = deg_to_rad(amount_degrees * 0.5) * sin(_time * speed * 0.7 + _phase * 1.3)
