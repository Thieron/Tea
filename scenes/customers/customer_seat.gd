class_name CustomerSeat
extends Marker3D
## A place a customer can sit that isn't a barstool: a chair at a table, a sofa cushion, an
## armchair. Put the marker at hip height, facing the way the customer will face (-Z, the blue
## arrow's opposite, like every Node3D). Put a ServingSpot with the same seat_index where their
## order should be set down.
##
## The CustomerSpawner uses every seat it can see. Seats inside furniture you haven't bought are
## hidden (owned_decoration.gd), so they're skipped until you buy it.

const GROUP := &"customer_seats"

## seat_index -> place_name, for the order list and toasts.
static var _place_names: Dictionary = {}

## Unique number for this seat. Barstools are 0-4; use 10 and up for anything else.
@export var seat_index: int = 10
## Shown in the order list and toasts, e.g. "Table 1", "Patio Table 2", "Lounge".
## Seats with the same name count as one place: an order can go on any of its coasters.
@export var place_name: String = "Table"
## Customers order at the counter first, then come and sit here, and you bring it over.
@export var orders_at_counter: bool = true
## Outside the shop (patio): customers walk here along the sidewalk, not through the door.
## Outside seats aren't used on rainy or snowy days.
@export var outside: bool = false
## Chairs and sofas: bent-knee sitting pose. (Barstools use the perched pose.)
@export var low_seat: bool = true
## Where they stand before sitting down, relative to the seat (+Z is behind it).
@export var stand_offset: Vector3 = Vector3(0.0, 0.0, 0.6)


func _enter_tree() -> void:
	add_to_group(GROUP)
	_place_names[seat_index] = place_name


## "Table 1", "Lounge"... or "Seat 3" for barstools.
static func place_name_for(index: int) -> String:
	if _place_names.has(index):
		return str(_place_names[index])
	return "Seat %d" % (index + 1)


## True when both seats belong to the same table (or are the same seat).
static func same_place(a: int, b: int) -> bool:
	if a == b:
		return true
	return _place_names.has(a) and _place_names.has(b) and _place_names[a] == _place_names[b]


func is_available() -> bool:
	if outside and ShopClock.is_wet():
		return false  # Nobody sits outside in the rain or snow.
	return is_visible_in_tree()


func get_stand_point() -> Vector3:
	var point := global_transform * stand_offset
	return Vector3(point.x, 0.0, point.z)
