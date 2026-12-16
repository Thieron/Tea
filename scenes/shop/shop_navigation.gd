class_name ShopNavigation
extends NavigationRegion3D
## Bakes the walkable floor (inside and out on the sidewalk) when the shop loads, so
## customers' NavigationAgent3D can find their way around counters and stools.
##
## It bakes from the collision shapes of every node in the "navigation_geometry" group (walls,
## counters, barstools, plants, sidewalk, the invisible street boundary). Collision shapes are
## read on the CPU, so baking doesn't stall the graphics card the way reading meshes does.
## Anything customers should walk around needs collision (CSG "Use Collision" or a StaticBody3D). The front door isn't in that group, so the
## doorway always counts as open. Nothing to bake by hand in the editor.
## If baking ever comes out empty, customers simply walk straight between waypoints instead.
## It bakes again after anything is bought, so new tables and lounges are walked around too.

signal navigation_ready

const BAKE_DELAY_SECONDS: float = 0.25
## After buying something: wait for it to pop in and its collision to switch on.
const REBAKE_DELAY_SECONDS: float = 0.8

var is_ready: bool = false
var _rebake_queued: bool = false


func _ready() -> void:
	bake_finished.connect(_on_bake_finished)
	GameManager.upgrade_acquired.connect(_on_upgrade_acquired)
	# CSG shapes build their meshes a moment after entering the tree, so wait before baking.
	get_tree().create_timer(BAKE_DELAY_SECONDS, false).timeout.connect(_bake)


func _bake() -> void:
	if navigation_mesh == null:
		navigation_mesh = NavigationMesh.new()
	if is_baking():
		_rebake_queued = true
		return
	bake_navigation_mesh(true)


func _on_upgrade_acquired(_upgrade_id: StringName) -> void:
	get_tree().create_timer(REBAKE_DELAY_SECONDS, false).timeout.connect(_bake)


func _on_bake_finished() -> void:
	if _rebake_queued:
		_rebake_queued = false
		_bake.call_deferred()
	is_ready = navigation_mesh.get_polygon_count() > 0
	if is_ready:
		navigation_ready.emit()
	else:
		push_warning("ShopNavigation: the navmesh came out empty, so customers will walk in straight lines.")
