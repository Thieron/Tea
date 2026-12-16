class_name IceMaker
extends Interactable
## Under-counter ice maker built into the back cabinet. It makes its own ice, so it never
## runs out: hold a cup and use it to add ice. The door flips open while you scoop.

const DOOR_OPEN_ANGLE: float = -1.1

@onready var _door: Node3D = $DoorPivot

var _door_tween: Tween


func get_prompt(player: Player) -> String:
	var cup := player.held_item as Cup
	if cup == null:
		return "Ice maker. Hold a cup to add ice"
	if cup.iced:
		return "This cup already has ice"
	return "Scoop ice into the cup"


func can_interact(player: Player) -> bool:
	var cup := player.held_item as Cup
	return is_focusable(player) and cup != null and not cup.iced


func _on_interact(player: Player) -> void:
	var cup := player.held_item as Cup
	if cup == null or cup.iced:
		return
	cup.add_ice()
	Audio.play(&"ice", self)
	if _door_tween:
		_door_tween.kill()
	_door_tween = create_tween()
	_door_tween.tween_property(_door, "rotation:x", DOOR_OPEN_ANGLE, 0.18)
	_door_tween.tween_interval(0.35)
	_door_tween.tween_property(_door, "rotation:x", 0.0, 0.25)
