extends OmniLight3D
## Makes a fire's light flicker gently, and its flame meshes dance along with it.
## Used by the fireplace. Stops working while the fireplace is hidden (not bought yet).

@export var base_energy: float = 1.3
@export var flicker_amount: float = 0.35
## Flame meshes to stretch and squash a little.
@export var flames: Array[NodePath] = []

var _time: float = 0.0
var _noise := FastNoiseLite.new()
var _flame_nodes: Array[Node3D] = []
var _flame_scales: Array[Vector3] = []


func _ready() -> void:
	_noise.seed = randi()
	_noise.frequency = 0.8
	for path: NodePath in flames:
		var flame := get_node_or_null(path) as Node3D
		if flame:
			_flame_nodes.append(flame)
			_flame_scales.append(flame.scale)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	light_energy = base_energy + _noise.get_noise_1d(_time * 9.0) * flicker_amount
	for i in _flame_nodes.size():
		var wobble := _noise.get_noise_1d(_time * 14.0 + i * 37.0)
		var base := _flame_scales[i]
		_flame_nodes[i].scale = Vector3(base.x * (1.0 - wobble * 0.15), base.y * (1.0 + wobble * 0.35),
			base.z * (1.0 - wobble * 0.15))
