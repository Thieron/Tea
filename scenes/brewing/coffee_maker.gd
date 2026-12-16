class_name CoffeeMaker
extends Interactable
## Drip coffee maker. Put the coffee pot on its warming plate, press E to brew (uses coffee
## beans), and a few seconds later the pot is full. Then pour it into cups.

@export var brew_seconds: float = 7.0
@export var beans_per_pot: int = 2

var _brewing: bool = false
var _progress: float = 0.0

@onready var _plate: PlacementSpot = $WarmingPlate
@onready var _ring: ProgressRing = $BrewRing
@onready var _label: Label3D = $StatusLabel
@onready var _drip: CPUParticles3D = $Drip


func _ready() -> void:
	super._ready()
	_refresh()


func _process(delta: float) -> void:
	if not _brewing:
		return
	if _get_pot() == null:
		return  # Pot taken away: wait until it's back.
	_progress += delta / brew_seconds
	if _progress >= 1.0:
		_brewing = false
		_progress = 0.0
		_get_pot().fill()
		Audio.play(&"click", self)
	_refresh()


func _get_pot() -> Carafe:
	return _plate.item as Carafe


func get_prompt(player: Player) -> String:
	if _brewing:
		return "Brewing... %d%%" % roundi(_progress * 100.0)
	var pot := _get_pot()
	var beans: int = GameManager.get_item_count(GameManager.COFFEE_BEANS)
	if pot == null:
		return "Put the coffee pot on the warming plate to brew"
	if not pot.is_empty():
		return "The pot still has coffee. Pour it (or empty it at the sink)"
	if beans < beans_per_pot:
		return "Out of coffee beans. Restock at the shop computer"
	if player.is_holding():
		return "Coffee Maker (%d beans left)" % beans
	return "Brew a pot of coffee (%d beans left)" % beans


func can_interact(player: Player) -> bool:
	var pot := _get_pot()
	return is_focusable(player) and not _brewing and pot != null and pot.is_empty() \
		and GameManager.has_item(GameManager.COFFEE_BEANS, beans_per_pot)


func _on_interact(_player: Player) -> void:
	if not GameManager.try_consume_item(GameManager.COFFEE_BEANS, beans_per_pot):
		return
	_brewing = true
	_progress = 0.0
	Audio.play(&"click", self)
	Audio.play(&"pour", self, -8.0)
	_refresh()


func _refresh() -> void:
	_ring.visible = _brewing
	_ring.set_ring(_progress, Color("c9a26b"))
	_drip.emitting = _brewing and _get_pot() != null
	_label.text = "Brewing..." if _brewing else ""
