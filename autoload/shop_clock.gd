extends Node
## The shop's clock and calendar: time of day, day number, seasons, weather, shop hours and the
## OPEN/CLOSED sign. Registered as the Autoload "ShopClock" (after GameManager).
##
## Seasons: 21 days each, spring -> summer -> autumn -> winter (see Seasons). Each new day rolls
## its weather from the season's odds; it stays the same all day and is saved with the clock.
##
## Rushes: some days (not every day) have a busy spell (a morning, lunch, afternoon or dinner
## rush) when customers pour in. It's rolled each morning, saved, and shown on the wall calendar.
##
## How a day works:
##  - Flip the sign by the door to OPEN to start the day. The clock jumps to opening time.
##  - Customers (Step 4) only come while the sign says OPEN and it's within opening hours:
##    check is_accepting_customers().
##  - At closing time the sign flips to CLOSED by itself. Time keeps going through the
##    evening (faster) and stops late at night until you flip the sign to OPEN again,
##    which starts the next day.
##  - Closing early is fine. Flip it back before closing time to reopen the same day.
##  - A brand-new game waits in the morning of Day 1 until you open.
## Time only moves while the shop scene is running (Main sets `running`) and the game isn't
## paused. State is saved inside GameManager's save file (section "clock").

signal minute_ticked(minute_of_day: int)
## Anything changed: open/closed, day, hours, speed, or a reload. UI listens to this one.
signal state_changed
signal day_started(day: int)
signal shop_opened(day: int)
## summary = {"drinks": int, "cash": int, "xp": int} for the day so far.
signal shop_closed(day: int, summary: Dictionary)
## A new season started (also sent after loading, so the shop dresses for the current one).
signal season_changed(season: int)
## Today's weather (also sent after loading).
signal weather_changed(weather: int)
## A rush began (customers pour in until it ends).
signal rush_started
## The rush is over. served = orders served during it.
signal rush_ended(served: int)

enum DaySpeed { RELAXED, NORMAL, BRISK }

const SAVE_SECTION := "clock"
## In-game minutes per real second for each DaySpeed.
## NORMAL: a 10-hour shop day takes 10 real minutes.
const SPEED_MINUTES_PER_SECOND := [0.5, 1.0, 2.0]
const SPEED_NAMES := ["Relaxed", "Normal", "Brisk"]
## After closing, the evening passes this many times faster.
const EVENING_SPEEDUP: float = 4.0
## Time stops here at night until you open the shop again (11:30 PM).
const NIGHT_HOLD_MINUTE: int = 23 * 60 + 30
const EARLIEST_OPEN: int = 5 * 60
const LATEST_OPEN: int = 12 * 60
const LATEST_CLOSE: int = 22 * 60
const MIN_OPEN_LENGTH: int = 2 * 60
const HOURS_STEP: int = 30
## Closing early still lets you reopen the same day if at least this much time is left.
const REOPEN_GRACE: int = 15
## Possible rushes: name, start (minutes after midnight), length in minutes. A rush only happens if
## it fits inside today's opening hours; it can start up to half an hour earlier or later.
const RUSH_WINDOWS := [
	["Morning rush", 8 * 60, 75],
	["Lunch rush", 12 * 60, 90],
	["Afternoon rush", 15 * 60 + 30, 75],
	["Dinner rush", 18 * 60, 60],
]
## No rushes on the first days, while you're finding your feet.
const FIRST_RUSH_DAY: int = 3

## Set by Main while the shop scene is on screen. The main menu doesn't move time.
var running: bool = false
var day: int = 1
## Minutes since midnight (0-1440), with fractions.
var minute: float = 7.5 * 60.0
var open_minute: int = 8 * 60
var close_minute: int = 18 * 60
var is_open: bool = false
## true once the sign has been flipped to OPEN on the current day.
var opened_today: bool = false
var speed: DaySpeed = DaySpeed.NORMAL
## Today's weather, a Seasons.Weather value.
var weather: int = Seasons.Weather.SUNNY

## Today's rush, if there is one: when it starts and ends (minutes after midnight) and its name.
## rush_start is -1 on quiet days.
var rush_start: int = -1
var rush_end: int = -1
var rush_name: String = ""

## Each save has its own weather pattern.
var _weather_seed: int = 0
var _in_rush: bool = false
var _rush_served: int = 0

var _today: Dictionary = {"drinks": 0, "cash": 0, "xp": 0}


func _ready() -> void:
	GameManager.about_to_save.connect(_write_section)
	GameManager.state_reloaded.connect(_read_section)
	GameManager.order_served.connect(_on_order_served)
	_read_section()


func _process(delta: float) -> void:
	if not running or not opened_today:
		return
	var night_hold := float(NIGHT_HOLD_MINUTE)
	if not is_open and minute >= night_hold:
		return
	var rate: float = SPEED_MINUTES_PER_SECOND[speed]
	if not is_open:
		rate *= EVENING_SPEEDUP
	var previous := int(minute)
	minute = minf(minute + rate * delta, night_hold)
	if is_open and minute >= close_minute:
		close_shop()
	_check_rush()
	if int(minute) != previous:
		minute_ticked.emit(int(minute))
		if int(minute) % 60 == 0:
			GameManager.request_save()


# --- The sign ---------------------------------------------------------------

func flip_sign() -> void:
	if is_open:
		close_shop()
	elif can_reopen_today():
		_open()
	else:
		start_next_day()


## What flipping the sign would do, for the sign's prompt.
func get_sign_action_text() -> String:
	if is_open:
		return "Flip the sign to CLOSED (close early)" if minute < close_minute else "Flip the sign to CLOSED"
	if can_reopen_today():
		return "Flip the sign to OPEN (reopen today)"
	return "Flip the sign to OPEN (start Day %d)" % (day + 1 if opened_today else day)


func can_reopen_today() -> bool:
	return opened_today and not is_open and minute < close_minute - REOPEN_GRACE


func start_next_day() -> void:
	var old_season := get_season()
	if opened_today:
		day += 1
	opened_today = true
	minute = float(open_minute)
	_today = {"drinks": 0, "cash": 0, "xp": 0}
	_roll_weather()
	_roll_rush()
	if get_season() != old_season:
		season_changed.emit(get_season())
		GameManager.on_season_changed()
	weather_changed.emit(weather)
	day_started.emit(day)
	_open()


func close_shop() -> void:
	_close_for_the_day()
	_check_rush()


func _close_for_the_day() -> void:
	if not is_open:
		return
	is_open = false
	shop_closed.emit(day, _today.duplicate())
	state_changed.emit()
	GameManager.request_save()


func _open() -> void:
	is_open = true
	shop_opened.emit(day)
	minute_ticked.emit(int(minute))
	state_changed.emit()
	GameManager.request_save()


# --- Queries ----------------------------------------------------------------

## Step 4 customers check this before walking in.
func is_accepting_customers() -> bool:
	return is_open and minute >= open_minute and minute < close_minute


func get_hour() -> float:
	return minute / 60.0


func get_speed_name() -> String:
	return SPEED_NAMES[speed]


# --- Seasons and weather ----------------------------------------------------

## A Seasons.Season value.
func get_season() -> int:
	return Seasons.season_for_day(day)


func get_season_name() -> String:
	return Seasons.season_name(get_season())


## 1-21.
func get_day_of_season() -> int:
	return Seasons.day_of_season(day)


func get_year() -> int:
	return Seasons.year_for_day(day)


## Seasons since the game started (0 = the first spring). Used for once-a-season deliveries.
func get_season_serial() -> int:
	return floori(float(day - 1) / Seasons.DAYS_PER_SEASON)


## "Spring, Day 3".
func get_date_text() -> String:
	return Seasons.date_text(day)


func get_weather_name() -> String:
	return Seasons.weather_name(weather)


## Raining or snowing.
func is_wet() -> bool:
	return Seasons.is_wet(weather)


## Testing helpers (F9 / F10 while playing from the editor): jump to the first day of the next
## season, or switch to the next kind of weather. Both are saved like normal progress.
func debug_next_season() -> void:
	day = (get_season_serial() + 1) * Seasons.DAYS_PER_SEASON + 1
	_roll_weather()
	season_changed.emit(get_season())
	GameManager.on_season_changed()
	weather_changed.emit(weather)
	state_changed.emit()
	GameManager.request_save()


func debug_next_weather() -> void:
	weather = (weather + 1) % Seasons.Weather.size()
	weather_changed.emit(weather)
	state_changed.emit()
	GameManager.request_save()


## Testing helper (F11): start a rush right now, for the next hour.
func debug_start_rush() -> void:
	if not is_open:
		return
	rush_start = int(minute)
	rush_end = mini(int(minute) + 60, close_minute)
	rush_name = "Surprise rush"
	_check_rush()
	GameManager.request_save()


# --- Rushes -----------------------------------------------------------------

## Customers are pouring in right now.
func is_rush_hour() -> bool:
	return is_open and rush_start >= 0 and minute >= rush_start and minute < rush_end


func has_rush_today() -> bool:
	return rush_start >= 0


## "Lunch rush around 12:15 PM", or "" on a quiet day.
func get_rush_text() -> String:
	if rush_start < 0:
		return ""
	return "%s around %s" % [rush_name, format_time(rush_start)]


func _check_rush() -> void:
	var rushing := is_rush_hour()
	if rushing == _in_rush:
		return
	_in_rush = rushing
	if rushing:
		_rush_served = 0
		rush_started.emit()
	else:
		rush_ended.emit(_rush_served)
	state_changed.emit()


func _roll_rush() -> void:
	rush_start = -1
	rush_end = -1
	rush_name = ""
	if day < FIRST_RUSH_DAY:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_weather_seed, day, "rush"])
	if rng.randf() >= Seasons.rush_chance(get_season(), weather):
		return
	var options: Array = []
	for window: Array in RUSH_WINDOWS:
		var start := int(window[1])
		if start >= open_minute + 30 and start + int(window[2]) <= close_minute:
			options.append(window)
	if options.is_empty():
		return
	var pick: Array = options[rng.randi_range(0, options.size() - 1)]
	var length := int(pick[2])
	var start_at := int(pick[1]) + rng.randi_range(-2, 2) * 15
	start_at = clampi(start_at, open_minute + 15, close_minute - length)
	rush_start = start_at
	rush_end = start_at + length
	rush_name = str(pick[0])


func _roll_weather() -> void:
	if day <= 1:
		weather = Seasons.Weather.SUNNY  # A sunny first day.
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_weather_seed, day])
	weather = Seasons.roll_weather(get_season(), rng)


func get_today_summary() -> Dictionary:
	return _today.duplicate()


## "8:30 AM" style.
func format_time(minutes: float) -> String:
	var total := posmod(int(minutes), 24 * 60)
	var hour := int(total / 60.0)
	var suffix := "AM" if hour < 12 else "PM"
	var hour_12 := hour % 12
	if hour_12 == 0:
		hour_12 = 12
	return "%d:%02d %s" % [hour_12, total % 60, suffix]


# --- Settings ---------------------------------------------------------------

## Sets opening and closing time (minutes since midnight). Snaps to 30-minute steps and
## keeps at least two open hours. Closing earlier than "now" closes the shop right away.
func set_hours(new_open: int, new_close: int) -> void:
	new_open = clampi(snappedi(new_open, HOURS_STEP), EARLIEST_OPEN, LATEST_OPEN)
	new_close = clampi(snappedi(new_close, HOURS_STEP), new_open + MIN_OPEN_LENGTH, LATEST_CLOSE)
	open_minute = new_open
	close_minute = new_close
	if not opened_today:
		minute = float(open_minute - 30)  # Morning, just before opening.
	if is_open and minute >= close_minute:
		close_shop()
	state_changed.emit()
	GameManager.request_save()


func set_speed(new_speed: int) -> void:
	speed = clampi(new_speed, 0, DaySpeed.size() - 1) as DaySpeed
	state_changed.emit()
	GameManager.request_save()


# --- Saving -----------------------------------------------------------------

func _write_section() -> void:
	GameManager.set_section(SAVE_SECTION, {
		"day": day,
		"minute": minute,
		"open_minute": open_minute,
		"close_minute": close_minute,
		"is_open": is_open,
		"opened_today": opened_today,
		"speed": int(speed),
		"today": _today,
		"weather": weather,
		"weather_seed": _weather_seed,
		"rush_start": rush_start,
		"rush_end": rush_end,
		"rush_name": rush_name,
	})


func _read_section() -> void:
	var data: Dictionary = GameManager.get_section(SAVE_SECTION)
	open_minute = clampi(int(data.get("open_minute", 8 * 60)), EARLIEST_OPEN, LATEST_OPEN)
	close_minute = clampi(int(data.get("close_minute", 18 * 60)), open_minute + MIN_OPEN_LENGTH, LATEST_CLOSE)
	day = maxi(int(data.get("day", 1)), 1)
	opened_today = bool(data.get("opened_today", false))
	is_open = bool(data.get("is_open", false))
	minute = clampf(float(data.get("minute", open_minute - 30)), 0.0, float(NIGHT_HOLD_MINUTE))
	speed = clampi(int(data.get("speed", DaySpeed.NORMAL)), 0, DaySpeed.size() - 1) as DaySpeed
	_weather_seed = int(data.get("weather_seed", 0))
	if _weather_seed == 0:
		_weather_seed = randi() | 1
	var saved_weather := int(data.get("weather", -1))
	if saved_weather < 0 or saved_weather >= Seasons.Weather.size():
		_roll_weather()
	else:
		weather = saved_weather
	if data.has("rush_start"):
		rush_start = int(data.get("rush_start", -1))
		rush_end = int(data.get("rush_end", -1))
		rush_name = str(data.get("rush_name", ""))
	else:
		_roll_rush()
	_in_rush = false
	_today = {"drinks": 0, "cash": 0, "xp": 0}
	var saved_today: Variant = data.get("today", {})
	if saved_today is Dictionary:
		for key: String in _today.keys():
			_today[key] = int((saved_today as Dictionary).get(key, 0))
	state_changed.emit()
	minute_ticked.emit(int(minute))
	season_changed.emit(get_season())
	weather_changed.emit(weather)
	GameManager.refresh_seasonal_stock()


func _on_order_served(_recipe: MenuItem, cash_earned: int, xp_earned: int) -> void:
	if _in_rush:
		_rush_served += 1
	_today["drinks"] = int(_today["drinks"]) + 1
	_today["cash"] = int(_today["cash"]) + cash_earned
	_today["xp"] = int(_today["xp"]) + xp_earned
