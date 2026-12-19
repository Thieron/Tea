class_name Passerby
extends Node3D
## Someone strolling along the sidewalk, just for atmosphere. Traffic spawns them with a random
## look; they walk in a straight line and disappear at the end of the street.
## On rainy and snowy days they carry an umbrella.

const UMBRELLA_COLORS := ["c8643f", "2f6b5e", "e0b23a", "6f8fd1", "b5442e", "3a3a3a", "e8a3b5"]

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
	look.randomize_look(_rng, false, ShopClock.get_season(), ShopClock.is_wet())  # No apron; dressed for the weather.
	_model.apply_appearance(look)
	# The model faces -Z; turn it to face the way they're walking.
	rotation.y = -PI / 2.0 if direction > 0.0 else PI / 2.0
	_model.set_walk_speed(speed)
	if ShopClock.is_wet() and _rng.randf() < 0.85:
		_add_umbrella()


## A simple umbrella held up over their head (it follows the model's height).
func _add_umbrella() -> void:
	var umbrella := Node3D.new()
	umbrella.name = "Umbrella"
	umbrella.position = Vector3(0.14, 1.78, -0.08)
	umbrella.rotation_degrees = Vector3(-6.0, 0.0, -8.0)
	var canvas := StandardMaterial3D.new()
	canvas.albedo_color = Color(str(UMBRELLA_COLORS[_rng.randi_range(0, UMBRELLA_COLORS.size() - 1)]))
	canvas.roughness = 0.6
	var handle := StandardMaterial3D.new()
	handle.albedo_color = Color("2b2b2b")
	var cone := CylinderMesh.new()
	cone.top_radius = 0.02
	cone.bottom_radius = 0.55
	cone.height = 0.2
	cone.radial_segments = 10
	cone.rings = 1
	var canopy := MeshInstance3D.new()
	canopy.mesh = cone
	canopy.material_override = canvas
	umbrella.add_child(canopy)
	var stick := CylinderMesh.new()
	stick.top_radius = 0.01
	stick.bottom_radius = 0.01
	stick.height = 0.8
	stick.radial_segments = 6
	stick.rings = 1
	var pole := MeshInstance3D.new()
	pole.mesh = stick
	pole.material_override = handle
	pole.position = Vector3(0.0, -0.4, 0.0)
	umbrella.add_child(pole)
	_model.add_child(umbrella)
	_model.set_arm_raise(0.35)


func _process(delta: float) -> void:
	position.x += direction * speed * delta
	if absf(position.x) > end_x and signf(position.x) == signf(direction):
		queue_free()
