class_name Interactable
extends Area3D
## Makes something usable with E / Left-Click.
##
## Two ways to use it:
##  - As a child Area3D of an object (lamp, mirror, computer). Give it a CollisionShape3D a
##    little bigger than the object and connect to `interacted`.
##  - As the root of an object (kettle, cup, teapot...) by extending this script and
##    overriding is_focusable(), can_interact(), get_prompt() and _on_interact().
##
## It sits on physics layer 3 ("interactable"). The player's ray only sees that layer plus
## world geometry (layer 1), so you can't use things through walls.
##
## Focus vs. interact: if is_focusable() is true, the crosshair lands on it and the prompt
## shows. If can_interact() is false at the same time, the prompt is greyed out, which is
## handy for hints like "Add hot water to the teapot first".

signal interacted(player: Player)
signal focus_changed(is_focused: bool)

const PHYSICS_LAYER: int = 3
const HIGHLIGHT_SHADER: Shader = preload("res://shaders/interact_highlight.gdshader")

## Shown after the key hint, e.g. "Use mirror" appears as "[E]  Use mirror".
@export var prompt_text: String = "Use"
@export var enabled: bool = true
## Meshes under this node glow while looked at. Leave empty to pick automatically:
## this node if it has meshes of its own, otherwise its parent.
@export var highlight_root: Node3D

static var _highlight_material: ShaderMaterial

var _is_focused: bool = false


func _ready() -> void:
	set_targetable(true)
	collision_mask = 0
	monitoring = false  # Only rays need to find us; we don't need to detect anything.


## Can the crosshair land on this right now?
func is_focusable(_player: Player) -> bool:
	return enabled and is_visible_in_tree()


## Would pressing E do something right now?
func can_interact(player: Player) -> bool:
	return is_focusable(player)


func get_prompt(_player: Player) -> String:
	return prompt_text


func interact(player: Player) -> void:
	if not can_interact(player):
		return
	_on_interact(player)
	interacted.emit(player)


## Override in a script that extends Interactable.
func _on_interact(_player: Player) -> void:
	pass


## false = the player's ray passes straight through (used while an item is carried).
func set_targetable(value: bool) -> void:
	collision_layer = (1 << (PHYSICS_LAYER - 1)) if value else 0


func is_focused() -> bool:
	return _is_focused


func set_focused(value: bool) -> void:
	if value == _is_focused:
		return
	_is_focused = value
	var overlay: Material = _get_highlight_material() if value else null
	for geometry: GeometryInstance3D in _collect_highlight_geometry():
		geometry.material_overlay = overlay
	focus_changed.emit(value)


func _collect_highlight_geometry() -> Array[GeometryInstance3D]:
	var result: Array[GeometryInstance3D] = []
	var root := highlight_root
	if root == null:
		root = self if _has_own_geometry() else get_parent() as Node3D
	if root == null:
		return result
	var candidates: Array[Node] = root.find_children("*", "GeometryInstance3D", true, false)
	candidates.append(root)
	for node: Node in candidates:
		# Child CSG shapes are merged into their root, so only the root shape can be tinted.
		if node is CSGShape3D and not (node as CSGShape3D).is_root_shape():
			continue
		# Progress rings, labels and steam shouldn't glow.
		if node is Label3D or node is ProgressRing or node is CPUParticles3D:
			continue
		if node is GeometryInstance3D:
			result.append(node as GeometryInstance3D)
	return result


func _has_own_geometry() -> bool:
	return not find_children("*", "GeometryInstance3D", true, false).is_empty()


static func _get_highlight_material() -> ShaderMaterial:
	if _highlight_material == null:
		_highlight_material = ShaderMaterial.new()
		_highlight_material.shader = HIGHLIGHT_SHADER
	return _highlight_material
