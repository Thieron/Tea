class_name Kettle
extends Pourer
## Electric kettle. It only boils on a kettle base, but you can carry it once the water's hot.
##   - On its base and cold: press E to boil.
##   - Hot: press E to pick it up, then use the teapot (with leaves in) to pour.
##   - Or leave it on the base, hold the teapot, and use the kettle to pour.
##   - Hot water also tops up an espresso to make an Americano (hold a cup and use the kettle).
## One boil fills a few teapots, then it needs boiling again. Put it back on a base to reboil.
## Extra kettles can be bought at the shop computer; each one has its own base.

enum State { COLD, HEATING, HOT }

## Upgrade id for the faster electric kettle.
const FAST_KETTLE_UPGRADE := &"fast_kettle"
const HEAT_COLOR := Color("e8a15a")

@export var boil_seconds: float = 5.0
@export var fast_boil_seconds: float = 1.5
## How many teapots one boil fills.
@export var pours_per_boil: int = 4

var state: State = State.COLD

var _heat: float = 0.0
var _pours_left: int = 0

@onready var _ring: ProgressRing = $HeatRing
@onready var _label: Label3D = $StatusLabel
@onready var _steam: CPUParticles3D = $Steam
@onready var _boil_sound: AudioStreamPlayer3D = $BoilSound


func _ready() -> void:
	super._ready()
	_boil_sound.stream = Audio.get_loop_stream(&"kettle_boil")
	_refresh()


func _process(delta: float) -> void:
	if state != State.HEATING:
		return
	_heat += delta / _boil_time()
	if _heat >= 1.0:
		state = State.HOT
		_pours_left = pours_per_boil
		Audio.play(&"click", self)
	_refresh()


func is_on_base() -> bool:
	return current_spot != null and current_spot.is_station(&"kettle_base")


func describe() -> String:
	match state:
		State.HEATING:
			return "kettle (heating)"
		State.HOT:
			return "kettle of hot water (%d pour%s left)" % [_pours_left, "" if _pours_left == 1 else "s"]
	return "kettle"


# --- Interactions with the kettle sitting somewhere -------------------------

func get_prompt(player: Player) -> String:
	var teapot := player.held_item as Teapot
	if teapot:
		return pour_prompt_for(teapot)
	if player.held_item is Cup:
		return super.get_prompt(player)
	if player.is_holding():
		return sentence_case(describe())
	match state:
		State.COLD:
			return "Boil water" if is_on_base() else "Pick up kettle (it boils on its base)"
		State.HEATING:
			return "Heating up... %d%%" % roundi(_heat * 100.0)
	return "Pick up the hot kettle"


func can_interact(player: Player) -> bool:
	if not is_focusable(player):
		return false
	var teapot := player.held_item as Teapot
	if teapot:
		return can_pour_into(teapot)
	if player.held_item is Cup:
		return super.can_interact(player)
	if player.is_holding() or state == State.HEATING:
		return false
	return true


func _on_interact(player: Player) -> void:
	var teapot := player.held_item as Teapot
	if teapot:
		pour_into(teapot)
		return
	if player.held_item is Cup:
		super._on_interact(player)  # Pourer: hot water into the cup.
		return
	if state == State.COLD and is_on_base():
		state = State.HEATING
		_heat = 0.0
		Audio.play(&"click", self)
		_refresh()
		return
	super._on_interact(player)  # Pick it up.


# --- Pouring (used by both Kettle and Teapot) -------------------------------

func can_pour_into(teapot: Teapot) -> bool:
	return state == State.HOT and teapot != null and teapot.can_add_water()


func pour_prompt_for(teapot: Teapot) -> String:
	if state != State.HOT:
		return "Boil the kettle first (on its base)"
	if teapot.recipe == null:
		return "Scoop tea leaves into the teapot first"
	if teapot.has_water:
		return "The teapot already has water"
	return "Pour hot water into the teapot"


func pour_into(teapot: Teapot) -> void:
	if not can_pour_into(teapot):
		return
	teapot.add_water()
	Audio.play(&"pour", teapot, -2.0)
	_use_one_pour()


# --- Hot water into a cup (Americano) ---------------------------------------

func can_pour_into_cup(cup: Cup) -> bool:
	return state == State.HOT and cup != null and cup.can_take_hot_water()


func cup_pour_prompt(cup: Cup) -> String:
	if state != State.HOT:
		return "Boil the kettle first (on its base)"
	if not cup.can_take_hot_water():
		return "Hot water goes on an espresso shot (for an Americano)"
	return "Top up the espresso with hot water"


func pour_into_cup(cup: Cup) -> void:
	if not can_pour_into_cup(cup):
		return
	cup.add_hot_water()
	Audio.play(&"pour", cup, -2.0)
	_use_one_pour()


func _use_one_pour() -> void:
	_pours_left -= 1
	if _pours_left <= 0:
		state = State.COLD
	_refresh()


# --- Saving -----------------------------------------------------------------

func get_save_data() -> Dictionary:
	return {"state": int(state), "heat": _heat, "pours_left": _pours_left}


func apply_save_data(data: Dictionary) -> void:
	state = clampi(int(data.get("state", State.COLD)), 0, State.size() - 1) as State
	_heat = clampf(float(data.get("heat", 0.0)), 0.0, 1.0)
	_pours_left = maxi(int(data.get("pours_left", 0)), 0)
	if state == State.HEATING and not is_on_base():
		state = State.COLD
	if state == State.HOT and _pours_left == 0:
		state = State.COLD
	_refresh()


# --- Visuals ----------------------------------------------------------------

func _boil_time() -> float:
	return fast_boil_seconds if GameManager.has_upgrade(FAST_KETTLE_UPGRADE) else boil_seconds


func _on_held_changed() -> void:
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	_steam.emitting = state == State.HOT
	var heating := state == State.HEATING
	if heating and _boil_sound.stream and not _boil_sound.playing:
		_boil_sound.play()
	elif not heating and _boil_sound.playing:
		_boil_sound.stop()
	_ring.visible = heating and not is_held
	_ring.set_ring(_heat, HEAT_COLOR)
	_label.visible = not is_held  # The HUD shows what you're holding instead.
	match state:
		State.COLD:
			_label.text = ""
		State.HEATING:
			_label.text = "Heating..."
		State.HOT:
			_label.text = "Hot water\n%d pour%s left" % [_pours_left, "" if _pours_left == 1 else "s"]
