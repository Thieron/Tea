class_name Customer
extends CharacterBody3D
## A visitor. Walks in through the door, sits at the seat the spawner picked, orders a
## drink (and sometimes something to eat), waits for as long as it takes (no timers, no fail
## states), eats and drinks, says something nice and walks back out.
## Table, lounge and patio customers order at the counter first (set_counter_stop), then go and
## sit down and wait for you to bring it over. Anything served before they sit stays on the table
## until they get there.
##
## Walking uses the NavigationAgent3D when the shop's navmesh is ready and falls back to
## walking straight between waypoints if it isn't. If a customer ever gets stuck, they hop to
## their next waypoint, so nobody wanders forever.

signal left_shop(customer: Customer)
## Finished ordering at the counter (or gave up), so the next customer can step up.
signal counter_done(customer: Customer)

enum State { ARRIVING, SITTING_DOWN, ORDERING, WAITING, DRINKING, LEAVING }

const WALK_SPEED: float = 1.3
const TURN_SPEED: float = 8.0
const REACHED_DISTANCE: float = 0.25
const HAPPY_LINES := ["Delicious!", "Just what I needed.", "Lovely, thank you!", "So cozy in here.", "Perfect!"]
## Friendly things waiting customers say now and then. There's never any rush.
const WAITING_LINES := ["No rush!", "Love the music in here.", "Mm, it smells lovely.", "Take your time!",
	"What a cozy spot.", "I could stay here all day."]
const CHATTER_EVERY_SECONDS: float = 40.0
const CHATTER_SHOW_SECONDS: float = 3.5
const STEP_LENGTH: float = 0.7
const CASH_TEXT_COLOR := Color("f2c94c")

var state: State = State.ARRIVING
var seat_index: int = -1
## What they're still waiting for (a drink, maybe food). Empty once everything's served.
var orders: Array[ShopOrder] = []
## Set by the spawner. false = walk straight between waypoints.
var use_navigation: bool = false

var _route: Array[Vector3] = []
var _exit_route: Array[Vector3] = []
var _seat_transform: Transform3D
var _stand_point: Vector3
var _segment_time_left: float = 0.0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var _drink: Cup = null
var _food: Plate = null
## Take-home goods (a mug, a bag of tea...) set down beside them until they leave.
var _goods: Array[Holdable] = []
var _rng := RandomNumberGenerator.new()
var _step_distance: float = 0.0
var _wait_time: float = 0.0
var _chatting: bool = false
var _low_seat: bool = false
var _seated: bool = false
## Ordering at the counter first: where to stand, then the way to the seat.
var _has_counter_stop: bool = false
var _at_counter: bool = false
var _ordered: bool = false
var _counter_point: Vector3
var _route_to_seat: Array[Vector3] = []
var _counter_exit: Array[Vector3] = []
## Served before they sat down: [item, side Vector3] pairs, picked up once seated.
var _waiting_items: Array[Array] = []

@onready var model: CharacterModel = $CharacterModel
@onready var agent: NavigationAgent3D = $NavigationAgent3D
@onready var bubble: SpeechBubble = $SpeechBubble
@onready var sparkles: CPUParticles3D = $Sparkles


func _ready() -> void:
	_rng.randomize()
	var look := CharacterAppearance.new()
	look.randomize_look(_rng, false, ShopClock.get_season(), ShopClock.is_wet())  # Dressed for the weather.
	model.apply_appearance(look)


func _exit_tree() -> void:
	_cancel_orders()
	_clear_waiting_items()


func _process(delta: float) -> void:
	if state != State.WAITING or orders.is_empty():
		return
	_wait_time += delta
	if _chatting:
		if _wait_time >= CHATTER_SHOW_SECONDS:
			_chatting = false
			_wait_time = 0.0
			bubble.show_text("%s, please!" % get_order_text())
	elif _wait_time >= CHATTER_EVERY_SECONDS:
		_chatting = true
		_wait_time = 0.0
		bubble.show_text(str(WAITING_LINES[_rng.randi_range(0, WAITING_LINES.size() - 1)]))


## Called by the spawner before begin_visit() for customers who order at the counter first.
## to_seat: the way from the counter to the seat (ending at the stand point).
## counter_exit: the way out if they leave from the counter without ordering.
func set_counter_stop(counter_point: Vector3, to_seat: Array[Vector3], counter_exit: Array[Vector3]) -> void:
	_has_counter_stop = true
	_counter_point = counter_point
	_route_to_seat.assign(to_seat)
	_counter_exit.assign(counter_exit)


## Called by the spawner right after adding the customer to the shop.
## low_seat: a chair or sofa rather than a barstool.
func begin_visit(entry_route: Array[Vector3], stand_point: Vector3, seat: Transform3D,
		exit_route: Array[Vector3], seat_number: int, low_seat: bool = false) -> void:
	seat_index = seat_number
	_stand_point = stand_point
	_seat_transform = seat
	_low_seat = low_seat
	_exit_route.assign(exit_route)
	_route.assign(entry_route)
	_route.append(_counter_point if _has_counter_stop else stand_point)
	state = State.ARRIVING
	_start_segment()


## "Table 1", "Lounge", "Seat 3"...
func get_place_name() -> String:
	return CustomerSeat.place_name_for(seat_index)


## For the "look at a customer" prompt.
func get_status_text() -> String:
	match state:
		State.ARRIVING:
			if _ordered and not orders.is_empty():
				return "Off to %s. Bring %s there" % [get_place_name(), get_order_text()]
			return "Heading for a seat"
		State.SITTING_DOWN, State.ORDERING:
			if _ordered:
				return "Sitting down at %s" % get_place_name()
			return "Deciding what to order"
		State.WAITING:
			if not orders.is_empty():
				if CustomerSeat.place_name_for(seat_index).begins_with("Seat"):
					return "Waiting for %s (put it on their coaster)" % get_order_text()
				return "Waiting for %s at %s (put it on their table)" % [get_order_text(), get_place_name()]
		State.DRINKING:
			return "Enjoying their order"
		State.LEAVING:
			return "Heading home"
	return "Customer"


# --- Walking ----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if state != State.ARRIVING and state != State.LEAVING:
		return
	if _route.is_empty():
		_on_route_finished()
		return
	var target := _route[0]
	var to_target := target - global_position
	to_target.y = 0.0
	if to_target.length() <= REACHED_DISTANCE:
		_route.pop_front()
		if _route.is_empty():
			velocity = Vector3.ZERO
			model.set_walk_speed(0.0)
			_on_route_finished()
		else:
			_start_segment()
		return

	var direction := to_target.normalized()
	if use_navigation and not agent.is_navigation_finished():
		var to_next := agent.get_next_path_position() - global_position
		to_next.y = 0.0
		if to_next.length() > 0.05:
			direction = to_next.normalized()
	velocity.x = direction.x * WALK_SPEED
	velocity.z = direction.z * WALK_SPEED
	velocity.y = 0.0 if is_on_floor() else velocity.y - _gravity * delta
	move_and_slide()
	_face(direction, delta)
	model.set_walk_speed(WALK_SPEED)
	_step_distance += WALK_SPEED * delta
	if _step_distance >= STEP_LENGTH:
		_step_distance -= STEP_LENGTH
		Audio.play(&"step", self, -18.0, 0.15)

	_segment_time_left -= delta
	if _segment_time_left <= 0.0:
		global_position = Vector3(target.x, global_position.y, target.z)  # Stuck: hop ahead.


func _start_segment() -> void:
	var target := _route[0]
	agent.target_position = target
	_segment_time_left = global_position.distance_to(target) / WALK_SPEED * 2.5 + 3.0


func _face(direction: Vector3, delta: float) -> void:
	if direction.length_squared() < 0.0001:
		return
	var target_yaw := atan2(-direction.x, -direction.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, minf(TURN_SPEED * delta, 1.0))


func _on_route_finished() -> void:
	match state:
		State.ARRIVING:
			if _has_counter_stop and not _ordered:
				_arrive_at_counter()
			else:
				_sit_down()
		State.LEAVING:
			left_shop.emit(self)
			queue_free()


# --- Ordering and sitting ----------------------------------------------------

## Table customers: step up to the counter (facing it) and order there.
func _arrive_at_counter() -> void:
	_at_counter = true
	state = State.ORDERING
	model.set_walk_speed(0.0)
	# Turn to face the counter (-Z) the short way round.
	var facing_counter := rotation.y - wrapf(rotation.y, -PI, PI)
	var tween := create_tween()
	tween.tween_property(self, "rotation:y", facing_counter, 0.3)
	tween.tween_callback(_think_about_order)


## Walk from the counter to their table once they've ordered.
func _walk_to_seat() -> void:
	if state == State.LEAVING:
		return
	_at_counter = false
	counter_done.emit(self)
	state = State.ARRIVING
	_route.assign(_route_to_seat)
	if _route.is_empty():
		_route.append(_stand_point)
	_start_segment()


func _sit_down() -> void:
	state = State.SITTING_DOWN
	model.set_walk_speed(0.0)
	model.set_sitting(true, _low_seat)
	var tween := create_tween()
	tween.tween_property(self, "global_transform", _seat_transform, 0.6).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_on_seated)


func _on_seated() -> void:
	_seated = true
	if not _ordered:
		_think_about_order()
		return
	# Ordered at the counter: anything already brought over is waiting on the table.
	var had_items := not _waiting_items.is_empty()
	for pair: Array in _waiting_items:
		var item := pair[0] as Holdable
		if is_instance_valid(item):
			_take_item(item, pair[1])
	_waiting_items.clear()
	state = State.WAITING
	_wait_time = 0.0
	_chatting = false
	if orders.is_empty():
		_all_served("Oh, it's here already! Thank you!")
	elif had_items:
		bubble.show_text("Thank you! And the %s when you're ready." % get_order_text())
	else:
		bubble.show_text("%s, please!" % get_order_text())


func _think_about_order() -> void:
	state = State.ORDERING
	bubble.show_text("Hmm, let me see...")
	var tween := create_tween()
	tween.tween_interval(1.8)
	tween.tween_callback(_place_order)


## Everything they're still waiting for, e.g. "Hot Latte and Blueberry Muffin".
func get_order_text() -> String:
	var names := PackedStringArray()
	for order: ShopOrder in orders:
		names.append(order.get_text())
	return MenuItem.join_with_and(names)


func _place_order() -> void:
	var board := OrderBoard.find_in(get_tree())
	if board:
		orders = board.create_visit_orders(seat_index, self)
	if orders.is_empty():
		# Nothing on the menu can be made right now. No harm done; they'll come back another time.
		bubble.show_text("Just looking today!")
		var tween := create_tween()
		tween.tween_interval(2.5)
		tween.tween_callback(leave)
		return
	Audio.play(&"order", self, -4.0)
	if _at_counter:
		_ordered = true
		bubble.show_text("%s, please! I'll be at %s." % [get_order_text(), get_place_name()])
		var tween := create_tween()
		tween.tween_interval(2.2)
		tween.tween_callback(_walk_to_seat)
		return
	state = State.WAITING
	_wait_time = 0.0
	_chatting = false
	bubble.show_text("%s, please!" % get_order_text())


## Called by the OrderBoard when one of their orders is served. Payment already happened.
## A cup goes in their hand; a plate slides a little to the side so the coaster is free.
func receive_item(item: Holdable, order: ShopOrder, cash: int) -> void:
	orders.erase(order)
	var spot := item.current_spot
	var side: Vector3 = spot.global_basis.x if spot else global_basis.x
	item.mark_delivered()
	_float_text("+$%d" % cash)
	if not _seated:
		# Brought to the table before they got there: it waits for them.
		_waiting_items.append([item, side])
		return
	_take_item(item, side)
	if not orders.is_empty():
		model.show_mood(&"pleased", 2.0)
		bubble.show_text("Thank you! And the %s when you're ready." % get_order_text())
		return
	_all_served("Thank you!")


## A cup goes in their hand; a plate slides a little to the side so the coaster is free.
func _take_item(item: Holdable, side: Vector3) -> void:
	var cup := item as Cup
	var plate := item as Plate
	if cup:
		_drink = cup
		cup.reparent(model.get_hand_anchor(), false)
		cup.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, -0.05, 0.0))
	elif plate:
		_food = plate
		plate.reparent(self, true)
		var slide := plate.create_tween()
		slide.tween_property(plate, "global_position", plate.global_position + side * 0.24, 0.3)
	else:
		# Take-home goods slide to the other side and go with them when they leave.
		_goods.append(item)
		item.reparent(self, true)
		var tuck := item.create_tween()
		tuck.tween_property(item, "global_position", item.global_position - side * 0.22, 0.3)


func _all_served(line: String) -> void:
	state = State.DRINKING
	bubble.show_text(line)
	_enjoy()


## Sips and bites, then a happy word and off they go.
func _enjoy() -> void:
	var tween := create_tween()
	for bite in 3:
		if is_instance_valid(_drink):
			tween.tween_callback(model.set_arm_raise.bind(1.0))
			tween.tween_interval(0.6)
			tween.tween_callback(Audio.play.bind(&"sip", self, -10.0))
			tween.tween_interval(0.9)
			tween.tween_callback(model.set_arm_raise.bind(0.0))
		if is_instance_valid(_food):
			tween.tween_interval(0.5)
			tween.tween_callback(_food.set_eaten.bind((bite + 1) / 3.0))
			tween.tween_callback(Audio.play.bind(&"scoop", self, -14.0))
		tween.tween_interval(1.1)
	tween.tween_callback(_celebrate)
	tween.tween_interval(2.2)
	tween.tween_callback(leave)


func _celebrate() -> void:
	model.show_mood(&"happy", 2.6)
	sparkles.restart()
	Audio.play(&"sparkle", self, -5.0)
	bubble.show_text(str(HAPPY_LINES[_rng.randi_range(0, HAPPY_LINES.size() - 1)]))
	var hop := create_tween()
	hop.tween_property(model, "position:y", 0.08, 0.12)
	hop.tween_property(model, "position:y", 0.0, 0.15)


## Stand up and walk out. Safe to call at any point of the visit.
func leave() -> void:
	if state == State.LEAVING:
		return
	_cancel_orders()
	_clear_waiting_items()
	if is_instance_valid(_drink):
		_drink.queue_free()
	_drink = null
	if is_instance_valid(_food):
		_food.queue_free()
	_food = null
	for good: Holdable in _goods:
		if is_instance_valid(good):
			good.queue_free()
	_goods.clear()
	model.set_arm_raise(0.0)
	model.set_sitting(false)
	bubble.hide_bubble()
	state = State.LEAVING
	if _at_counter:
		# Leaving from the counter (nothing they could order): straight back out the door.
		_at_counter = false
		counter_done.emit(self)
		_route.assign(_counter_exit)
	else:
		if _seated:
			global_position = Vector3(_stand_point.x, 0.0, _stand_point.z)  # Step back off the seat.
		_route.assign(_exit_route)
	_seated = false
	if _route.is_empty():
		_route.append(global_position)
	_start_segment()


func _clear_waiting_items() -> void:
	for pair: Array in _waiting_items:
		var item := pair[0] as Holdable
		if is_instance_valid(item):
			item.queue_free()
	_waiting_items.clear()


func _cancel_orders() -> void:
	if orders.is_empty():
		return
	if is_inside_tree():
		var board := OrderBoard.find_in(get_tree())
		if board:
			for order: ShopOrder in orders.duplicate():
				board.remove_order(order)
	orders.clear()


func _float_text(text: String) -> void:
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 48
	label.pixel_size = 0.002
	label.outline_size = 12
	label.modulate = CASH_TEXT_COLOR
	label.outline_modulate = Color(0.17, 0.11, 0.07)
	label.position = Vector3(0.0, 2.1, 0.0)
	add_child(label)
	var tween := label.create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", 2.6, 1.6)
	tween.tween_property(label, "modulate:a", 0.0, 1.2).set_delay(0.4)
	tween.chain().tween_callback(label.queue_free)
