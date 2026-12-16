extends Control
## Title screen with three save slots.
##   Continue  - the shop you played most recently.
##   New Game  - pick a slot, name your shop, make your barista, open the doors.
##   Load Game - pick any saved shop (or delete one).

const GAME_SCENE := "res://scenes/main/main.tscn"

enum SlotMode { NEW_GAME, LOAD }

@onready var _home: Control = $Center/Home
@onready var _continue_button: Button = $Center/Home/VBox/ContinueButton
@onready var _new_button: Button = $Center/Home/VBox/NewGameButton
@onready var _load_button: Button = $Center/Home/VBox/LoadButton
@onready var _quit_button: Button = $Center/Home/VBox/QuitButton
@onready var _slots: Control = $Center/Slots
@onready var _slots_title: Label = $Center/Slots/VBox/Title
@onready var _slot_list: VBoxContainer = $Center/Slots/VBox/SlotList
@onready var _slots_back: Button = $Center/Slots/VBox/BackButton
@onready var _naming: Control = $Center/Naming
@onready var _name_edit: LineEdit = $Center/Naming/VBox/ShopName
@onready var _name_next: Button = $Center/Naming/VBox/Buttons/NextButton
@onready var _name_back: Button = $Center/Naming/VBox/Buttons/BackButton
@onready var _confirm: Control = $Center/Confirm
@onready var _confirm_label: Label = $Center/Confirm/VBox/Question
@onready var _confirm_yes: Button = $Center/Confirm/VBox/Buttons/YesButton
@onready var _confirm_no: Button = $Center/Confirm/VBox/Buttons/NoButton
@onready var _creator: CharacterCreator = $CharacterCreator

var _mode: SlotMode = SlotMode.LOAD
var _chosen_slot: int = 1
var _on_confirm: Callable


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_continue_button.pressed.connect(_on_continue_pressed)
	_new_button.pressed.connect(_open_slots.bind(SlotMode.NEW_GAME))
	_load_button.pressed.connect(_open_slots.bind(SlotMode.LOAD))
	_quit_button.pressed.connect(_on_quit_pressed)
	_slots_back.pressed.connect(_show_home)
	_name_next.pressed.connect(_on_name_next)
	_name_back.pressed.connect(_open_slots.bind(SlotMode.NEW_GAME))
	_name_edit.text_submitted.connect(_on_name_submitted)
	_name_edit.max_length = GameManager.MAX_SHOP_NAME_LENGTH
	_confirm_yes.pressed.connect(_on_confirm_yes)
	_confirm_no.pressed.connect(_on_confirm_no)
	_creator.closed.connect(_on_creator_closed)
	_show_home()


func _show_only(panel: Control) -> void:
	for child: Node in $Center.get_children():
		(child as Control).visible = child == panel


func _show_home() -> void:
	_show_only(_home)
	var latest: int = GameManager.get_most_recent_slot()
	_continue_button.visible = latest > 0
	_load_button.disabled = latest == 0
	if latest > 0:
		var summary: Dictionary = GameManager.get_slot_summary(latest)
		_continue_button.text = "Continue: %s (%s)" % [summary.get("shop_name", ""), Seasons.date_text(int(summary.get("day", 1)))]
		_continue_button.grab_focus()
	else:
		_new_button.grab_focus()


# --- Continue / Load --------------------------------------------------------

func _on_continue_pressed() -> void:
	_load_and_play(GameManager.get_most_recent_slot())


func _load_and_play(slot: int) -> void:
	if GameManager.load_slot(slot):
		get_tree().change_scene_to_file(GAME_SCENE)
	else:
		_ask("That save couldn't be read. It was set aside (see the saves folder).", Callable(), false)


func _open_slots(mode: SlotMode) -> void:
	_mode = mode
	_slots_title.text = "Choose a slot for your new shop" if mode == SlotMode.NEW_GAME else "Load a shop"
	for child: Node in _slot_list.get_children():
		_slot_list.remove_child(child)
		child.queue_free()
	for slot in range(1, GameManager.SLOT_COUNT + 1):
		_slot_list.add_child(_make_slot_row(slot))
	_show_only(_slots)
	_slots_back.grab_focus()


func _make_slot_row(slot: int) -> Control:
	var summary: Dictionary = GameManager.get_slot_summary(slot)
	var exists := bool(summary.get("exists", false))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var label := Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.custom_minimum_size = Vector2(320, 0)
	if exists:
		label.text = "Slot %d   %s\n%s  ·  $%d  ·  %d served  ·  %s" % [slot, summary.get("shop_name", ""),
			Seasons.date_text(int(summary.get("day", 1))), int(summary.get("cash", 0)), int(summary.get("served", 0)),
			_format_saved_at(float(summary.get("saved_at", 0.0)))]
	else:
		label.text = "Slot %d   (empty)" % slot
	row.add_child(label)
	if _mode == SlotMode.NEW_GAME:
		var use := Button.new()
		use.text = "Overwrite" if exists else "Start here"
		use.pressed.connect(_on_new_slot_chosen.bind(slot, exists))
		row.add_child(use)
	else:
		var load_button := Button.new()
		load_button.text = "Load"
		load_button.disabled = not exists
		load_button.pressed.connect(_load_and_play.bind(slot))
		row.add_child(load_button)
		var delete := Button.new()
		delete.text = "Delete"
		delete.disabled = not exists
		delete.pressed.connect(_on_delete_pressed.bind(slot, str(summary.get("shop_name", ""))))
		row.add_child(delete)
	return row


static func _format_saved_at(unix_time: float) -> String:
	if unix_time <= 0.0:
		return "never"
	var bias_minutes := int(Time.get_time_zone_from_system().get("bias", 0))
	var local := Time.get_datetime_dict_from_unix_time(int(unix_time) + bias_minutes * 60)
	return "%04d-%02d-%02d %02d:%02d" % [local.get("year", 0), local.get("month", 0), local.get("day", 0),
		local.get("hour", 0), local.get("minute", 0)]


func _on_delete_pressed(slot: int, shop: String) -> void:
	_ask("Delete \"%s\" in slot %d? This can't be undone." % [shop, slot], _delete_slot.bind(slot), true)


func _delete_slot(slot: int) -> void:
	GameManager.delete_slot(slot)
	_open_slots(SlotMode.LOAD)


# --- New game ---------------------------------------------------------------

func _on_new_slot_chosen(slot: int, exists: bool) -> void:
	_chosen_slot = slot
	if exists:
		var shop := str(GameManager.get_slot_summary(slot).get("shop_name", ""))
		_ask("Start over in slot %d? \"%s\" will be replaced." % [slot, shop], _open_naming, true)
	else:
		_open_naming()


func _open_naming() -> void:
	_name_edit.text = ""
	_name_edit.placeholder_text = GameManager.DEFAULT_SHOP_NAME
	_show_only(_naming)
	_name_edit.grab_focus()


func _on_name_submitted(_text: String) -> void:
	_on_name_next()


func _on_name_next() -> void:
	_show_only(null)
	_creator.open(true, false)


func _on_creator_closed(saved: bool) -> void:
	if not saved:
		_open_naming()
		return
	GameManager.start_new_game(_chosen_slot, _name_edit.text, _creator.get_working_appearance())
	get_tree().change_scene_to_file(GAME_SCENE)


# --- Confirm box ------------------------------------------------------------

## yes_no = false shows a single OK button (for messages).
func _ask(question: String, on_yes: Callable, yes_no: bool) -> void:
	_on_confirm = on_yes
	_confirm_label.text = question
	_confirm_yes.text = "Yes" if yes_no else "OK"
	_confirm_no.visible = yes_no
	_show_only(_confirm)
	if yes_no:
		_confirm_no.grab_focus()
	else:
		_confirm_yes.grab_focus()


func _on_confirm_yes() -> void:
	var action := _on_confirm
	_on_confirm = Callable()
	if action.is_valid():
		action.call()
	else:
		_show_home()


func _on_confirm_no() -> void:
	_on_confirm = Callable()
	_show_home()


func _on_quit_pressed() -> void:
	get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not _creator.visible and not _home.visible:
		get_viewport().set_input_as_handled()
		_show_home()
