extends Node
## Step 1 smoke test. Press F5 and read the Output panel.
## It plays through a few orders on a fresh game, then starts a clean new game again,
## so it never leaves test progress in your save. Delete this scene once Step 2 is in.


func _ready() -> void:
	GameManager.cozy_gift_received.connect(_on_cozy_gift_received)
	GameManager.start_new_game(0, "Test Shop")  # Slot 0 = sandbox, never written to disk.
	var rng := RandomNumberGenerator.new()
	rng.seed = 42

	print("\n=== GameManager smoke test ===")
	print("Teas found: ", _names(GameManager.all_recipes))
	print("Unlocked:   ", _names(GameManager.get_unlocked_recipes()))
	print("Orderable:  ", _names(GameManager.get_orderable_recipes()))
	_print_wallet()

	print("\n-- Example orders --")
	var extras_mask: int = GameManager.get_available_extras_mask()
	for recipe: MenuItem in GameManager.all_recipes:
		var temperature: MenuItem.Temperature = recipe.roll_temperature(rng)
		var extras: int = recipe.roll_extras(rng, extras_mask)
		print("  ", recipe.get_order_name(temperature, extras))

	var earl_grey: TeaRecipe = GameManager.get_tea(&"earl_grey")
	print("\n-- Steep timing for %s (ready at %ss) --" % [earl_grey.display_name, earl_grey.steep_time])
	for seconds: float in [4.0, 8.0, 12.0, 20.0, 40.0]:
		print("  %5.1fs -> tip x%.2f" % [seconds, earl_grey.get_tip_multiplier(seconds)])

	print("\n-- Serving 5 perfect Earl Greys with honey --")
	for _order in 5:
		GameManager.try_consume_item(&"cups")
		GameManager.try_consume_item(&"honey")
		GameManager.serve_order(earl_grey, MenuItem.EXTRA_HONEY, 1.0)
	_print_wallet()

	var chamomile: MenuItem = GameManager.get_recipe(&"chamomile")
	print("Unlock Chamomile: ", GameManager.try_unlock_recipe(chamomile), " | XP left: ", GameManager.xp)
	var matcha: MenuItem = GameManager.get_recipe(&"matcha_latte")
	print("Matcha Latte blocker: '", GameManager.get_unlock_blocker(matcha), "'")

	print("\n-- Cozy safety net: spend all cash, then use up every cup --")
	GameManager.try_spend_cash(GameManager.cash)
	var cups_left: int = GameManager.get_item_count(&"cups")
	for _cup in cups_left:
		GameManager.try_consume_item(&"cups")
	_print_wallet()

	print("\nSave folder: ", OS.get_user_data_dir())
	GameManager.start_new_game(0, "Test Shop")  # Slot 0 = sandbox, never written to disk.
	print("Reset to a fresh game. Smoke test done.\n")


func _on_cozy_gift_received(item_id: StringName, amount: int) -> void:
	print("  A friendly neighbour dropped off %d %s!" % [amount, item_id])


func _print_wallet() -> void:
	print("Cash $%d | XP %d | Cups %d" % [GameManager.cash, GameManager.xp, GameManager.get_item_count(&"cups")])


func _names(recipes: Array[MenuItem]) -> PackedStringArray:
	var names := PackedStringArray()
	for recipe: MenuItem in recipes:
		names.append(recipe.display_name)
	return names
