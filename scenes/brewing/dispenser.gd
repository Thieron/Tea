class_name Dispenser
extends Interactable
## One add-in: a milk carton in the mini fridge, plant milk cartons in the display fridge, a syrup
## bottle, a tin of cocoa. Hold a cup and use it to add some (one from the inventory each time).
## Milk jars and cartons also fill the milk pitcher for the espresso machine's steam wand.
## Ice comes from the ice maker instead.

enum Look { JAR, CARTON, BOTTLE, TIN }

## The AddIn id (data/addins/), e.g. "milk", "oat_milk", "vanilla_syrup", "cocoa".
@export var add_in_id: StringName = &"milk"
@export var look: Look = Look.JAR

var _addin: AddIn

@onready var _tag: Label3D = $NameTag


func _ready() -> void:
	super._ready()
	_addin = GameManager.get_addin_by_id(add_in_id)
	var material := StandardMaterial3D.new()
	material.albedo_color = _addin.color if _addin else Color.WHITE
	material.roughness = 0.3
	var look_name: String = str(Look.keys()[look]).capitalize()
	for child: Node in get_children():
		var group := child as Node3D
		if group == null or not String(group.name).ends_with("Look"):
			continue
		group.visible = String(group.name) == look_name + "Look"
		var body := group.get_node_or_null("Body") as MeshInstance3D
		if body:
			body.material_override = material
	_tag.text = get_display_name()


func get_display_name() -> String:
	return _addin.display_name if _addin else String(add_in_id).capitalize()


func get_extra_flag() -> int:
	return _addin.flag if _addin else 0


func is_milk() -> bool:
	return _addin != null and _addin.is_milk()


func get_prompt(player: Player) -> String:
	var count: int = GameManager.get_item_count(add_in_id)
	var lower_name := get_display_name().to_lower()
	if not GameManager.is_addin_unlocked(_addin):
		return "%s. Unlock it in the shop computer's catalog" % get_display_name()
	var pitcher := player.held_item as MilkPitcher
	if pitcher and is_milk():
		if pitcher.has_milk():
			return "The pitcher already has milk"
		if count <= 0:
			return "Out of %s. Restock at the shop computer" % lower_name
		return "Pour %s into the pitcher (%d left)" % [lower_name, count]
	var cup := player.held_item as Cup
	if cup == null:
		return "%s (%d left). Hold a cup to add some" % [get_display_name(), count]
	if is_milk() and cup.has_any_milk():
		return "This cup already has milk"
	if cup.has_extra(get_extra_flag()):
		return "This cup already has %s" % lower_name
	if count <= 0:
		return "Out of %s. Restock at the shop computer" % lower_name
	return "Add %s (%d left)" % [lower_name, count]


func can_interact(player: Player) -> bool:
	if not is_focusable(player) or not GameManager.is_addin_unlocked(_addin) or not GameManager.has_item(add_in_id):
		return false
	var pitcher := player.held_item as MilkPitcher
	if pitcher:
		return is_milk() and not pitcher.has_milk()
	var cup := player.held_item as Cup
	if cup == null or cup.has_extra(get_extra_flag()):
		return false
	return not (is_milk() and cup.has_any_milk())


func _on_interact(player: Player) -> void:
	if not can_interact(player) or not GameManager.try_consume_item(add_in_id):
		return
	var pitcher := player.held_item as MilkPitcher
	if pitcher:
		pitcher.fill_milk(get_extra_flag())
	else:
		(player.held_item as Cup).add_extra(get_extra_flag())
	Audio.play(&"scoop" if look == Look.TIN or add_in_id == &"sugar" else &"pump", self)
