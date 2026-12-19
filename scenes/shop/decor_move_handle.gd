class_name DecorMoveHandle
extends Interactable
## Lets you rearrange a bought decoration: look at it with empty hands and press E to move it
## to the next spot in its group. Pieces in the same group trade places, so the three wall pieces
## (Wall Art, Gallery Wall, Tea Posters) can swap walls, and the shop cat can nap somewhere else.
##
## Add it as a child Area3D (with a CollisionShape3D covering the piece) of a decoration root that
## has owned_decoration.gd. slot_transforms holds the root's transform in each spot of the group,
## in the same order as SLOT_NAMES. Where you leave things is saved with the game.

## Spot names per group, shown in the prompt ("Move Wall Art to the right wall").
const SLOT_NAMES := {
	&"wall_art": ["the left wall", "the right wall", "the front wall"],
	&"shop_cat": ["the window sill", "the warm hearth"],
}
const SAVE_SECTION := "decor_layout"
const HANDLE_GROUP := &"decor_move_handles"

## Which set of spots this piece moves between (a key of SLOT_NAMES).
@export var layout_group: StringName = &"wall_art"
## The decoration root's transform in each spot of the group.
@export var slot_transforms: Array[Transform3D] = []
## Spots this piece doesn't fit (e.g. the wide gallery wall on the front wall).
@export var blocked_slots: Array[int] = []
## Where it hangs in a new game.
@export var default_slot: int = 0

var slot: int = 0

var _piece: Node3D


func _ready() -> void:
	super._ready()
	_piece = get_parent() as Node3D
	highlight_root = _piece
	add_to_group(HANDLE_GROUP)
	slot = _saved_slot()
	_apply()
	GameManager.state_reloaded.connect(_on_state_reloaded)


func get_piece_id() -> String:
	var upgrade: Variant = _piece.get(&"upgrade_id") if _piece else null
	return str(upgrade) if upgrade != null else String(name)


func get_piece_name() -> String:
	var upgrade: Variant = _piece.get(&"upgrade_id") if _piece else null
	if upgrade is StringName and upgrade != &"":
		return GameManager.get_upgrade_name(upgrade)
	return _piece.name if _piece else "decoration"


## Only with empty hands, and only once it's bought (hidden decorations aren't there to move).
func is_focusable(player: Player) -> bool:
	return super.is_focusable(player) and not player.is_holding() and _next_move() >= 0


func get_prompt(_player: Player) -> String:
	var target := _next_move()
	if target < 0:
		return ""
	var names: Array = SLOT_NAMES.get(layout_group, [])
	var where: String = names[target] if target < names.size() else "somewhere else"
	return "Move %s to %s" % [get_piece_name(), where]


func _on_interact(_player: Player) -> void:
	var target := _next_move()
	if target < 0:
		return
	var other := _handle_in_slot(target)
	if other:
		other.slot = slot
		other._apply()
	slot = target
	_apply(true)
	Audio.play(&"place", self, -2.0)
	_save()


## The next spot (going round) that this piece fits and whose current piece fits where this one is.
func _next_move() -> int:
	var count := slot_transforms.size()
	for step in range(1, count):
		var target := (slot + step) % count
		if blocked_slots.has(target):
			continue
		var other := _handle_in_slot(target)
		if other and other.blocked_slots.has(slot):
			continue
		return target
	return -1


func _handle_in_slot(target: int) -> DecorMoveHandle:
	for node: Node in get_tree().get_nodes_in_group(HANDLE_GROUP):
		var handle := node as DecorMoveHandle
		if handle and handle != self and handle.layout_group == layout_group and handle.slot == target:
			return handle
	return null


func _apply(pop: bool = false) -> void:
	if _piece == null or slot < 0 or slot >= slot_transforms.size():
		return
	_piece.transform = slot_transforms[slot]
	if pop and _piece.is_visible_in_tree():
		_piece.scale = Vector3.ONE * 0.6
		var tween := _piece.create_tween()
		tween.tween_property(_piece, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _saved_slot() -> int:
	var saved: Dictionary = GameManager.get_section(SAVE_SECTION)
	var value := int(saved.get(get_piece_id(), default_slot))
	if value < 0 or value >= slot_transforms.size() or blocked_slots.has(value):
		return default_slot
	return value


func _save() -> void:
	var layout := {}
	for node: Node in get_tree().get_nodes_in_group(HANDLE_GROUP):
		var handle := node as DecorMoveHandle
		if handle:
			layout[handle.get_piece_id()] = handle.slot
	GameManager.set_section(SAVE_SECTION, layout)
	GameManager.request_save()


func _on_state_reloaded() -> void:
	slot = _saved_slot()
	_apply()
