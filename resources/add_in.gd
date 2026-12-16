class_name AddIn
extends Resource
## Something that goes into a drink: milk, plant milks, honey, sugar, syrups, chocolate.
## Each one is an inventory item (its id) restocked at the computer, and some are unlocked
## with XP in the catalog. GameManager loads every AddIn in data/addins/.
##
## The flag ties it to MenuItem's add-in flags, which are fixed in code (MenuItem.EXTRA_*).

## Untick to take it out of the game: customers never ask for it, its restock leaves the
## computer and its stock disappears from saves. (Honey and sugar are switched off.)
@export var enabled: bool = true
@export var id: StringName = &""
@export var display_name: String = "Add-in"
@export_multiline var description: String = ""
## Which MenuItem.EXTRA_* flag this is.
@export_enum("Milk:1", "Honey:2", "Sugar:4", "Vanilla:8", "Caramel:16", "Chocolate:32", "Oat Milk:64",
	"Almond Milk:128", "Coconut Milk:256") var flag: int = 1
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
