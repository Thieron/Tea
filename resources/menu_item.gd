class_name MenuItem
extends Resource
## Anything a customer can order: a tea, a coffee drink or something to eat.
## TeaRecipe, CoffeeRecipe and FoodRecipe extend this with how each one is made.
##
## GameManager loads every MenuItem in data/teas/, data/coffee/ and data/food/ automatically.
## A customer's order is a MenuItem plus (for drinks) a temperature and add-ins, e.g.
## "Iced Latte with Oat Milk and Vanilla".

enum Temperature { HOT, ICED }
## RETAIL: take-home goods from the Accessory Shelf (RetailItem). Never on the menu board.
enum Category { TEA, COFFEE, FOOD, RETAIL }

# Add-ins are bit flags. Milk, sweeteners, syrups and chocolate can be ticked on a recipe
# (required / optional); the three plant milks are never ticked: they stand in for "Milk" when a
# customer prefers one. The four seasonal syrups are only around in their season.
# Honey and sugar are both sweeteners: a drink gets one or the other, never both.
const EXTRA_MILK: int = 1 << 0
const EXTRA_HONEY: int = 1 << 1
const EXTRA_SUGAR: int = 1 << 2
const EXTRA_VANILLA: int = 1 << 3
const EXTRA_CARAMEL: int = 1 << 4
const EXTRA_CHOCOLATE: int = 1 << 5
const EXTRA_OAT_MILK: int = 1 << 6
const EXTRA_ALMOND_MILK: int = 1 << 7
const EXTRA_COCONUT_MILK: int = 1 << 8
const EXTRA_LAVENDER: int = 1 << 9
const EXTRA_STRAWBERRY: int = 1 << 10
const EXTRA_PUMPKIN_SPICE: int = 1 << 11
const EXTRA_GINGERBREAD: int = 1 << 12
const ALL_EXTRAS := [EXTRA_MILK, EXTRA_OAT_MILK, EXTRA_ALMOND_MILK, EXTRA_COCONUT_MILK, EXTRA_HONEY,
	EXTRA_SUGAR, EXTRA_VANILLA, EXTRA_CARAMEL, EXTRA_LAVENDER, EXTRA_STRAWBERRY, EXTRA_PUMPKIN_SPICE,
	EXTRA_GINGERBREAD, EXTRA_CHOCOLATE]
const MILK_TYPES := [EXTRA_MILK, EXTRA_OAT_MILK, EXTRA_ALMOND_MILK, EXTRA_COCONUT_MILK]
const ANY_MILK_MASK: int = EXTRA_MILK | EXTRA_OAT_MILK | EXTRA_ALMOND_MILK | EXTRA_COCONUT_MILK
## Only one of these per drink.
const SWEETENERS := [EXTRA_HONEY, EXTRA_SUGAR]
const SWEETENER_MASK: int = EXTRA_HONEY | EXTRA_SUGAR
const ALL_EXTRAS_MASK: int = (1 << 13) - 1
## How often a customer who wants milk picks plain milk when plant milks are available.
const PLAIN_MILK_CHANCE: float = 0.55

# Prices on top of the base price (the menu board's add-ons line shows these).
## Milk, sugar and honey are free, like in a real café.
const FREE_EXTRAS_MASK: int = EXTRA_MILK | EXTRA_HONEY | EXTRA_SUGAR
## Each paid add-in: a plant milk, a pump of syrup, or chocolate the drink doesn't come with.
const ADD_ON_PRICE: int = 1
## Iced instead of hot. Iced-only drinks (Peach Iced Tea) have the ice in their price.
const ICED_PRICE: int = 1

const _TEMPERATURE_HOT_FLAG: int = 1 << Temperature.HOT


@export_group("Identity")
## Unique, permanent id used in save files (e.g. "earl_grey"). Don't rename it once players have saves.
@export var id: StringName = &""
## Name shown on the menu and in speech bubbles, e.g. "Matcha Latte".
@export var display_name: String = "New Item"
@export_multiline var description: String = ""
## Small picture for the catalog. Optional while prototyping.
@export var icon: Texture2D
## Lower numbers appear first on shelves and in the catalog.
@export var sort_order: int = 0

@export_group("Unlock")
## On the menu from the start, with no XP needed. If required_upgrade_id is set too, it joins
## the menu as soon as that equipment is bought (e.g. House Coffee with the Coffee Maker).
@export var unlocked_by_default: bool = false
## XP spent in the catalog to unlock it.
@export_range(0, 10000, 5) var xp_cost: int = 50
## Seasonal specials are only on the menu in their season (and customers love them then).
@export_enum("All year:-1", "Spring:0", "Summer:1", "Autumn:2", "Winter:3") var season: int = -1
## Equipment needed first, e.g. "espresso_machine". Leave empty if none.
@export var required_upgrade_id: StringName = &""

@export_group("Serving")
## Which temperatures customers may ask for (food ignores this).
@export_flags("Hot", "Iced") var allowed_temperatures: int = _TEMPERATURE_HOT_FLAG
## Add-ins that are always part of it (a latte always has milk). Not mentioned in the order text.
@export_flags("Milk:1", "Honey:2", "Sugar:4", "Vanilla:8", "Caramel:16", "Chocolate:32", "Lavender:512",
	"Strawberry:1024", "Pumpkin Spice:2048", "Gingerbread:4096") var required_extras: int = 0
## Add-ins a customer *might* ask for on top ("...with Honey").
@export_flags("Milk:1", "Honey:2", "Sugar:4", "Vanilla:8", "Caramel:16", "Chocolate:32", "Lavender:512",
	"Strawberry:1024", "Pumpkin Spice:2048", "Gingerbread:4096") var optional_extras: int = 0
## Chance, per optional add-in, that a customer asks for it.
@export_range(0.0, 1.0, 0.05) var optional_extra_chance: float = 0.35
## How often customers pick this compared with others (1 = normal, 2 = twice as often).
@export_range(0.1, 10.0, 0.1) var popularity: float = 1.0

@export_group("Rewards")
## The menu price, always paid no matter how it was made. Iced and paid add-ins cost extra
## (ICED_PRICE and ADD_ON_PRICE above), then the tip goes on top.
@export_range(0, 1000) var base_price: int = 5
## Tip for a perfect one. Shrinks (never to zero) when over-steeped or over-cooked.
@export_range(0, 1000) var max_tip: int = 3
## Share of the tip still paid at worst. Cozy rule: never 0.
@export_range(0.0, 1.0, 0.05) var min_tip_multiplier: float = 0.4
@export_range(0, 1000) var xp_reward: int = 10


# --- Overridden by TeaRecipe / CoffeeRecipe / FoodRecipe ----------------------

func get_category() -> Category:
	return Category.TEA


## Colour for catalog chips and the menu board.
func get_color() -> Color:
	return Color("a6d3d8")


## Is this cup or plate the thing that was ordered (ignoring add-ins, which only trim the tip)?
func matches_item(_item: Holdable, _temperature: Temperature) -> bool:
	return false


func is_drink() -> bool:
	var category := get_category()
	return category == Category.TEA or category == Category.COFFEE


func is_seasonal() -> bool:
	return season >= 0


static func category_name(category: Category) -> String:
	match category:
		Category.COFFEE:
			return "Coffee & Cocoa"
		Category.FOOD:
			return "Food"
		Category.RETAIL:
			return "Take-home"
	return "Teas"


# --- Temperature ------------------------------------------------------------

func allows_temperature(temperature: Temperature) -> bool:
	return (allowed_temperatures & (1 << temperature)) != 0


## Picks a temperature for an order. The ice maker never runs out, so ice is always available.
## iced_chance: how likely "iced" is when it can be either (more in summer, less in winter).
func roll_temperature(rng: RandomNumberGenerator, ice_available: bool = true, iced_chance: float = 0.5) -> Temperature:
	var can_hot := allows_temperature(Temperature.HOT)
	var can_iced := allows_temperature(Temperature.ICED) and ice_available
	if can_hot and can_iced:
		return Temperature.ICED if rng.randf() < iced_chance else Temperature.HOT
	return Temperature.ICED if can_iced else Temperature.HOT


# --- Add-ins ----------------------------------------------------------------

## Builds the add-ins for an order: every required one, plus a random pick of the optional
## ones that are available (unlocked and in stock, see GameManager.get_available_extras_mask()).
## When milk is part of it, the customer may prefer an available plant milk.
func roll_extras(rng: RandomNumberGenerator, available_mask: int = ALL_EXTRAS_MASK) -> int:
	var extras := required_extras
	for flag: int in ALL_EXTRAS:
		if (optional_extras & flag) != 0 and (available_mask & flag) != 0 and rng.randf() < optional_extra_chance:
			extras |= flag
	if (extras & EXTRA_MILK) != 0:
		extras = (extras & ~ANY_MILK_MASK) | pick_milk(rng, available_mask)
	# One sweetener per drink: honey or sugar, never both.
	if (extras & SWEETENER_MASK) == SWEETENER_MASK:
		extras &= ~(EXTRA_HONEY if rng.randf() < 0.5 else EXTRA_SUGAR)
	return extras


## Plain milk most of the time, otherwise one of the available plant milks.
static func pick_milk(rng: RandomNumberGenerator, available_mask: int) -> int:
	var plant_milks: Array[int] = []
	for flag: int in MILK_TYPES:
		if flag != EXTRA_MILK and (available_mask & flag) != 0:
			plant_milks.append(flag)
	var plain_ok := (available_mask & EXTRA_MILK) != 0
	if plant_milks.is_empty() or (plain_ok and rng.randf() < PLAIN_MILK_CHANCE):
		return EXTRA_MILK
	return plant_milks[rng.randi_range(0, plant_milks.size() - 1)]


## True if the shop has what this always needs (any kind of milk counts for "Milk").
func can_be_made_with(available_mask: int, ice_available: bool = true) -> bool:
	var needed := required_extras
	if (needed & EXTRA_MILK) != 0:
		if (available_mask & ANY_MILK_MASK) == 0:
			return false
		needed &= ~EXTRA_MILK
	if (needed & available_mask) != needed:
		return false
	return allows_temperature(Temperature.HOT) or ice_available


func needs_upgrade() -> bool:
	return required_upgrade_id != &""


static func is_milk(flag: int) -> bool:
	return (ANY_MILK_MASK & flag) != 0


static func is_sweetener(flag: int) -> bool:
	return (SWEETENER_MASK & flag) != 0


## The sweetener flag in a set of add-ins (0 if none).
static func sweetener_in(extras: int) -> int:
	for flag: int in SWEETENERS:
		if (extras & flag) != 0:
			return flag
	return 0


## The milk flag in a set of add-ins (0 if none).
static func milk_in(extras: int) -> int:
	for flag: int in MILK_TYPES:
		if (extras & flag) != 0:
			return flag
	return 0


static func extra_to_item_id(flag: int) -> StringName:
	match flag:
		EXTRA_MILK:
			return &"milk"
		EXTRA_HONEY:
			return &"honey"
		EXTRA_SUGAR:
			return &"sugar"
		EXTRA_VANILLA:
			return &"vanilla_syrup"
		EXTRA_CARAMEL:
			return &"caramel_syrup"
		EXTRA_CHOCOLATE:
			return &"cocoa"
		EXTRA_OAT_MILK:
			return &"oat_milk"
		EXTRA_ALMOND_MILK:
			return &"almond_milk"
		EXTRA_COCONUT_MILK:
			return &"coconut_milk"
		EXTRA_LAVENDER:
			return &"lavender_syrup"
		EXTRA_STRAWBERRY:
			return &"strawberry_syrup"
		EXTRA_PUMPKIN_SPICE:
			return &"pumpkin_spice_syrup"
		EXTRA_GINGERBREAD:
			return &"gingerbread_syrup"
	return &""


static func extra_display_name(flag: int) -> String:
	match flag:
		EXTRA_MILK:
			return "Milk"
		EXTRA_HONEY:
			return "Honey"
		EXTRA_SUGAR:
			return "Sugar"
		EXTRA_VANILLA:
			return "Vanilla"
		EXTRA_CARAMEL:
			return "Caramel"
		EXTRA_CHOCOLATE:
			return "Chocolate"
		EXTRA_OAT_MILK:
			return "Oat Milk"
		EXTRA_ALMOND_MILK:
			return "Almond Milk"
		EXTRA_COCONUT_MILK:
			return "Coconut Milk"
		EXTRA_LAVENDER:
			return "Lavender"
		EXTRA_STRAWBERRY:
			return "Strawberry"
		EXTRA_PUMPKIN_SPICE:
			return "Pumpkin Spice"
		EXTRA_GINGERBREAD:
			return "Gingerbread"
	return "?"


# --- Order text -------------------------------------------------------------

## Short menu description, e.g. "Hot or iced · always with milk · may ask for vanilla or caramel".
func get_serving_summary() -> String:
	var parts := PackedStringArray()
	var can_hot := allows_temperature(Temperature.HOT)
	var can_iced := allows_temperature(Temperature.ICED)
	if can_hot and can_iced:
		parts.append("Hot or iced")
	else:
		parts.append("Iced" if can_iced else "Hot")
	# Only mention add-ins that are in the game and in season.
	var in_game: int = GameManager.get_enabled_extras_mask() & GameManager.get_in_season_extras_mask()
	var always := _extra_names(required_extras & in_game)
	if not always.is_empty():
		parts.append("always with " + join_with_and(always).to_lower())
	var maybe := _extra_names(optional_extras & in_game)
	if not maybe.is_empty():
		parts.append("may ask for " + join_with_and(maybe).to_lower().replace(" and ", " or "))
	return "  ·  ".join(parts)


static func _extra_names(mask: int) -> PackedStringArray:
	var names := PackedStringArray()
	for flag: int in ALL_EXTRAS:
		if (mask & flag) != 0:
			names.append(extra_display_name(flag))
	return names


## Text for a speech bubble, e.g. "Iced Matcha Latte with Oat Milk and Honey".
## Required add-ins aren't mentioned, except a plant milk standing in for plain milk.
func get_order_name(temperature: Temperature, extras: int) -> String:
	var prefix := "Iced " if temperature == Temperature.ICED else "Hot "
	var added := PackedStringArray()
	for flag: int in ALL_EXTRAS:
		if (extras & flag) == 0:
			continue
		if (required_extras & flag) != 0:
			continue  # Always part of it.
		added.append(extra_display_name(flag))
	var text := prefix + display_name
	if not added.is_empty():
		text += " with " + join_with_and(added)
	return text


static func join_with_and(words: PackedStringArray) -> String:
	if words.size() <= 1:
		return "".join(words)
	var head := words.slice(0, words.size() - 1)
	return ", ".join(head) + " and " + words[words.size() - 1]


# --- Payout -----------------------------------------------------------------

## Does iced cost extra on this drink? Not for food, and not when it only comes iced.
func charges_for_ice() -> bool:
	return is_drink() and allows_temperature(Temperature.HOT) and allows_temperature(Temperature.ICED)


## What one add-in adds to the price: nothing for milk, sugar, honey or anything the drink always
## comes with (a lavender latte's lavender), ADD_ON_PRICE for the rest. A plant milk in a latte
## is a paid swap.
func add_on_price(flag: int) -> int:
	if (required_extras & flag) != 0 or (FREE_EXTRAS_MASK & flag) != 0:
		return 0
	return ADD_ON_PRICE


## The price of an order before the tip: base price + iced + paid add-ins.
## e.g. Iced Earl Grey with Oat Milk and Honey = $5 + $1 + $1 + $0 = $7.
func get_price(temperature: Temperature, extras: int) -> int:
	var price := base_price
	if temperature == Temperature.ICED and charges_for_ice():
		price += ICED_PRICE
	for flag: int in ALL_EXTRAS:
		if (extras & flag) != 0:
			price += add_on_price(flag)
	return price


## The tip for how well it was made (tip_multiplier 1.0 = perfect).
func get_tip(tip_multiplier: float) -> int:
	return roundi(max_tip * clampf(tip_multiplier, 0.0, 1.0))


## Total cash for a served order: the price + the tip.
func get_payout(temperature: Temperature, extras: int, tip_multiplier: float) -> int:
	return get_price(temperature, extras) + get_tip(tip_multiplier)


# --- Validation -------------------------------------------------------------

## Lists setup mistakes. GameManager prints these as warnings when it loads the menu.
func get_problems() -> PackedStringArray:
	var problems := PackedStringArray()
	if id == &"":
		problems.append("id is empty, so it can't be saved or unlocked.")
	if allowed_temperatures == 0:
		problems.append("no temperature is allowed (tick Hot and/or Iced).")
	if (required_extras & optional_extras) != 0:
		problems.append("an add-in is ticked as both required and optional.")
	if (required_extras & SWEETENER_MASK) == SWEETENER_MASK:
		problems.append("both honey and sugar are required, but a drink only takes one sweetener.")
	return problems
