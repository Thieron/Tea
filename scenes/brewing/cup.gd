class_name Cup
extends Holdable
## A mug for any drink. Remembers what went in, so the order board can tell a latte from a
## cappuccino:
##   tea (from the teapot)          coffee from the pot (drip)      espresso shots
##   hot water (from the kettle)    steamed or foamy milk (pitcher) cold milk & add-ins (jars)
##   ice (ice maker)
##
## Ways to fill it: hold the teapot / coffee pot / kettle / milk pitcher and use the cup
## (or hold the cup and use them), put it on the espresso machine's drip tray and pull a shot,
## or hold it and use a jar, syrup pump, carton or the ice maker.

const MILK_COLOR := Color("f3e3cc")
const HONEY_TINT := Color("d9a441")
const CARAMEL_TINT := Color("c7833a")
const DRIP_COLOR := Color("4a2c1a")
const ESPRESSO_COLOR := Color("2e1b10")
const CHOCOLATE_COLOR := Color("6b3e26")
const MAX_SHOTS: int = 2

var tea: TeaRecipe = null
var coffee_base: CoffeeRecipe.Base = CoffeeRecipe.Base.NONE
var shots: int = 0
## Hot water from the kettle on top of espresso (Americano).
var has_water: bool = false
var milk_style: CoffeeRecipe.MilkStyle = CoffeeRecipe.MilkStyle.NONE
var extras: int = 0
var iced: bool = false
## From the teapot when the tea was poured (1.0 = perfect steep).
var tip_multiplier: float = 1.0

var _liquid_material := StandardMaterial3D.new()

@onready var _liquid_pivot: Node3D = $LiquidPivot
@onready var _liquid: MeshInstance3D = $LiquidPivot/Liquid
@onready var _foam: MeshInstance3D = $LiquidPivot/Foam
@onready var _ice: Node3D = $Ice


func _ready() -> void:
	super._ready()
	_liquid_material.roughness = 0.15
	_liquid.material_override = _liquid_material
	_refresh()


# --- What's in it -----------------------------------------------------------

func has_tea() -> bool:
	return tea != null


func has_coffee() -> bool:
	return coffee_base != CoffeeRecipe.Base.NONE


func has_extra(flag: int) -> bool:
	return (extras & flag) != 0


func has_any_milk() -> bool:
	return MenuItem.milk_in(extras) != 0


func is_empty() -> bool:
	return tea == null and not has_coffee() and not has_water and extras == 0 and not iced \
		and milk_style == CoffeeRecipe.MilkStyle.NONE


func get_temperature() -> MenuItem.Temperature:
	return MenuItem.Temperature.ICED if iced else MenuItem.Temperature.HOT


## Can tea or pot coffee still go in? (Nothing hot in it yet.)
func can_take_tea() -> bool:
	return tea == null and not has_coffee() and not has_water and milk_style == CoffeeRecipe.MilkStyle.NONE


func can_take_drip_coffee() -> bool:
	return can_take_tea()


func can_take_shot() -> bool:
	return tea == null and coffee_base != CoffeeRecipe.Base.DRIP and shots < MAX_SHOTS and not has_water \
		and milk_style == CoffeeRecipe.MilkStyle.NONE


func can_take_hot_water() -> bool:
	return coffee_base == CoffeeRecipe.Base.ESPRESSO and not has_water and milk_style == CoffeeRecipe.MilkStyle.NONE


func can_take_steamed_milk() -> bool:
	return not has_any_milk() and milk_style == CoffeeRecipe.MilkStyle.NONE and not has_water


func describe() -> String:
	if is_empty():
		return "empty cup"
	if has_tea():
		return tea.get_order_name(get_temperature(), extras)
	var coffee: CoffeeRecipe = GameManager.identify_coffee(self)
	if coffee:
		return coffee.get_order_name(get_temperature(), extras & ~coffee.required_extras)
	var parts := PackedStringArray()
	if coffee_base == CoffeeRecipe.Base.DRIP:
		parts.append("coffee")
	elif shots > 0:
		parts.append("double espresso" if shots > 1 else "espresso")
	if has_water:
		parts.append("hot water")
	if milk_style != CoffeeRecipe.MilkStyle.NONE:
		parts.append("%s %s" % [CoffeeRecipe.milk_style_name(milk_style), MenuItem.extra_display_name(MenuItem.milk_in(extras)).to_lower()])
	for flag: int in MenuItem.ALL_EXTRAS:
		if has_extra(flag) and not (MenuItem.is_milk(flag) and milk_style != CoffeeRecipe.MilkStyle.NONE):
			parts.append(MenuItem.extra_display_name(flag).to_lower())
	if iced:
		parts.append("ice")
	return "cup with " + ", ".join(parts)


# --- Things being poured into this cup --------------------------------------

func get_prompt(player: Player) -> String:
	var pourer := player.held_item as Pourer
	if pourer:
		return pourer.cup_pour_prompt(self)
	return super.get_prompt(player)


func can_interact(player: Player) -> bool:
	var pourer := player.held_item as Pourer
	if pourer:
		return is_focusable(player) and pourer.can_pour_into_cup(self)
	return super.can_interact(player)


func _on_interact(player: Player) -> void:
	var pourer := player.held_item as Pourer
	if pourer:
		pourer.pour_into_cup(self)
		return
	super._on_interact(player)


func fill_with_tea(new_recipe: TeaRecipe, steeped_seconds: float) -> void:
	tea = new_recipe
	tip_multiplier = new_recipe.get_tip_multiplier(steeped_seconds)
	_refresh()


func fill_with_drip_coffee() -> void:
	coffee_base = CoffeeRecipe.Base.DRIP
	_refresh()


func add_shot() -> void:
	coffee_base = CoffeeRecipe.Base.ESPRESSO
	shots = mini(shots + 1, MAX_SHOTS)
	_refresh()


func add_hot_water() -> void:
	has_water = true
	_refresh()


func add_steamed_milk(milk_flag: int, style: CoffeeRecipe.MilkStyle) -> void:
	extras = (extras & ~MenuItem.ANY_MILK_MASK) | milk_flag
	milk_style = style
	_refresh()


func add_extra(flag: int) -> void:
	extras |= flag
	_refresh()


func add_ice() -> void:
	iced = true
	_refresh()


# --- Sink -------------------------------------------------------------------

func can_be_emptied() -> bool:
	return not is_empty()


func get_empty_prompt() -> String:
	return "Pour out the %s" % describe()


func empty_out() -> void:
	tea = null
	coffee_base = CoffeeRecipe.Base.NONE
	shots = 0
	has_water = false
	milk_style = CoffeeRecipe.MilkStyle.NONE
	extras = 0
	iced = false
	tip_multiplier = 1.0
	_refresh()


# --- Saving -----------------------------------------------------------------

func get_save_data() -> Dictionary:
	return {
		"recipe": String(tea.id) if tea else "",
		"coffee": int(coffee_base),
		"shots": shots,
		"water": has_water,
		"milk_style": int(milk_style),
		"extras": extras,
		"iced": iced,
		"tip": tip_multiplier,
	}


func apply_save_data(data: Dictionary) -> void:
	var recipe_id := str(data.get("recipe", ""))
	tea = GameManager.get_tea(StringName(recipe_id)) if not recipe_id.is_empty() else null
	coffee_base = clampi(int(data.get("coffee", 0)), 0, CoffeeRecipe.Base.size() - 1) as CoffeeRecipe.Base
	shots = clampi(int(data.get("shots", 0)), 0, MAX_SHOTS)
	has_water = bool(data.get("water", false))
	milk_style = clampi(int(data.get("milk_style", 0)), 0, CoffeeRecipe.MilkStyle.size() - 1) as CoffeeRecipe.MilkStyle
	extras = int(data.get("extras", 0)) & MenuItem.ALL_EXTRAS_MASK
	iced = bool(data.get("iced", false))
	tip_multiplier = clampf(float(data.get("tip", 1.0)), 0.0, 1.0)
	_refresh()


# --- Visuals ----------------------------------------------------------------

func _refresh() -> void:
	if not is_node_ready():
		return
	var milk := has_any_milk()
	var chocolate := has_extra(MenuItem.EXTRA_CHOCOLATE)
	var color := MILK_COLOR
	var level := 0.0
	if has_tea():
		color = tea.brewed_color
		level = 1.0
		if milk:
			color = color.lerp(MILK_COLOR, 0.45)
	elif coffee_base == CoffeeRecipe.Base.DRIP:
		color = DRIP_COLOR
		level = 1.0
		if milk:
			color = color.lerp(MILK_COLOR, 0.4)
	elif coffee_base == CoffeeRecipe.Base.ESPRESSO:
		color = ESPRESSO_COLOR
		level = 0.25 * shots
		if has_water:
			color = DRIP_COLOR
			level = 1.0
		if milk:
			color = color.lerp(MILK_COLOR, 0.55)
			level = 1.0 if milk_style != CoffeeRecipe.MilkStyle.NONE else maxf(level, 0.7)
	elif milk:
		level = 0.9 if milk_style != CoffeeRecipe.MilkStyle.NONE else 0.35
	if chocolate:
		color = color.lerp(CHOCOLATE_COLOR, 0.55 if milk else 0.85)
		level = maxf(level, 0.3)
	if has_extra(MenuItem.EXTRA_HONEY):
		color = color.lerp(HONEY_TINT, 0.12)
	if has_extra(MenuItem.EXTRA_CARAMEL):
		color = color.lerp(CARAMEL_TINT, 0.15)
	_liquid.visible = level > 0.0
	_liquid_material.albedo_color = color
	_liquid_pivot.scale = Vector3(1.0, maxf(level, 0.05), 1.0)
	# Foam sits on top of the drink; keep it the same size whatever the level.
	_foam.visible = milk_style == CoffeeRecipe.MilkStyle.FOAM
	_foam.scale = Vector3(1.0, 1.0 / maxf(level, 0.05), 1.0)
	_ice.visible = iced
