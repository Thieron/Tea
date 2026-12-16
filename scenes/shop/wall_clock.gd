extends Node3D
## A wall clock that shows the shop's in-game time. Hands turn around the node's local Z axis.

@onready var _hour_hand: Node3D = $HourHand
@onready var _minute_hand: Node3D = $MinuteHand


func _process(_delta: float) -> void:
	var minutes: float = ShopClock.minute
	# Negative = clockwise when you look at the clock face.
	_minute_hand.rotation.z = -fposmod(minutes, 60.0) / 60.0 * TAU
	_hour_hand.rotation.z = -fposmod(minutes / 60.0, 12.0) / 12.0 * TAU
