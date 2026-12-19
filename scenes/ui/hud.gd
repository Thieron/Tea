class_name HUD
extends Control
## On-screen info while playing: crosshair and "[E] ..." prompt, cash and XP, the clock,
## open orders, toasts, the end-of-day summary and the pause menu.
## Main sets `player` and `order_board`, and listens to the pause menu signals.

signal resume_requested
signal main_menu_requested
signal quit_requested

const FOCUS_COLOR := Color("ffd49a")
const IDLE_CROSSHAIR := Color(1.0, 1.0, 1.0, 0.8)
const PROMPT_READY := Color(1.0, 1.0, 1.0, 1.0)
const PROMPT_HINT := Color(1.0, 1.0, 1.0, 0.6)

var player: Player
var order_board: OrderBoard:
	set(value):
		order_board = value
		if is_node_ready():
			_connect_order_board()

@onready var _crosshair: Panel = $Crosshair
@onready var _prompt: Label = $Prompt
@onready var _wallet: PanelContainer = $Wallet
@onready var _cash_label: Label = $Wallet/HBox/CashLabel
@onready var _xp_label: Label = $Wallet/HBox/XPLabel
@onready var _clock_pill: PanelContainer = $ClockPill
@onready var _clock_label: Label = $ClockPill/ClockLabel
@onready var _orders_panel: PanelContainer = $OrdersPanel
@onready var _orders_list: VBoxContainer = $OrdersPanel/VBox/List
@onready var _summary_panel: PanelContainer = $DaySummary
@onready var _summary_title: Label = $DaySummary/VBox/Title
@onready var _summary_body: Label = $DaySummary/VBox/Body
@onready var _toast: Label = $Toast
@onready var _controls_hint: Label = $ControlsHint
@onready var _held_label: Label = $HeldLabel
@onready var _pause_menu: Control = $PauseMenu
@onready var _resume_button: Button = $PauseMenu/Center/Panel/VBox/ResumeButton
@onready var _main_menu_button: Button = $PauseMenu/Center/Panel/VBox/MainMenuButton
@onready var _quit_button: Button = $PauseMenu/Center/Panel/VBox/QuitButton
@onready var _volume_sliders := {
	&"Music": $PauseMenu/Center/Panel/VBox/Volumes/MusicSlider,
	&"Ambience": $PauseMenu/Center/Panel/VBox/Volumes/AmbienceSlider,
	&"Effects": $PauseMenu/Center/Panel/VBox/Volumes/EffectsSlider,
}

var _crosshair_style := StyleBoxFlat.new()
var _toast_tween: Tween
var _summary_tween: Tween
var _gameplay_visible: bool = true
var _last_target: Interactable = null


func _ready() -> void:
	_crosshair_style.bg_color = IDLE_CROSSHAIR
	_crosshair_style.set_corner_radius_all(8)
	_crosshair.add_theme_stylebox_override("panel", _crosshair_style)
	for pill: PanelContainer in [_wallet, _clock_pill, _orders_panel]:
		pill.add_theme_stylebox_override("panel", _make_pill_style())

	GameManager.cash_changed.connect(_on_cash_changed)
	GameManager.xp_changed.connect(_on_xp_changed)
	_on_cash_changed(GameManager.cash, 0)
	_on_xp_changed(GameManager.xp, 0)
	ShopClock.minute_ticked.connect(_on_minute_ticked)
	ShopClock.state_changed.connect(_update_clock)
	ShopClock.weather_changed.connect(_on_weather_changed)
	_update_clock()

	_toast.modulate.a = 0.0
	_summary_panel.hide()
	_orders_panel.hide()
	_pause_menu.hide()
	_resume_button.pressed.connect(func() -> void: resume_requested.emit())
	_main_menu_button.pressed.connect(func() -> void: main_menu_requested.emit())
	_quit_button.pressed.connect(func() -> void: quit_requested.emit())
	for bus: StringName in _volume_sliders:
		var slider: HSlider = _volume_sliders[bus]
		slider.value = Audio.get_volume(bus)
		slider.value_changed.connect(func(value: float) -> void: Audio.set_volume(bus, value))
	_connect_order_board()


func _process(_delta: float) -> void:
	var target: Interactable = player.get_focused_interactable() if player else null
	if target:
		_prompt.text = "[E]  %s" % target.get_prompt(player)
		_prompt.modulate = PROMPT_READY if target.can_interact(player) else PROMPT_HINT
		var swap_target: Holdable = player.get_swap_target()
		if swap_target:
			_prompt.text += "     [R]  Swap for %s" % swap_target.describe()
			_prompt.modulate = PROMPT_READY
	_prompt.visible = _gameplay_visible and target != null and _prompt.text != "[E]  "
	var held: Holdable = (player.held_item as Holdable) if player else null
	_held_label.visible = _gameplay_visible and held != null
	if held:
		_held_label.text = "Holding: %s" % held.describe()
	if target != _last_target:
		_last_target = target
		_crosshair_style.bg_color = FOCUS_COLOR if target else IDLE_CROSSHAIR
		_crosshair.scale = Vector2.ONE * (1.6 if target else 1.0)


# --- Toasts and summary -----------------------------------------------------

func show_toast(message: String, seconds: float = 2.5) -> void:
	_toast.text = message
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.2)
	_toast_tween.tween_interval(seconds)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)


func show_day_summary(day: int, summary: Dictionary) -> void:
	var drinks := int(summary.get("drinks", 0))
	_summary_title.text = "%s is wrapping up" % Seasons.date_text(day)
	if drinks == 0:
		_summary_body.text = "A quiet day. Flip the sign to OPEN whenever you're ready for tomorrow."
	else:
		_summary_body.text = "You served %d order%s, earned $%d and %d XP.\nFlip the sign to OPEN whenever you're ready for tomorrow." % [
			drinks, "" if drinks == 1 else "s", int(summary.get("cash", 0)), int(summary.get("xp", 0))]
	_summary_panel.modulate.a = 0.0
	_summary_panel.show()
	if _summary_tween:
		_summary_tween.kill()
	_summary_tween = create_tween()
	_summary_tween.tween_property(_summary_panel, "modulate:a", 1.0, 0.4)
	_summary_tween.tween_interval(7.0)
	_summary_tween.tween_property(_summary_panel, "modulate:a", 0.0, 0.8)
	_summary_tween.tween_callback(_summary_panel.hide)


# --- Menus ------------------------------------------------------------------

## Hide the crosshair, prompt and hints while a menu is open.
func set_gameplay_visible(value: bool) -> void:
	_gameplay_visible = value
	_crosshair.visible = value
	_controls_hint.visible = value
	_held_label.visible = value
	if not value:
		_prompt.visible = false


func show_pause_menu(value: bool) -> void:
	_pause_menu.visible = value
	set_gameplay_visible(not value)
	if value:
		_resume_button.grab_focus()


func is_pause_menu_open() -> bool:
	return _pause_menu.visible


# --- Clock ------------------------------------------------------------------

func _on_minute_ticked(_minute: int) -> void:
	_update_clock()


func _on_weather_changed(_weather: int) -> void:
	_update_clock()


## The date lives on the wall calendar; up here it's the weather, the time and the sign.
func _update_clock() -> void:
	var state := "OPEN" if ShopClock.is_open else "CLOSED"
	var text := "%s  ·  %s  ·  %s" % [ShopClock.get_weather_name(), ShopClock.format_time(ShopClock.minute), state]
	_clock_label.text = text


# --- Orders -----------------------------------------------------------------

func _connect_order_board() -> void:
	if order_board == null:
		return
	if not order_board.order_added.is_connected(_on_orders_changed):
		order_board.order_added.connect(_on_orders_changed)
		order_board.order_removed.connect(_on_orders_changed)
	_rebuild_orders()


func _on_orders_changed(_order: ShopOrder) -> void:
	_rebuild_orders()


func _rebuild_orders() -> void:
	for child: Node in _orders_list.get_children():
		_orders_list.remove_child(child)
		child.queue_free()
	if order_board == null or order_board.orders.is_empty():
		_orders_panel.hide()
		return
	for order: ShopOrder in order_board.orders:
		var label := Label.new()
		var where := "Practice" if order.is_practice else CustomerSeat.place_name_for(order.seat_index)
		label.text = "%s:  %s  ($%d)" % [where, order.get_text(), order.get_price()]
		_orders_list.add_child(label)
	_orders_panel.show()
	_orders_panel.reset_size()  # Shrink back after orders are served.


# --- Wallet -----------------------------------------------------------------

func _on_cash_changed(total: int, delta: int) -> void:
	_cash_label.text = "$%d" % total
	if delta != 0:
		_pop(_cash_label)


func _on_xp_changed(total: int, delta: int) -> void:
	_xp_label.text = "%d XP" % total
	if delta != 0:
		_pop(_xp_label)


func _pop(label: Label) -> void:
	label.pivot_offset = label.size * 0.5
	label.scale = Vector2.ONE * 1.3
	var tween := create_tween()
	tween.tween_property(label, "scale", Vector2.ONE, 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _make_pill_style() -> StyleBoxFlat:
	var pill := StyleBoxFlat.new()
	pill.bg_color = Color(0.945, 0.925, 0.886, 0.92)
	pill.border_color = Color("d4973f")
	pill.set_border_width_all(2)
	pill.set_corner_radius_all(14)
	pill.content_margin_left = 16.0
	pill.content_margin_right = 16.0
	pill.content_margin_top = 6.0
	pill.content_margin_bottom = 6.0
	return pill
