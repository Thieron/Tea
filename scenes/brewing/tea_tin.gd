class_name TeaTin
extends Holdable
## A tin of one tea. The back shelf creates one for every unlocked tea.
## Carry it to the teapot and use the teapot to scoop leaves (or hold the teapot and use the tin).
## Holding an empty take-home tea bag, use the tin to fill the bag with this tea.

var recipe: TeaRecipe = null

@onready var _visual: Node3D = $Visual
@onready var _body: MeshInstance3D = $Visual/Body
@onready var _label_band: MeshInstance3D = $Visual/LabelBand
@onready var _lid: MeshInstance3D = $Visual/Lid


func _ready() -> void:
	super._ready()
	_build_visual()


func setup(new_recipe: TeaRecipe) -> void:
	recipe = new_recipe
	item_name = "%s tin" % new_recipe.display_name
	if is_node_ready():
		_build_visual()


func get_prompt(player: Player) -> String:
	var teapot := player.held_item as Teapot
	if teapot and recipe:
		return teapot.scoop_prompt_for(self)
	var bag := player.held_item as RetailGood
	if bag and bag.is_empty_bag() and recipe:
		return "Fill the bag with %s" % RetailItem.leaf_name(recipe)
	return super.get_prompt(player)


func can_interact(player: Player) -> bool:
	var teapot := player.held_item as Teapot
	if teapot:
		return is_focusable(player) and teapot.can_scoop(self)
	var bag := player.held_item as RetailGood
	if bag and bag.is_empty_bag():
		return is_focusable(player) and recipe != null
	return super.can_interact(player)


func _on_interact(player: Player) -> void:
	var teapot := player.held_item as Teapot
	if teapot:
		teapot.scoop(self)
		return
	var bag := player.held_item as RetailGood
	if bag and bag.is_empty_bag():
		bag.fill_with(self)
		return
	super._on_interact(player)


func get_save_data() -> Dictionary:
	return {"recipe": String(recipe.id) if recipe else ""}


func _build_visual() -> void:
	if recipe == null:
		return
	if recipe.tin_scene:
		# A real model was assigned in the TeaRecipe: use it instead of the placeholder tin.
		for placeholder: Node in [_body, _label_band, _lid]:
			(placeholder as Node3D).visible = false
		var custom := recipe.tin_scene.instantiate()
		_visual.add_child(custom)
		return
	_body.material_override = _material(recipe.tin_color, 0.35)
	_label_band.material_override = _material(Color("f1ece2"), 0.0)
	_lid.material_override = _material(recipe.tin_color.darkened(0.35), 0.5)


static func _material(color: Color, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.45
	return material
