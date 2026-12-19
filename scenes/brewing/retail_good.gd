class_name RetailGood
extends Holdable
## Something from the Accessory Shelf that a customer takes home: a shop mug, a gift teapot, a bag
## of coffee beans, or a bag of loose-leaf tea. Tea bags come off the shelf empty: hold one and
## use a tea tin on the back shelf (or hold the tin and use the bag) to fill it with that tea.
## Serve it on the customer's coaster like a drink.

const MUG_COLORS := [Color("c8643f"), Color("2f6b5e"), Color("f2c94c"), Color("3e4a7a"), Color("e8a3b5")]
const KRAFT := Color("c9a878")
const CREAM := Color("f6f1e7")
const COFFEE_BROWN := Color("4a2f22")
const TEAPOT_COLOR := Color("a6d3d8")

var goods_kind: RetailItem.Kind = RetailItem.Kind.MUG
## The tea in a loose-leaf bag (null while it's empty, and for everything else).
var tea: TeaRecipe = null
## Which glaze a mug got (picked when it's taken off the shelf).
var mug_color_index: int = 0

@onready var _visual: Node3D = $Visual


func _ready() -> void:
	super._ready()
	_update_name()
	_build_visual()


func setup(new_kind: RetailItem.Kind, new_tea: TeaRecipe = null) -> void:
	goods_kind = new_kind
	tea = new_tea
	if goods_kind == RetailItem.Kind.MUG:
		mug_color_index = randi() % MUG_COLORS.size()
	_update_name()
	if is_node_ready():
		_build_visual()


func is_empty_bag() -> bool:
	return goods_kind == RetailItem.Kind.LOOSE_TEA and tea == null


## Is this what the take-home order asked for? (An empty tea bag never is.)
func matches(item: RetailItem) -> bool:
	if item == null or item.kind != goods_kind:
		return false
	return goods_kind != RetailItem.Kind.LOOSE_TEA or (tea != null and tea == item.tea)


func describe() -> String:
	if goods_kind == RetailItem.Kind.LOOSE_TEA:
		return "empty tea bag" if tea == null else "bag of %s loose-leaf" % RetailItem.leaf_name(tea)
	return RetailItem.KIND_NAMES[goods_kind]


func fill_with(tin: TeaTin) -> void:
	if not is_empty_bag() or tin == null or tin.recipe == null:
		return
	tea = tin.recipe
	_update_name()
	_build_visual()
	Audio.play(&"scoop", self, -4.0)


# --- Using a held tea tin on an empty bag ------------------------------------

func get_prompt(player: Player) -> String:
	var tin := player.held_item as TeaTin
	if tin and tin.recipe:
		if is_empty_bag():
			return "Scoop %s into the bag" % RetailItem.leaf_name(tin.recipe)
		if goods_kind == RetailItem.Kind.LOOSE_TEA:
			return "This bag's already full"
	return super.get_prompt(player)


func can_interact(player: Player) -> bool:
	var tin := player.held_item as TeaTin
	if tin:
		return is_focusable(player) and is_empty_bag() and tin.recipe != null
	return super.can_interact(player)


func _on_interact(player: Player) -> void:
	var tin := player.held_item as TeaTin
	if tin:
		fill_with(tin)
		return
	super._on_interact(player)


# --- Saving (CounterSaver) ------------------------------------------------------

func get_save_data() -> Dictionary:
	return {"goods": int(goods_kind), "tea": String(tea.id) if tea else "", "glaze": mug_color_index}


func apply_save_data(data: Dictionary) -> void:
	goods_kind = clampi(int(data.get("goods", 0)), 0, RetailItem.Kind.size() - 1) as RetailItem.Kind
	var tea_id := str(data.get("tea", ""))
	tea = GameManager.get_tea(StringName(tea_id)) if not tea_id.is_empty() else null
	mug_color_index = clampi(int(data.get("glaze", 0)), 0, MUG_COLORS.size() - 1)
	_update_name()
	if is_node_ready():
		_build_visual()


# --- Looks -----------------------------------------------------------------------

func _update_name() -> void:
	item_name = describe()


func _build_visual() -> void:
	if _visual == null:
		return
	for child: Node in _visual.get_children():
		child.queue_free()
	match goods_kind:
		RetailItem.Kind.MUG:
			var glaze: Color = MUG_COLORS[mug_color_index]
			_add(_cylinder(0.04, 0.036, 0.09), glaze, Vector3(0.0, 0.045, 0.0))
			_add(_cylinder(0.034, 0.034, 0.004), CREAM, Vector3(0.0, 0.089, 0.0))
			_add(_torus(0.018, 0.027), glaze, Vector3(0.046, 0.048, 0.0), Vector3(90.0, 0.0, 0.0))
		RetailItem.Kind.TEAPOT:
			_add(_sphere(0.055), TEAPOT_COLOR, Vector3(0.0, 0.048, 0.0), Vector3.ZERO, Vector3(1.0, 0.82, 1.0))
			_add(_cylinder(0.03, 0.034, 0.016), TEAPOT_COLOR.darkened(0.1), Vector3(0.0, 0.096, 0.0))
			_add(_sphere(0.01), CREAM, Vector3(0.0, 0.11, 0.0))
			_add(_cylinder(0.007, 0.011, 0.06), TEAPOT_COLOR, Vector3(0.065, 0.06, 0.0), Vector3(0.0, 0.0, -50.0))
			_add(_torus(0.022, 0.03), TEAPOT_COLOR, Vector3(-0.056, 0.05, 0.0), Vector3(90.0, 0.0, 0.0))
		RetailItem.Kind.LOOSE_TEA:
			var label: Color = tea.tin_color if tea else CREAM
			_add(_box(0.08, 0.12, 0.045), KRAFT, Vector3(0.0, 0.06, 0.0))
			_add(_box(0.082, 0.018, 0.022), KRAFT.darkened(0.15), Vector3(0.0, 0.126, 0.0))
			_add(_box(0.056, 0.05, 0.003), label, Vector3(0.0, 0.058, 0.0235))
			if tea:
				_add(_box(0.04, 0.008, 0.002), CREAM, Vector3(0.0, 0.066, 0.0255))
		RetailItem.Kind.COFFEE_BAG:
			_add(_box(0.085, 0.13, 0.05), COFFEE_BROWN, Vector3(0.0, 0.065, 0.0))
			_add(_box(0.087, 0.016, 0.026), COFFEE_BROWN.darkened(0.2), Vector3(0.0, 0.137, 0.0))
			_add(_box(0.06, 0.055, 0.003), CREAM, Vector3(0.0, 0.065, 0.026))
			_add(_cylinder(0.012, 0.012, 0.003), Color("c9a26b"), Vector3(0.0, 0.066, 0.0285), Vector3(90.0, 0.0, 0.0))


func _add(mesh: Mesh, color: Color, at: Vector3, rotation_deg: Vector3 = Vector3.ZERO,
		scale_by: Vector3 = Vector3.ONE) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.6 if goods_kind == RetailItem.Kind.MUG or goods_kind == RetailItem.Kind.TEAPOT else 0.9
	instance.material_override = material
	instance.position = at
	instance.rotation_degrees = rotation_deg
	instance.scale = scale_by
	_visual.add_child(instance)


static func _box(x: float, y: float, z: float) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = Vector3(x, y, z)
	return box


static func _cylinder(top: float, bottom: float, height: float) -> CylinderMesh:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = top
	cylinder.bottom_radius = bottom
	cylinder.height = height
	cylinder.radial_segments = 16
	cylinder.rings = 1
	return cylinder


static func _sphere(radius: float) -> SphereMesh:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 14
	sphere.rings = 7
	return sphere


static func _torus(inner: float, outer: float) -> TorusMesh:
	var torus := TorusMesh.new()
	torus.inner_radius = inner
	torus.outer_radius = outer
	torus.rings = 12
	torus.ring_segments = 6
	return torus
