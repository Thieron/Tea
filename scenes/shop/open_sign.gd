extends Interactable
## The OPEN / CLOSED sign hanging on the door. Flipping it to OPEN starts the day
## (or reopens if you closed early); flipping it to CLOSED stops new customers.
## The rules live in ShopClock.

const OPEN_COLOR := Color("2f6b5e")
const CLOSED_COLOR := Color("a8482a")

var _board_material := StandardMaterial3D.new()

@onready var _board: MeshInstance3D = $Board
@onready var _front_text: Label3D = $FrontText
@onready var _back_text: Label3D = $BackText


func _ready() -> void:
	super._ready()
	_board_material.roughness = 0.7
	_board.material_override = _board_material
	ShopClock.state_changed.connect(_refresh)
	_refresh()


func get_prompt(_player: Player) -> String:
	return ShopClock.get_sign_action_text()


func _on_interact(_player: Player) -> void:
	ShopClock.flip_sign()
	Audio.play(&"knock", self, -3.0)


func _refresh() -> void:
	var open: bool = ShopClock.is_open
	var text := "OPEN" if open else "CLOSED"
	_front_text.text = text
	_back_text.text = text
	_board_material.albedo_color = OPEN_COLOR if open else CLOSED_COLOR
