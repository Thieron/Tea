class_name CupStack
extends Interactable
## A stack of clean cups. Use it with empty hands to take one (uses one "cups" from inventory).

const CUP_SCENE: PackedScene = preload("res://scenes/brewing/cup.tscn")
const CUPS_PER_VISIBLE_CUP: int = 5

@onready var _cups: Node3D = $Cups


func _ready() -> void:
	super._ready()
	GameManager.inventory_changed.connect(_on_inventory_changed)
	_refresh()


func get_prompt(player: Player) -> String:
	var count: int = GameManager.get_item_count(&"cups")
	if count <= 0:
		return "Out of cups. Restock at the shop computer"
	if player.is_holding():
		return "Cups (%d left)" % count
	return "Take a cup (%d left)" % count


func can_interact(player: Player) -> bool:
	return is_focusable(player) and not player.is_holding() and GameManager.has_item(&"cups")


func _on_interact(player: Player) -> void:
	if not GameManager.try_consume_item(&"cups"):
		return
	var cup := CUP_SCENE.instantiate() as Cup
	add_child(cup)  # Enter the tree first so the cup sets itself up, then move it to the hand.
	cup.pick_up(player)


func _on_inventory_changed(item_id: StringName, _amount: int) -> void:
	if item_id == &"cups":
		_refresh()


func _refresh() -> void:
	var visible_cups := ceili(GameManager.get_item_count(&"cups") / float(CUPS_PER_VISIBLE_CUP))
	var index := 0
	for child: Node in _cups.get_children():
		(child as Node3D).visible = index < visible_cups
		index += 1
