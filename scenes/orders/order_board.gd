class_name OrderBoard
extends Node
## Every open order in the shop (drinks and food).
## Customers and the practice bell add orders here. When a cup or plate lands on a
## ServingSpot, the spot asks the board whether it matches an order: if so the order is paid
## (GameManager.serve_order) and the item is handed over. Small mistakes (iced vs hot, add-ins,
## a little over-steeped or extra crispy) only trim the tip. The wrong item isn't accepted.

signal order_added(order: ShopOrder)
signal order_removed(order: ShopOrder)
signal order_completed(order: ShopOrder, cash: int, xp: int, mistakes: PackedStringArray)
signal wrong_item_served(item: Holdable)
## It matches a customer's order, but it was put in front of a different seat.
signal served_at_wrong_seat(item: Holdable, order: ShopOrder)
## Raw food was put on a serving spot.
signal needs_cooking(plate: Plate)

const GROUP := &"order_board"
## Chance that a customer who orders a drink also wants something to eat (once food is on the menu).
const FOOD_CHANCE: float = 0.45
## With the Accessory Shelf, how often a customer also wants something to take home.
const RETAIL_CHANCE: float = 0.25
## Seasonal specials are this many times more popular while they're around.
const SEASONAL_POPULARITY: float = 2.5

@export var max_practice_orders: int = 3
## While true, items that match nothing don't trigger "nobody ordered that" (used when the
## counter is restored from the save file).
var quiet: bool = false

var orders: Array[ShopOrder] = []

var _rng := RandomNumberGenerator.new()
var _next_id: int = 1


static func find_in(tree: SceneTree) -> OrderBoard:
	return tree.get_first_node_in_group(GROUP) as OrderBoard


func _ready() -> void:
	add_to_group(GROUP)
	_rng.randomize()


func add_order(order: ShopOrder) -> void:
	order.id = _next_id
	_next_id += 1
	orders.append(order)
	order_added.emit(order)
	# A matching cup or plate might already be waiting on the counter.
	_serve_waiting_items.call_deferred()


func remove_order(order: ShopOrder) -> void:
	if orders.has(order):
		orders.erase(order)
		order_removed.emit(order)


func count_practice_orders() -> int:
	var count := 0
	for order: ShopOrder in orders:
		if order.is_practice:
			count += 1
	return count


func practice_orders_left() -> int:
	return maxi(GameManager.TUTORIAL_PRACTICE_ORDERS - GameManager.practice_orders_rung, 0)


func can_add_practice_order() -> bool:
	return practice_orders_left() > 0 and count_practice_orders() < max_practice_orders \
		and not GameManager.get_orderable_recipes().is_empty()


## A practice order for anything on the menu that can be made right now.
func create_random_order(seat_index: int = -1, is_practice: bool = false, customer: Customer = null) -> ShopOrder:
	if is_practice:
		if practice_orders_left() <= 0:
			return null
		GameManager.practice_orders_rung += 1
	var options: Array[MenuItem] = GameManager.get_orderable_recipes()
	if options.is_empty():
		return null
	return create_order_for(_pick_weighted(options), seat_index, is_practice, customer)


## What a customer orders at their seat: a drink, and sometimes something to eat with it.
## (Only food if no drink can be made right now.) Returns an empty array if nothing can be made.
func create_visit_orders(seat_index: int, customer: Customer) -> Array[ShopOrder]:
	var result: Array[ShopOrder] = []
	var drinks: Array[MenuItem] = GameManager.get_orderable_drinks()
	var foods: Array[MenuItem] = GameManager.get_orderable_recipes(MenuItem.Category.FOOD)
	if not drinks.is_empty():
		result.append(create_order_for(_pick_weighted(drinks), seat_index, false, customer))
	if not foods.is_empty() and (drinks.is_empty() or _rng.randf() < FOOD_CHANCE):
		result.append(create_order_for(_pick_weighted(foods), seat_index, false, customer))
	# Something to take home from the Accessory Shelf (only what's in stock and on the menu now).
	if not result.is_empty() and _rng.randf() < RETAIL_CHANCE:
		var goods: Array[MenuItem] = []
		goods.assign(GameManager.get_available_retail())
		if not goods.is_empty():
			result.append(create_order_for(_pick_weighted(goods), seat_index, false, customer))
	return result


func create_order_for(recipe: MenuItem, seat_index: int, is_practice: bool, customer: Customer) -> ShopOrder:
	var order := ShopOrder.new()
	order.recipe = recipe
	if recipe.is_drink():
		# The ice maker never runs out. Iced drinks are more popular in summer and on sunny days.
		var iced_chance: float = Seasons.iced_chance(ShopClock.get_season(), ShopClock.weather)
		order.temperature = recipe.roll_temperature(_rng, true, iced_chance)
		order.extras = recipe.roll_extras(_rng, GameManager.get_available_extras_mask())
	order.seat_index = seat_index
	order.is_practice = is_practice
	order.customer = customer
	add_order(order)
	return order


## Called by ServingSpot. Returns true if the cup or plate was accepted.
func try_serve(item: Holdable, spot: ServingSpot) -> bool:
	if item == null or item.is_delivered():
		return false
	var cup := item as Cup
	var plate := item as Plate
	if cup and cup.is_empty():
		return false
	if plate:
		if plate.food == null:
			return false
		if not plate.is_ready():
			if not quiet:
				needs_cooking.emit(plate)
			return false
	var order := _find_order_for(item, spot)
	if order == null:
		if quiet:
			return false
		var elsewhere := _find_any_order_for(item)
		if elsewhere:
			served_at_wrong_seat.emit(item, elsewhere)
		else:
			wrong_item_served.emit(item)
		return false
	var mistakes := order.describe_mistakes(item)
	var tip := order.quality_for(item) * order.accuracy_for(item)
	# They pay for the add-ins they asked for and got, and for ice if it's iced as asked.
	var paid_extras: int = (order.extras & cup.extras) if cup else 0
	var paid_temperature := MenuItem.Temperature.HOT
	if cup and order.temperature == MenuItem.Temperature.ICED and cup.get_temperature() == MenuItem.Temperature.ICED:
		paid_temperature = MenuItem.Temperature.ICED
	var cash: int = GameManager.serve_order(order.recipe, paid_extras, tip, paid_temperature)
	orders.erase(order)
	order_removed.emit(order)
	order_completed.emit(order, cash, order.recipe.xp_reward, mistakes)
	Audio.play(&"register", spot, -3.0, 0.02)
	if is_instance_valid(order.customer):
		order.customer.receive_item(item, order, cash)
	else:
		item.deliver()  # Practice orders just vanish.
	return true


func _find_order_for(item: Holdable, spot: ServingSpot) -> ShopOrder:
	# The customer sitting at this spot comes first, then anyone else at the same table,
	# then orders that can go anywhere.
	for order: ShopOrder in orders:
		if order.seat_index >= 0 and order.seat_index == spot.seat_index and order.matches(item):
			return order
	for order: ShopOrder in orders:
		if order.seat_index >= 0 and spot.seat_index >= 0 and CustomerSeat.same_place(order.seat_index, spot.seat_index) \
				and order.matches(item):
			return order
	for order: ShopOrder in orders:
		if order.seat_index < 0 and order.matches(item):
			return order
	return null


func _find_any_order_for(item: Holdable) -> ShopOrder:
	for order: ShopOrder in orders:
		if order.matches(item):
			return order
	return null


func _serve_waiting_items() -> void:
	for node: Node in get_tree().get_nodes_in_group(ServingSpot.GROUP):
		var spot := node as ServingSpot
		if spot and spot.item and not spot.item.is_delivered():
			var was_quiet := quiet
			quiet = true  # Don't nag about items that were already sitting there.
			try_serve(spot.item, spot)
			quiet = was_quiet


func _pick_weighted(options: Array[MenuItem]) -> MenuItem:
	var total := 0.0
	for recipe: MenuItem in options:
		total += _weight(recipe)
	var roll := _rng.randf() * total
	for recipe: MenuItem in options:
		roll -= _weight(recipe)
		if roll <= 0.0:
			return recipe
	return options.back()


func _weight(recipe: MenuItem) -> float:
	return recipe.popularity * (SEASONAL_POPULARITY if recipe.is_seasonal() else 1.0)
