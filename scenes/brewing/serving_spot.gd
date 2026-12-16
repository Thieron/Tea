class_name ServingSpot
extends PlacementSpot
## A spot on the customer side of the counter. A cup or plate put here is checked against the
## open orders on the OrderBoard. Practice orders can be served at any spot; each customer
## waits at the spot in front of their own seat (seat_index): a barstool, or any coaster on their
## table (CustomerSeat).

const GROUP := &"serving_spots"

## Matches the barstool in front of this spot (0 = leftmost) or a CustomerSeat's seat_index.
## -1 = not tied to a seat.
@export var seat_index: int = -1


func _ready() -> void:
	add_to_group(GROUP)
	super._ready()


func place(holdable: Holdable) -> void:
	super.place(holdable)
	if holdable is Cup or holdable is Plate:
		var board := OrderBoard.find_in(get_tree())
		if board:
			board.try_serve(holdable, self)
