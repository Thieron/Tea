class_name CharacterCreator
extends Control
## Character customization screen. Used from the main menu (with a turntable preview)
## and from the in-shop mirror (no preview: the real mirror shows your changes live).
##
## The option rows are built in code from CharacterAppearance's palettes and enums,
## so adding a colour or a hair style there shows up here automatically.

## Fired when the screen closes. saved = true if the player pressed Done.
signal closed(saved: bool)
## Fired on every change, and with the saved look again on Cancel, so the player's
## real body can preview the change in the mirror.
signal preview_changed(appearance: CharacterAppearance)

const SWATCH_SIZE := Vector2(30, 30)
const SELECTED_BORDER := Color("3b2a20")

@onready var _dim: ColorRect = $Dim
@onready var _preview_container: SubViewportContainer = $PreviewContainer
@onready var _model_pivot: Node3D = $PreviewContainer/PreviewViewport/ModelPivot
@onready var _preview_model: CharacterModel = $PreviewContainer/PreviewViewport/ModelPivot/CharacterModel
@onready var _panel: PanelContainer = $Panel
@onready var _hint: Label = $Panel/VBox/Hint
@onready var _options: VBoxContainer = $Panel/VBox/Scroll/Options
@onready var _randomize_button: Button = $Panel/VBox/Buttons/RandomizeButton
@onready var _cancel_button: Button = $Panel/VBox/Buttons/CancelButton
@onready var _done_button: Button = $Panel/VBox/Buttons/DoneButton

var _working: CharacterAppearance = CharacterAppearance.new()
var _swatch_rows: Array[Dictionary] = []
var _cycler_rows: Array[Dictionary] = []
var _dragging: bool = false
## false when making a barista for a new game: Done only hands the look back (see
## get_working_appearance()) instead of changing the current shop's barista.
var _commit_on_done: bool = true
var _auto_spin: bool = true


func _ready() -> void:
	hide()
	_build_rows()
	_randomize_button.pressed.connect(_on_randomize_pressed)
	_cancel_button.pressed.connect(cancel)
	_done_button.pressed.connect(_on_done_pressed)
	_preview_container.gui_input.connect(_on_preview_input)


func _process(delta: float) -> void:
	if visible and _preview_container.visible and _auto_spin and not _dragging:
		_model_pivot.rotate_y(delta * 0.4)


## show_preview: true on the main menu, false at the in-shop mirror.
## commit: false = don't change the current barista on Done (new game flow).
func open(show_preview: bool, commit: bool = true) -> void:
	_commit_on_done = commit
	_working = GameManager.appearance.duplicate() as CharacterAppearance
	_preview_container.visible = show_preview
	_dim.visible = show_preview
	_auto_spin = true
	# At the mirror, move the panel to the right edge so the mirror stays visible.
	_panel.anchor_left = 0.56 if show_preview else 0.64
	_panel.anchor_right = 0.96 if show_preview else 0.98
	_hint.text = "Drag the preview to turn around." if show_preview else "Watch the mirror while you choose."
	_on_working_changed()
	show()
	_done_button.grab_focus()


## Close without saving and put the old look back.
func cancel() -> void:
	if not visible:
		return
	hide()
	preview_changed.emit(GameManager.appearance)
	closed.emit(false)


func _on_done_pressed() -> void:
	if _commit_on_done:
		GameManager.set_appearance(_working)
	hide()
	closed.emit(true)


func get_working_appearance() -> CharacterAppearance:
	return _working.duplicate() as CharacterAppearance


func _on_randomize_pressed() -> void:
	_working.randomize_look()
	_on_working_changed()


# --- Building the option rows -----------------------------------------------

func _build_rows() -> void:
	_add_swatch_row("Skin tone", &"skin_tone", CharacterAppearance.SKIN_TONES)
	_add_cycler_row("Body", &"body_type", CharacterAppearance.names_of(CharacterAppearance.BodyType))
	_add_cycler_row("Height", &"height", CharacterAppearance.names_of(CharacterAppearance.Height))
	_add_cycler_row("Hair style", &"hair_style", CharacterAppearance.names_of(CharacterAppearance.HairStyle))
	_add_swatch_row("Hair colour", &"hair_color", CharacterAppearance.HAIR_COLORS)
	_add_cycler_row("Eyes", &"eye_style", CharacterAppearance.names_of(CharacterAppearance.EyeStyle))
	_add_swatch_row("Eye colour", &"eye_color", CharacterAppearance.EYE_COLORS)
	_add_cycler_row("Mouth", &"mouth", CharacterAppearance.names_of(CharacterAppearance.Mouth))
	_add_cycler_row("Cheeks", &"cheeks", CharacterAppearance.names_of(CharacterAppearance.Cheeks))
	_add_cycler_row("Facial hair", &"facial_hair", CharacterAppearance.names_of(CharacterAppearance.FacialHair))
	_add_cycler_row("Top", &"top", CharacterAppearance.names_of(CharacterAppearance.Top))
	_add_swatch_row("Top colour", &"shirt_color", CharacterAppearance.CLOTHING_COLORS)
	_add_cycler_row("Apron", &"apron_style", CharacterAppearance.names_of(CharacterAppearance.ApronStyle))
	_add_swatch_row("Apron colour", &"apron_color", CharacterAppearance.CLOTHING_COLORS)
	_add_cycler_row("Bottoms", &"bottoms", CharacterAppearance.names_of(CharacterAppearance.Bottoms))
	_add_swatch_row("Bottoms colour", &"pants_color", CharacterAppearance.PANTS_COLORS)
	_add_swatch_row("Shoes", &"shoe_color", CharacterAppearance.SHOE_COLORS)
	_add_cycler_row("Accessory", &"accessory", CharacterAppearance.names_of(CharacterAppearance.Accessory))
	_add_swatch_row("Accessory colour", &"accessory_color", CharacterAppearance.ACCESSORY_COLORS)


func _add_row_title(title: String) -> void:
	var label := Label.new()
	label.text = title
	_options.add_child(label)


func _add_swatch_row(title: String, property: StringName, hex_codes: Array) -> void:
	_add_row_title(title)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	_options.add_child(flow)
	var buttons: Array[Button] = []
	var colors: Array[Color] = CharacterAppearance.palette(hex_codes)
	for color: Color in colors:
		var button := Button.new()
		button.custom_minimum_size = SWATCH_SIZE
		button.focus_mode = Control.FOCUS_NONE
		button.tooltip_text = "#" + color.to_html(false)
		button.pressed.connect(_on_swatch_pressed.bind(property, color))
		flow.add_child(button)
		buttons.append(button)
	_swatch_rows.append({"property": property, "buttons": buttons, "colors": colors})


func _add_cycler_row(title: String, property: StringName, names: PackedStringArray) -> void:
	_add_row_title(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var previous := Button.new()
	previous.text = "<"
	previous.custom_minimum_size = Vector2(44, 0)
	var value_label := Label.new()
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var next := Button.new()
	next.text = ">"
	next.custom_minimum_size = Vector2(44, 0)
	previous.pressed.connect(_on_cycle_pressed.bind(property, names.size(), -1))
	next.pressed.connect(_on_cycle_pressed.bind(property, names.size(), 1))
	row.add_child(previous)
	row.add_child(value_label)
	row.add_child(next)
	_options.add_child(row)
	_cycler_rows.append({"property": property, "label": value_label, "names": names})


# --- Reacting to choices ----------------------------------------------------

func _on_swatch_pressed(property: StringName, color: Color) -> void:
	_working.set(property, color)
	_on_working_changed()


func _on_cycle_pressed(property: StringName, count: int, step: int) -> void:
	var current: int = _working.get(property)
	_working.set(property, posmod(current + step, count))
	_on_working_changed()


func _on_working_changed() -> void:
	for row: Dictionary in _swatch_rows:
		var chosen: Color = _working.get(row["property"])
		var buttons: Array[Button] = row["buttons"]
		var colors: Array[Color] = row["colors"]
		for i in buttons.size():
			_style_swatch(buttons[i], colors[i], colors[i].is_equal_approx(chosen))
	for row: Dictionary in _cycler_rows:
		var names: PackedStringArray = row["names"]
		var label: Label = row["label"]
		var index: int = _working.get(row["property"])
		label.text = names[index]
	_preview_model.apply_appearance(_working)
	preview_changed.emit(_working)


func _style_swatch(button: Button, color: Color, selected: bool) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(15)
	style.set_border_width_all(3 if selected else 1)
	style.border_color = SELECTED_BORDER if selected else Color(0.0, 0.0, 0.0, 0.25)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, style)


func _on_preview_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT:
		_dragging = click.pressed
		_auto_spin = false
		return
	var motion := event as InputEventMouseMotion
	if motion and _dragging:
		_model_pivot.rotate_y(motion.relative.x * 0.01)
