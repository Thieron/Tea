class_name MilkPitcher
extends Pourer
## Steel milk pitcher for the espresso machine.
##   1. Hold it and use a milk jar or a carton in the fridge (any kind of milk).
##   2. Put it under the steam wand. It steams on its own: "steamed" after a few seconds,
##      "foamy" a few seconds later (then the wand stops by itself).
##   3. Pick it up and pour into a cup (or hold the cup and use the pitcher).
## Cold milk can be poured too, which is what iced lattes want.

const STEAMED_AT: float = 3.0
const FOAM_AT: float = 6.0
const COLD_COLOR := Color("a6d3d8")
const STEAMED_COLOR := Color("f2c94c")
const FOAM_COLOR := Color("fff6e0")

## Which milk is in it (MenuItem.EXTRA_* milk flag), 0 if empty.
var milk_flag: int = 0
var steam_seconds: float = 0.0

var _steaming: bool = false
var _last_style: CoffeeRecipe.MilkStyle = CoffeeRecipe.MilkStyle.NONE

@onready var _milk: MeshInstance3D = $Milk
@onready var _ring: ProgressRing = $SteamRing
@onready var _label: Label3D = $StatusLabel
@onready var _steam: CPUParticles3D = $Steam
@onready var _hiss: AudioStreamPlayer3D = $Hiss


func _ready() -> void:
	super._ready()
	_hiss.stream = Audio.get_loop_stream(&"kettle_boil")
	_refresh()


func _process(delta: float) -> void:
	var should_steam := milk_flag != 0 and steam_seconds < FOAM_AT and current_spot != null \
		and current_spot.is_station(&"steam_wand")
	if should_steam:
		steam_seconds = minf(steam_seconds + delta, FOAM_AT)
		var style := get_style()
		if style != _last_style:
			_last_style = style
			Audio.play(&"click", self, -6.0)
	if should_steam != _steaming:
		_steaming = should_steam
		if _steaming and _hiss.stream:
			_hiss.play()
		elif not _steaming:
			_hiss.stop()
	if should_steam:
		_refresh()


func get_style() -> CoffeeRecipe.MilkStyle:
	if steam_seconds >= FOAM_AT:
		return CoffeeRecipe.MilkStyle.FOAM
	if steam_seconds >= STEAMED_AT:
		return CoffeeRecipe.MilkStyle.STEAMED
	return CoffeeRecipe.MilkStyle.NONE


func has_milk() -> bool:
	return milk_flag != 0


func describe() -> String:
	if milk_flag == 0:
		return "milk pitcher"
	var milk_name := MenuItem.extra_display_name(milk_flag).to_lower()
	return "pitcher of %s %s" % [CoffeeRecipe.milk_style_name(get_style()), milk_name]


func fill_milk(flag: int) -> void:
	milk_flag = flag
	steam_seconds = 0.0
	_last_style = CoffeeRecipe.MilkStyle.NONE
	_refresh()


# --- Pouring into cups ------------------------------------------------------

func can_pour_into_cup(cup: Cup) -> bool:
	return milk_flag != 0 and cup != null and cup.can_take_steamed_milk()


func cup_pour_prompt(cup: Cup) -> String:
	if milk_flag == 0:
		return "The pitcher is empty. Fill it at a milk jar or carton"
	if not cup.can_take_steamed_milk():
		return "This cup already has milk"
	var style := get_style()
	if style == CoffeeRecipe.MilkStyle.NONE:
		return "Pour cold %s (steam it under the wand for hot drinks)" % MenuItem.extra_display_name(milk_flag).to_lower()
	return "Pour %s %s" % [CoffeeRecipe.milk_style_name(style), MenuItem.extra_display_name(milk_flag).to_lower()]


func pour_into_cup(cup: Cup) -> void:
	if not can_pour_into_cup(cup):
		return
	var style := get_style()
	if style == CoffeeRecipe.MilkStyle.NONE:
		cup.add_extra(milk_flag)  # Cold milk, same as from the jar.
	else:
		cup.add_steamed_milk(milk_flag, style)
	Audio.play(&"pour", cup, -3.0)
	empty_out()


# --- Sink and saving --------------------------------------------------------

func can_be_emptied() -> bool:
	return milk_flag != 0


func get_empty_prompt() -> String:
	return "Pour out the milk"


func empty_out() -> void:
	milk_flag = 0
	steam_seconds = 0.0
	_last_style = CoffeeRecipe.MilkStyle.NONE
	_refresh()


func get_save_data() -> Dictionary:
	return {"milk": milk_flag, "steam": steam_seconds}


func apply_save_data(data: Dictionary) -> void:
	milk_flag = int(data.get("milk", 0))
	if not MenuItem.is_milk(milk_flag):
		milk_flag = 0
	steam_seconds = clampf(float(data.get("steam", 0.0)), 0.0, FOAM_AT)
	_last_style = get_style()
	_refresh()


func _on_held_changed() -> void:
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	_milk.visible = milk_flag != 0
	var style := get_style()
	_steam.emitting = milk_flag != 0 and style != CoffeeRecipe.MilkStyle.NONE
	_ring.visible = _steaming and not is_held
	var color := COLD_COLOR
	if style == CoffeeRecipe.MilkStyle.FOAM:
		color = FOAM_COLOR
	elif style == CoffeeRecipe.MilkStyle.STEAMED:
		color = STEAMED_COLOR
	_ring.set_ring(steam_seconds / FOAM_AT, color)
	_label.visible = milk_flag != 0 and not is_held
	if milk_flag != 0:
		_label.text = "%s\n%s" % [MenuItem.extra_display_name(milk_flag), CoffeeRecipe.milk_style_name(style)]
