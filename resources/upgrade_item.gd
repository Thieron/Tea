class_name UpgradeItem
extends Resource
## Something to buy with cash at the shop computer.
##
## To add one: FileSystem dock > right-click "data/upgrades/" > Create New > Resource > UpgradeItem,
## fill it in, save. GameManager finds every UpgradeItem in that folder automatically.
##
## Four kinds:
##  - SUPPLIES: a restock pack (e.g. 20 cups). Can be bought again and again.
##  - EQUIPMENT: bought once, for cash and (for machines that add to the menu) XP. Everything that
##    comes with it works straight away: menu items marked unlocked_by_default with this as their
##    required_upgrade_id, and add-ins whose required_upgrade_id is this (with starter stock).
##  - DECORATION: bought once. Any node in the shop with owned_decoration.gd and the same
##    upgrade_id appears when it's bought, so you can tag your own models as decorations.
##  - SEATING: tables and lounges. Their CustomerSeat markers are used once bought.

enum Category { SUPPLIES, EQUIPMENT, DECORATION, SEATING }

@export_group("Identity")
## Unique, permanent id used in save files (e.g. "fast_kettle"). Don't rename it once players have saves.
@export var id: StringName = &""
@export var display_name: String = "New Item"
@export_multiline var description: String = ""
@export var category: Category = Category.EQUIPMENT
@export_range(0, 100000) var price: int = 50
## XP spent as well as cash (0 = cash only). Used for equipment that adds things to the menu.
@export_range(0, 10000, 5) var xp_cost: int = 0
## Optional picture for the shop list. Without one, a colour chip is shown.
@export var icon: Texture2D
@export var swatch_color: Color = Color("d4973f")
## Lower numbers appear first within their category.
@export var sort_order: int = 0
## Seasonal decorations only come out in their season (buy them any time).
@export_enum("All year:-1", "Spring:0", "Summer:1", "Autumn:2", "Winter:3") var season: int = -1

@export_group("Supplies")
## Inventory item a SUPPLIES pack adds (cups, milk, coffee_beans...).
@export var stock_item_id: StringName = &""
@export_range(1, 1000) var stock_amount: int = 10

@export_group("Equipment")
## Free stock that comes with it: item id -> amount, e.g. {&"coffee_beans": 20} with the Coffee Maker.
@export var bonus_items: Dictionary = {}

@export_group("Requirements")
## Another upgrade that must be owned before this one can be bought. Leave empty if none.
## For SUPPLIES, the restock is only listed once that upgrade is owned.
@export var requires_upgrade_id: StringName = &""


func is_repeatable() -> bool:
	return category == Category.SUPPLIES


static func category_name(value: Category) -> String:
	match value:
		Category.SUPPLIES:
			return "Supplies"
		Category.EQUIPMENT:
			return "Equipment"
		Category.SEATING:
			return "Seating"
	return "Decorations"


## Lists setup mistakes. GameManager prints these as warnings when it loads the catalog.
func get_problems() -> PackedStringArray:
	var problems := PackedStringArray()
	if id == &"":
		problems.append("id is empty, so it can't be bought or saved.")
	if category == Category.SUPPLIES and stock_item_id == &"":
		problems.append("a SUPPLIES item needs a stock_item_id (cups, milk, coffee_beans...).")
	if requires_upgrade_id == id and id != &"":
		problems.append("it requires itself.")
	return problems
