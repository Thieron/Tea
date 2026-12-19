class_name RetailSource
extends Interactable
## One section of the Accessory Shelf (mugs, gift teapots, tea bags or coffee beans). With empty
## hands, press E to take one; it uses up one of that stock (restock at the shop computer).
## The pieces under "Stock" show roughly how much is left.

const GOOD_SCENE: PackedScene = preload("res://scenes/brewing/retail_good.tscn")

@export_enum("Mug", "Gift Teapot", "Tea Bag", "Coffee Beans") var goods_kind: int = 0
## Shown in prompts, e.g. "Take a mug (4 left)".
@export var take_name: String = "a mug"
@export var plural_name: String = "mugs"
## Stock per visible piece on the shelf.
@export var per_piece: int = 1

@onready var _stock: Node3D = get_node_or_null("Stock") as Node3D


func _ready() -> void:
	super._ready()
	if _stock:
		highlight_root = _stock
	GameManager.inventory_changed.connect(_on_inventory_changed)
	_refresh()


func _stock_id() -> StringName:
	return RetailItem.stock_id(goods_kind as RetailItem.Kind)


func _sold_now() -> bool:
	return goods_kind != RetailItem.Kind.COFFEE_BAG or GameManager.is_coffee_on_menu()


func get_prompt(player: Player) -> String:
	var count: int = GameManager.get_item_count(_stock_id())
	if not _sold_now():
		return "Coffee beans (sold once there's coffee on the menu)"
	if count <= 0:
		return "Out of %s. Restock at the shop computer" % plural_name
	if player.is_holding():
		return "%s (%d left)" % [plural_name.capitalize(), count]
	return "Take %s (%d left)" % [take_name, count]


func can_interact(player: Player) -> bool:
	return is_focusable(player) and not player.is_holding() and _sold_now() \
		and GameManager.has_item(_stock_id())


func _on_interact(player: Player) -> void:
	if not GameManager.try_consume_item(_stock_id()):
		return
	var good := GOOD_SCENE.instantiate() as RetailGood
	add_child(good)  # Enter the tree first so it builds its looks, then move it to the hand.
	good.setup(goods_kind as RetailItem.Kind)
	good.pick_up(player)


func _on_inventory_changed(item_id: StringName, _amount: int) -> void:
	if item_id == _stock_id():
		_refresh()


func _refresh() -> void:
	if _stock == null:
		return
	var showing := ceili(GameManager.get_item_count(_stock_id()) / float(maxi(per_piece, 1)))
	var index := 0
	for child: Node in _stock.get_children():
		(child as Node3D).visible = index < showing
		index += 1
