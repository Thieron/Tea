class_name WallCalendar
extends Interactable
## The calendar on the wall behind the counter (beside the menu board): this season's 21 days
## with today circled and the days gone by crossed off, today's weather, and whether a rush is
## expected. Use it to hear the details. Main shows them as a message (read_requested).

signal read_requested(text: String)

const DAYS: int = Seasons.DAYS_PER_SEASON
const INK := Color(0.23, 0.2, 0.18)
const FADED_INK := Color(0.62, 0.58, 0.53)

var _band_material := StandardMaterial3D.new()

@onready var _band: MeshInstance3D = $HeaderBand
@onready var _season_label: Label3D = $Season
@onready var _year_label: Label3D = $Year
@onready var _footer: Label3D = $Footer
@onready var _today_ring: Node3D = $TodayRing
@onready var _days: Node3D = $Days


func _ready() -> void:
	super._ready()
	_band_material.roughness = 0.9
	_band.material_override = _band_material
	ShopClock.state_changed.connect(_refresh)
	ShopClock.season_changed.connect(_on_season_changed)
	ShopClock.weather_changed.connect(_on_weather_changed)
	_refresh()


func get_prompt(_player: Player) -> String:
	return "Read the calendar"


func _on_interact(_player: Player) -> void:
	Audio.play(&"click", self, -6.0)
	read_requested.emit(get_summary())


## "Spring, Day 3 of 21. Rainy today. Expect a lunch rush around 12:15 PM. Summer starts in 19 days."
func get_summary() -> String:
	var today: int = ShopClock.get_day_of_season()
	var lines := PackedStringArray()
	var date := "%s, Day %d of %d" % [ShopClock.get_season_name(), today, DAYS]
	if ShopClock.get_year() > 1:
		date += " (Year %d)" % ShopClock.get_year()
	lines.append(date + ".")
	lines.append("%s today." % ShopClock.get_weather_name())
	if ShopClock.is_rush_hour():
		lines.append("The %s is on right now!" % ShopClock.rush_name.to_lower())
	elif ShopClock.has_rush_today():
		lines.append("Expect a %s." % ShopClock.get_rush_text().to_lower())
	else:
		lines.append("No rush expected today.")
	var days_left := DAYS - today + 1
	var next_season := Seasons.season_name(ShopClock.get_season() + 1)
	if days_left <= 1:
		lines.append("%s starts tomorrow." % next_season)
	else:
		lines.append("%s starts in %d days." % [next_season, days_left])
	return " ".join(lines)


func _on_season_changed(_season: int) -> void:
	_refresh()


func _on_weather_changed(_weather: int) -> void:
	_refresh()


func _refresh() -> void:
	var season: int = ShopClock.get_season()
	var today: int = ShopClock.get_day_of_season()
	_band_material.albedo_color = Seasons.season_color(season)
	_season_label.text = Seasons.season_name(season).to_upper()
	_year_label.text = "Year %d" % ShopClock.get_year()
	for i in mini(DAYS, _days.get_child_count()):
		var cell := _days.get_child(i) as Node3D
		var number := cell.get_node("Number") as Label3D
		var cross := cell.get_node("Cross") as Node3D
		cross.visible = i + 1 < today
		number.modulate = FADED_INK if i + 1 < today else INK
		if i + 1 == today:
			_today_ring.position = Vector3(cell.position.x, cell.position.y, _today_ring.position.z)
	var footer := "Today: %s" % ShopClock.get_weather_name()
	if ShopClock.is_rush_hour():
		footer += "\nRush on now!"
	elif ShopClock.has_rush_today():
		footer += "\n%s ~%s" % [ShopClock.rush_name, ShopClock.format_time(ShopClock.rush_start)]
	_footer.text = footer
