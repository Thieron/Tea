extends Node3D
## Street life: cars in both lanes and people strolling along both sidewalks.
## Busier during the day, quieter at night. Purely atmosphere: they never come into the shop
## (customers are handled by CustomerSpawner). Times are in real seconds.

const CAR_SCENE: PackedScene = preload("res://scenes/street/car.tscn")
const PASSERBY_SCENE: PackedScene = preload("res://scenes/street/passerby.tscn")
const CAR_COLORS := ["a6d3d8", "a8482a", "f1ece2", "3e4a7a", "8fa876", "d4973f", "3a3a3a", "d98c8c", "6f7f99"]

## Lane centre (z) and direction (+1 = toward +X). Right-hand traffic.
const LANES := [Vector2(9.3, -1.0), Vector2(12.7, 1.0)]
## Each lane has its own speed so cars never drive through each other.
const LANE_SPEEDS := [8.0, 9.0]
## Sidewalk paths (z) for strollers.
const SIDEWALK_PATHS := [6.2, 16.3]

@export var road_half_length: float = 55.0
@export var road_height: float = -0.15
@export var walk_half_length: float = 40.0
@export var day_car_gap: Vector2 = Vector2(3.5, 9.0)
@export var night_car_gap: Vector2 = Vector2(10.0, 24.0)
@export var day_walker_gap: Vector2 = Vector2(5.0, 12.0)
@export var night_walker_gap: Vector2 = Vector2(18.0, 40.0)

var _rng := RandomNumberGenerator.new()
var _car_timer: float = 1.0
var _walker_timer: float = 2.0


func _ready() -> void:
	_rng.randomize()
	# Start with a little life already on the street.
	for i in 2:
		_spawn_car(_rng.randf_range(-road_half_length * 0.6, road_half_length * 0.6))
	for i in 2:
		_spawn_walker(_rng.randf_range(-walk_half_length * 0.6, walk_half_length * 0.6))


func _process(delta: float) -> void:
	var night := _is_night()
	_car_timer -= delta
	if _car_timer <= 0.0:
		_spawn_car()
		var gap := night_car_gap if night else day_car_gap
		_car_timer = _rng.randf_range(gap.x, gap.y)
	_walker_timer -= delta
	if _walker_timer <= 0.0:
		_spawn_walker()
		var walker_gap := night_walker_gap if night else day_walker_gap
		_walker_timer = _rng.randf_range(walker_gap.x, walker_gap.y)


## start_x = NAN starts at the beginning of the lane.
func _spawn_car(start_x: float = NAN) -> void:
	var lane_index := _rng.randi_range(0, LANES.size() - 1)
	var lane: Vector2 = LANES[lane_index]
	var x := start_x if not is_nan(start_x) else -lane.y * road_half_length
	var car := CAR_SCENE.instantiate() as StreetCar
	var paint := Color(str(CAR_COLORS[_rng.randi_range(0, CAR_COLORS.size() - 1)]))
	car.setup(paint, Vector3(x, road_height, lane.x), lane.y, road_half_length, float(LANE_SPEEDS[lane_index]))
	add_child(car)


func _spawn_walker(start_x: float = NAN) -> void:
	var path_z: float = SIDEWALK_PATHS[_rng.randi_range(0, SIDEWALK_PATHS.size() - 1)]
	var direction := 1.0 if _rng.randf() < 0.5 else -1.0
	var x := start_x if not is_nan(start_x) else -direction * walk_half_length
	var walker := PASSERBY_SCENE.instantiate() as Passerby
	walker.setup(Vector3(x, 0.0, path_z + _rng.randf_range(-0.2, 0.2)), direction, _rng.randf_range(1.0, 1.4),
		walk_half_length)
	add_child(walker)


func _is_night() -> bool:
	var hour: float = ShopClock.get_hour()
	return hour >= 20.0 or hour < 6.5
