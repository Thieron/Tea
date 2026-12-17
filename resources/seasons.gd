class_name Seasons
extends RefCounted
## The shop's calendar and weather rules. A year has four seasons of 21 days each, starting in
## spring on Day 1. Each day rolls its weather from the season's odds (ShopClock does the rolling
## and keeps today's weather).
##
## Everything here is static: Seasons.season_for_day(day), Seasons.date_text(day)...
## Tweak WEATHER_ODDS, ICED_CHANCE and TRAFFIC to change how the seasons feel.

enum Season { SPRING, SUMMER, AUTUMN, WINTER }
enum Weather { SUNNY, CLOUDY, RAINY, SNOWY, FOGGY }

const DAYS_PER_SEASON: int = 21
const SEASON_NAMES := ["Spring", "Summer", "Autumn", "Winter"]
const WEATHER_NAMES := ["Sunny", "Cloudy", "Rainy", "Snowy", "Foggy"]
## Accent colour per season for the HUD and computer.
const SEASON_COLORS := ["e8a3b5", "f2c94c", "d9822b", "8fc1d4"]
## Chance (out of 100) of SUNNY, CLOUDY, RAINY, SNOWY, FOGGY in each season.
const WEATHER_ODDS := [
	[40, 25, 30, 0, 5],
	[65, 20, 15, 0, 0],
	[30, 30, 25, 0, 15],
	[25, 25, 0, 45, 5],
]
## How likely a customer is to ask for a drink iced (when it can be either), per season.
const ICED_CHANCE := [0.4, 0.7, 0.3, 0.15]
## Time between customers is multiplied by this (above 1 = fewer people out and about).
const TRAFFIC := [0.9, 1.0, 1.2, 1.25, 1.1]
## Chance that a day has a rush (a busy spell), per season, before the weather's say.
const RUSH_CHANCE := [0.4, 0.45, 0.4, 0.35]
## Added to the rush chance per weather (SUNNY, CLOUDY, RAINY, SNOWY, FOGGY).
const RUSH_WEATHER := [0.1, 0.0, -0.15, -0.15, -0.1]


static func season_for_day(day: int) -> int:
	return floori(float(maxi(day, 1) - 1) / DAYS_PER_SEASON) % 4


## 1-21.
static func day_of_season(day: int) -> int:
	return (maxi(day, 1) - 1) % DAYS_PER_SEASON + 1


static func year_for_day(day: int) -> int:
	return floori(float(maxi(day, 1) - 1) / (DAYS_PER_SEASON * 4)) + 1


static func season_name(season: int) -> String:
	return str(SEASON_NAMES[posmod(season, 4)])


static func season_color(season: int) -> Color:
	return Color(str(SEASON_COLORS[posmod(season, 4)]))


static func weather_name(weather: int) -> String:
	return str(WEATHER_NAMES[clampi(weather, 0, WEATHER_NAMES.size() - 1)])


## "Spring, Day 3", or "Spring, Day 3 (Year 2)" after the first year.
static func date_text(day: int) -> String:
	var text := "%s, Day %d" % [season_name(season_for_day(day)), day_of_season(day)]
	var year := year_for_day(day)
	if year > 1:
		text += " (Year %d)" % year
	return text


static func roll_weather(season: int, rng: RandomNumberGenerator) -> int:
	var odds: Array = WEATHER_ODDS[posmod(season, 4)]
	var total := 0
	for chance: int in odds:
		total += chance
	var roll := rng.randi_range(1, maxi(total, 1))
	for weather in odds.size():
		roll -= int(odds[weather])
		if roll <= 0:
			return weather
	return Weather.SUNNY


## Rain and snow: patio seats stay empty and people carry umbrellas.
static func is_wet(weather: int) -> bool:
	return weather == Weather.RAINY or weather == Weather.SNOWY


static func iced_chance(season: int, weather: int) -> float:
	var chance := float(ICED_CHANCE[posmod(season, 4)])
	if weather == Weather.SUNNY:
		chance += 0.1
	elif is_wet(weather) or weather == Weather.FOGGY:
		chance -= 0.1
	return clampf(chance, 0.05, 0.9)


static func traffic(weather: int) -> float:
	return float(TRAFFIC[clampi(weather, 0, TRAFFIC.size() - 1)])


static func rush_chance(season: int, weather: int) -> float:
	var chance := float(RUSH_CHANCE[posmod(season, 4)])
	chance += float(RUSH_WEATHER[clampi(weather, 0, RUSH_WEATHER.size() - 1)])
	return clampf(chance, 0.0, 1.0)
