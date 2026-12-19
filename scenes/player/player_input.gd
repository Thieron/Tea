class_name PlayerInput
extends RefCounted
## Default key bindings, added at startup only if they aren't already in
## Project > Project Settings > Input Map. To rebind keys, add an action with the same
## name in the Input Map; yours wins and these defaults are skipped.
##
## Physical key codes are used, so WASD stays in the same place on AZERTY keyboards.


static func ensure_actions() -> void:
	_ensure(&"move_forward", [_key(KEY_W), _key(KEY_UP)])
	_ensure(&"move_back", [_key(KEY_S), _key(KEY_DOWN)])
	_ensure(&"move_left", [_key(KEY_A), _key(KEY_LEFT)])
	_ensure(&"move_right", [_key(KEY_D), _key(KEY_RIGHT)])
	_ensure(&"sprint", [_key(KEY_SHIFT)])
	_ensure(&"jump", [_key(KEY_SPACE)])
	_ensure(&"interact", [_key(KEY_E), _mouse(MOUSE_BUTTON_LEFT)])
	_ensure(&"swap", [_key(KEY_R), _mouse(MOUSE_BUTTON_RIGHT)])
	_ensure(&"pause", [_key(KEY_ESCAPE)])


static func _ensure(action: StringName, events: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for event: InputEvent in events:
		InputMap.action_add_event(action, event)


static func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	return event


static func _mouse(button: MouseButton) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	return event
