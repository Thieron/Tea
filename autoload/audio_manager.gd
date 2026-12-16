extends Node
## Music, ambience and sound effects. Registered as the Autoload "Audio" (after ShopClock).
##
##  - Music: two soft lo-fi loops. The daytime one plays until late afternoon, then it
##    crossfades to the slower evening one. It plays on the main menu too.
##  - Ambience: street sounds with birds by day and crickets at night, louder when you step
##    outside. Only while the shop scene is running (Main sets ambience_enabled).
##  - Effects: Audio.play(&"pour", some_node) plays a sound at that node's spot in the world.
##    Audio.play(&"ui_click") with no node plays it flat, like a menu sound.
##  - Every button click in any menu makes a soft tick automatically.
##
## All audio files were synthesized for this project (see audio/README.txt). Missing files are
## skipped quietly, so you can delete or replace any of them.
## Volumes (0..1 per bus) are saved to user://settings.json from the pause menu sliders.

const SETTINGS_PATH := "user://settings.json"
const BUSES := [&"Music", &"Ambience", &"Effects"]
const DEFAULT_VOLUMES := {&"Music": 0.5, &"Ambience": 0.6, &"Effects": 0.8}

const MUSIC := {
	&"day": "res://audio/music/day_lofi.ogg",
	&"evening": "res://audio/music/evening_lofi.ogg",
}
const AMBIENCE := {
	&"day": "res://audio/ambience/street_day.ogg",
	&"night": "res://audio/ambience/street_night.ogg",
	&"rain": "res://audio/ambience/rain.ogg",
}
const LOOPS := {
	&"car_engine": "res://audio/ambience/car_engine.ogg",
	&"kettle_boil": "res://audio/ambience/kettle_boil.ogg",
	&"cat_purr": "res://audio/ambience/cat_purr.ogg",
	&"fire_crackle": "res://audio/ambience/fire_crackle.ogg",
}
const SFX_DIR := "res://audio/sfx/"
const SFX_NAMES := [
	"pickup", "place", "pour", "scoop", "click", "pump", "ice", "door_bell", "register",
	"desk_bell", "order", "sparkle", "unlock", "knock", "step", "ui_click", "sip",
]

const EVENING_MUSIC_HOUR: float = 17.5
const MORNING_MUSIC_HOUR: float = 6.0
const MUSIC_FADE_SECONDS: float = 4.0
## Ambience is this much quieter inside the shop than out on the sidewalk.
const INDOOR_AMBIENCE_DB: float = -9.0
const SILENT_DB: float = -60.0
const POOL_3D_SIZE: int = 16
const POOL_2D_SIZE: int = 4

## Main turns this on while the shop is on screen.
var ambience_enabled: bool = false

var _volumes: Dictionary = {}
var _sfx: Dictionary = {}  # name -> AudioStream
var _pool_3d: Array[AudioStreamPlayer3D] = []
var _pool_2d: Array[AudioStreamPlayer] = []
var _next_3d: int = 0
var _next_2d: int = 0
var _music_players: Array[AudioStreamPlayer] = []
var _active_music: int = 0
var _music_key: StringName = &""
var _ambience_day: AudioStreamPlayer
var _ambience_night: AudioStreamPlayer
var _ambience_rain: AudioStreamPlayer
var _outdoor_mix: float = 0.0
var _rain_mix: float = 0.0
var _snow_mix: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # Music keeps playing in the pause menu.
	_setup_buses()
	_load_settings()
	for sound_name: String in SFX_NAMES:
		var path := SFX_DIR + sound_name + ".wav"
		if ResourceLoader.exists(path):
			_sfx[StringName(sound_name)] = load(path)
	for i in POOL_3D_SIZE:
		var player := AudioStreamPlayer3D.new()
		player.bus = &"Effects"
		player.unit_size = 4.0
		player.max_distance = 30.0
		add_child(player)
		_pool_3d.append(player)
	for i in POOL_2D_SIZE:
		var flat := AudioStreamPlayer.new()
		flat.bus = &"Effects"
		add_child(flat)
		_pool_2d.append(flat)
	for i in 2:
		var music := AudioStreamPlayer.new()
		music.bus = &"Music"
		music.volume_db = SILENT_DB
		add_child(music)
		_music_players.append(music)
	_ambience_day = _make_ambience_player(AMBIENCE[&"day"])
	_ambience_night = _make_ambience_player(AMBIENCE[&"night"])
	_ambience_rain = _make_ambience_player(AMBIENCE[&"rain"])
	get_tree().node_added.connect(_on_node_added)


func _process(delta: float) -> void:
	var hour: float = ShopClock.get_hour()
	_update_music(hour, delta)
	_update_ambience(hour, delta)


# --- Effects ----------------------------------------------------------------

## Plays a sound effect. With a Node3D it comes from that spot in the world; without, it's flat.
func play(sound: StringName, at: Node3D = null, volume_db: float = 0.0, pitch_jitter: float = 0.06) -> void:
	var stream: AudioStream = _sfx.get(sound)
	if stream == null:
		return
	var pitch := 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	if at and at.is_inside_tree():
		var player := _take_3d()
		player.stream = stream
		player.global_position = at.global_position
		player.volume_db = volume_db
		player.pitch_scale = pitch
		player.play()
	else:
		var flat := _pool_2d[_next_2d]
		_next_2d = (_next_2d + 1) % _pool_2d.size()
		flat.stream = stream
		flat.volume_db = volume_db
		flat.pitch_scale = pitch
		flat.play()


## A looping sound for a node to play itself (kettle boiling, car engines, the cat's purr).
func get_loop_stream(key: StringName) -> AudioStream:
	return _load_looping(str(LOOPS.get(key, "")))


# --- Volume settings --------------------------------------------------------

func get_volume(bus: StringName) -> float:
	return float(_volumes.get(bus, 1.0))


## linear: 0 = silent, 1 = full. Saved right away.
func set_volume(bus: StringName, linear: float) -> void:
	_volumes[bus] = clampf(linear, 0.0, 1.0)
	_apply_volume(bus)
	_save_settings()


func _setup_buses() -> void:
	for bus: StringName in BUSES:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var index := AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus)
			AudioServer.set_bus_send(index, &"Master")


func _apply_volume(bus: StringName) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index == -1:
		return
	var linear := get_volume(bus)
	AudioServer.set_bus_mute(index, linear <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.001)))


func _load_settings() -> void:
	_volumes = DEFAULT_VOLUMES.duplicate()
	if FileAccess.file_exists(SETTINGS_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
		if parsed is Dictionary:
			for bus: StringName in BUSES:
				if (parsed as Dictionary).has(String(bus)):
					_volumes[bus] = clampf(float((parsed as Dictionary)[String(bus)]), 0.0, 1.0)
	for bus: StringName in BUSES:
		_apply_volume(bus)


func _save_settings() -> void:
	var data := {}
	for bus: StringName in BUSES:
		data[String(bus)] = get_volume(bus)
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))
		file.close()


# --- Music and ambience -----------------------------------------------------

func _update_music(hour: float, delta: float) -> void:
	var key: StringName = &"evening" if hour >= EVENING_MUSIC_HOUR or hour < MORNING_MUSIC_HOUR else &"day"
	if key != _music_key:
		var stream := _load_looping(str(MUSIC.get(key, "")))
		if stream:
			_music_key = key
			_active_music = 1 - _active_music
			var incoming := _music_players[_active_music]
			incoming.stream = stream
			incoming.volume_db = SILENT_DB
			incoming.play()
	# Fade the active track in and the other out.
	var step := (0.0 - SILENT_DB) * delta / MUSIC_FADE_SECONDS
	for i in _music_players.size():
		var player := _music_players[i]
		var target := 0.0 if i == _active_music else SILENT_DB
		player.volume_db = move_toward(player.volume_db, target, step)
		if i != _active_music and player.playing and player.volume_db <= SILENT_DB + 0.1:
			player.stop()


func _update_ambience(hour: float, delta: float) -> void:
	# 0 = day sounds, 1 = night sounds, blending around dusk and dawn.
	var night := 0.0
	if hour >= 20.5 or hour < 5.5:
		night = 1.0
	elif hour >= 19.5:
		night = hour - 19.5
	elif hour < 6.5:
		night = 6.5 - hour
	var camera := get_viewport().get_camera_3d()
	var outside := 1.0 if camera and camera.global_position.z > 4.1 else 0.0
	_outdoor_mix = move_toward(_outdoor_mix, outside, delta * 0.8)
	var place_db := lerpf(INDOOR_AMBIENCE_DB, 0.0, _outdoor_mix)
	var on := 1.0 if ambience_enabled else 0.0
	# Rain patters (softer indoors, on the window); snow muffles the street.
	var weather: int = ShopClock.weather
	_rain_mix = move_toward(_rain_mix, 1.0 if weather == Seasons.Weather.RAINY else 0.0, delta * 0.3)
	_snow_mix = move_toward(_snow_mix, 1.0 if weather == Seasons.Weather.SNOWY else 0.0, delta * 0.3)
	var street := on * (1.0 - 0.6 * _snow_mix) * (1.0 - 0.35 * _rain_mix)
	_set_ambience(_ambience_day, (1.0 - night) * street, place_db, delta)
	_set_ambience(_ambience_night, night * street, place_db, delta)
	_set_ambience(_ambience_rain, _rain_mix * on, place_db, delta)


func _set_ambience(player: AudioStreamPlayer, weight: float, place_db: float, delta: float) -> void:
	if player.stream == null:
		return
	var target := linear_to_db(maxf(weight, 0.001)) + place_db if weight > 0.001 else SILENT_DB
	player.volume_db = move_toward(player.volume_db, target, 20.0 * delta)
	if weight > 0.001 and not player.playing:
		player.play()
	elif weight <= 0.001 and player.playing and player.volume_db <= SILENT_DB + 0.1:
		player.stop()


func _make_ambience_player(path: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = &"Ambience"
	player.volume_db = SILENT_DB
	player.stream = _load_looping(path)
	add_child(player)
	return player


func _load_looping(path: String) -> AudioStream:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var stream := load(path) as AudioStreamOggVorbis
	if stream:
		stream.loop = true
	return stream


# --- Internals --------------------------------------------------------------

func _take_3d() -> AudioStreamPlayer3D:
	for attempt in _pool_3d.size():
		var player := _pool_3d[(_next_3d + attempt) % _pool_3d.size()]
		if not player.playing:
			_next_3d = (_next_3d + attempt + 1) % _pool_3d.size()
			return player
	var oldest := _pool_3d[_next_3d]
	_next_3d = (_next_3d + 1) % _pool_3d.size()
	return oldest


func _on_node_added(node: Node) -> void:
	var button := node as BaseButton
	if button and not button.pressed.is_connected(_on_any_button_pressed):
		button.pressed.connect(_on_any_button_pressed)


func _on_any_button_pressed() -> void:
	play(&"ui_click", null, -6.0, 0.03)
