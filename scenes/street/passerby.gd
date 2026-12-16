class_name Passerby
extends Node3D
## Someone strolling along the sidewalk, just for atmosphere. Traffic spawns them with a random
## look; they walk in a straight line and disappear at the end of the street.

var speed: float = 1.2
## +1 walks toward +X, -1 toward -X.
var direction: float = 1.0
var end_x: float = 40.0

var _rng := RandomNumberGenerator.new()

@onready var _model: CharacterModel = $CharacterModel


## Call before adding them to the scene.
func setup(start: Vector3, walk_direction: float, walk_speed: float, path_end_x: float) -> void:
	position = start
	direction = walk_direction
	speed = walk_speed
	end_x = path_end_x


func _ready() -> void:
	_rng.randomize()
	var look := CharacterAppearance.new()
	look.randomize_look(_rng, false)  # Passersby aren't baristas: no apron.
	_model.apply_appearance(look)
	# The model faces -Z; turn it to face the way they're walking.
	rotation.y = -PI / 2.0 if direction > 0.0 else PI / 2.0
	_model.set_walk_speed(speed)


func _process(delta: float) -> void:
	position.x += direction * speed * delta
	if absf(position.x) > end_x and signf(position.x) == signf(direction):
		queue_free()
