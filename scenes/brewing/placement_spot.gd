class_name PlacementSpot
extends Interactable
## A spot on a counter, shelf or appliance where a carried item can be put down.
## Only targetable while you're carrying something it accepts and it's empty.
## An item placed under this node in the editor (like the teapot) starts on the spot.
##
## Some spots belong to an appliance (station): the kettle boils on "kettle_base", the coffee
## pot brews on "warming_plate", milk steams on "steam_wand", espresso pours on "drip_tray",
## food cooks on "oven" and "griddle". Items check their spot's station themselves.

signal item_placed(item: Holdable)
signal item_removed(item: Holdable)

const COASTER_HEIGHT: float = 0.006

## Which kinds of item can go here.
@export_flags("Cup", "Teapot", "Tin", "Kettle", "Coffee Pot", "Milk Pitcher", "Plate", "Goods") var accepts: int = Holdable.ALL_KINDS
@export var show_coaster: bool = true
@export var coaster_color: Color = Color("f1ece2")
## Added to the prompt, e.g. "on the prep mat".
@export var place_suffix: String = ""
## The kettle only boils while sitting on a spot with this ticked. (Same as station "kettle_base".)
@export var is_kettle_base: bool = false
## What appliance this spot is part of, if any (see above).
@export var station: StringName = &""

var item: Holdable = null

@onready var _coaster: MeshInstance3D = $Coaster


func _ready() -> void:
	super._ready()
	highlight_root = self
	if is_kettle_base:
		station = &"kettle_base"
	_coaster.visible = show_coaster
	var material := StandardMaterial3D.new()
	material.albedo_color = coaster_color
	material.roughness = 0.9
	_coaster.material_override = material
	for child: Node in get_children():
		if child is Holdable:
			place(child as Holdable)
			break


func is_station(station_name: StringName) -> bool:
	return station == station_name


## Free, visible (a spot inside equipment you haven't bought is hidden) and accepts the item.
func can_take(holdable: Holdable) -> bool:
	return item == null and is_visible_in_tree() and accepts_item(holdable)


func is_focusable(player: Player) -> bool:
	return super.is_focusable(player) and item == null and player.is_holding()


func accepts_item(holdable: Holdable) -> bool:
	return holdable != null and (accepts & holdable.kind) != 0


func get_prompt(player: Player) -> String:
	var held := player.held_item as Holdable
	if held == null:
		return ""
	if not accepts_item(held):
		return "The %s doesn't go here" % held.item_name
	return ("Put down %s %s" % [held.item_name, place_suffix]).strip_edges()


func can_interact(player: Player) -> bool:
	return is_focusable(player) and accepts_item(player.held_item as Holdable)


func _on_interact(player: Player) -> void:
	var held := player.release_held() as Holdable
	if held:
		place(held)
		Audio.play(&"place", self, -3.0)


func place(holdable: Holdable) -> void:
	item = holdable
	var parent := holdable.get_parent()
	if parent == null:
		add_child(holdable)
	elif parent != self:
		holdable.reparent(self, false)
	holdable.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, COASTER_HEIGHT if show_coaster else 0.0, 0.0))
	holdable.on_placed(self)
	set_targetable(false)
	item_placed.emit(holdable)


## Called by the item when it's picked up (or used up).
func release_item() -> void:
	var old_item := item
	item = null
	set_targetable(true)
	if old_item:
		item_removed.emit(old_item)
