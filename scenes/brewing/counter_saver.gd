extends Node
## Remembers where the teapots, kettles, coffee pot, milk pitcher, tea tins, cups and plates
## were left, and what's in them, between sessions (the "counter" section of the save file).
##
## Items are saved by the PlacementSpot they sit on, as a path relative to the shop scene, so
## renaming or removing a spot in tea_shop.tscn just sends that item to a free spot instead.
## Items that belong to the shop are matched by their save_id (kettle_1, teapot_2...); cups and
## plates are created again; tins are matched by tea. Anything you were holding when you quit is
## put down on a free spot. Things in a customer's hands aren't saved (customers aren't either).

const SAVE_SECTION := "counter"
const CUP_SCENE: PackedScene = preload("res://scenes/brewing/cup.tscn")
const PLATE_SCENE: PackedScene = preload("res://scenes/brewing/plate.tscn")
const GOOD_SCENE: PackedScene = preload("res://scenes/brewing/retail_good.tscn")

## Spot paths are saved relative to this node (the TeaShop root).
@export var shop_root_path: NodePath = ^".."

var _root: Node


func _ready() -> void:
	_root = get_node(shop_root_path)
	GameManager.about_to_save.connect(_write_section)
	# Wait until everything (including the shelf's tins) has been set up.
	_restore.call_deferred()


func _write_section() -> void:
	var items: Array = []
	for node: Node in get_tree().get_nodes_in_group(Holdable.GROUP):
		var item := node as Holdable
		if item == null or item.is_queued_for_deletion() or item.is_delivered():
			continue
		if not item.is_held and not item.is_visible_in_tree():
			continue  # Equipment you haven't bought yet.
		var spot_path := ""
		if item.current_spot and _root.is_ancestor_of(item.current_spot):
			spot_path = String(_root.get_path_to(item.current_spot))
		elif not item.is_held:
			continue  # Somewhere we can't return it to.
		items.append({"kind": item.kind, "id": String(item.save_id), "spot": spot_path, "data": item.get_save_data()})
	GameManager.set_section(SAVE_SECTION, {"items": items})


func _restore() -> void:
	var saved_value: Variant = GameManager.get_section(SAVE_SECTION).get("items", [])
	if not saved_value is Array or (saved_value as Array).is_empty():
		return
	var saved: Array = saved_value

	# The shop's own items by save_id, and the shelf's tins by tea.
	var fixed := {}
	var tins := {}
	for node: Node in get_tree().get_nodes_in_group(Holdable.GROUP):
		var holdable := node as Holdable
		if holdable == null:
			continue
		if holdable.save_id != &"":
			fixed[String(holdable.save_id)] = holdable
		elif holdable is TeaTin and (holdable as TeaTin).recipe:
			tins[String((holdable as TeaTin).recipe.id)] = holdable

	# Match every saved entry to an item, and remember where each item started.
	var plan: Array = []
	for entry_value: Variant in saved:
		if not entry_value is Dictionary:
			continue
		var entry: Dictionary = entry_value
		var data: Dictionary = entry.get("data", {}) if entry.get("data") is Dictionary else {}
		var kind := int(entry.get("kind", 0))
		var item_id := str(entry.get("id", ""))
		if item_id.is_empty():
			# Saves from before save ids: there was one teapot and one kettle.
			if kind == Holdable.KIND_TEAPOT:
				item_id = "teapot_1"
			elif kind == Holdable.KIND_KETTLE:
				item_id = "kettle_1"
		var item: Holdable = null
		if not item_id.is_empty():
			item = fixed.get(item_id)
			fixed.erase(item_id)
		elif kind == Holdable.KIND_CUP:
			item = CUP_SCENE.instantiate() as Cup
		elif kind == Holdable.KIND_PLATE:
			item = PLATE_SCENE.instantiate() as Plate
		elif kind == Holdable.KIND_GOODS:
			item = GOOD_SCENE.instantiate() as RetailGood
		elif kind == Holdable.KIND_TIN:
			item = tins.get(str(data.get("recipe", "")))
			tins.erase(str(data.get("recipe", "")))
		if item:
			plan.append({"item": item, "spot": str(entry.get("spot", "")), "data": data, "home": item.current_spot})

	# Lift everything off its spot first, so the saved spots are free.
	for step: Dictionary in plan:
		var item: Holdable = step["item"]
		if item.current_spot:
			item.current_spot.release_item()
			item.current_spot = null

	var board := OrderBoard.find_in(get_tree())
	if board:
		board.quiet = true
	for step: Dictionary in plan:
		var item: Holdable = step["item"]
		var spot_path := str(step["spot"])
		var spot: PlacementSpot = null
		if not spot_path.is_empty():
			spot = _root.get_node_or_null(NodePath(spot_path)) as PlacementSpot
		if spot == null or not spot.can_take(item):
			var home: PlacementSpot = step["home"]
			spot = home if home and home.item == null else _find_free_spot(item)
		if spot == null:
			if item.get_parent() == null:
				item.queue_free()  # A restored cup or plate with nowhere to go.
			continue
		spot.place(item)
		item.apply_save_data(step["data"])
	if board:
		board.quiet = false


func _find_free_spot(item: Holdable) -> PlacementSpot:
	for node: Node in _root.find_children("*", "Area3D", true, false):
		var spot := node as PlacementSpot
		if spot and spot.can_take(item) and not spot is ServingSpot and spot.station == &"":
			return spot
	return null
