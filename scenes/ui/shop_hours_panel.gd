class_name ShopHoursPanel
extends Control
## Set when the shop opens and closes, and how fast the day goes.
## Changes apply right away (ShopClock clamps them to sensible values).

signal closed

## Each click moves opening or closing time by this many minutes.
const STEP_MINUTES: int = 30

@onready var _open_value: Label = $Center/Panel/VBox/OpenRow/Value
@onready var _close_value: Label = $Center/Panel/VBox/CloseRow/Value
@onready var _speed_value: Label = $Center/Panel/VBox/SpeedRow/Value
@onready var _open_earlier: Button = $Center/Panel/VBox/OpenRow/Earlier
@onready var _open_later: Button = $Center/Panel/VBox/OpenRow/Later
@onready var _close_earlier: Button = $Center/Panel/VBox/CloseRow/Earlier
@onready var _close_later: Button = $Center/Panel/VBox/CloseRow/Later
@onready var _speed_slower: Button = $Center/Panel/VBox/SpeedRow/Earlier
@onready var _speed_faster: Button = $Center/Panel/VBox/SpeedRow/Later
@onready var _done_button: Button = $Center/Panel/VBox/DoneButton


func _ready() -> void:
	hide()
	var step := STEP_MINUTES
	_open_earlier.pressed.connect(func() -> void: _change_hours(-step, 0))
	_open_later.pressed.connect(func() -> void: _change_hours(step, 0))
	_close_earlier.pressed.connect(func() -> void: _change_hours(0, -step))
	_close_later.pressed.connect(func() -> void: _change_hours(0, step))
	_speed_slower.pressed.connect(func() -> void: ShopClock.set_speed(ShopClock.speed - 1))
	_speed_faster.pressed.connect(func() -> void: ShopClock.set_speed(ShopClock.speed + 1))
	_done_button.pressed.connect(close_panel)
	ShopClock.state_changed.connect(_refresh)


func open_panel() -> void:
	_refresh()
	show()
	_done_button.grab_focus()


func close_panel() -> void:
	if not visible:
		return
	hide()
	closed.emit()


func _change_hours(open_delta: int, close_delta: int) -> void:
	ShopClock.set_hours(ShopClock.open_minute + open_delta, ShopClock.close_minute + close_delta)


func _refresh() -> void:
	_open_value.text = ShopClock.format_time(ShopClock.open_minute)
	_close_value.text = ShopClock.format_time(ShopClock.close_minute)
	_speed_value.text = ShopClock.get_speed_name()
