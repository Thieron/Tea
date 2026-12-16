class_name CustomerSpawner
extends Node3D
## Sends customers in while ShopClock says the shop is accepting them (sign OPEN, within hours).
## Times are in in-game minutes, so faster day speeds bring customers faster too.
## Each customer gets a free barstool; nobody comes in when every seat is taken.
## When a new day starts, anyone still around has quietly gone home.
##
## Children (Marker3D): SpawnPoint, DoorOutside, DoorInside, ExitPoint.

const CUSTOMER_SCENE: PackedScene = preload("res://scenes/customers/customer.tscn")

## The Barstools node; each barstool's SeatMarker is a seat, in order (seat 0 = first child).
@export var barstools_path: NodePath
## The ShopNavigation region; customers use it once its navmesh is baked.
@export var navigation_path: NodePath
@export var min_minutes_between: float = 20.0
@export var max_minutes_between: float = 45.0
## Delay after opening before the first customer, in in-game minutes.
@export var first_arrival_min: float = 3.0
@export var first_arrival_max: float = 10.0
## How far behind the stool customers stand before sitting down (metres).
@export var stand_offset: float = 0.65

@onready var _spawn_point: Marker3D = $SpawnPoint
@onready var _door_outside: Marker3D = $DoorOutside
@onready var _door_inside: Marker3D = $DoorInside
@onready var _exit_point: Marker3D = $ExitPoint

var _seats: Array[Marker3D] = []
var _customers: Dictionary = {}  # seat index -> Customer
var _next_arrival: float = -1.0
var _navigation: ShopNavigation
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_navigation = get_node_or_null(navigation_path) as ShopNavigation
	var barstools := get_node_or_null(barstools_path)
	if barstools:
		for stool: Node in barstools.get_children():
			var marker := stool.get_node_or_null("SeatMarker") as Marker3D
			if marker:
				_seats.append(marker)
	if _seats.is_empty():
		push_warning("CustomerSpawner: no seats found under %s." % barstools_path)
	ShopClock.shop_opened.connect(_on_shop_opened)
	ShopClock.day_started.connect(_on_day_started)


func _process(_delta: float) -> void:
	if not ShopClock.is_accepting_customers():
		return
	if _next_arrival < 0.0:
		_schedule(first_arrival_min, first_arrival_max)
	if ShopClock.minute < _next_arrival:
		return
	var seat := _find_free_seat()
	if seat < 0:
		_next_arrival = ShopClock.minute + 5.0  # Full house. Check again soon.
		return
	_spawn_customer(seat)
	_schedule(min_minutes_between, max_minutes_between)


func get_customer_count() -> int:
	return _customers.size()


func _on_shop_opened(_day: int) -> void:
	_schedule(first_arrival_min, first_arrival_max)


func _on_day_started(_day: int) -> void:
	# A fresh day: anyone left over from yesterday went home overnight.
	for customer: Variant in _customers.values():
		if is_instance_valid(customer):
			(customer as Customer).queue_free()
	_customers.clear()


func _schedule(min_minutes: float, max_minutes: float) -> void:
	_next_arrival = ShopClock.minute + _rng.randf_range(min_minutes, max_minutes)


func _find_free_seat() -> int:
	var free: Array[int] = []
	for i in _seats.size():
		if not _customers.has(i) or not is_instance_valid(_customers[i]):
			_customers.erase(i)
			free.append(i)
	if free.is_empty():
		return -1
	return free[_rng.randi_range(0, free.size() - 1)]


func _spawn_customer(seat: int) -> void:
	var customer := CUSTOMER_SCENE.instantiate() as Customer
	add_child(customer)
	customer.global_position = _spawn_point.global_position
	customer.use_navigation = _navigation != null and _navigation.is_ready
	customer.left_shop.connect(_on_customer_left.bind(seat))
	_customers[seat] = customer

	var seat_position := _seats[seat].global_position
	# The model's origin is at its feet; tall and short customers have their hips at different heights.
	var hip_height: float = customer.model.get_hip_height()
	var seat_transform := Transform3D(Basis.IDENTITY, Vector3(seat_position.x, seat_position.y - hip_height, seat_position.z))
	var stand_point := Vector3(seat_position.x, 0.0, seat_position.z + stand_offset)
	var entry: Array[Vector3] = [_door_outside.global_position, _door_inside.global_position]
	var exit: Array[Vector3] = [_door_inside.global_position, _door_outside.global_position, _exit_point.global_position]
	customer.begin_visit(entry, stand_point, seat_transform, exit, seat)


func _on_customer_left(_customer: Customer, seat: int) -> void:
	_customers.erase(seat)
