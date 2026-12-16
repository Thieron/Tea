extends Interactable
## Counter bell that rings up a practice order, so the brewing loop can be played before
## customers arrive in Step 4. Practice orders pay like normal ones and work any time of day.


func get_prompt(_player: Player) -> String:
	var board := OrderBoard.find_in(get_tree())
	if board == null:
		return "Bell"
	if board.count_practice_orders() >= board.max_practice_orders:
		return "Practice orders are full (serve one first)"
	if GameManager.get_orderable_recipes().is_empty():
		return "Nothing can be made right now (check your stock)"
	return "Ring for a practice order"


func can_interact(player: Player) -> bool:
	var board := OrderBoard.find_in(get_tree())
	return is_focusable(player) and board != null and board.can_add_practice_order()


func _on_interact(_player: Player) -> void:
	var board := OrderBoard.find_in(get_tree())
	if board:
		Audio.play(&"desk_bell", self, -2.0)
		board.create_random_order(-1, true)
