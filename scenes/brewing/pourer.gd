class_name Pourer
extends Holdable
## Something that pours into a cup: the teapot (tea), the coffee pot (coffee), the kettle
## (hot water, for Americanos) and the milk pitcher (steamed milk).
##
## Works both ways round: hold this and use a cup, or hold a cup and use this.
## Subclasses fill in the three *_cup functions and call super in get_prompt / can_interact /
## _on_interact for everything else.


## Override: is there something to pour, and does this cup want it?
func can_pour_into_cup(_cup: Cup) -> bool:
	return false


## Override: the prompt shown when this and a cup meet (also explains why not).
func cup_pour_prompt(_cup: Cup) -> String:
	return "Nothing to pour"


## Override: actually pour.
func pour_into_cup(_cup: Cup) -> void:
	pass


# --- Holding a cup and using this -------------------------------------------

func get_prompt(player: Player) -> String:
	var cup := player.held_item as Cup
	if cup:
		return cup_pour_prompt(cup)
	return super.get_prompt(player)


func can_interact(player: Player) -> bool:
	var cup := player.held_item as Cup
	if cup:
		return is_focusable(player) and can_pour_into_cup(cup)
	return super.can_interact(player)


func _on_interact(player: Player) -> void:
	var cup := player.held_item as Cup
	if cup:
		pour_into_cup(cup)
		return
	super._on_interact(player)
