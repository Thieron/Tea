class_name FoodSource
extends Interactable
## A tray of one food, in the fridge (ready to serve) or on the pantry shelf (to cook).
## Hold an empty plate and use it to put one on the plate. Each one uses an ingredient from
## the inventory (desserts, dough, bread), restocked at the shop computer.
## FoodShelf creates one for every food on the menu.

var recipe: FoodRecipe = null

var _main_material := FoodModels.make_material(Color.WHITE)
var _accent_material := FoodModels.make_material(Color.WHITE, 0.6)

@onready var _sample: Node3D = $Sample
@onready var _tag: Label3D = $NameTag


func setup(new_recipe: FoodRecipe) -> void:
	recipe = new_recipe
	if is_node_ready():
		_build()


func _ready() -> void:
	super._ready()
	_build()


func _build() -> void:
	if recipe == null:
		return
	for child: Node in _sample.get_children():
		child.queue_free()
	# Food waiting to be cooked shows raw; fridge food shows ready.
	_main_material.albedo_color = recipe.raw_color if recipe.needs_cooking() else recipe.food_color
	_accent_material.albedo_color = recipe.accent_color
	FoodModels.build(_sample, recipe.shape, _main_material, _accent_material)
	_tag.text = recipe.display_name


func _count() -> int:
	return GameManager.get_item_count(recipe.ingredient_item_id) if recipe else 0


func get_prompt(player: Player) -> String:
	if recipe == null:
		return ""
	var stock_name: String = GameManager.item_display_name(recipe.ingredient_item_id)
	var count := _count()
	var plate := player.held_item as Plate
	if plate == null:
		return "%s (%s: %d left). Hold a plate to take one" % [recipe.display_name, stock_name, count]
	if plate.food != null:
		return "This plate already has food on it"
	if count <= 0:
		return "Out of %s. Restock at the shop computer" % stock_name
	var verb := "Put a %s on the plate" % recipe.display_name.to_lower()
	return "%s (%s: %d left)" % [verb, stock_name, count]


func can_interact(player: Player) -> bool:
	var plate := player.held_item as Plate
	return is_focusable(player) and recipe != null and plate != null and plate.food == null and _count() > 0


func _on_interact(player: Player) -> void:
	var plate := player.held_item as Plate
	if plate == null or recipe == null or not GameManager.try_consume_item(recipe.ingredient_item_id):
		return
	plate.put_food(recipe)
	Audio.play(&"place", self, -4.0)
