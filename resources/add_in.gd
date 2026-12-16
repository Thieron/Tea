class_name AddIn
extends Resource
## Something that goes into a drink: milk, plant milks, honey, sugar, syrups, chocolate.
## Honey and sugar are sweeteners: a drink takes one or the other, never both.
## Seasonal syrups (season set) are only around in their season, and come with the Syrup Station:
## a fresh batch (starter_stock) arrives at the start of each of their seasons.
## Each one is an inventory item (its id) restocked at the computer, and some are unlocked
## with XP in the catalog. GameManager loads every AddIn in data/addins/.
##
## The flag ties it to MenuItem's add-in flags, which are fixed in code (MenuItem.EXTRA_*).

## Untick to take it out of the game: customers never ask for it, its restock leaves the
## computer and its stock disappears from saves.
@export var enabled: bool = true
@export var id: StringName = &""
@export var display_name: String = "Add-in"
@export_multiline var description: String = ""
## Which MenuItem.EXTRA_* flag this is.
@export_enum("Milk:1", "Honey:2", "Sugar:4", "Vanilla:8", "Caramel:16", "Chocolate:32", "Oat Milk:64",
	"Almond Milk:128", "Coconut Milk:256", "Lavender:512", "Strawberry:1024", "Pumpkin Spice:2048",
	"Gingerbread:4096") var flag: int = 1
## Only around in this season.
@export_enum("All year:-1", "Spring:0", "Summer:1", "Autumn:2", "Winter:3") var season: int = -1
## Colour of its jar, carton or bottle.
@export var color: Color = Color("f6f1e7")
@export var sort_order: int = 0
## Available without spending XP (once required_upgrade_id is owned, if set).
@export var unlocked_by_default: bool = false
@export_range(0, 10000, 5) var xp_cost: int = 50
## Equipment needed first, e.g. "fridge" for plant milks.
@export var required_upgrade_id: StringName = &""
## Stock you get the moment you unlock it, so you can use it right away.
@export_range(0, 100) var starter_stock: int = 6


func is_milk() -> bool:
	return MenuItem.is_milk(flag)


func is_sweetener() -> bool:
	return MenuItem.is_sweetener(flag)
