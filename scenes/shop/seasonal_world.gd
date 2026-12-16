extends Node3D
## Dresses the street for the season and the weather:
##  - the street trees and the planters out front change colour: fresh green with blossom in
##    spring, deep green in summer, orange, red and gold in autumn, snowy white in winter;
##  - the sidewalk and road go dark and shiny on rainy days.
## Its children do the rest: Weather (rain, snow, leaves, petals, fireflies), SnowCover (only in
## winter) and the SpecialsBoard out front. Indoor plants aren't touched.

@export var trees_path: NodePath = ^"../Street/Trees"
@export var planter_leaves_paths: Array[NodePath] = [^"../Outside/PlanterWest/Leaves", ^"../Outside/PlanterEast/Leaves"]
## CSG shapes whose (shared) material looks wet in the rain.
@export var wet_ground_paths: Array[NodePath] = [^"../Outside/Sidewalk", ^"../Street/Road"]

## Three leaf colours per season (each tree's canopy uses all three).
const TREE_COLORS := [
	["8fbf6a", "f2b8c6", "a5cc7a"],
	["5e8f4a", "6f9e55", "4f7f43"],
	["d9822b", "b5442e", "e0b23a"],
	["e8edf0", "dfe6ea", "f2f5f7"],
]
const PLANTER_COLORS := ["8fbf6a", "6f9e55", "c46a2b", "e8edf0"]
const WET_DARKEN: float = 0.3
const WET_ROUGHNESS: float = 0.25

var _tree_materials: Array[StandardMaterial3D] = []
var _planter_material := StandardMaterial3D.new()
var _ground_materials: Array[StandardMaterial3D] = []


func _ready() -> void:
	for i in 3:
		var leaves := StandardMaterial3D.new()
		leaves.roughness = 0.9
		_tree_materials.append(leaves)
	_planter_material.roughness = 0.9
	var trees := get_node_or_null(trees_path)
	if trees:
		for tree: Node in trees.get_children():
			var canopy := tree.get_node_or_null("Canopy")
			if canopy == null:
				continue
			var index := 0
			for child: Node in canopy.get_children():
				var sphere := child as CSGSphere3D
				if sphere:
					sphere.material = _tree_materials[index % _tree_materials.size()]
					index += 1
	for path: NodePath in planter_leaves_paths:
		var leaves := get_node_or_null(path) as CSGSphere3D
		if leaves:
			leaves.material = _planter_material
	for path: NodePath in wet_ground_paths:
		var ground := get_node_or_null(path) as CSGShape3D
		if ground == null:
			continue
		var material: Material = ground.get("material")
		var surface := material as StandardMaterial3D
		if surface and not _ground_materials.has(surface):
			# Remember the dry look once (the material is shared and outlives this scene).
			if not surface.has_meta(&"dry_albedo"):
				surface.set_meta(&"dry_albedo", surface.albedo_color)
				surface.set_meta(&"dry_roughness", surface.roughness)
			_ground_materials.append(surface)
	ShopClock.season_changed.connect(_on_season_changed)
	ShopClock.weather_changed.connect(_on_weather_changed)
	_on_season_changed(ShopClock.get_season())
	_on_weather_changed(ShopClock.weather)


func _on_season_changed(season: int) -> void:
	var colors: Array = TREE_COLORS[posmod(season, 4)]
	for i in _tree_materials.size():
		_tree_materials[i].albedo_color = Color(str(colors[i % colors.size()]))
	_planter_material.albedo_color = Color(str(PLANTER_COLORS[posmod(season, 4)]))


func _on_weather_changed(weather: int) -> void:
	var wet := weather == Seasons.Weather.RAINY
	for surface: StandardMaterial3D in _ground_materials:
		var dry_color: Color = surface.get_meta(&"dry_albedo", surface.albedo_color)
		var dry_roughness: float = surface.get_meta(&"dry_roughness", surface.roughness)
		surface.albedo_color = dry_color.darkened(WET_DARKEN) if wet else dry_color
		surface.roughness = WET_ROUGHNESS if wet else dry_roughness
