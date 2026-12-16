extends Node3D
## Shows this node (and everything under it) only once the matching upgrade is bought at the
## shop computer. It pops in when you buy it. Used for decorations and for equipment (the
## espresso machine, fridge, stove, extra kettles...).
## Put it on any model you want to sell and set upgrade_id to the UpgradeItem's id.
## Hidden items can't be used: interactables check is_visible_in_tree().
## Seasonal decorations set season: they come out only in that season (bought or not, they're
## packed away the rest of the year).

@export var upgrade_id: StringName = &""
## Show this only while the upgrade is NOT owned (e.g. a plain cabinet where the stove will go).
@export var show_when_missing: bool = false
## Only shown in this season (Any season = all year).
@export_enum("Any season:-1", "Spring:0", "Summer:1", "Autumn:2", "Winter:3") var season: int = -1
## Also switch the collision of CSG shapes under this node on and off with it, so hidden
## equipment doesn't block anything (and its replacement doesn't block it).
@export var toggle_collision: bool = false
## Optional child that gently "breathes" (scales up and down), e.g. the shop cat's body.
@export var breathing_path: NodePath
## Optional looping sound from Audio.LOOPS (e.g. &"cat_purr"), heard only up close.
@export var loop_sound: StringName = &""
@export var loop_sound_volume_db: float = -10.0
## How far away the loop can be heard (metres).
@export var loop_sound_distance: float = 4.0

var _breathing: Node3D
var _sound: AudioStreamPlayer3D
var _time: float = 0.0


func _ready() -> void:
	_breathing = get_node_or_null(breathing_path) as Node3D
	if loop_sound != &"":
		_sound = AudioStreamPlayer3D.new()
		_sound.stream = Audio.get_loop_stream(loop_sound)
		_sound.bus = &"Effects"
		_sound.unit_size = loop_sound_distance * 0.2
		_sound.max_distance = loop_sound_distance
		_sound.volume_db = loop_sound_volume_db
		add_child(_sound)
	GameManager.upgrade_acquired.connect(_on_upgrade_acquired)
	GameManager.state_reloaded.connect(_refresh)
	if season >= 0:
		ShopClock.season_changed.connect(_on_season_changed)
	_refresh()


func _process(delta: float) -> void:
	if _breathing == null or not visible:
		return
	_time += delta
	var breath := 1.0 + 0.04 * sin(_time * 1.8)
	_breathing.scale = Vector3(1.0, breath, 1.0)


func _refresh() -> void:
	visible = GameManager.has_upgrade(upgrade_id) != show_when_missing and _in_season()
	_update_collision()
	_update_sound()


func _update_collision() -> void:
	if not toggle_collision:
		return
	for node: Node in find_children("*", "CSGShape3D", true, false):
		var shape := node as CSGShape3D
		if shape.is_root_shape() and shape.use_collision != visible:
			shape.use_collision = visible


func _update_sound() -> void:
	if _sound == null or _sound.stream == null:
		return
	if visible and not _sound.playing:
		_sound.play()
	elif not visible and _sound.playing:
		_sound.stop()


func _in_season() -> bool:
	return season < 0 or season == ShopClock.get_season()


func _on_season_changed(_current: int) -> void:
	_refresh()


func _on_upgrade_acquired(acquired_id: StringName) -> void:
	if acquired_id != upgrade_id:
		return
	if show_when_missing or not _in_season():
		_refresh()
		return
	visible = true
	_update_collision()
	_update_sound()
	scale = Vector3.ONE * 0.01
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
