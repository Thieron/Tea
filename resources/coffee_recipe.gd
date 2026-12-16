class_name CoffeeRecipe
extends MenuItem
## A coffee drink (or hot chocolate). What makes each one is what goes in the cup:
##   House Coffee  = coffee from the pot (Coffee Maker)
##   Espresso      = a shot from the Espresso Machine
##   Americano     = a shot + hot water from the kettle
##   Latte         = a shot + steamed milk          Cappuccino = a shot + foamy milk
##   Mocha         = a shot + steamed milk + chocolate
##   Hot Chocolate = steamed milk + chocolate (no coffee)
## Iced versions use cold milk from the jar (or fridge) instead of steamed milk.
##
## To add one: right-click "data/coffee/" > Create New > Resource > CoffeeRecipe.

enum Base { NONE, DRIP, ESPRESSO }
enum MilkStyle { NONE, STEAMED, FOAM }

@export_group("Coffee")
## What the coffee part is: none (hot chocolate), from the pot, or espresso shots.
@export var base: Base = Base.ESPRESSO
## Topped up with hot water from the kettle (Americano).
@export var needs_water: bool = false
## Milk from the steam wand. Iced drinks take cold milk instead.
@export var milk_style: MilkStyle = MilkStyle.NONE
## Colour of the drink in the cup.
@export var drink_color: Color = Color("6b4226")


func get_category() -> MenuItem.Category:
	return MenuItem.Category.COFFEE


func get_color() -> Color:
	return drink_color


## The milk the cup should have for this temperature (iced drinks use cold milk).
func expected_milk_style(temperature: MenuItem.Temperature) -> MilkStyle:
	if temperature == MenuItem.Temperature.ICED:
		return MilkStyle.NONE
	return milk_style


func matches_item(item: Holdable, temperature: MenuItem.Temperature) -> bool:
	var cup := item as Cup
	if cup == null or cup.tea != null or cup.coffee_base != base:
		return false
	if base == Base.ESPRESSO and cup.has_water != needs_water:
		return false
	return cup.milk_style == expected_milk_style(temperature)


## Short description of how to make it, for the catalog.
func get_how_to() -> String:
	var steps := PackedStringArray()
	match base:
		Base.DRIP:
			steps.append("coffee from the pot")
		Base.ESPRESSO:
			steps.append("an espresso shot")
	if needs_water:
		steps.append("hot water")
	match milk_style:
		MilkStyle.STEAMED:
			steps.append("steamed milk")
		MilkStyle.FOAM:
			steps.append("foamy milk")
	for flag: int in [EXTRA_VANILLA, EXTRA_CARAMEL, EXTRA_LAVENDER, EXTRA_STRAWBERRY, EXTRA_PUMPKIN_SPICE,
			EXTRA_GINGERBREAD]:
		if (required_extras & flag) != 0:
			steps.append("%s syrup" % extra_display_name(flag).to_lower())
	if (required_extras & EXTRA_CHOCOLATE) != 0:
		steps.append("chocolate")
	return "Made with " + join_with_and(steps)


static func milk_style_name(style: MilkStyle) -> String:
	match style:
		MilkStyle.STEAMED:
			return "steamed"
		MilkStyle.FOAM:
			return "foamy"
	return "cold"
