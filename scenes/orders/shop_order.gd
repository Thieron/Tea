class_name ShopOrder
extends RefCounted
## One thing someone asked for: a drink (hot or iced, with add-ins) or something to eat.
## Customers and the practice bell create these through the OrderBoard. A customer who
## wants a drink and a snack has two orders.

var id: int = 0
var recipe: MenuItem
var temperature: MenuItem.Temperature = MenuItem.Temperature.HOT
var extras: int = 0
## The barstool the customer sits at, or -1 if any serving spot is fine.
var seat_index: int = -1
var is_practice: bool = false
## The customer who ordered it (null for practice orders).
var customer: Customer = null


## The menu price before the tip, e.g. $7 for an Iced Earl Grey with Oat Milk.
func get_price() -> int:
	return recipe.get_price(temperature, extras) if recipe else 0


func get_text() -> String:
	if recipe == null:
		return "?"
	return recipe.get_order_name(temperature, extras)


func is_food() -> bool:
	return recipe != null and recipe.get_category() == MenuItem.Category.FOOD


## Something from the Accessory Shelf to take home.
func is_retail() -> bool:
	return recipe != null and recipe.get_category() == MenuItem.Category.RETAIL


## Is this cup or plate the thing that was ordered? (Add-ins and temperature only trim the tip.)
func matches(item: Holdable) -> bool:
	return recipe != null and recipe.matches_item(item, temperature)


## 1.0 when it's exactly right. Each wrong detail (hot vs iced, a missing or unwanted add-in)
## takes 25% off the tip, never below 25%. The base price is always paid.
func accuracy_for(item: Holdable) -> float:
	return maxf(1.0 - 0.25 * describe_mistakes(item).size(), 0.25)


## How well it was made: steeping for tea, cooking for food.
func quality_for(item: Holdable) -> float:
	var cup := item as Cup
	if cup:
		return cup.tip_multiplier
	var plate := item as Plate
	if plate:
		return plate.get_tip_multiplier()
	return 1.0


## Friendly list of what's off, e.g. ["should be iced", "wanted oat milk"].
func describe_mistakes(item: Holdable) -> PackedStringArray:
	var mistakes := PackedStringArray()
	var cup := item as Cup
	if cup == null:
		return mistakes
	if cup.get_temperature() != temperature:
		mistakes.append("should be iced" if temperature == MenuItem.Temperature.ICED else "should be hot")
	# Milk counts as one detail: the right kind, or none at all.
	var wanted_milk := MenuItem.milk_in(extras)
	var added_milk := MenuItem.milk_in(cup.extras)
	if wanted_milk != added_milk:
		if wanted_milk == 0:
			mistakes.append("didn't want milk")
		elif added_milk == 0:
			mistakes.append("missing %s" % MenuItem.extra_display_name(wanted_milk).to_lower())
		else:
			mistakes.append("wanted %s" % MenuItem.extra_display_name(wanted_milk).to_lower())
	for flag: int in MenuItem.ALL_EXTRAS:
		if MenuItem.is_milk(flag):
			continue
		var wanted := (extras & flag) != 0
		var added := (cup.extras & flag) != 0
		var extra_name := MenuItem.extra_display_name(flag).to_lower()
		if wanted and not added:
			mistakes.append("missing %s" % extra_name)
		elif added and not wanted:
			mistakes.append("didn't want %s" % extra_name)
	return mistakes
