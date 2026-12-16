class_name Sink
extends Interactable
## Pour out a drink you don't need (you keep the clean cup), rinse the teapot, coffee pot or
## milk pitcher, or scrape a plate, to start over.


func get_prompt(player: Player) -> String:
	var item := player.held_item as Holdable
	if item == null:
		return "Sink (pour out drinks, rinse pots, scrape plates)"
	if not item.can_be_emptied():
		return "The %s is already clean" % item.item_name
	return item.get_empty_prompt()


func can_interact(player: Player) -> bool:
	var item := player.held_item as Holdable
	return is_focusable(player) and item != null and item.can_be_emptied()


func _on_interact(player: Player) -> void:
	var item := player.held_item as Holdable
	if item == null or not item.can_be_emptied():
		return
	item.empty_out()
	Audio.play(&"pour", self, -4.0)
