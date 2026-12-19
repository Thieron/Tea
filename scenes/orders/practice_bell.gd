extends Interactable
## Counter bell that rings up a practice order, so you can learn the brewing loop before
## opening. It's a tutorial: only GameManager.TUTORIAL_PRACTICE_ORDERS per game (saved), so it
## can't be used to farm cash and XP. After that it just dings.


func get_prompt(_player: Player) -> String:
	var board := OrderBoard.find_in(get_tree())
	if board == null:
		return "Bell"
	if board.practice_orders_left() <= 0:
		return "Practice's done! Flip the sign to OPEN for real customers"
	if board.count_practice_orders() >= board.max_practice_orders:
		return "Practice orders are full (serve one first)"
	if GameManager.get_orderable_recipes().is_empty():
		return "Nothing can be made right now (check your stock)"
	var left := board.practice_orders_left()
	return "Ring for a practice order (%d left)" % left


func can_interact(player: Player) -> bool:
	var board := OrderBoard.find_in(get_tree())
	if not is_focusable(player) or board == null:
		return false
	# Once the tutorial's done it still dings, it just doesn't make orders.
	return board.can_add_practice_order() or board.practice_orders_left() <= 0


func _on_interact(_player: Player) -> void:
	var board := OrderBoard.find_in(get_tree())
	Audio.play(&"desk_bell", self, -2.0)
	if board and board.practice_orders_left() > 0:
		board.create_random_order(-1, true)
