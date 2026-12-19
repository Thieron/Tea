extends Node3D
## Chalkboard menu on the wall. Lists everything on the menu (teas, then coffee, then food)
## with prices, and updates when you unlock something or buy the equipment it needs.
## The season's specials go at the top, marked with a *. Under the chalk line: what add-ons cost
## (MenuItem.ICED_PRICE and ADD_ON_PRICE), listing only the add-ins you can actually make.

## Lines that fit on the board; past this, the rest are summed up as "...and N more".
@export var max_lines: int = 12

@onready var _items: Label3D = $Items
@onready var _add_ons: Label3D = get_node_or_null("AddOns") as Label3D


func _ready() -> void:
	GameManager.recipe_unlocked.connect(_on_recipe_unlocked)
	GameManager.addin_unlocked.connect(_on_addin_unlocked)
	GameManager.upgrade_acquired.connect(_on_upgrade_acquired)
	GameManager.state_reloaded.connect(_refresh)
	GameManager.seasonal_menu_changed.connect(_refresh)
	_refresh()


func _on_recipe_unlocked(_recipe: MenuItem) -> void:
	_refresh()


func _on_addin_unlocked(_addin: AddIn) -> void:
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
	_refresh_add_ons()


## e.g. "Add-ons:  Iced +1  ·  Plant milk +1  ·  Syrup +1 a pump  ·  Milk, sugar & honey free" (in dollars).
func _refresh_add_ons() -> void:
	if _add_ons == null:
		return
	var plant_milk := false
	var syrup := false
	var chocolate := false
	for addin: AddIn in GameManager.all_addins:
		if not GameManager.is_addin_available(addin):
			continue
		if addin.flag == MenuItem.EXTRA_CHOCOLATE:
			chocolate = true
		elif MenuItem.is_milk(addin.flag):
			plant_milk = plant_milk or addin.flag != MenuItem.EXTRA_MILK
		elif (MenuItem.FREE_EXTRAS_MASK & addin.flag) == 0:
			syrup = true
	var parts := PackedStringArray(["Iced +$%d" % MenuItem.ICED_PRICE])
	if plant_milk:
		parts.append("Plant milk +$%d" % MenuItem.ADD_ON_PRICE)
	if syrup:
		parts.append("Syrup +$%d a pump" % MenuItem.ADD_ON_PRICE)
	if chocolate:
		parts.append("Chocolate +$%d" % MenuItem.ADD_ON_PRICE)
	parts.append("Milk, sugar & honey free")
	_add_ons.text = "Add-ons:  " + "  ·  ".join(parts)
