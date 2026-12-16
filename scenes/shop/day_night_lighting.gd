extends Node
## Makes the whole street follow ShopClock's time of day:
##  - the sun moves across a real sky and shines in through the front window and door,
##  - the sky turns from dawn peach to day blue to sunset orange to deep night blue,
##  - the ambient light inside warms up and cools down,
##  - building windows and street lamps light up as it gets dark.
##
## Tweak the look in the KEYS table below (one row per time of day).

@export var sun_path: NodePath
@export var world_environment_path: NodePath
## An OmniLight near the shop window that tints the room with the light outside.
@export var window_light_path: NodePath
## Shared material for building windows that glow at night.
@export var lit_windows_material: StandardMaterial3D
## Shared material for street lamp heads.
@export var street_lamp_material: StandardMaterial3D
## OmniLights in this group (street lamps) switch on at dusk.
@export var street_lights_group: StringName = &"street_lights"

const SUNRISE_HOUR: float = 6.0
const SUNSET_HOUR: float = 20.5
const DAY_SKY_TOP := Color("7fb0dc")
const DAY_SKY_HORIZON := Color("d8e7ee")
## The sky only redraws after this much in-game time has passed (it's not free).
const SKY_UPDATE_HOURS: float = 0.04

# hour, outside light colour, outside brightness, ambient colour, ambient energy, sun colour, sun energy
const KEYS := [
	[0.0, "0f1830", 0.25, "6a7bb0", 0.22, "9fb4ff", 0.0],
	[5.0, "1a2442", 0.30, "6a7bb0", 0.22, "ffb37a", 0.0],
	[6.5, "f4a86c", 1.00, "ffc9a0", 0.35, "ffb37a", 1.2],
	[9.0, "ffeccc", 1.50, "ffdcb4", 0.45, "ffe6c4", 2.0],
	[13.0, "fff7ea", 1.70, "ffe6cc", 0.50, "fff3e0", 2.3],
	[17.0, "ffe2b3", 1.50, "ffd8ac", 0.45, "ffd29a", 2.0],
	[19.0, "f39a5a", 1.10, "ffb98a", 0.38, "ff9a50", 1.6],
	[20.5, "4b3b6b", 0.50, "a08ab8", 0.28, "ff8a50", 0.0],
	[22.0, "121c3a", 0.30, "6a7bb0", 0.22, "9fb4ff", 0.0],
	[24.0, "0f1830", 0.25, "6a7bb0", 0.22, "9fb4ff", 0.0],
]

var _sun: DirectionalLight3D
var _environment: Environment
var _sky_material: ProceduralSkyMaterial
var _window_light: OmniLight3D
var _hours: PackedFloat32Array = []
var _outside_colors: Array[Color] = []
var _ambient_colors: Array[Color] = []
var _sun_colors: Array[Color] = []
var _last_sky_hour: float = -100.0


func _ready() -> void:
	_sun = get_node_or_null(sun_path) as DirectionalLight3D
	_window_light = get_node_or_null(window_light_path) as OmniLight3D
	var world_environment := get_node_or_null(world_environment_path) as WorldEnvironment
	if world_environment:
		_environment = world_environment.environment
		if _environment and _environment.sky:
			_sky_material = _environment.sky.sky_material as ProceduralSkyMaterial
	for key: Array in KEYS:
		_hours.append(float(key[0]))
		_outside_colors.append(Color(str(key[1])))
		_ambient_colors.append(Color(str(key[3])))
		_sun_colors.append(Color(str(key[5])))
	_apply(ShopClock.get_hour())


func _process(_delta: float) -> void:
	_apply(ShopClock.get_hour())


func _apply(hour: float) -> void:
	hour = fposmod(hour, 24.0)
	var i := 0
	while i < _hours.size() - 2 and hour > _hours[i + 1]:
		i += 1
	var t := inverse_lerp(_hours[i], _hours[i + 1], hour)
	var key_a: Array = KEYS[i]
	var key_b: Array = KEYS[i + 1]

	var outside := _outside_colors[i].lerp(_outside_colors[i + 1], t)
	var brightness := lerpf(float(key_a[2]), float(key_b[2]), t)
	var sun_energy := lerpf(float(key_a[6]), float(key_b[6]), t)
	# 0 in full daylight, 1 at night.
	var night := clampf((1.1 - brightness) / 0.8, 0.0, 1.0)

	if _window_light:
		_window_light.light_color = outside
		_window_light.light_energy = 0.15 + brightness * 0.35

	if _environment:
		_environment.ambient_light_color = _ambient_colors[i].lerp(_ambient_colors[i + 1], t)
		_environment.ambient_light_energy = lerpf(float(key_a[4]), float(key_b[4]), t)

	if _sky_material and absf(hour - _last_sky_hour) >= SKY_UPDATE_HOURS:
		_last_sky_hour = hour
		var daylight := clampf(sun_energy / 2.3, 0.0, 1.0)
		_sky_material.sky_top_color = outside.darkened(0.35).lerp(DAY_SKY_TOP, daylight)
		_sky_material.sky_horizon_color = outside.lerp(DAY_SKY_HORIZON, daylight * daylight)
		_sky_material.ground_horizon_color = outside.darkened(0.3)
		_sky_material.ground_bottom_color = outside.darkened(0.7)
		_sky_material.sky_energy_multiplier = 0.35 + brightness * 0.45
		if _environment:
			# The distance haze matches the horizon, so the street fades into the sky.
			_environment.fog_light_color = _sky_material.sky_horizon_color
			_environment.fog_light_energy = _sky_material.sky_energy_multiplier

	if lit_windows_material:
		lit_windows_material.emission_energy_multiplier = 0.05 + night * 1.4
	if street_lamp_material:
		street_lamp_material.emission_energy_multiplier = 0.2 + night * 3.0
	for node: Node in get_tree().get_nodes_in_group(street_lights_group):
		var lamp := node as Light3D
		if lamp:
			lamp.visible = night > 0.3
			lamp.light_energy = night * 1.2

	if _sun:
		_sun.visible = sun_energy > 0.01
		_sun.light_energy = sun_energy
		_sun.light_color = _sun_colors[i].lerp(_sun_colors[i + 1], t)
		if _sun.visible:
			_aim_sun(hour)


## Morning sun in the east (+X), midday out front (+Z, through the window), evening in the west.
func _aim_sun(hour: float) -> void:
	var day_progress := clampf(inverse_lerp(SUNRISE_HOUR, SUNSET_HOUR, hour), 0.0, 1.0)
	var elevation := deg_to_rad(8.0 + 47.0 * sin(day_progress * PI))
	var azimuth := deg_to_rad(lerpf(80.0, -80.0, day_progress))
	var to_sun := Vector3(sin(azimuth) * cos(elevation), sin(elevation), cos(azimuth) * cos(elevation))
	_sun.look_at(_sun.global_position - to_sun, Vector3.UP)
