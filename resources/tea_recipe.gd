class_name TeaRecipe
extends MenuItem
## One tea on the menu. Brewed in the teapot from its tin on the back shelf.
##
## To add a tea: FileSystem dock > right-click "data/teas/" > Create New > Resource > TeaRecipe,
## fill in the Inspector, save. GameManager finds it automatically.

@export_group("Tea")
## Colour of the placeholder tin on the back shelf.
@export var tin_color: Color = Color("3e4a7a")
## Colour of the brewed liquid in the teapot and cup.
@export var brewed_color: Color = Color("8a4b1f")
## Optional final tin model (.glb/.tscn). Leave empty to use the placeholder tin.
@export var tin_scene: PackedScene

@export_group("Brewing")
## Scoops of leaves that go into the infuser.
@export_range(1, 4) var scoops: int = 1
## Seconds until the steep ring fills and the tea is ready. Game time, not real tea time!
@export_range(1.0, 60.0, 0.5, "suffix:s") var steep_time: float = 8.0
## Extra seconds after "ready" that still count as a perfect steep.
@export_range(0.0, 30.0, 0.5, "suffix:s") var perfect_window: float = 4.0
## How many seconds of over-steeping it takes for the tip to shrink to its minimum.
@export_range(1.0, 120.0, 0.5, "suffix:s") var tip_fade_time: float = 20.0


func get_category() -> MenuItem.Category:
	return MenuItem.Category.TEA


func get_color() -> Color:
	return tin_color


func matches_item(item: Holdable, _temperature: MenuItem.Temperature) -> bool:
	var cup := item as Cup
	return cup != null and cup.tea == self


# --- Steeping & tip ---------------------------------------------------------

## 0..1 fill amount for the steep progress ring.
func get_steep_progress(steeped_seconds: float) -> float:
	return clampf(steeped_seconds / steep_time, 0.0, 1.0)


func is_steep_ready(steeped_seconds: float) -> bool:
	return steeped_seconds >= steep_time


## How much of the tip the customer leaves, from 1.0 (perfect) down to min_tip_multiplier.
## Over-steeping never ruins the drink; it only trims the tip a little.
func get_tip_multiplier(steeped_seconds: float) -> float:
	if steeped_seconds < steep_time:
		# Poured a bit early: still drinkable, the tip scales with how close it got.
		return lerpf(min_tip_multiplier, 1.0, get_steep_progress(steeped_seconds))
	var seconds_over := steeped_seconds - (steep_time + perfect_window)
	if seconds_over <= 0.0:
		return 1.0
	return lerpf(1.0, min_tip_multiplier, clampf(seconds_over / tip_fade_time, 0.0, 1.0))
