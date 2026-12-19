class_name CharacterAppearance
extends Resource
## How a character looks: the player's barista (edited in the Character Creator, saved in each
## save slot) and every customer and passerby (randomized). JSON only, so a save file can
## never run code.
##
## To add a swatch colour, add a hex code to one of the palettes below.
## To add a style (hair, top, accessory...): add it to the enum, then add a child node named
## after it (e.g. "TwinBuns" for TWIN_BUNS) in the matching folder of character_model.tscn.

enum BodyType { SLIM, REGULAR, ROUND }
enum Height { SHORT, MEDIUM, TALL }
enum HairStyle { SHORT, BOB, LONG, PONYTAIL, BUN, TWIN_BUNS, CURLY, AFRO, SPIKY, BUZZ, BALD }
enum EyeStyle { ROUND, WIDE, HAPPY, SLEEPY }
enum Mouth { SMILE, GRIN, CALM }
enum Cheeks { BLUSH, FRECKLES, NONE }
enum FacialHair { NONE, MUSTACHE, BEARD, GOATEE }
enum Top { TEE, SWEATER, HOODIE, COLLAR, COAT }
enum ApronStyle { FULL, HALF, NONE }
enum Bottoms { TROUSERS, SHORTS, SKIRT }
enum Accessory { NONE, GLASSES, BEANIE, CAP, FLOWER, BOW, HEADPHONES, SCARF, SUN_HAT }

const SKIN_TONES := [
	"fbe3d1", "f1c9a5", "e0ac8a", "c68642", "a26a42", "8d5524", "6b3f24", "4a2a1a",
]
const HAIR_COLORS := [
	"1f1a17", "3b2a20", "6a4027", "a0522d", "c9a26b", "e6cf9a", "b5b5b5", "f1ece2", "c94f4f", "6f8fd1",
	"d98cc0", "8fa876",
]
const EYE_COLORS := [
	"2b1d14", "5a3a22", "3e6b8a", "4f7a4a", "6b6b6b", "7a5a9a",
]
## Shared by tops and aprons. Includes the shop palette (cream, ochre, rust, mint).
const CLOTHING_COLORS := [
	"f1ece2", "d4973f", "a8482a", "a6d3d8", "8fa876", "2f6b5e", "3e4a7a", "7a4228", "3a3a3a", "d98c8c",
	"f2c94c", "6f8fd1",
]
const PANTS_COLORS := [
	"3a3a3a", "3e4a7a", "5c4636", "6b6b6b", "2f6b5e", "c9b79c", "7a4228", "a8482a", "d98c8c",
]
const SHOE_COLORS := [
	"3b2a20", "2b2b2b", "f1ece2", "a8482a", "3e4a7a", "8fa876",
]
const ACCESSORY_COLORS := [
	"2b2b2b", "c9a26b", "a8482a", "e86a92", "3e4a7a", "f1ece2", "8fa876", "f2c94c",
]

@export var skin_tone: Color = Color("e0ac8a")
@export var body_type: BodyType = BodyType.REGULAR
@export var height: Height = Height.MEDIUM
@export var hair_style: HairStyle = HairStyle.SHORT
@export var hair_color: Color = Color("3b2a20")
@export var eye_style: EyeStyle = EyeStyle.ROUND
@export var eye_color: Color = Color("2b1d14")
@export var mouth: Mouth = Mouth.SMILE
@export var cheeks: Cheeks = Cheeks.BLUSH
@export var facial_hair: FacialHair = FacialHair.NONE
@export var top: Top = Top.TEE
@export var shirt_color: Color = Color("f1ece2")
@export var apron_style: ApronStyle = ApronStyle.FULL
@export var apron_color: Color = Color("2f6b5e")
@export var bottoms: Bottoms = Bottoms.TROUSERS
@export var pants_color: Color = Color("3e4a7a")
@export var shoe_color: Color = Color("3b2a20")
@export var accessory: Accessory = Accessory.NONE
## Glasses frames, hats, flower petals, bow, headphones, scarf.
@export var accessory_color: Color = Color("2b2b2b")

## What people wear outside in each season (Seasons.Season order), as weights. A customer's
## outfit is picked from these, so winter brings coats and scarves and summer sun hats and shorts.
const SEASON_TOPS := [
	{Top.TEE: 30, Top.COLLAR: 25, Top.HOODIE: 20, Top.SWEATER: 15, Top.COAT: 10},
	{Top.TEE: 55, Top.COLLAR: 25, Top.HOODIE: 10, Top.SWEATER: 5, Top.COAT: 5},
	{Top.SWEATER: 30, Top.HOODIE: 25, Top.COAT: 20, Top.COLLAR: 15, Top.TEE: 10},
	{Top.COAT: 38, Top.SWEATER: 32, Top.HOODIE: 20, Top.COLLAR: 6, Top.TEE: 4},
]
const SEASON_BOTTOMS := [
	{Bottoms.TROUSERS: 55, Bottoms.SKIRT: 30, Bottoms.SHORTS: 15},
	{Bottoms.SHORTS: 40, Bottoms.SKIRT: 30, Bottoms.TROUSERS: 30},
	{Bottoms.TROUSERS: 70, Bottoms.SKIRT: 25, Bottoms.SHORTS: 5},
	{Bottoms.TROUSERS: 85, Bottoms.SKIRT: 15},
]
const SEASON_ACCESSORIES := [
	{Accessory.NONE: 42, Accessory.FLOWER: 14, Accessory.BOW: 10, Accessory.CAP: 10, Accessory.GLASSES: 12,
		Accessory.HEADPHONES: 6, Accessory.SCARF: 6},
	{Accessory.NONE: 36, Accessory.SUN_HAT: 24, Accessory.CAP: 14, Accessory.GLASSES: 10, Accessory.FLOWER: 10,
		Accessory.HEADPHONES: 6},
	{Accessory.NONE: 40, Accessory.SCARF: 18, Accessory.BEANIE: 12, Accessory.CAP: 8, Accessory.GLASSES: 12,
		Accessory.HEADPHONES: 6, Accessory.BOW: 4},
	{Accessory.NONE: 24, Accessory.SCARF: 36, Accessory.BEANIE: 26, Accessory.GLASSES: 8, Accessory.HEADPHONES: 6},
]
## Hats: hair is tucked under them (the model shows each hairstyle's "UnderHat" version).
const HATS := [Accessory.BEANIE, Accessory.CAP, Accessory.SUN_HAT]


# --- Names ------------------------------------------------------------------

## Display names for an enum, e.g. ["Short", "Bob", "Twin Buns", ...].
static func names_of(enum_values: Dictionary) -> PackedStringArray:
	var names := PackedStringArray()
	for key: String in enum_values.keys():
		names.append(key.capitalize())
	return names


## The node name for an enum value in character_model.tscn, e.g. TWIN_BUNS -> "TwinBuns".
static func node_name_of(enum_values: Dictionary, value: int) -> String:
	return str(enum_values.keys()[value]).capitalize().replace(" ", "")


static func height_scale(value: Height) -> float:
	match value:
		Height.SHORT:
			return 0.92
		Height.TALL:
			return 1.08
	return 1.0


## Width (x) and depth (z) scale of the body for each body type.
static func body_scale(value: BodyType) -> Vector2:
	match value:
		BodyType.SLIM:
			return Vector2(0.86, 0.88)
		BodyType.ROUND:
			return Vector2(1.24, 1.2)
	return Vector2.ONE


static func palette(hex_codes: Array) -> Array[Color]:
	var colors: Array[Color] = []
	for hex: String in hex_codes:
		colors.append(Color(hex))
	return colors


# --- Randomize --------------------------------------------------------------

static func is_hat(value: Accessory) -> bool:
	return HATS.has(value)


## A random look. with_apron = false for customers and passersby (they aren't baristas).
## season (a Seasons.Season, or -1 for any) dresses them for the time of year, and wet = rain or
## snow (coats and hoods, no sun hats).
func randomize_look(rng: RandomNumberGenerator = null, with_apron: bool = true, season: int = -1,
		wet: bool = false) -> void:
	if rng == null:
		rng = RandomNumberGenerator.new()  # New generators get a random seed.
	skin_tone = _pick(rng, SKIN_TONES)
	body_type = rng.randi_range(0, BodyType.size() - 1) as BodyType
	height = rng.randi_range(0, Height.size() - 1) as Height
	hair_style = rng.randi_range(0, HairStyle.size() - 1) as HairStyle
	hair_color = _pick(rng, HAIR_COLORS)
	eye_style = rng.randi_range(0, EyeStyle.size() - 1) as EyeStyle
	if rng.randf() < 0.5:
		eye_style = EyeStyle.ROUND
	eye_color = _pick(rng, EYE_COLORS)
	mouth = rng.randi_range(0, Mouth.size() - 1) as Mouth
	cheeks = rng.randi_range(0, Cheeks.size() - 1) as Cheeks
	facial_hair = rng.randi_range(1, FacialHair.size() - 1) as FacialHair
	if rng.randf() < 0.75:
		facial_hair = FacialHair.NONE
	top = rng.randi_range(0, Top.size() - 1) as Top
	shirt_color = _pick(rng, CLOTHING_COLORS)
	apron_color = _pick(rng, CLOTHING_COLORS)
	if with_apron:
		apron_style = rng.randi_range(0, 1) as ApronStyle
	else:
		apron_style = ApronStyle.NONE
	bottoms = rng.randi_range(0, Bottoms.size() - 1) as Bottoms
	if rng.randf() < 0.5:
		bottoms = Bottoms.TROUSERS
	pants_color = _pick(rng, PANTS_COLORS)
	shoe_color = _pick(rng, SHOE_COLORS)
	accessory_color = _pick(rng, ACCESSORY_COLORS)
	if rng.randf() < 0.45:
		accessory = Accessory.NONE
	else:
		accessory = rng.randi_range(1, Accessory.size() - 1) as Accessory
	if season >= 0 and season < SEASON_TOPS.size():
		_dress_for(rng, season, wet)
	# Big, tall hair doesn't fit under a hat, so random people skip the hat (you still can).
	if is_hat(accessory) and (hair_style == HairStyle.AFRO or hair_style == HairStyle.SPIKY):
		accessory = Accessory.SCARF if season == 3 else Accessory.NONE


## Seasonal wardrobe for customers and people outside.
func _dress_for(rng: RandomNumberGenerator, season: int, wet: bool) -> void:
	var tops: Dictionary = SEASON_TOPS[season].duplicate()
	var extras: Dictionary = SEASON_ACCESSORIES[season].duplicate()
	if wet:
		tops[Top.COAT] = int(tops.get(Top.COAT, 0)) + 30
		tops[Top.HOODIE] = int(tops.get(Top.HOODIE, 0)) + 15
		extras.erase(Accessory.SUN_HAT)
	top = _weighted(rng, tops) as Top
	bottoms = _weighted(rng, SEASON_BOTTOMS[season]) as Bottoms
	accessory = _weighted(rng, extras) as Accessory


static func _weighted(rng: RandomNumberGenerator, weights: Dictionary) -> int:
	var total := 0
	for value: int in weights:
		total += int(weights[value])
	var roll := rng.randi_range(1, maxi(total, 1))
	for value: int in weights:
		roll -= int(weights[value])
		if roll <= 0:
			return value
	return int(weights.keys()[0])


static func _pick(rng: RandomNumberGenerator, hex_codes: Array) -> Color:
	return Color(str(hex_codes[rng.randi_range(0, hex_codes.size() - 1)]))


# --- Save / load (JSON) -----------------------------------------------------
# Styles are saved by name, so reordering or extending an enum never breaks a save.

func to_dict() -> Dictionary:
	return {
		"skin_tone": skin_tone.to_html(false),
		"body_type": BodyType.keys()[body_type],
		"height": Height.keys()[height],
		"hair_style": HairStyle.keys()[hair_style],
		"hair_color": hair_color.to_html(false),
		"eye_style": EyeStyle.keys()[eye_style],
		"eye_color": eye_color.to_html(false),
		"mouth": Mouth.keys()[mouth],
		"cheeks": Cheeks.keys()[cheeks],
		"facial_hair": FacialHair.keys()[facial_hair],
		"top": Top.keys()[top],
		"shirt_color": shirt_color.to_html(false),
		"apron_style": ApronStyle.keys()[apron_style],
		"apron_color": apron_color.to_html(false),
		"bottoms": Bottoms.keys()[bottoms],
		"pants_color": pants_color.to_html(false),
		"shoe_color": shoe_color.to_html(false),
		"accessory": Accessory.keys()[accessory],
		"accessory_color": accessory_color.to_html(false),
	}


static func from_dict(data: Dictionary) -> CharacterAppearance:
	var look := CharacterAppearance.new()
	look.skin_tone = _read_color(data, "skin_tone", look.skin_tone)
	look.body_type = _read_enum(BodyType, data.get("body_type"), look.body_type) as BodyType
	look.height = _read_enum(Height, data.get("height"), look.height) as Height
	look.hair_style = _read_enum(HairStyle, data.get("hair_style"), look.hair_style) as HairStyle
	look.hair_color = _read_color(data, "hair_color", look.hair_color)
	look.eye_style = _read_enum(EyeStyle, data.get("eye_style"), look.eye_style) as EyeStyle
	look.eye_color = _read_color(data, "eye_color", look.eye_color)
	look.mouth = _read_enum(Mouth, data.get("mouth"), look.mouth) as Mouth
	look.cheeks = _read_enum(Cheeks, data.get("cheeks"), look.cheeks) as Cheeks
	look.facial_hair = _read_enum(FacialHair, data.get("facial_hair"), look.facial_hair) as FacialHair
	look.top = _read_enum(Top, data.get("top"), look.top) as Top
	look.shirt_color = _read_color(data, "shirt_color", look.shirt_color)
	look.apron_style = _read_enum(ApronStyle, data.get("apron_style"), look.apron_style) as ApronStyle
	look.apron_color = _read_color(data, "apron_color", look.apron_color)
	look.bottoms = _read_enum(Bottoms, data.get("bottoms"), look.bottoms) as Bottoms
	look.pants_color = _read_color(data, "pants_color", look.pants_color)
	look.shoe_color = _read_color(data, "shoe_color", look.shoe_color)
	look.accessory = _read_enum(Accessory, data.get("accessory"), look.accessory) as Accessory
	look.accessory_color = _read_color(data, "accessory_color", look.accessory_color)
	return look


func save_to_file(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("CharacterAppearance: couldn't write %s (%s)." % [path, error_string(FileAccess.get_open_error())])
		return false
	file.store_string(JSON.stringify(to_dict(), "\t"))
	file.close()
	return true


## Returns the saved look, or the default look if there's no file or it can't be read.
static func load_from_file(path: String) -> CharacterAppearance:
	if not FileAccess.file_exists(path):
		return CharacterAppearance.new()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return from_dict(parsed)
	push_warning("CharacterAppearance: %s is unreadable, using the default look." % path)
	return CharacterAppearance.new()


static func _read_color(data: Dictionary, key: String, fallback: Color) -> Color:
	return Color.from_string(str(data.get(key, "")), fallback)


static func _read_enum(enum_values: Dictionary, saved_name: Variant, fallback: int) -> int:
	return int(enum_values.get(str(saved_name), fallback))
