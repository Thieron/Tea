class_name PlateStack
extends Interactable
## A stack of clean plates. They're washed between customers, so they never run out.

const PLATE_SCENE: PackedScene = preload("res://scenes/brewing/plate.tscn")


func get_prompt(player: Player) -> String:
	return "Plates" if player.is_holding() else "Take a plate"


func can_interact(player: Player) -> bool:
	return is_focusable(player) and not player.is_holding()


func _on_interact(player: Player) -> void:
	var plate := PLATE_SCENE.instantiate() as Plate
	add_child(plate)  # Enter the tree first so the plate sets itself up, then move it to the hand.
	plate.pick_up(player)
