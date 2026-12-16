extends Node3D
## Hanging pendant lamp. The origin is where the cord meets the ceiling.
## Look at the shade and press E to switch it on or off.

@export var is_on: bool = true:
	set(value):
		is_on = value
		if is_node_ready():
			_apply()
@export var light_color: Color = Color("ffd49a")
@export_range(0.0, 16.0, 0.1) var spot_energy: float = 3.0
@export_range(0.0, 8.0, 0.1) var glow_energy: float = 0.8

@onready var _spot: SpotLight3D = $SpotLight
@onready var _glow: OmniLight3D = $GlowLight
@onready var _bulb: CSGSphere3D = $Bulb
@onready var _shade: CSGCylinder3D = $Shade
@onready var _interactable: Interactable = $Interactable

var _bulb_material := StandardMaterial3D.new()
var _shade_material: StandardMaterial3D


func _ready() -> void:
	_bulb_material.albedo_color = Color("fff6e0")
	_bulb_material.emission = Color("fff1c1")
	_bulb_material.emission_energy_multiplier = 4.0
	_bulb.material = _bulb_material
	# Each lamp gets its own copy so switching one off doesn't darken the others.
	if _shade.material is StandardMaterial3D:
		_shade_material = _shade.material.duplicate() as StandardMaterial3D
		_shade.material = _shade_material
	_interactable.interacted.connect(_on_interacted)
	_apply()


func _on_interacted(_player: Player) -> void:
	is_on = not is_on
	Audio.play(&"click", _interactable)


func _apply() -> void:
	_spot.visible = is_on
	_glow.visible = is_on
	_spot.light_color = light_color
	_glow.light_color = light_color
	_spot.light_energy = spot_energy
	_glow.light_energy = glow_energy
	_bulb_material.emission_enabled = is_on
	if _shade_material:
		_shade_material.emission_enabled = is_on
	_interactable.prompt_text = "Switch off lamp" if is_on else "Switch on lamp"
