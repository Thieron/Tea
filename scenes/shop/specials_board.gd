extends Node3D
## The chalkboard sign out front. It lists this season's specials that are on the menu right now
## (and the seasonal syrup), in the season's colour. Updates by itself when the season changes
## or you buy the equipment a special needs.

@onready var _title: Label3D = $Front/Title
@onready var _items: Label3D = $Front/Items


func _ready() -> void:
	ShopClock.season_changed.connect(_on_season_changed)
	GameManager.seasonal_menu_changed.connect(_refresh)
	GameManager.recipe_unlocked.connect(_on_recipe_unlocked)
	GameManager.upgrade_acquired.connect(_on_upgrade_acquired)
	GameManager.state_reloaded.connect(_refresh)
	_refresh()


func _on_season_changed(_season: int) -> void:
	_refresh()


func _on_recipe_unlocked(_recipe: MenuItem) -> void:
	_refresh()


func _on_upgrade_acquired(_upgrade_id: StringName) -> void:
	_refresh()


func _refresh() -> void:
	var season: int = ShopClock.get_season()
	_title.text = "%s Specials" % Seasons.season_name(season)
	_title.modulate = Seasons.season_color(season).lightened(0.25)
	var lines := PackedStringArray()
	for recipe: MenuItem in GameManager.get_seasonal_recipes(season):
		if GameManager.is_recipe_available(recipe):
			lines.append("%s  $%d" % [recipe.display_name, recipe.base_price])
	for addin: AddIn in GameManager.get_seasonal_addins(season):
		if GameManager.is_addin_available(addin):
			lines.append("+ %s syrup  $%d" % [addin.display_name.to_lower(), MenuItem.ADD_ON_PRICE])
	if lines.is_empty():
		lines.append("Seasonal treats\ncoming soon!")
	_items.text = "\n".join(lines)
