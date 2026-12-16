class_name EspressoMachine
extends Interactable
## The espresso machine.
##   Shots: put a cup on the drip tray and press E to pull a shot (uses one coffee bean).
##          Press again for a double.
##   Milk:  fill the milk pitcher at a milk jar or carton, then put it under the steam wand
##          (the spot on the right). Pick it up when it says "steamed" for lattes and mochas,
##          or wait until "foamy" for cappuccinos. Then pour it into the cup.
##   Water: an Americano is a shot topped up with hot water from the kettle.

@export var shot_seconds: float = 3.0
@export var beans_per_shot: int = 1

var _pulling: bool = false
var _progress: float = 0.0

@onready var _tray: PlacementSpot = $DripTray
@onready var _ring: ProgressRing = $ShotRing
@onready var _label: Label3D = $StatusLabel
@onready var _stream: CPUParticles3D = $Stream


func _ready() -> void:
	super._ready()
	_refresh()


func _process(delta: float) -> void:
	if not _pulling:
		return
	var cup := _get_cup()
	if cup == null or not cup.can_take_shot():
		# Cup taken away mid-shot: stop and give the beans back.
		_pulling = false
		_progress = 0.0
		GameManager.add_item(GameManager.COFFEE_BEANS, beans_per_shot)
		_refresh()
		return
	_progress += delta / shot_seconds
	if _progress >= 1.0:
		_pulling = false
		_progress = 0.0
		cup.add_shot()
		Audio.play(&"click", self)
	_refresh()


func _get_cup() -> Cup:
	return _tray.item as Cup


func get_prompt(player: Player) -> String:
	if _pulling:
		return "Pulling a shot... %d%%" % roundi(_progress * 100.0)
	var cup := _get_cup()
	var beans: int = GameManager.get_item_count(GameManager.COFFEE_BEANS)
	if cup == null:
		return "Put a cup on the drip tray to pull a shot" if player.is_holding() else \
			"Espresso Machine. Put a cup on the drip tray"
	if not cup.can_take_shot():
		return "That cup can't take another shot"
	if beans < beans_per_shot:
		return "Out of coffee beans. Restock at the shop computer"
	var which := "another shot (double)" if cup.shots > 0 else "an espresso shot"
	return "Pull %s (%d beans left)" % [which, beans]


func can_interact(player: Player) -> bool:
	var cup := _get_cup()
	return is_focusable(player) and not _pulling and cup != null and cup.can_take_shot() \
		and GameManager.has_item(GameManager.COFFEE_BEANS, beans_per_shot)


func _on_interact(_player: Player) -> void:
	if not GameManager.try_consume_item(GameManager.COFFEE_BEANS, beans_per_shot):
		return
	_pulling = true
	_progress = 0.0
	Audio.play(&"pump", self, -2.0)
	_refresh()


func _refresh() -> void:
	_ring.visible = _pulling
	_ring.set_ring(_progress, Color("c9a26b"))
	_stream.emitting = _pulling
	_label.text = "Pulling..." if _pulling else ""
