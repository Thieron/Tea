class_name Carafe
extends Pourer
## The glass coffee pot of the Coffee Maker. It's filled by brewing on the maker's warming
## plate; then pour it into cups (hold the pot and use a cup, or hold a cup and use the pot).

const CAPACITY: int = 4
const COFFEE_COLOR := Color("4a2c1a")

var servings_left: int = 0

var _liquid_material := StandardMaterial3D.new()

@onready var _liquid_pivot: Node3D = $LiquidPivot
@onready var _liquid: MeshInstance3D = $LiquidPivot/Liquid
@onready var _label: Label3D = $StatusLabel
@onready var _steam: CPUParticles3D = $Steam


func _ready() -> void:
	super._ready()
	_liquid_material.albedo_color = COFFEE_COLOR
	_liquid_material.roughness = 0.1
	_liquid.material_override = _liquid_material
	_refresh()


func describe() -> String:
	if servings_left <= 0:
		return "empty coffee pot"
	return "coffee pot (%d cup%s left)" % [servings_left, "" if servings_left == 1 else "s"]


func fill() -> void:
	servings_left = CAPACITY
	_refresh()


func is_empty() -> bool:
	return servings_left <= 0


# --- Pouring into cups ------------------------------------------------------

func can_pour_into_cup(cup: Cup) -> bool:
	return servings_left > 0 and cup != null and cup.can_take_drip_coffee()


func cup_pour_prompt(cup: Cup) -> String:
	if servings_left <= 0:
		return "The coffee pot is empty. Brew a pot on the Coffee Maker"
	if not cup.can_take_drip_coffee():
		return "This cup already has a drink in it"
	return "Pour coffee"


func pour_into_cup(cup: Cup) -> void:
	if not can_pour_into_cup(cup):
		return
	cup.fill_with_drip_coffee()
	Audio.play(&"pour", cup, -2.0)
	servings_left -= 1
	_refresh()


# --- Sink and saving --------------------------------------------------------

func can_be_emptied() -> bool:
	return servings_left > 0


func get_empty_prompt() -> String:
	return "Pour out the coffee"


func empty_out() -> void:
	servings_left = 0
	_refresh()


func get_save_data() -> Dictionary:
	return {"servings": servings_left}


func apply_save_data(data: Dictionary) -> void:
	servings_left = clampi(int(data.get("servings", 0)), 0, CAPACITY)
	_refresh()


func _on_held_changed() -> void:
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	_liquid.visible = servings_left > 0
	_liquid_pivot.scale = Vector3(1.0, maxf(float(servings_left) / CAPACITY, 0.05), 1.0)
	_steam.emitting = servings_left > 0
	_label.visible = not is_held and servings_left > 0
	_label.text = "Coffee\n%d cup%s" % [servings_left, "" if servings_left == 1 else "s"]
