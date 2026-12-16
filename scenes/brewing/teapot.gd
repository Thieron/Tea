class_name Teapot
extends Pourer
## The teapot with its infuser.
##   1. Scoop leaves: hold a tea tin and use the teapot (or hold the teapot and use a tin).
##   2. Add hot water: hold the teapot and use the boiled kettle, or carry the hot kettle
##      over and use the teapot. Steeping starts.
##   3. Pour: hold the teapot and use a cup (or hold a cup and use the teapot).
## The ring above it fills while steeping, turns gold when ready, then slowly warms to
## orange if it steeps too long. Too long never ruins it; it only trims the tip.

## Upgrade id for a bigger teapot that pours several cups per brew.
const BIG_TEAPOT_UPGRADE := &"big_teapot"
const BIG_TEAPOT_SERVINGS: int = 3
const STEEP_COLOR := Color("a6d3d8")
const READY_COLOR := Color("f2c94c")
const STRONG_COLOR := Color("d9784a")

## Leaves currently in the infuser.
var recipe: TeaRecipe = null
var has_water: bool = false
var steep_seconds: float = 0.0
var servings_left: int = 0

var _last_label: String = ""

@onready var _ring: ProgressRing = $SteepRing
@onready var _label: Label3D = $StatusLabel
@onready var _steam: CPUParticles3D = $Steam


func _ready() -> void:
	super._ready()
	_refresh()


func _process(delta: float) -> void:
	if has_water and recipe:
		steep_seconds += delta
		_refresh()


func describe() -> String:
	if recipe == null:
		return "teapot"
	if not has_water:
		return "teapot with %s leaves" % recipe.display_name
	return "teapot of %s (%s)" % [recipe.display_name, _status_text()]


# --- Held tin or kettle used on this teapot (cups are handled by Pourer) ----

func get_prompt(player: Player) -> String:
	var kettle := player.held_item as Kettle
	if kettle:
		return kettle.pour_prompt_for(self)
	var tin := player.held_item as TeaTin
	if tin:
		return scoop_prompt_for(tin)
	return super.get_prompt(player)


func can_interact(player: Player) -> bool:
	var kettle := player.held_item as Kettle
	if kettle:
		return is_focusable(player) and kettle.can_pour_into(self)
	var tin := player.held_item as TeaTin
	if tin:
		return is_focusable(player) and can_scoop(tin)
	return super.can_interact(player)


func _on_interact(player: Player) -> void:
	var kettle := player.held_item as Kettle
	if kettle:
		kettle.pour_into(self)
		return
	var tin := player.held_item as TeaTin
	if tin:
		scoop(tin)
		return
	super._on_interact(player)


# --- Brewing steps ----------------------------------------------------------

func can_scoop(tin: TeaTin) -> bool:
	return recipe == null and tin != null and tin.recipe != null


func scoop_prompt_for(tin: TeaTin) -> String:
	if recipe != null:
		return "The teapot already has %s leaves (rinse it at the sink)" % recipe.display_name
	return "Scoop %s leaves into the teapot" % tin.recipe.display_name


func scoop(tin: TeaTin) -> void:
	if not can_scoop(tin):
		return
	recipe = tin.recipe
	has_water = false
	steep_seconds = 0.0
	Audio.play(&"scoop", self)
	_refresh()


func can_add_water() -> bool:
	return recipe != null and not has_water


func add_water() -> void:
	if not can_add_water():
		return
	has_water = true
	steep_seconds = 0.0
	servings_left = BIG_TEAPOT_SERVINGS if GameManager.has_upgrade(BIG_TEAPOT_UPGRADE) else 1
	_refresh()


func can_pour_into_cup(cup: Cup) -> bool:
	return has_water and recipe != null and servings_left > 0 and cup != null and cup.can_take_tea()


func cup_pour_prompt(cup: Cup) -> String:
	if recipe == null:
		return "The teapot is empty"
	if not has_water:
		return "Add hot water from the kettle first"
	if not cup.can_take_tea():
		return "This cup already has a drink in it"
	if not recipe.is_steep_ready(steep_seconds):
		return "Pour %s (only %d%% steeped)" % [recipe.display_name, roundi(recipe.get_steep_progress(steep_seconds) * 100.0)]
	return "Pour %s" % recipe.display_name


func pour_into_cup(cup: Cup) -> void:
	if not can_pour_into_cup(cup):
		return
	cup.fill_with_tea(recipe, steep_seconds)
	Audio.play(&"pour", cup, -2.0)
	servings_left -= 1
	if servings_left <= 0:
		empty_out()  # Used leaves go in the compost automatically.
	else:
		_refresh()


func can_be_emptied() -> bool:
	return recipe != null


func get_empty_prompt() -> String:
	return "Rinse the teapot"


func empty_out() -> void:
	recipe = null
	has_water = false
	steep_seconds = 0.0
	servings_left = 0
	_refresh()


# --- Saving -----------------------------------------------------------------

func get_save_data() -> Dictionary:
	return {
		"recipe": String(recipe.id) if recipe else "",
		"has_water": has_water,
		"steep_seconds": steep_seconds,
		"servings_left": servings_left,
	}


func apply_save_data(data: Dictionary) -> void:
	var recipe_id := str(data.get("recipe", ""))
	recipe = GameManager.get_tea(StringName(recipe_id)) if not recipe_id.is_empty() else null
	has_water = recipe != null and bool(data.get("has_water", false))
	steep_seconds = maxf(float(data.get("steep_seconds", 0.0)), 0.0)
	servings_left = maxi(int(data.get("servings_left", 0)), 0)
	if has_water and servings_left == 0:
		servings_left = 1
	_refresh()


# --- Visuals ----------------------------------------------------------------

func _on_held_changed() -> void:
	_refresh()


func _status_text() -> String:
	if not has_water:
		return "add hot water"
	if not recipe.is_steep_ready(steep_seconds):
		return "steeping %d%%" % roundi(recipe.get_steep_progress(steep_seconds) * 100.0)
	if recipe.get_tip_multiplier(steep_seconds) >= 0.999:
		return "ready!"
	return "a little strong"


func _refresh() -> void:
	if not is_node_ready():
		return
	_steam.emitting = has_water
	# While carried, the ring and label would sit right in front of your eyes; the HUD shows
	# what you're holding instead.
	_ring.visible = has_water and recipe != null and not is_held
	_label.visible = recipe != null and not is_held
	if recipe == null:
		return
	if has_water:
		var color := STEEP_COLOR
		if recipe.is_steep_ready(steep_seconds):
			# 0 = perfect, 1 = as strong as it gets.
			var strength := 0.0
			if recipe.min_tip_multiplier < 1.0:
				strength = inverse_lerp(1.0, recipe.min_tip_multiplier, recipe.get_tip_multiplier(steep_seconds))
			color = READY_COLOR.lerp(STRONG_COLOR, clampf(strength, 0.0, 1.0))
		_ring.set_ring(recipe.get_steep_progress(steep_seconds), color)
	var text := "%s\n%s" % [recipe.display_name, _status_text()]
	if text != _last_label:
		_last_label = text
		_label.text = text
