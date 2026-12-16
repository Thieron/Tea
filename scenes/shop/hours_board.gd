class_name HoursBoard
extends Interactable
## Chalkboard by the door showing the shop hours. Use it to open the Shop Hours panel
## (Main listens to hours_requested).

signal hours_requested

@onready var _text: Label3D = $Text


func _ready() -> void:
	super._ready()
	ShopClock.state_changed.connect(_refresh)
	_refresh()


func get_prompt(_player: Player) -> String:
	return "Change shop hours"


func _on_interact(_player: Player) -> void:
	hours_requested.emit()


func _refresh() -> void:
	_text.text = "SHOP HOURS\n%s - %s\nDay %d" % [
		ShopClock.format_time(ShopClock.open_minute),
		ShopClock.format_time(ShopClock.close_minute),
		ShopClock.day,
	]
