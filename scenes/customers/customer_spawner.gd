class_name CustomerSpawner
extends Node3D
## Sends customers in while ShopClock says the shop is accepting them (sign OPEN, within hours).
## Times are in in-game minutes, so faster day speeds bring customers faster too.
## Fewer people are out in rain, snow and fog (Seasons.TRAFFIC), and nobody sits on the patio
## when it's wet. During a rush (ShopClock.is_rush_hour()) they pour in, often two at a time.
## Each customer gets a free seat: a barstool, or (once bought) a table, the patio or the lounge.
## Nobody comes in when every seat is taken. When a new day starts, anyone still around has
## quietly gone home.
##
## Table customers order at the counter first (at OrderPoint), then sit down and wait for you to
## bring it over. If someone is already ordering there, they order from their table instead.
##
## Children (Marker3D): SpawnPoint, DoorOutside, DoorInside, ExitPoint, OrderPoint.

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
## Time between customers during a rush, in in-game minutes.
@export var rush_min_minutes: float = 3.0
@export var rush_max_minutes: float = 8.0
## Chance that a rush customer brings a friend (if there's another free seat).
@export var rush_pair_chance: float = 0.4

@onready var _spawn_point: Marker3D = $SpawnPoint
@onready var _door_outside: Marker3D = $DoorOutside
@onready var _door_inside: Marker3D = $DoorInside
@onready var _exit_point: Marker3D = $ExitPoint
@onready var _order_point: Marker3D = get_node_or_null("OrderPoint") as Marker3D

var _barstools: Array[Marker3D] = []
var _customers: Dictionary = {}  # seat index -> Customer
var _counter_customer: Customer = null
var _next_arrival: float = -1.0
var _navigation: ShopNavigation
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_navigation = get_node_or_null(navigation_path) as ShopNavigation
	var barstools := get_node_or_null(barstools_path)
	if barstools:
		for stool: Node in barstools.get_children():
			var marker := stool.get_node_or_null("SeatMarker") as Marker3D
			if marker:
				_barstools.append(marker)
	if _barstools.is_empty():
		push_warning("CustomerSpawner: no barstools found under %s." % barstools_path)
	ShopClock.shop_opened.connect(_on_shop_opened)
	ShopClock.day_started.connect(_on_day_started)
	ShopClock.rush_started.connect(_on_rush_started)


func _process(_delta: float) -> void:
	if not ShopClock.is_accepting_customers():
		return
	if _next_arrival < 0.0:
		_schedule(first_arrival_min, first_arrival_max)
	if ShopClock.minute < _next_arrival:
		return
	var rush: bool = ShopClock.is_rush_hour()
	var free_seat := _pick_free_seat()
	if free_seat.is_empty():
		_next_arrival = ShopClock.minute + (2.0 if rush else 5.0)  # Full house. Check again soon.
		return
	_spawn_customer(free_seat)
	if rush:
		if _rng.randf() < rush_pair_chance:
			var friend_seat := _pick_free_seat()
			if not friend_seat.is_empty():
				_spawn_customer(friend_seat)
		_schedule(rush_min_minutes, rush_max_minutes)
	else:
		_schedule(min_minutes_between, max_minutes_between)


func get_customer_count() -> int:
	return _customers.size()


func _on_shop_opened(_day: int) -> void:
	_schedule(first_arrival_min, first_arrival_max)


func _on_rush_started() -> void:
	_schedule(0.5, 2.0)  # Here they come.


func _on_day_started(_day: int) -> void:
	# A fresh day: anyone left over from yesterday went home overnight.
	for customer: Variant in _customers.values():
		if is_instance_valid(customer):
			(customer as Customer).queue_free()
	_customers.clear()
	_counter_customer = null


func _schedule(min_minutes: float, max_minutes: float) -> void:
	var traffic: float = Seasons.traffic(ShopClock.weather)
	_next_arrival = ShopClock.minute + _rng.randf_range(min_minutes, max_minutes) * traffic


## Every seat customers can use right now: the barstools, plus any bought tables and lounges.
## Each is {index, transform (hip height, facing), stand (Vector3), at_counter, outside, low}.
func _list_seats() -> Array[Dictionary]:
	var seats: Array[Dictionary] = []
	for i in _barstools.size():
		var marker := _barstools[i]
		var seat_position := marker.global_position
		seats.append({
			"index": i, "transform": Transform3D(Basis.IDENTITY, seat_position),
			"stand": Vector3(seat_position.x, 0.0, seat_position.z + stand_offset),
			"at_counter": false, "outside": false, "low": false,
		})
	for node: Node in get_tree().get_nodes_in_group(CustomerSeat.GROUP):
		var seat := node as CustomerSeat
		if seat == null or not seat.is_available():
			continue
		var yaw := seat.global_rotation.y
		seats.append({
			"index": seat.seat_index, "transform": Transform3D(Basis(Vector3.UP, yaw), seat.global_position),
			"stand": seat.get_stand_point(), "at_counter": seat.orders_at_counter,
			"outside": seat.outside, "low": seat.low_seat,
		})
	return seats


func _pick_free_seat() -> Dictionary:
	var free: Array[Dictionary] = []
	for seat: Dictionary in _list_seats():
		var index: int = seat["index"]
		if _customers.has(index) and is_instance_valid(_customers[index]):
			continue
		_customers.erase(index)
		free.append(seat)
	if free.is_empty():
		return {}
	return free[_rng.randi_range(0, free.size() - 1)]


func _spawn_customer(seat: Dictionary) -> void:
	var index: int = seat["index"]
	var customer := CUSTOMER_SCENE.instantiate() as Customer
	add_child(customer)
	customer.global_position = _spawn_point.global_position
	customer.use_navigation = _navigation != null and _navigation.is_ready
	customer.left_shop.connect(_on_customer_left.bind(index))
	customer.counter_done.connect(_on_counter_done)
	_customers[index] = customer

	# The model's origin is at its feet; tall and short customers have their hips at different heights.
	var hip_height: float = customer.model.get_hip_height()
	var seat_transform: Transform3D = seat["transform"]
	seat_transform.origin.y -= hip_height
	var stand_point: Vector3 = seat["stand"]
	var outside: bool = seat["outside"]
	var low_seat: bool = seat["low"]
	var orders_at_counter: bool = seat["at_counter"]

	var through_door: Array[Vector3] = [_door_outside.global_position, _door_inside.global_position]
	var out_the_door: Array[Vector3] = [_door_inside.global_position, _door_outside.global_position,
		_exit_point.global_position]
	# Patio customers walk along the sidewalk; everyone else comes in through the door.
	var entry: Array[Vector3] = []
	var exit: Array[Vector3] = [_exit_point.global_position]
	if not outside:
		entry.assign(through_door)
		exit.assign(out_the_door)

	if orders_at_counter and _order_point and _counter_customer == null:
		# Order at the counter first, then walk to the seat (back outside for the patio).
		_counter_customer = customer
		var to_seat: Array[Vector3] = []
		if outside:
			to_seat.assign([_door_inside.global_position, _door_outside.global_position])
		to_seat.append(stand_point)
		customer.set_counter_stop(_order_point.global_position, to_seat, out_the_door)
		entry.assign(through_door)
	customer.begin_visit(entry, stand_point, seat_transform, exit, index, low_seat)


func _on_counter_done(customer: Customer) -> void:
	if _counter_customer == customer:
		_counter_customer = null


func _on_customer_left(customer: Customer, seat: int) -> void:
	_customers.erase(seat)
	if _counter_customer == customer:
		_counter_customer = null
