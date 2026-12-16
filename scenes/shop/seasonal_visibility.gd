extends Node3D
## Shows this node (and everything under it) only during one season, like the snow on the
## rooftops and curbs in winter. For decorations you buy, use owned_decoration.gd's season instead.

@export_enum("Spring:0", "Summer:1", "Autumn:2", "Winter:3") var season: int = 3


func _ready() -> void:
	ShopClock.season_changed.connect(_on_season_changed)
	_on_season_changed(ShopClock.get_season())


func _on_season_changed(current: int) -> void:
	visible = current == season
