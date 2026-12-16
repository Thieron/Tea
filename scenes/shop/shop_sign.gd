extends Label3D
## Shows the shop's name (chosen when starting a new game) on the sign above the window.


func _ready() -> void:
	GameManager.state_reloaded.connect(_refresh)
	_refresh()


func _refresh() -> void:
	text = GameManager.shop_name
