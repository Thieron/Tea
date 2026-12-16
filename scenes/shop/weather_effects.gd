extends Node3D
## The weather you can see outside: rain, snow, autumn leaves drifting down the street, blossom
## petals in spring and fireflies on summer nights. Everything falls over the sidewalk and street
## only (never inside the shop), so from indoors you see it through the window and door.
## Rain comes and goes in gentle waves. The lighting and fog for each weather live in
## day_night_lighting.gd; the rain sound in the Audio autoload.

@onready var _rain: GPUParticles3D = $Rain
@onready var _snow: GPUParticles3D = $Snow
@onready var _leaves: GPUParticles3D = $Leaves
@onready var _petals: GPUParticles3D = $Petals
@onready var _fireflies: GPUParticles3D = $Fireflies

var _time: float = 0.0


func _ready() -> void:
	ShopClock.weather_changed.connect(_on_weather_changed)
	ShopClock.season_changed.connect(_on_season_changed)
	_refresh()


func _process(delta: float) -> void:
	_time += delta
	if _rain.emitting:
		# Heavier and lighter spells.
		_rain.amount_ratio = 0.45 + 0.55 * (0.5 + 0.5 * sin(_time * 0.11) * cos(_time * 0.037))
	var hour: float = ShopClock.get_hour()
	var night := hour >= 20.5 or hour < 5.0
	var fireflies := ShopClock.get_season() == Seasons.Season.SUMMER and night and not ShopClock.is_wet()
	if _fireflies.emitting != fireflies:
		_fireflies.emitting = fireflies


func _on_weather_changed(_weather: int) -> void:
	_refresh()


func _on_season_changed(_season: int) -> void:
	_refresh()


func _refresh() -> void:
	var season: int = ShopClock.get_season()
	var weather: int = ShopClock.weather
	_rain.emitting = weather == Seasons.Weather.RAINY
	_snow.emitting = weather == Seasons.Weather.SNOWY
	_leaves.emitting = season == Seasons.Season.AUTUMN
	_leaves.amount_ratio = 0.6 if weather == Seasons.Weather.SUNNY else 1.0
	_petals.emitting = season == Seasons.Season.SPRING and weather != Seasons.Weather.RAINY
