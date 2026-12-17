extends Node3D
## The playable shop. Wires the pieces together: player <-> HUD, Esc menu, mirror ->
## Character Creator, hours board -> Shop Hours panel, POS -> shop computer, orders -> toasts,
## and the clock.
##
## Main runs even while the game is paused (process_mode = Always) so Esc still works;
## the Player and TeaShop are set to Pausable in main.tscn.

const MAIN_MENU_SCENE := "res://scenes/main/main_menu.tscn"

@onready var player: Player = $Player
@onready var hud: HUD = $UI/HUD
@onready var creator: CharacterCreator = $UI/CharacterCreator
@onready var hours_panel: ShopHoursPanel = $UI/ShopHoursPanel
@onready var computer: ComputerDesktop = $UI/ComputerDesktop
@onready var order_board: OrderBoard = $OrderBoard
@onready var mirror: Mirror = $TeaShop/Mirror
@onready var hours_board: HoursBoard = $TeaShop/Entrance/HoursBoard
@onready var calendar: WallCalendar = $TeaShop/WallCalendar
@onready var pos_interactable: Interactable = $TeaShop/FrontCounter/POSComputer/Interactable


func _enter_tree() -> void:
	# Normally the title screen has already loaded a save slot. Playing this scene straight from
	# the editor (F6) loads the latest slot instead, before any shop node sets itself up.
	GameManager.ensure_game_loaded()


func _ready() -> void:
	hud.player = player
	hud.order_board = order_board
	hud.resume_requested.connect(_resume)
	hud.main_menu_requested.connect(_go_to_main_menu)
	hud.quit_requested.connect(_quit)

	mirror.customize_requested.connect(_open_creator)
	creator.preview_changed.connect(player.character_model.apply_appearance)
	creator.closed.connect(_on_creator_closed)
	hours_board.hours_requested.connect(_open_hours_panel)
	calendar.read_requested.connect(_on_calendar_read)
	ShopClock.rush_started.connect(_on_rush_started)
	ShopClock.rush_ended.connect(_on_rush_ended)
	hours_panel.closed.connect(_on_hours_panel_closed)
	pos_interactable.interacted.connect(_on_pos_used)
	computer.closed.connect(_on_computer_closed)

	order_board.order_added.connect(_on_order_added)
	order_board.order_completed.connect(_on_order_completed)
	order_board.wrong_item_served.connect(_on_wrong_item_served)
	order_board.served_at_wrong_seat.connect(_on_served_at_wrong_seat)
	order_board.needs_cooking.connect(_on_needs_cooking)

	GameManager.cozy_gift_received.connect(_on_cozy_gift)
	ShopClock.day_started.connect(_on_day_started)
	ShopClock.season_changed.connect(_on_season_changed)
	ShopClock.shop_closed.connect(_on_shop_closed)
	ShopClock.running = true
	Audio.ambience_enabled = true

	player.set_ui_mode(false)
	if not ShopClock.opened_today:
		hud.show_toast("Flip the sign on the door to OPEN to start the day (%s)." % ShopClock.get_date_text(), 5.0)
	else:
		hud.show_toast("Welcome back to the shop!")


func _exit_tree() -> void:
	ShopClock.running = false
	Audio.ambience_enabled = false


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if OS.is_debug_build() and key and key.pressed and not key.echo:
		# Testing shortcuts, only when playing from the editor.
		if key.keycode == KEY_F9:
			ShopClock.debug_next_season()
			hud.show_toast("Test: jumped to %s (%s)." % [ShopClock.get_date_text(), ShopClock.get_weather_name()], 3.0)
			return
		if key.keycode == KEY_F10:
			ShopClock.debug_next_weather()
			hud.show_toast("Test: the weather is now %s." % ShopClock.get_weather_name().to_lower(), 3.0)
			return
		if key.keycode == KEY_F11:
			if ShopClock.is_open:
				ShopClock.debug_start_rush()
			else:
				hud.show_toast("Test: open the shop first, then press F11 for a rush.", 3.0)
			return
	if not event.is_action_pressed("pause"):
		return
	get_viewport().set_input_as_handled()
	if creator.visible:
		creator.cancel()
	elif hours_panel.visible:
		hours_panel.close_panel()
	elif computer.visible:
		computer.close_panel()
	elif hud.is_pause_menu_open():
		_resume()
	else:
		_pause()


# --- Menus ------------------------------------------------------------------

func _pause() -> void:
	get_tree().paused = true
	player.set_ui_mode(true)
	hud.show_pause_menu(true)


func _resume() -> void:
	get_tree().paused = false
	hud.show_pause_menu(false)
	player.set_ui_mode(false)


func _open_creator() -> void:
	player.set_ui_mode(true)
	hud.set_gameplay_visible(false)
	creator.open(false)  # No preview window: the real mirror is the preview.


func _on_creator_closed(saved: bool) -> void:
	hud.set_gameplay_visible(true)
	player.set_ui_mode(false)
	if saved:
		hud.show_toast("Looking good!")


func _open_hours_panel() -> void:
	player.set_ui_mode(true)
	hud.set_gameplay_visible(false)
	hours_panel.open_panel()


func _on_hours_panel_closed() -> void:
	hud.set_gameplay_visible(true)
	player.set_ui_mode(false)


func _go_to_main_menu() -> void:
	get_tree().paused = false
	GameManager.save_game()
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _quit() -> void:
	GameManager.save_game()
	get_tree().quit()


# --- Shop events ------------------------------------------------------------

func _on_pos_used(_player: Player) -> void:
	player.set_ui_mode(true)
	hud.set_gameplay_visible(false)
	computer.open_panel()


func _on_computer_closed() -> void:
	hud.set_gameplay_visible(true)
	player.set_ui_mode(false)


func _on_order_added(order: ShopOrder) -> void:
	if order.is_practice:
		hud.show_toast("Practice order: %s" % order.get_text())
	else:
		hud.show_toast("%s would like %s" % [CustomerSeat.place_name_for(order.seat_index), order.get_text()], 3.5)


func _on_order_completed(_order: ShopOrder, cash: int, xp: int, mistakes: PackedStringArray) -> void:
	if mistakes.is_empty():
		hud.show_toast("Perfect!  +$%d  +%d XP" % [cash, xp])
	else:
		hud.show_toast("+$%d  +%d XP  (%s)" % [cash, xp, ", ".join(mistakes)], 3.5)


func _on_served_at_wrong_seat(_item: Holdable, order: ShopOrder) -> void:
	hud.show_toast("Close! That one's for %s." % CustomerSeat.place_name_for(order.seat_index), 3.0)


func _on_wrong_item_served(item: Holdable) -> void:
	hud.show_toast("Nobody ordered %s. Check the order list (top right)." % item.describe(), 3.5)


func _on_needs_cooking(plate: Plate) -> void:
	var where: String = FoodRecipe.prep_name(plate.food.prep).to_lower() if plate.food else "oven"
	hud.show_toast("That needs cooking first: pop it in the %s." % where, 3.0)


func _on_cozy_gift(item_id: StringName, amount: int) -> void:
	hud.show_toast("A friendly neighbour dropped off %d %s!" % [amount, GameManager.item_display_name(item_id)], 3.5)


## Set when a new season starts, so the morning toast can announce it.
var _new_season: bool = false


func _on_season_changed(_season: int) -> void:
	_new_season = ShopClock.running and ShopClock.opened_today


func _on_day_started(_day: int) -> void:
	var weather := _weather_line()
	var rush := ""
	if ShopClock.has_rush_today():
		rush = " Busy day ahead: %s." % ShopClock.get_rush_text().to_lower()
	if _new_season:
		_new_season = false
		hud.show_toast("%s is here! %s %s%s" % [ShopClock.get_season_name(), _seasonal_menu_line(), weather, rush], 7.0)
		return
	hud.show_toast("Good morning! %s. %s%s Open until %s." % [ShopClock.get_date_text(), weather, rush,
		ShopClock.format_time(ShopClock.close_minute)], 5.0)


func _on_calendar_read(text: String) -> void:
	hud.show_toast(text, 6.0)


func _on_rush_started() -> void:
	Audio.play(&"desk_bell", null, -2.0)
	hud.show_toast("%s! Customers are pouring in. Every order pays $%d extra until it's over." % [
		ShopClock.rush_name, GameManager.RUSH_BONUS], 5.0)


func _on_rush_ended(served: int) -> void:
	if not ShopClock.is_open:
		return  # Closing time; the day summary says it all.
	if served > 0:
		hud.show_toast("Phew, the %s is over. You served %d during it!" % [ShopClock.rush_name.to_lower(), served], 4.5)
	else:
		hud.show_toast("The %s has died down." % ShopClock.rush_name.to_lower(), 3.5)


func _weather_line() -> String:
	match ShopClock.weather:
		Seasons.Weather.RAINY:
			return "It's raining, so the patio's closed today."
		Seasons.Weather.SNOWY:
			return "It's snowing! The patio's closed today."
		Seasons.Weather.FOGGY:
			return "A foggy one today."
		Seasons.Weather.CLOUDY:
			return "Cloudy skies today."
	return "The sun's out!"


## "Specials: Peach Iced Tea, Strawberry Latte and Lemon Tart."
func _seasonal_menu_line() -> String:
	var names := PackedStringArray()
	for recipe: MenuItem in GameManager.get_seasonal_recipes(ShopClock.get_season()):
		if GameManager.is_recipe_available(recipe):
			names.append(recipe.display_name)
	for addin: AddIn in GameManager.get_seasonal_addins(ShopClock.get_season()):
		if GameManager.is_addin_available(addin):
			names.append("%s syrup" % addin.display_name.to_lower())
	if names.is_empty():
		return "New seasonal specials are in the computer's catalog."
	return "Specials: %s." % MenuItem.join_with_and(names)


func _on_shop_closed(day: int, summary: Dictionary) -> void:
	hud.show_day_summary(day, summary)
