extends Node3D
## The shop's front door. It swings outward on its own when you or a customer come near,
## and closes again once everyone is through.
##
## The door panel collides only with the player (physics layer 5, "door"), so a customer
## can never get wedged in it while it's swinging.

## Negative swings outward (toward the street).
@export var open_angle_degrees: float = -100.0
## Radians per second.
@export var swing_speed: float = 3.5

var _bodies_nearby: int = 0

@onready var _hinge: Node3D = $Hinge
@onready var _sensor: Area3D = $Sensor


func _ready() -> void:
	_sensor.body_entered.connect(_on_body_entered)
	_sensor.body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	var target := deg_to_rad(open_angle_degrees) if _bodies_nearby > 0 else 0.0
	_hinge.rotation.y = move_toward(_hinge.rotation.y, target, swing_speed * delta)


func _on_body_entered(_body: Node3D) -> void:
	# The little shop bell rings whenever the door starts to open.
	if _bodies_nearby == 0 and absf(_hinge.rotation.y) < 0.2:
		Audio.play(&"door_bell", _hinge, -4.0, 0.02)
	_bodies_nearby += 1


func _on_body_exited(_body: Node3D) -> void:
	_bodies_nearby = maxi(_bodies_nearby - 1, 0)
