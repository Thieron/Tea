class_name ComputerDesktop
extends Control
## The shop computer ("TeaOS"). Two tabs:
##  - Menu Catalog: spend XP to unlock teas, coffee drinks, food and add-ins (plant milks,
##    syrups). Coffee and food also need their equipment from the other tab.
##  - Supplies & Upgrades: spend cash on restocks, equipment and decorations.
## Every row is built from the MenuItem / AddIn / UpgradeItem resources, so new .tres files in
## data/ show up here automatically.

signal closed

const CARD_COLOR := Color(1.0, 0.985, 0.955, 1.0)
const BODY_TEXT := Color("6b5444")
const OK_TEXT := Color("2f6b5e")

@onready var _wallet_label: Label = $Center/Window/VBox/TitleBar/Wallet
@onready var _close_button: Button = $Center/Window/VBox/TitleBar/CloseButton
@onready var _tabs: TabContainer = $Center/Window/VBox/Tabs
@onready var _catalog_list: VBoxContainer = $Center/Window/VBox/Tabs/Catalog/List
@onready var _supplies_list: VBoxContainer = $Center/Window/VBox/Tabs/Supplies/List
@onready var _status: Label = $Center/Window/VBox/Status

var _card_style := StyleBoxFlat.new()
var _status_tween: Tween


func _ready() -> void:
	hide()
	_card_style.bg_color = CARD_COLOR
	_card_style.border_color = Color("e6d6bc")
	_card_style.set_border_width_all(1)
	_card_style.set_corner_radius_all(10)
	_card_style.content_margin_left = 14.0
	_card_style.content_margin_right = 14.0
	_card_style.content_margin_top = 10.0
	_card_style.content_margin_bottom = 10.0
	_tabs.set_tab_title(0, "Menu Catalog")
	_tabs.set_tab_title(1, "Supplies & Upgrades")
	_close_button.pressed.connect(close_panel)
	GameManager.cash_changed.connect(_on_wallet_changed)
	GameManager.xp_changed.connect(_on_wallet_changed)


func open_panel() -> void:
	_status.text = ""
	_refresh()
	show()
	_close_button.grab_focus()


func close_panel() -> void:
	if not visible:
		return
	hide()
	closed.emit()


func _on_wallet_changed(_total: int, _delta: int) -> void:
	if visible:
		_update_wallet()


func _refresh() -> void:
	_update_wallet()
	_build_catalog()
	_build_supplies()


func _update_wallet() -> void:
	_wallet_label.text = "$%d   ·   %d XP" % [GameManager.cash, GameManager.xp]


# --- Menu Catalog -----------------------------------------------------------

func _build_catalog() -> void:
	_clear(_catalog_list)
	_add_note(_catalog_list, "Spend XP from happy customers to grow your menu. Coffee and food also need their equipment (Supplies & Upgrades tab). It's %s: seasonal specials are free and come and go with the seasons (21 days each)." % ShopClock.get_date_text())
	for category: int in [MenuItem.Category.TEA, MenuItem.Category.COFFEE, MenuItem.Category.FOOD]:
		_add_header(_catalog_list, MenuItem.category_name(category as MenuItem.Category))
		for recipe: MenuItem in GameManager.all_recipes:
			if recipe.get_category() == category:
				_add_recipe_card(recipe)
	_add_header(_catalog_list, "Add-ins")
	for addin: AddIn in GameManager.all_addins:
		_add_addin_card(addin)


func _add_recipe_card(recipe: MenuItem) -> void:
	var how := recipe.get_serving_summary()
	var coffee := recipe as CoffeeRecipe
	if coffee:
		how = "%s\n%s" % [coffee.get_how_to(), how]
	var body := "%s\n%s" % [recipe.description, how]
	var needs_gear := recipe.needs_upgrade() and not GameManager.has_upgrade(recipe.required_upgrade_id)
	if recipe.is_seasonal():
		var season_name := Seasons.season_name(recipe.season)
		var seasonal_status := "%s special\nOn the menu now" % season_name
		if not GameManager.is_in_season(recipe.season):
			seasonal_status = "%s special\nBack in %s" % [season_name, season_name.to_lower()]
		elif needs_gear:
			seasonal_status = "%s special\nNeeds the %s" % [season_name, GameManager.get_upgrade_name(recipe.required_upgrade_id)]
		_add_card(_catalog_list, recipe.get_color(), recipe.icon, recipe.display_name, body, seasonal_status, "", false, Callable())
		return
	if GameManager.is_recipe_unlocked(recipe):
		var status := "On the menu"
		if needs_gear:
			status = "Ready once you buy the\n%s" % GameManager.get_upgrade_name(recipe.required_upgrade_id)
		_add_card(_catalog_list, recipe.get_color(), recipe.icon, recipe.display_name, body, status, "", false, Callable())
		return
	var blocker: String = GameManager.get_unlock_blocker(recipe)
	var status_text := "%d XP" % recipe.xp_cost if blocker.is_empty() else "%d XP\n%s" % [recipe.xp_cost, blocker]
	_add_card(_catalog_list, recipe.get_color(), recipe.icon, recipe.display_name, body, status_text,
		"Unlock", blocker.is_empty(), _on_unlock_pressed.bind(recipe))


func _add_addin_card(addin: AddIn) -> void:
	var needs_gear := addin.required_upgrade_id != &"" and not GameManager.has_upgrade(addin.required_upgrade_id)
	if addin.season >= 0:
		var season_name := Seasons.season_name(addin.season)
		var addin_status := "%s flavour\nIn use" % season_name
		if not GameManager.is_in_season(addin.season):
			addin_status = "%s flavour\nBack in %s" % [season_name, season_name.to_lower()]
		elif needs_gear:
			addin_status = "%s flavour\nComes with the\n%s" % [season_name, GameManager.get_upgrade_name(addin.required_upgrade_id)]
		_add_card(_catalog_list, addin.color, null, addin.display_name, addin.description, addin_status, "", false, Callable())
		return
	if GameManager.is_addin_unlocked(addin):
		var status := "In use"
		if needs_gear:
			status = "Ready once you buy the\n%s" % GameManager.get_upgrade_name(addin.required_upgrade_id)
		_add_card(_catalog_list, addin.color, null, addin.display_name, addin.description, status, "", false, Callable())
		return
	if addin.required_upgrade_id != &"":
		var comes_with := "Comes with the\n%s" % GameManager.get_upgrade_name(addin.required_upgrade_id)
		_add_card(_catalog_list, addin.color, null, addin.display_name, addin.description, comes_with, "", false, Callable())
		return
	var blocker: String = GameManager.get_addin_unlock_blocker(addin)
	var status_text := "%d XP" % addin.xp_cost if blocker.is_empty() else "%d XP\n%s" % [addin.xp_cost, blocker]
	_add_card(_catalog_list, addin.color, null, addin.display_name, addin.description, status_text,
		"Unlock", blocker.is_empty(), _on_unlock_addin_pressed.bind(addin))


func _on_unlock_pressed(recipe: MenuItem) -> void:
	if GameManager.try_unlock_recipe(recipe):
		Audio.play(&"unlock")
		_show_status("%s is on the menu! %s" % [recipe.display_name, _where_to_find(recipe)])
	_refresh()


func _on_unlock_addin_pressed(addin: AddIn) -> void:
	if GameManager.try_unlock_addin(addin):
		Audio.play(&"unlock")
		_show_status("%s unlocked, with %d to get you started." % [addin.display_name, addin.starter_stock])
	_refresh()


static func _where_to_find(recipe: MenuItem) -> String:
	var food := recipe as FoodRecipe
	if food:
		return "Its tray is in the fridge." if not food.needs_cooking() else "Its tray is on the pantry shelf by the stove."
	if recipe is CoffeeRecipe:
		return "Make it at the coffee bar."
	return "Its tin is on the back shelf."


# --- Supplies & Upgrades ----------------------------------------------------

func _build_supplies() -> void:
	_clear(_supplies_list)
	for category: int in [UpgradeItem.Category.SUPPLIES, UpgradeItem.Category.EQUIPMENT,
			UpgradeItem.Category.SEATING, UpgradeItem.Category.DECORATION]:
		var items: Array[UpgradeItem] = []
		for item: UpgradeItem in GameManager.get_upgrades_in(category as UpgradeItem.Category):
			if GameManager.is_upgrade_listed(item):
				items.append(item)
		if items.is_empty():
			continue
		_add_header(_supplies_list, UpgradeItem.category_name(category as UpgradeItem.Category))
		for item: UpgradeItem in items:
			_add_upgrade_card(item)


func _add_upgrade_card(item: UpgradeItem) -> void:
	var blocker: String = GameManager.get_purchase_blocker(item)
	var status := "$%d" % item.price
	if item.xp_cost > 0 and not item.is_repeatable():
		status += " + %d XP" % item.xp_cost
	var button_text := "Buy"
	if item.is_repeatable():
		var have: int = GameManager.get_item_count(item.stock_item_id)
		status = "$%d for %d\nYou have %d" % [item.price, item.stock_amount, have]
		button_text = "Restock"
	elif blocker == "Owned":
		var owned_status := "Owned"
		if item.season >= 0:
			var when := "Up now" if GameManager.is_in_season(item.season) else "Comes out in %s" % Seasons.season_name(item.season).to_lower()
			owned_status = "Owned\n%s" % when
		_add_card(_supplies_list, item.swatch_color, item.icon, item.display_name, item.description, owned_status, "", false, Callable())
		return
	if item.season >= 0:
		status += "\n%s only" % Seasons.season_name(item.season)
	if not blocker.is_empty():
		status += "\n" + blocker
	_add_card(_supplies_list, item.swatch_color, item.icon, item.display_name, item.description, status,
		button_text, blocker.is_empty(), _on_buy_pressed.bind(item))


func _on_buy_pressed(item: UpgradeItem) -> void:
	if GameManager.try_purchase(item):
		Audio.play(&"unlock" if item.category == UpgradeItem.Category.DECORATION else &"register", null, -2.0)
		if item.is_repeatable():
			_show_status("Restocked %d %s." % [item.stock_amount, item.display_name.to_lower()])
		elif item.category == UpgradeItem.Category.DECORATION and not GameManager.is_in_season(item.season):
			_show_status("%s bought! It comes out when %s arrives." % [item.display_name, Seasons.season_name(item.season).to_lower()])
		elif item.category == UpgradeItem.Category.DECORATION:
			_show_status("%s added to the shop. Go take a look!" % item.display_name)
		elif item.category == UpgradeItem.Category.SEATING:
			_show_status("%s set up. Customers can sit there from now on." % item.display_name)
		else:
			_show_status("%s installed and ready to use." % item.display_name)
	_refresh()


# --- Building rows ----------------------------------------------------------

func _clear(list: VBoxContainer) -> void:
	for child: Node in list.get_children():
		list.remove_child(child)
		child.queue_free()


func _add_note(list: VBoxContainer, text: String) -> void:
	var note := Label.new()
	note.text = text
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 15)
	note.add_theme_color_override("font_color", BODY_TEXT)
	list.add_child(note)


func _add_header(list: VBoxContainer, text: String) -> void:
	var header := Label.new()
	header.text = text
	header.add_theme_font_size_override("font_size", 20)
	list.add_child(header)


func _add_card(list: VBoxContainer, swatch: Color, icon: Texture2D, title: String, body: String,
		status: String, button_text: String, enabled: bool, on_press: Callable) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _card_style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)

	row.add_child(_make_chip(swatch, icon))

	var text_box := VBoxContainer.new()
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title_label := Label.new()
	title_label.text = title
	title_label.add_theme_font_size_override("font_size", 19)
	var body_label := Label.new()
	body_label.text = body
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.add_theme_font_size_override("font_size", 14)
	body_label.add_theme_color_override("font_color", BODY_TEXT)
	text_box.add_child(title_label)
	text_box.add_child(body_label)
	row.add_child(text_box)

	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(170, 0)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	var status_label := Label.new()
	status_label.text = status
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 15)
	if button_text.is_empty():
		status_label.add_theme_color_override("font_color", OK_TEXT)
	side.add_child(status_label)
	if not button_text.is_empty():
		var button := Button.new()
		button.text = button_text
		button.disabled = not enabled
		button.pressed.connect(on_press)
		side.add_child(button)
	row.add_child(side)
	list.add_child(card)


func _make_chip(swatch: Color, icon: Texture2D) -> Control:
	if icon:
		var picture := TextureRect.new()
		picture.texture = icon
		picture.custom_minimum_size = Vector2(48, 48)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		return picture
	var chip := Panel.new()
	chip.custom_minimum_size = Vector2(40, 52)
	var style := StyleBoxFlat.new()
	style.bg_color = swatch
	style.set_corner_radius_all(8)
	style.border_color = swatch.darkened(0.3)
	style.set_border_width_all(2)
	chip.add_theme_stylebox_override("panel", style)
	return chip


func _show_status(text: String) -> void:
	_status.text = text
	_status.modulate.a = 1.0
	if _status_tween:
		_status_tween.kill()
	_status_tween = create_tween()
	_status_tween.tween_interval(3.0)
	_status_tween.tween_property(_status, "modulate:a", 0.0, 0.6)
