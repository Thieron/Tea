extends Node
## Global game state: Cash, XP, inventory, the menu (teas, coffee, food), add-ins, owned
## upgrades, the barista's look, the shop's name, and the three save slots.
##
## Registered as the Autoload "GameManager" (Project > Project Settings > Globals > Autoload),
## so any script can call GameManager.add_cash(5) or connect to GameManager.cash_changed.
##
## Rule of thumb: other scripts *read* the variables below, but *change* them only through
## the methods, so the right signals fire and the game autosaves.
##
## No class_name on purpose: a class_name matching the Autoload name causes a conflict error.

# --- Signals ----------------------------------------------------------------

signal cash_changed(new_total: int, delta: int)
signal xp_changed(new_total: int, delta: int)
signal inventory_changed(item_id: StringName, new_amount: int)
## An item just hit zero. Handy for a gentle "Out of milk!" toast.
signal item_ran_out(item_id: StringName)
## A tea, coffee or food was unlocked in the catalog.
signal recipe_unlocked(recipe: MenuItem)
## An add-in (plant milk, syrup...) was unlocked in the catalog.
signal addin_unlocked(addin: AddIn)
signal upgrade_acquired(upgrade_id: StringName)
## The season changed: seasonal teas, coffees, desserts and syrups come and go. Shelves and
## the menu board listen to this.
signal seasonal_menu_changed
## A season's syrup arrived (once per season, once you own its equipment).
signal seasonal_stock_arrived(addin: AddIn, amount: int)
signal order_served(recipe: MenuItem, cash_earned: int, xp_earned: int)
## The no-fail-state safety net gave the player free essentials.
signal cozy_gift_received(item_id: StringName, amount: int)
## Fired after a slot is loaded or a new game starts. Shelves and UI should rebuild from scratch.
signal state_reloaded
## The player saved a new look in the Character Creator.
signal appearance_changed(appearance: CharacterAppearance)
## Fired right before the save file is written, so other systems (like ShopClock) can store
## their latest state with set_section().
signal about_to_save

# --- Tuning -----------------------------------------------------------------

const SAVE_DIR := "user://saves/"
const SLOT_COUNT: int = 3
## The look used to start the next new game (your last barista).
const CHARACTER_SAVE_PATH := "user://character.json"
## Single save file from before save slots existed. Moved into slot 1 automatically.
const LEGACY_SAVE_PATH := "user://savegame.json"
const SAVE_VERSION: int = 2
const MENU_DIRS := ["res://data/teas/", "res://data/coffee/", "res://data/food/"]
const ADDIN_DIR := "res://data/addins/"
const UPGRADE_DIR := "res://data/upgrades/"
const DEFAULT_SHOP_NAME := "Cozy Tea Shop"
const MAX_SHOP_NAME_LENGTH: int = 24
const COFFEE_BEANS := &"coffee_beans"
## Bought at the computer: every served order leaves an extra $1.
const TIP_JAR_UPGRADE := &"tip_jar"
const TIP_JAR_BONUS: int = 1
## Customers tip this much more during a rush (it's folded into the tip; rushes aren't announced).
const RUSH_BONUS: int = 2

const STARTING_CASH: int = 50
## The counter bell is a tutorial: this many practice orders per game, then it's real customers.
const TUTORIAL_PRACTICE_ORDERS: int = 2
const STARTING_XP: int = 0
const STARTING_INVENTORY := {
	&"cups": 20,
	&"milk": 10,
	&"sugar": 10,
	&"honey": 10,
}

## Cozy promise: the shop can never get stuck. If one of these runs out while cash is below
## GIFT_WHEN_CASH_BELOW, a friendly neighbour drops some off for free.
const ESSENTIAL_GIFTS := {
	&"cups": 6,
}
const GIFT_WHEN_CASH_BELOW: int = 20

# --- State (read freely, change through methods) ----------------------------

## 1..SLOT_COUNT while a game is loaded, 0 on the title screen before one is picked.
var current_slot: int = 0
var shop_name: String = DEFAULT_SHOP_NAME
var cash: int = STARTING_CASH
## Spendable XP (the catalog currency).
var xp: int = STARTING_XP
## Every XP ever earned, never goes down.
var lifetime_xp: int = 0
var drinks_served: int = 0
## Practice orders rung on the counter bell. It's a tutorial: only TUTORIAL_PRACTICE_ORDERS per game.
var practice_orders_rung: int = 0
var inventory: Dictionary[StringName, int] = {}
## Used as sets: the keys matter, the values are always true.
var unlocked_recipe_ids: Dictionary[StringName, bool] = {}
var unlocked_addin_ids: Dictionary[StringName, bool] = {}
var owned_upgrade_ids: Dictionary[StringName, bool] = {}

## Every MenuItem (teas, coffee, food), sorted by category then sort_order.
var all_recipes: Array[MenuItem] = []
## Every AddIn, sorted.
var all_addins: Array[AddIn] = []
## Every UpgradeItem found in UPGRADE_DIR (supplies, equipment, decorations), sorted.
var all_upgrades: Array[UpgradeItem] = []
## This shop's barista. Change it with set_appearance().
var appearance: CharacterAppearance = CharacterAppearance.new()

var _recipes_by_id: Dictionary[StringName, MenuItem] = {}
var _addins_by_flag: Dictionary[int, AddIn] = {}
var _upgrades_by_id: Dictionary[StringName, UpgradeItem] = {}
## Every inventory item the game knows about (old saves may hold ones that left the game).
var _known_items: Dictionary[StringName, bool] = {}
## Add-ins switched off in their .tres (enabled = false), like honey and sugar.
var _disabled_items: Dictionary[StringName, bool] = {}
var _save_queued: bool = false
## Seasonal add-in id -> the season (ShopClock.get_season_serial()) its batch last arrived.
var _seasonal_stock: Dictionary = {}
## Extra save data owned by other systems, keyed by name (e.g. "clock" for ShopClock).
var _sections: Dictionary = {}


func _ready() -> void:
	appearance = CharacterAppearance.load_from_file(CHARACTER_SAVE_PATH)
	_load_menu()
	_load_addins()
	_load_upgrade_catalog()
	_collect_known_items()
	_migrate_legacy_save()
	_apply_defaults()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


# --- Cash -------------------------------------------------------------------

func add_cash(amount: int) -> void:
	if amount <= 0:
		return
	cash += amount
	cash_changed.emit(cash, amount)
	_queue_save()


func can_afford(amount: int) -> bool:
	return cash >= amount


## Spends cash if there's enough. Returns false (and changes nothing) otherwise.
func try_spend_cash(amount: int) -> bool:
	if amount < 0 or cash < amount:
		return false
	cash -= amount
	cash_changed.emit(cash, -amount)
	_check_safety_net()
	_queue_save()
	return true


# --- XP ---------------------------------------------------------------------

func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	xp += amount
	lifetime_xp += amount
	xp_changed.emit(xp, amount)
	_queue_save()


func try_spend_xp(amount: int) -> bool:
	if amount < 0 or xp < amount:
		return false
	xp -= amount
	xp_changed.emit(xp, -amount)
	_queue_save()
	return true


# --- Inventory --------------------------------------------------------------

func get_item_count(item_id: StringName) -> int:
	return inventory.get(item_id, 0)


func has_item(item_id: StringName, amount: int = 1) -> bool:
	return get_item_count(item_id) >= amount


func add_item(item_id: StringName, amount: int) -> void:
	if amount <= 0:
		return
	_set_item_count(item_id, get_item_count(item_id) + amount)


## Uses up items (a cup when grabbed, a pump of honey...). Returns false if there aren't enough.
func try_consume_item(item_id: StringName, amount: int = 1) -> bool:
	if amount <= 0 or not has_item(item_id, amount):
		return false
	_set_item_count(item_id, get_item_count(item_id) - amount)
	if get_item_count(item_id) == 0:
		item_ran_out.emit(item_id)
		_check_safety_net()
	return true


## Restock from the shop computer: pays the price, then adds the items.
func try_buy_stock(item_id: StringName, amount: int, price: int) -> bool:
	if amount <= 0 or price < 0 or not can_afford(price):
		return false
	# Add first, then pay, so the safety net doesn't also gift the item being bought.
	add_item(item_id, amount)
	try_spend_cash(price)
	return true


## Friendly name for an inventory item id, e.g. "coffee_beans" -> "coffee beans".
func item_display_name(item_id: StringName) -> String:
	return String(item_id).replace("_", " ")


# --- Add-ins (milks, sweeteners, syrups, chocolate) --------------------------

func get_addin(flag: int) -> AddIn:
	return _addins_by_flag.get(flag, null)


func is_addin_unlocked(addin: AddIn) -> bool:
	if addin == null:
		return false
	if addin.unlocked_by_default or unlocked_addin_ids.has(addin.id):
		return true
	# Add-ins that belong to a piece of equipment (syrups, plant milks, cocoa) come with it.
	return addin.required_upgrade_id != &"" and has_upgrade(addin.required_upgrade_id)


## Unlocked, in season, and its equipment (fridge, syrup station...) is in the shop.
func is_addin_available(addin: AddIn) -> bool:
	if not is_addin_unlocked(addin) or not is_in_season(addin.season):
		return false
	return addin.required_upgrade_id == &"" or has_upgrade(addin.required_upgrade_id)


## season -1 = all year.
func is_in_season(season: int) -> bool:
	return season < 0 or season == ShopClock.get_season()


## Every add-in that's around this season (all-year ones plus this season's syrup).
func get_in_season_extras_mask() -> int:
	var mask := 0
	for addin: AddIn in all_addins:
		if is_in_season(addin.season):
			mask |= addin.flag
	return mask


func is_flag_available(flag: int) -> bool:
	return is_addin_available(get_addin(flag))


## Every add-in that's in the game at all (enabled), whether unlocked yet or not.
func get_enabled_extras_mask() -> int:
	var mask := 0
	for addin: AddIn in all_addins:
		mask |= addin.flag
	return mask


## Bit mask of MenuItem.EXTRA_* flags that are available and in stock right now.
func get_available_extras_mask() -> int:
	var mask := 0
	for addin: AddIn in all_addins:
		if is_addin_available(addin) and has_item(addin.id):
			mask |= addin.flag
	return mask


func get_addin_unlock_blocker(addin: AddIn) -> String:
	if addin == null:
		return "Unknown add-in."
	if is_addin_unlocked(addin):
		return "Already unlocked."
	if addin.required_upgrade_id != &"" and not has_upgrade(addin.required_upgrade_id):
		return "Needs the %s first" % get_upgrade_name(addin.required_upgrade_id)
	if xp < addin.xp_cost:
		return "Needs %d more XP." % (addin.xp_cost - xp)
	return ""


## Spends XP to unlock an add-in, and puts a few in stock so it can be used right away.
func try_unlock_addin(addin: AddIn) -> bool:
	if not get_addin_unlock_blocker(addin).is_empty():
		return false
	if not try_spend_xp(addin.xp_cost):
		return false
	unlocked_addin_ids[addin.id] = true
	add_item(addin.id, addin.starter_stock)
	addin_unlocked.emit(addin)
	_queue_save()
	return true


# --- Menu (teas, coffee, food) ----------------------------------------------

func get_recipe(recipe_id: StringName) -> MenuItem:
	return _recipes_by_id.get(recipe_id, null)


func get_tea(recipe_id: StringName) -> TeaRecipe:
	return get_recipe(recipe_id) as TeaRecipe


func get_food(recipe_id: StringName) -> FoodRecipe:
	return get_recipe(recipe_id) as FoodRecipe


func is_recipe_unlocked(recipe: MenuItem) -> bool:
	return recipe != null and unlocked_recipe_ids.has(recipe.id)


## Unlocked, in season, and its equipment is in the shop: it can be made (stock permitting).
func is_recipe_available(recipe: MenuItem) -> bool:
	if not is_recipe_unlocked(recipe) or not is_in_season(recipe.season):
		return false
	return not recipe.needs_upgrade() or has_upgrade(recipe.required_upgrade_id)


## category -1 = everything.
func get_unlocked_recipes(category: int = -1) -> Array[MenuItem]:
	var result: Array[MenuItem] = []
	for recipe: MenuItem in all_recipes:
		if is_recipe_unlocked(recipe) and (category < 0 or recipe.get_category() == category):
			result.append(recipe)
	return result


func get_available_recipes(category: int = -1) -> Array[MenuItem]:
	var result: Array[MenuItem] = []
	for recipe: MenuItem in get_unlocked_recipes(category):
		if is_recipe_available(recipe):
			result.append(recipe)
	return result


## A season's specials (teas, coffees, desserts), in catalog order.
func get_seasonal_recipes(season: int) -> Array[MenuItem]:
	var result: Array[MenuItem] = []
	for recipe: MenuItem in all_recipes:
		if recipe.season == season:
			result.append(recipe)
	return result


## Seasonal add-ins (syrups) for a season.
func get_seasonal_addins(season: int) -> Array[AddIn]:
	var result: Array[AddIn] = []
	for addin: AddIn in all_addins:
		if addin.season == season:
			result.append(addin)
	return result


## Called by ShopClock when a new season starts.
func on_season_changed() -> void:
	refresh_seasonal_stock()
	seasonal_menu_changed.emit()


## Each season's syrup arrives with a fresh batch at the start of its season (and when you buy
## its equipment mid-season). Leftovers keep until next year.
func refresh_seasonal_stock() -> void:
	if current_slot <= 0:
		return  # Title screen (or the debug sandbox).
	var serial: int = ShopClock.get_season_serial()
	for addin: AddIn in all_addins:
		if addin.season < 0 or not is_in_season(addin.season):
			continue
		if addin.required_upgrade_id != &"" and not has_upgrade(addin.required_upgrade_id):
			continue
		if int(_seasonal_stock.get(String(addin.id), -1)) == serial:
			continue
		_seasonal_stock[String(addin.id)] = serial
		add_item(addin.id, addin.starter_stock)
		seasonal_stock_arrived.emit(addin, addin.starter_stock)


## Why something can't be unlocked yet, or "" if it can. Shown in the catalog.
func get_unlock_blocker(recipe: MenuItem) -> String:
	if recipe == null:
		return "Unknown item."
	if is_recipe_unlocked(recipe):
		return "Already unlocked."
	if recipe.needs_upgrade() and not has_upgrade(recipe.required_upgrade_id):
		return "Needs the %s first" % get_upgrade_name(recipe.required_upgrade_id)
	if xp < recipe.xp_cost:
		return "Needs %d more XP." % (recipe.xp_cost - xp)
	return ""


func can_unlock_recipe(recipe: MenuItem) -> bool:
	return get_unlock_blocker(recipe).is_empty()


## Spends XP to unlock a menu item. Listen to recipe_unlocked to put its tin or tray out.
func try_unlock_recipe(recipe: MenuItem) -> bool:
	if not can_unlock_recipe(recipe):
		return false
	if not try_spend_xp(recipe.xp_cost):
		return false
	unlocked_recipe_ids[recipe.id] = true
	recipe_unlocked.emit(recipe)
	_queue_save()
	return true


## What a customer can order right now: available, and everything it always needs in stock
## (coffee beans for coffee, the ingredient for food, any milk for lattes...).
## category -1 = everything; pass MenuItem.Category values to filter.
func get_orderable_recipes(category: int = -1) -> Array[MenuItem]:
	var result: Array[MenuItem] = []
	var extras_mask := get_available_extras_mask()
	for recipe: MenuItem in get_available_recipes(category):
		if not recipe.can_be_made_with(extras_mask, true):
			continue
		var coffee := recipe as CoffeeRecipe
		if coffee and coffee.base != CoffeeRecipe.Base.NONE and not has_item(COFFEE_BEANS):
			continue
		var food := recipe as FoodRecipe
		if food and not has_item(food.ingredient_item_id):
			continue
		result.append(recipe)
	return result


## Take-home goods a customer could ask for right now. Empty without the Accessory Shelf.
## Mugs and gift teapots while in stock, loose-leaf for each tea on today's menu (while there are
## bags), and coffee beans only once coffee is on the menu.
func get_available_retail() -> Array[RetailItem]:
	var result: Array[RetailItem] = []
	if not has_upgrade(RetailItem.SHELF_UPGRADE):
		return result
	var weights: Dictionary = RetailItem.WEIGHTS
	if has_item(RetailItem.stock_id(RetailItem.Kind.MUG)):
		result.append(RetailItem.with_weight(RetailItem.make(RetailItem.Kind.MUG), weights[RetailItem.Kind.MUG]))
	if has_item(RetailItem.stock_id(RetailItem.Kind.TEAPOT)):
		result.append(RetailItem.with_weight(RetailItem.make(RetailItem.Kind.TEAPOT), weights[RetailItem.Kind.TEAPOT]))
	if has_item(RetailItem.stock_id(RetailItem.Kind.LOOSE_TEA)):
		var teas: Array[MenuItem] = get_available_recipes(MenuItem.Category.TEA)
		for recipe: MenuItem in teas:
			var tea_recipe := recipe as TeaRecipe
			if tea_recipe:
				var share: float = float(weights[RetailItem.Kind.LOOSE_TEA]) / teas.size()
				result.append(RetailItem.with_weight(RetailItem.make(RetailItem.Kind.LOOSE_TEA, tea_recipe), share))
	if has_item(RetailItem.stock_id(RetailItem.Kind.COFFEE_BAG)) and is_coffee_on_menu():
		result.append(RetailItem.with_weight(RetailItem.make(RetailItem.Kind.COFFEE_BAG),
			weights[RetailItem.Kind.COFFEE_BAG]))
	return result


## Coffee beans are only sold from the Accessory Shelf once there's coffee on the menu.
func is_coffee_on_menu() -> bool:
	return not get_available_recipes(MenuItem.Category.COFFEE).is_empty()


## Drinks only (tea and coffee).
func get_orderable_drinks() -> Array[MenuItem]:
	var result: Array[MenuItem] = []
	for recipe: MenuItem in get_orderable_recipes():
		if recipe.is_drink():
			result.append(recipe)
	return result


## Which coffee drink a cup counts as right now (used to name a cup), or null.
## When several fit (latte vs mocha), the one whose required add-ins are all in the cup wins.
func identify_coffee(cup: Cup) -> CoffeeRecipe:
	var best: CoffeeRecipe = null
	var best_score := -1
	for recipe: MenuItem in all_recipes:
		var coffee := recipe as CoffeeRecipe
		if coffee == null or not coffee.matches_item(cup, cup.get_temperature()):
			continue
		var score := 0
		if (cup.extras & coffee.required_extras) == coffee.required_extras:
			score = 1 + _count_bits(coffee.required_extras)
		if score > best_score:
			best = coffee
			best_score = score
	return best


static func _count_bits(mask: int) -> int:
	var count := 0
	while mask != 0:
		count += mask & 1
		mask >>= 1
	return count


# --- Upgrades and the shop computer -----------------------------------------
# Owned upgrades are stored by id. UpgradeItem resources (data/upgrades/) describe what
# can be bought; the shop computer calls try_purchase().

func get_upgrade(upgrade_id: StringName) -> UpgradeItem:
	return _upgrades_by_id.get(upgrade_id, null)


func get_upgrade_name(upgrade_id: StringName) -> String:
	var item := get_upgrade(upgrade_id)
	return item.display_name if item else String(upgrade_id)


func get_upgrades_in(category: UpgradeItem.Category) -> Array[UpgradeItem]:
	var result: Array[UpgradeItem] = []
	for item: UpgradeItem in all_upgrades:
		if item.category == category:
			result.append(item)
	return result


## Restocks for equipment you don't own yet are hidden, to keep the list short.
func is_upgrade_listed(item: UpgradeItem) -> bool:
	if item == null:
		return false
	if item.is_repeatable() and _disabled_items.has(item.stock_item_id):
		return false  # Restocks for switched-off add-ins (honey, sugar).
	if item.is_repeatable():
		var addin := get_addin_by_id(item.stock_item_id)
		if addin and not is_in_season(addin.season):
			return false  # Seasonal syrups are only sold in their season.
	if item.is_repeatable() and item.requires_upgrade_id != &"":
		return has_upgrade(item.requires_upgrade_id)
	return true


## Why an item can't be bought right now, or "" if it can.
func get_purchase_blocker(item: UpgradeItem) -> String:
	if item == null:
		return "Unknown item."
	if not item.is_repeatable() and has_upgrade(item.id):
		return "Owned"
	if item.is_repeatable() and _disabled_items.has(item.stock_item_id):
		return "Not sold here any more"
	if item.requires_upgrade_id != &"" and not has_upgrade(item.requires_upgrade_id):
		return "Needs the %s first" % get_upgrade_name(item.requires_upgrade_id)
	if item.is_repeatable():
		var addin := get_addin_by_id(item.stock_item_id)
		if addin and not is_addin_unlocked(addin):
			return "Unlock %s in the catalog first" % addin.display_name
	if cash < item.price:
		return "Need $%d more" % (item.price - cash)
	if not item.is_repeatable() and xp < item.xp_cost:
		return "Need %d more XP" % (item.xp_cost - xp)
	return ""


## Buys an item from the shop computer: restocks supplies, or unlocks equipment/decorations.
func try_purchase(item: UpgradeItem) -> bool:
	if not get_purchase_blocker(item).is_empty():
		return false
	if item.is_repeatable():
		return try_buy_stock(item.stock_item_id, item.stock_amount, item.price)
	if xp < item.xp_cost or not try_buy_upgrade(item.id, item.price):
		return false
	if item.xp_cost > 0:
		try_spend_xp(item.xp_cost)
	for item_id: Variant in item.bonus_items:
		add_item(StringName(str(item_id)), int(item.bonus_items[item_id]))
	_hand_out_equipment_addins()
	refresh_seasonal_stock()
	return true


## Add-ins that come with equipment you own (syrups with the Syrup Station, plant milks with the
## Fridge, cocoa with the Espresso Machine) get a little starter stock, once each.
## Also runs when a save is loaded, so shops that bought the equipment earlier get theirs too.
func _hand_out_equipment_addins() -> void:
	for addin: AddIn in all_addins:
		if addin.required_upgrade_id == &"" or not has_upgrade(addin.required_upgrade_id):
			continue
		if addin.season >= 0:
			continue  # Seasonal syrups arrive each season instead (refresh_seasonal_stock).
		if unlocked_addin_ids.has(addin.id):
			continue
		unlocked_addin_ids[addin.id] = true
		add_item(addin.id, addin.starter_stock)
		addin_unlocked.emit(addin)


func has_upgrade(upgrade_id: StringName) -> bool:
	return owned_upgrade_ids.has(upgrade_id)


func try_buy_upgrade(upgrade_id: StringName, price: int) -> bool:
	if upgrade_id == &"" or has_upgrade(upgrade_id):
		return false
	if not try_spend_cash(price):
		return false
	owned_upgrade_ids[upgrade_id] = true
	upgrade_acquired.emit(upgrade_id)
	_queue_save()
	return true


# --- Orders -----------------------------------------------------------------

## How the last served order added up, for the "+$" toast:
## {"price": menu price, "tip": tip, "tip_jar": tip jar bonus, "rush": rush hour bonus}.
var last_sale: Dictionary = {}


## Call when a customer accepts an order. Pays out cash + XP and returns the cash earned.
## extras and temperature: what the customer asked for and actually got (that's what they pay for).
func serve_order(recipe: MenuItem, extras: int, tip_multiplier: float,
		temperature: MenuItem.Temperature = MenuItem.Temperature.HOT) -> int:
	if recipe == null:
		return 0
	var price := recipe.get_price(temperature, extras)
	var tip := recipe.get_tip(tip_multiplier)
	var tip_jar := TIP_JAR_BONUS if has_upgrade(TIP_JAR_UPGRADE) else 0
	var rush := RUSH_BONUS if ShopClock.is_rush_hour() else 0
	last_sale = {"price": price, "tip": tip + rush, "tip_jar": tip_jar}
	var cash_earned := price + tip + tip_jar + rush
	var xp_earned := recipe.xp_reward
	drinks_served += 1
	add_cash(cash_earned)
	add_xp(xp_earned)
	order_served.emit(recipe, cash_earned, xp_earned)
	return cash_earned


# --- Barista appearance and shop name ---------------------------------------

## Saves a new look for this shop's barista and tells every CharacterModel that follows it.
func set_appearance(new_appearance: CharacterAppearance) -> void:
	if new_appearance == null:
		return
	appearance = new_appearance.duplicate() as CharacterAppearance
	appearance.save_to_file(CHARACTER_SAVE_PATH)  # Becomes the starting look for the next new game.
	appearance_changed.emit(appearance)
	_queue_save()


static func clean_shop_name(raw: String) -> String:
	var cleaned := raw.strip_edges().left(MAX_SHOP_NAME_LENGTH)
	return cleaned if not cleaned.is_empty() else DEFAULT_SHOP_NAME


# --- Save slots -------------------------------------------------------------

static func get_slot_path(slot: int) -> String:
	return SAVE_DIR.path_join("slot_%d.json" % slot)


func slot_exists(slot: int) -> bool:
	return FileAccess.file_exists(get_slot_path(slot))


func has_any_save() -> bool:
	return get_most_recent_slot() > 0


## The slot saved most recently, or 0 if there are none.
func get_most_recent_slot() -> int:
	var best_slot := 0
	var best_time := -1.0
	for slot in range(1, SLOT_COUNT + 1):
		var summary := get_slot_summary(slot)
		if summary.get("exists", false) and float(summary.get("saved_at", 0.0)) > best_time:
			best_time = float(summary.get("saved_at", 0.0))
			best_slot = slot
	return best_slot


## What the Load screen shows: {exists, shop_name, day, cash, served, saved_at, appearance}.
func get_slot_summary(slot: int) -> Dictionary:
	var data := _read_slot(slot)
	if data.is_empty():
		return {"exists": false, "slot": slot}
	var sections: Dictionary = data.get("sections", {}) if data.get("sections") is Dictionary else {}
	var clock: Dictionary = sections.get("clock", {}) if sections.get("clock") is Dictionary else {}
	return {
		"exists": true,
		"slot": slot,
		"shop_name": str(data.get("shop_name", DEFAULT_SHOP_NAME)),
		"day": int(clock.get("day", 1)),
		"cash": int(data.get("cash", 0)),
		"served": int(data.get("drinks_served", 0)),
		"saved_at": float(data.get("saved_at", 0.0)),
		"appearance": data.get("appearance", {}),
	}


## Starts a fresh shop in a slot (overwriting what was there) and makes it the current game.
## Slot 0 is a sandbox that's never written to disk (used by the debug smoke test).
func start_new_game(slot: int, new_shop_name: String = DEFAULT_SHOP_NAME, look: CharacterAppearance = null) -> void:
	current_slot = clampi(slot, 0, SLOT_COUNT)
	_apply_defaults()
	shop_name = clean_shop_name(new_shop_name)
	if look:
		appearance = look.duplicate() as CharacterAppearance
		appearance.save_to_file(CHARACTER_SAVE_PATH)
	_announce_full_state()
	appearance_changed.emit(appearance)
	save_game()


## Loads a slot and makes it the current game. Returns false if it's empty or unreadable.
func load_slot(slot: int) -> bool:
	var data := _read_slot(slot)
	if data.is_empty():
		return false
	current_slot = slot
	_apply_save_data(data)
	_announce_full_state()
	appearance_changed.emit(appearance)
	return true


func delete_slot(slot: int) -> void:
	var path := get_slot_path(slot)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if slot == current_slot:
		current_slot = 0


## For playing main.tscn straight from the editor: load the latest save or start slot 1.
func ensure_game_loaded() -> void:
	if current_slot > 0:
		return
	var latest := get_most_recent_slot()
	if latest == 0 or not load_slot(latest):
		start_new_game(1, DEFAULT_SHOP_NAME, appearance)


## Saves soon (once at the end of this frame). Use this instead of save_game() for frequent changes.
func request_save() -> void:
	_queue_save()


## Other systems keep their own data in the save file with these two calls.
func get_section(key: String) -> Dictionary:
	var value: Variant = _sections.get(key, {})
	if value is Dictionary:
		return (value as Dictionary).duplicate(true)
	return {}


func set_section(key: String, data: Dictionary) -> void:
	_sections[key] = data.duplicate(true)


func save_game() -> bool:
	if current_slot <= 0:
		return false  # Title screen: nothing to save yet.
	about_to_save.emit()
	var inventory_out := {}
	for item_id: StringName in inventory:
		inventory_out[String(item_id)] = inventory[item_id]
	var data := {
		"version": SAVE_VERSION,
		"saved_at": Time.get_unix_time_from_system(),
		"shop_name": shop_name,
		"appearance": appearance.to_dict(),
		"cash": cash,
		"xp": xp,
		"lifetime_xp": lifetime_xp,
		"drinks_served": drinks_served,
		"practice_orders_rung": practice_orders_rung,
		"inventory": inventory_out,
		"unlocked_recipes": _ids_to_strings(unlocked_recipe_ids),
		"unlocked_addins": _ids_to_strings(unlocked_addin_ids),
		"owned_upgrades": _ids_to_strings(owned_upgrade_ids),
		"seasonal_stock": _seasonal_stock,
		"sections": _sections,
	}
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var file := FileAccess.open(get_slot_path(current_slot), FileAccess.WRITE)
	if file == null:
		push_error("GameManager: couldn't write save (%s)." % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return true


# --- Internals --------------------------------------------------------------

func _read_slot(slot: int) -> Dictionary:
	var path := get_slot_path(slot)
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	# Keep the broken file around instead of silently overwriting someone's progress.
	var backup_path := path.get_basename() + ".corrupt.json"
	DirAccess.rename_absolute(path, backup_path)
	push_warning("GameManager: slot %d was unreadable; moved it to %s." % [slot, backup_path])
	return {}


func _apply_save_data(data: Dictionary) -> void:
	# Start from defaults so anything missing from an older save still gets a sensible value.
	_apply_defaults()
	shop_name = clean_shop_name(str(data.get("shop_name", DEFAULT_SHOP_NAME)))
	var saved_look: Variant = data.get("appearance")
	if saved_look is Dictionary:
		appearance = CharacterAppearance.from_dict(saved_look)
	# JSON stores every number as a float, so cast back to int.
	cash = maxi(int(data.get("cash", STARTING_CASH)), 0)
	xp = maxi(int(data.get("xp", STARTING_XP)), 0)
	lifetime_xp = maxi(int(data.get("lifetime_xp", xp)), xp)
	drinks_served = maxi(int(data.get("drinks_served", 0)), 0)
	practice_orders_rung = maxi(int(data.get("practice_orders_rung", 0)), 0)

	var saved_inventory: Variant = data.get("inventory", {})
	if saved_inventory is Dictionary:
		var inventory_in: Dictionary = saved_inventory
		for key: Variant in inventory_in:
			var item_id := StringName(str(key))
			if _known_items.has(item_id):  # Drops items that left the game (like boba).
				inventory[item_id] = maxi(int(inventory_in[key]), 0)

	for recipe_id: StringName in _strings_to_ids(data.get("unlocked_recipes", [])):
		if _recipes_by_id.has(recipe_id):  # Skips items that were removed from the game.
			unlocked_recipe_ids[recipe_id] = true
	for addin_id: StringName in _strings_to_ids(data.get("unlocked_addins", [])):
		unlocked_addin_ids[addin_id] = true
	for upgrade_id: StringName in _strings_to_ids(data.get("owned_upgrades", [])):
		owned_upgrade_ids[upgrade_id] = true

	var saved_seasonal: Variant = data.get("seasonal_stock", {})
	if saved_seasonal is Dictionary:
		for key: Variant in saved_seasonal:
			_seasonal_stock[str(key)] = int((saved_seasonal as Dictionary)[key])
	var saved_sections: Variant = data.get("sections", {})
	if saved_sections is Dictionary:
		_sections = (saved_sections as Dictionary).duplicate(true)
	_hand_out_equipment_addins()


## Moves the old single save (and barista) into slot 1 the first time this version runs.
func _migrate_legacy_save() -> void:
	if not FileAccess.file_exists(LEGACY_SAVE_PATH) or slot_exists(1):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(LEGACY_SAVE_PATH))
	if not parsed is Dictionary:
		return
	var data: Dictionary = parsed
	data["shop_name"] = DEFAULT_SHOP_NAME
	data["appearance"] = appearance.to_dict()
	data["saved_at"] = Time.get_unix_time_from_system()
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var file := FileAccess.open(get_slot_path(1), FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	DirAccess.rename_absolute(LEGACY_SAVE_PATH, LEGACY_SAVE_PATH.get_basename() + ".migrated.json")


func _set_item_count(item_id: StringName, amount: int) -> void:
	var new_amount := maxi(amount, 0)
	inventory[item_id] = new_amount
	inventory_changed.emit(item_id, new_amount)
	_queue_save()


func _check_safety_net() -> void:
	if cash >= GIFT_WHEN_CASH_BELOW:
		return
	for item_id: StringName in ESSENTIAL_GIFTS:
		if get_item_count(item_id) == 0:
			var amount: int = ESSENTIAL_GIFTS[item_id]
			add_item(item_id, amount)
			cozy_gift_received.emit(item_id, amount)


func _apply_defaults() -> void:
	shop_name = DEFAULT_SHOP_NAME
	cash = STARTING_CASH
	xp = STARTING_XP
	lifetime_xp = 0
	drinks_served = 0
	practice_orders_rung = 0
	inventory.clear()
	for item_id: StringName in STARTING_INVENTORY:
		inventory[item_id] = STARTING_INVENTORY[item_id]
	owned_upgrade_ids.clear()
	unlocked_recipe_ids.clear()
	unlocked_addin_ids.clear()
	_seasonal_stock.clear()
	_sections.clear()
	# Starter items are always unlocked, even in old saves made before they existed.
	for recipe: MenuItem in all_recipes:
		if recipe.unlocked_by_default:
			unlocked_recipe_ids[recipe.id] = true


## Emits every "changed" signal once so freshly loaded UI and shelves show the right values.
func _announce_full_state() -> void:
	cash_changed.emit(cash, 0)
	xp_changed.emit(xp, 0)
	for item_id: StringName in inventory:
		inventory_changed.emit(item_id, inventory[item_id])
	state_reloaded.emit()


## Saves once at the end of the frame, however many things changed during it.
func _queue_save() -> void:
	if _save_queued:
		return
	_save_queued = true
	_flush_queued_save.call_deferred()


func _flush_queued_save() -> void:
	_save_queued = false
	save_game()


func _load_menu() -> void:
	all_recipes.clear()
	_recipes_by_id.clear()
	for dir_path: String in MENU_DIRS:
		for file_name: String in _list_resource_files(dir_path):
			var recipe := load(dir_path.path_join(file_name)) as MenuItem
			if recipe == null:
				push_warning("GameManager: %s isn't a menu item, skipping it." % file_name)
				continue
			for problem: String in recipe.get_problems():
				push_warning("Menu item %s: %s" % [file_name, problem])
			if recipe.id == &"":
				continue
			if _recipes_by_id.has(recipe.id):
				push_error("Menu item %s: id '%s' is already used by another item." % [file_name, recipe.id])
				continue
			all_recipes.append(recipe)
			_recipes_by_id[recipe.id] = recipe
	all_recipes.sort_custom(_sort_recipes)


func _load_addins() -> void:
	all_addins.clear()
	_addins_by_flag.clear()
	_disabled_items.clear()
	for file_name: String in _list_resource_files(ADDIN_DIR):
		var addin := load(ADDIN_DIR.path_join(file_name)) as AddIn
		if addin == null or addin.id == &"":
			push_warning("GameManager: %s isn't a usable AddIn, skipping it." % file_name)
			continue
		if not addin.enabled:
			_disabled_items[addin.id] = true
			continue
		if _addins_by_flag.has(addin.flag):
			push_error("AddIn %s: flag %d is already used by another add-in." % [file_name, addin.flag])
			continue
		all_addins.append(addin)
		_addins_by_flag[addin.flag] = addin
	all_addins.sort_custom(_sort_addins)


func get_addin_by_id(item_id: StringName) -> AddIn:
	for addin: AddIn in all_addins:
		if addin.id == item_id:
			return addin
	return null


func _load_upgrade_catalog() -> void:
	all_upgrades.clear()
	_upgrades_by_id.clear()
	for file_name: String in _list_resource_files(UPGRADE_DIR):
		var item := load(UPGRADE_DIR.path_join(file_name)) as UpgradeItem
		if item == null:
			push_warning("GameManager: %s isn't an UpgradeItem, skipping it." % file_name)
			continue
		for problem: String in item.get_problems():
			push_warning("UpgradeItem %s: %s" % [file_name, problem])
		if item.id == &"":
			continue
		if _upgrades_by_id.has(item.id):
			push_error("UpgradeItem %s: id '%s' is already used by another item." % [file_name, item.id])
			continue
		all_upgrades.append(item)
		_upgrades_by_id[item.id] = item
	all_upgrades.sort_custom(_sort_upgrades)


func _collect_known_items() -> void:
	_known_items.clear()
	for item_id: StringName in STARTING_INVENTORY:
		_known_items[item_id] = true
	_known_items[COFFEE_BEANS] = true
	for addin: AddIn in all_addins:
		_known_items[addin.id] = true
	for item: UpgradeItem in all_upgrades:
		if item.stock_item_id != &"":
			_known_items[item.stock_item_id] = true
		for item_id: Variant in item.bonus_items:
			_known_items[StringName(str(item_id))] = true
	for recipe: MenuItem in all_recipes:
		var food := recipe as FoodRecipe
		if food:
			_known_items[food.ingredient_item_id] = true
	# Switched-off add-ins are dropped from old saves.
	for item_id: StringName in _disabled_items:
		_known_items.erase(item_id)


func _sort_upgrades(a: UpgradeItem, b: UpgradeItem) -> bool:
	if a.category != b.category:
		return a.category < b.category
	if a.sort_order != b.sort_order:
		return a.sort_order < b.sort_order
	return a.display_name.naturalnocasecmp_to(b.display_name) < 0


func _sort_recipes(a: MenuItem, b: MenuItem) -> bool:
	if a.get_category() != b.get_category():
		return a.get_category() < b.get_category()
	if a.sort_order != b.sort_order:
		return a.sort_order < b.sort_order
	return a.display_name.naturalnocasecmp_to(b.display_name) < 0


func _sort_addins(a: AddIn, b: AddIn) -> bool:
	if a.sort_order != b.sort_order:
		return a.sort_order < b.sort_order
	return a.display_name.naturalnocasecmp_to(b.display_name) < 0


## Lists .tres/.res files in a folder. Exported builds rename "tea.tres" to "tea.tres.remap",
## so that suffix is stripped and load() still finds the real resource.
static func _list_resource_files(dir_path: String) -> PackedStringArray:
	var result := PackedStringArray()
	if not DirAccess.dir_exists_absolute(dir_path):
		push_warning("GameManager: folder %s not found." % dir_path)
		return result
	for file_name: String in DirAccess.get_files_at(dir_path):
		var clean_name := file_name.trim_suffix(".remap")
		if clean_name.get_extension() in ["tres", "res"] and not result.has(clean_name):
			result.append(clean_name)
	return result


static func _ids_to_strings(id_set: Dictionary[StringName, bool]) -> Array[String]:
	var result: Array[String] = []
	for id: StringName in id_set:
		result.append(String(id))
	result.sort()
	return result


static func _strings_to_ids(raw: Variant) -> Array[StringName]:
	var result: Array[StringName] = []
	if raw is Array:
		for value: Variant in raw:
			result.append(StringName(str(value)))
	return result
