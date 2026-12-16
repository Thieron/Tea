extends Node3D
## The oven door: open while the oven is empty (so you can see where the plate goes),
## closed while something cooks, and it pops open with a ding when the food is ready.
## Rotates around its local X axis (hinged at the bottom).

@export var spot_path: NodePath
@export var open_angle_degrees: float = 70.0

var _spot: PlacementSpot
var _tween: Tween
var _open: bool = true


func _ready() -> void:
	_spot = get_node_or_null(spot_path) as PlacementSpot
	rotation_degrees.x = open_angle_degrees


func _process(_delta: float) -> void:
	if _spot == null:
		return
	var plate := _spot.item as Plate
	var should_open := plate == null or not plate.is_cooking() or plate.is_ready()
	if should_open != _open:
		_open = should_open
		if _tween:
			_tween.kill()
		_tween = create_tween()
		_tween.tween_property(self, "rotation_degrees:x", open_angle_degrees if _open else 0.0, 0.3) \
			.set_trans(Tween.TRANS_SINE)
