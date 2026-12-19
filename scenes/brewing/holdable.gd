class_name Holdable
extends Interactable
## Something the player can carry: a cup, a teapot, a tea tin, a kettle, the coffee pot,
## the milk pitcher, a plate.
##
## The item's root is this Area3D, so looking at any part of it targets it. Items only ever
## sit in the player's hands or on a PlacementSpot: no physics, nothing to knock over or lose.
## Subclasses add "use what you're holding on me" actions by overriding get_prompt(),
## can_interact() and _on_interact(), and call super for plain pick-up.

const KIND_CUP: int = 1
const KIND_TEAPOT: int = 2
const KIND_TIN: int = 4
const KIND_KETTLE: int = 8
const KIND_CARAFE: int = 16
const KIND_PITCHER: int = 32
const KIND_PLATE: int = 64
## Take-home goods from the Accessory Shelf (mugs, gift teapots, bags of tea and coffee).
const KIND_GOODS: int = 128
const ALL_KINDS: int = 255
## Every Holdable joins this group so CounterSaver can find them.
const GROUP := &"holdables"

## What kind of item this is. PlacementSpots use it to decide what they accept.
@export_flags("Cup", "Teapot", "Tin", "Kettle", "Coffee Pot", "Milk Pitcher", "Plate", "Goods") var kind: int = KIND_CUP
@export var item_name: String = "item"
## Where the item sits in your hand, relative to the player's HoldPoint.
@export var hold_offset: Vector3 = Vector3.ZERO
@export var hold_rotation_degrees: Vector3 = Vector3.ZERO
## Items that are part of the shop (kettles, teapots, the coffee pot...) need a unique id so
## CounterSaver can put each one back where you left it. Cups, plates and tins leave it empty.
@export var save_id: StringName = &""

var current_spot: PlacementSpot = null
var is_held: bool = false

var _delivered: bool = false


func _ready() -> void:
	super._ready()
	highlight_root = self
	add_to_group(GROUP)


## Short description shown in prompts, e.g. "Iced Sencha with Honey". Override for contents.
func describe() -> String:
	return item_name


func get_prompt(player: Player) -> String:
	if player.is_holding():
		return sentence_case(describe())  # Hands full: just say what it is.
	return "Pick up %s" % describe()


static func sentence_case(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


func can_interact(player: Player) -> bool:
	return super.can_interact(player) and not player.is_holding()


func _on_interact(player: Player) -> void:
	pick_up(player)


func pick_up(player: Player) -> void:
	if player.is_holding():
		return
	if current_spot:
		current_spot.release_item()
		current_spot = null
	set_focused(false)
	player.hold(self)
	Audio.play(&"pickup", self, -4.0)
	is_held = true
	position = hold_offset
	rotation_degrees = hold_rotation_degrees
	set_targetable(false)
	_on_held_changed()


## Called by PlacementSpot after it has moved the item onto itself.
func on_placed(spot: PlacementSpot) -> void:
	current_spot = spot
	is_held = false
	set_targetable(true)
	_on_held_changed()


# --- Emptying at the sink ---------------------------------------------------

## Override: true if there's something in it the sink can pour out or scrape off.
func can_be_emptied() -> bool:
	return false


## Override: pour out / scrape off / rinse.
func empty_out() -> void:
	pass


## What the sink prompt says, e.g. "Pour out the Iced Sencha".
func get_empty_prompt() -> String:
	return "Rinse the %s" % item_name


# --- Handing over to a customer ---------------------------------------------

## True while a customer is taking it away (it shouldn't be saved any more).
func is_delivered() -> bool:
	return _delivered


## A customer took it (or a practice order was served): shrink it away and free its spot.
func deliver() -> void:
	if _delivered:
		return
	mark_delivered()
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ONE * 0.01, 0.35).set_delay(0.5)
	tween.tween_callback(queue_free)


## Taken by a customer who keeps it for a while (they free it themselves later).
func mark_delivered() -> void:
	_delivered = true
	set_targetable(false)
	if current_spot:
		current_spot.release_item()
		current_spot = null


# --- Saving -----------------------------------------------------------------

## What to remember about this item between sessions (contents, state). Override.
func get_save_data() -> Dictionary:
	return {}


## Restores what get_save_data() returned. Override.
func apply_save_data(_data: Dictionary) -> void:
	pass


## Override to react to being picked up or put down (e.g. hide labels while carried).
func _on_held_changed() -> void:
	pass
