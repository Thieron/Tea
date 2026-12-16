extends Node3D
## Chalkboard menu on the wall. Lists everything on the menu (teas, then coffee, then food)
## with prices, and updates when you unlock something or buy the equipment it needs.
## The season's specials go at the top, marked with a *.

## Lines that fit on the board; past this, the rest are summed up as "...and N more".
@export var max_lines: int = 14

@onready var _items: Label3D = $Items


func _ready() -> void:
	GameManager.recipe_unlocked.connect(_on_recipe_unlocked)
	GameManager.upgrade_acquired.connect(_on_upgrade_acquired)
	GameManager.state_reloaded.connect(_refresh)
	GameManager.seasonal_menu_changed.connect(_refresh)
	_refresh()


func _on_recipe_unlocked(_recipe: MenuItem) -> void:
	_refresh()


func _on_upgrade_acquired(_upgrade_id: StringName) -> void:
	_refresh()


func _refresh() -> void:
	var lines := PackedStringArray()
	var hidden := 0
	var specials: Array[MenuItem] = []
	for recipe: MenuItem in GameManager.get_available_recipes():
		if recipe.is_seasonal():
			specials.append(recipe)
	for recipe: MenuItem in specials:
		lines.append("* %s   $%d" % [recipe.display_name, recipe.base_price])
	for category: int in [MenuItem.Category.TEA, MenuItem.Category.COFFEE, MenuItem.Category.FOOD]:
		var recipes: Array[MenuItem] = []
		for recipe: MenuItem in GameManager.get_available_recipes(category):
			if not recipe.is_seasonal():
				recipes.append(recipe)
		if recipes.is_empty():
			continue
		if not lines.is_empty():
			lines.append("")
		for recipe: MenuItem in recipes:
			if lines.size() >= max_lines:
				hidden += 1
				continue
			lines.append("%s   $%d" % [recipe.display_name, recipe.base_price])
	if hidden > 0:
		lines.append("...and %d more" % hidden)
	if not specials.is_empty():
		lines.append("* %s special" % ShopClock.get_season_name())
	_items.text = "\n".join(lines)
