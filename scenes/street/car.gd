class_name StreetCar
extends Node3D
## A car driving down the street. Traffic spawns it at one end of the road; it drives in a
## straight line and removes itself at the other end. Headlights come on at night, and its engine
## hum is a 3D sound with doppler, so it whooshes past.
## The model's front points along local +X.

const NIGHT_START_HOUR: float = 19.5
const NIGHT_END_HOUR: float = 6.5

var paint: Color = Color("a6d3d8")
var speed: float = 8.0
## +1 drives toward +X, -1 toward -X.
var direction: float = 1.0
## The car disappears once |x| passes this.
var end_x: float = 60.0

@onready var _body: MeshInstance3D = $Body
@onready var _roof: MeshInstance3D = $Roof
@onready var _headlight_left: MeshInstance3D = $HeadlightLeft
@onready var _headlight_right: MeshInstance3D = $HeadlightRight
@onready var _beam: SpotLight3D = $HeadlightBeam
@onready var _engine: AudioStreamPlayer3D = $Engine


## Call before adding the car to the scene.
func setup(car_paint: Color, start: Vector3, drive_direction: float, road_end_x: float, drive_speed: float) -> void:
	paint = car_paint
	position = start
	direction = drive_direction
	end_x = road_end_x
	speed = drive_speed


func _ready() -> void:
	rotation.y = 0.0 if direction > 0.0 else PI
	var paint_material := StandardMaterial3D.new()
	paint_material.albedo_color = paint
	paint_material.metallic = 0.3
	paint_material.roughness = 0.35
	_body.material_override = paint_material
	_roof.material_override = paint_material

	var hour: float = ShopClock.get_hour()
	var night := hour >= NIGHT_START_HOUR or hour < NIGHT_END_HOUR
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color("fff6e0")
	lamp.emission_enabled = night
	lamp.emission = Color("fff1c1")
	lamp.emission_energy_multiplier = 4.0
	_headlight_left.material_override = lamp
	_headlight_right.material_override = lamp
	_beam.visible = night

	_engine.stream = Audio.get_loop_stream(&"car_engine")
	if _engine.stream:
		_engine.pitch_scale = randf_range(0.85, 1.2)
		_engine.play(randf() * 1.5)


func _physics_process(delta: float) -> void:
	position.x += direction * speed * delta
	if absf(position.x) > end_x and signf(position.x) == signf(direction):
		queue_free()
