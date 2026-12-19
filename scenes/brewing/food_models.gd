class_name FoodModels
extends RefCounted
## Builds the little placeholder food models (cake slice, muffin, croissant...) from simple
## meshes, for plates and for the trays in the fridge and pantry. Swap in real models later by
## replacing build() with an instance of a .glb per FoodRecipe.Shape.


## Adds the model for `shape` under `parent`. main_material colours the food itself (it changes
## as food cooks), accent_material the jam / berries / cheese / frosting.
static func build(parent: Node3D, shape: FoodRecipe.Shape, main_material: Material, accent_material: Material) -> void:
	match shape:
		FoodRecipe.Shape.SLICE:
			var wedge := PrismMesh.new()
			wedge.size = Vector3(0.09, 0.1, 0.06)
			wedge.left_to_right = 0.5
			_add(parent, wedge, main_material, Vector3(0.0, 0.03, 0.0), Vector3(-90.0, 0.0, 0.0))
			var top := PrismMesh.new()
			top.size = Vector3(0.09, 0.1, 0.012)
			_add(parent, top, accent_material, Vector3(0.0, 0.066, 0.0), Vector3(-90.0, 0.0, 0.0))
			_add(parent, _sphere(0.014), accent_material, Vector3(0.0, 0.082, 0.02))
		FoodRecipe.Shape.MUFFIN:
			_add(parent, _cylinder(0.034, 0.028, 0.045), accent_material, Vector3(0.0, 0.0225, 0.0))
			var top := _sphere(0.042)
			_add(parent, top, main_material, Vector3(0.0, 0.05, 0.0), Vector3.ZERO, Vector3(1.0, 0.7, 1.0))
		FoodRecipe.Shape.CROISSANT:
			for i in 5:
				var t := (i - 2) / 2.0
				var piece := _sphere(0.024 - absf(t) * 0.006)
				var pos := Vector3(t * 0.04, 0.02, -absf(t) * absf(t) * 0.025)
				_add(parent, piece, main_material, pos, Vector3(0.0, t * 30.0, 0.0), Vector3(1.0, 0.8, 1.4))
		FoodRecipe.Shape.COOKIES:
			for i in 3:
				var cookie := _cylinder(0.032, 0.032, 0.012)
				var pos := Vector3((i - 1) * 0.012, 0.007 + i * 0.012, (i - 1) * 0.01)
				_add(parent, cookie, main_material, pos, Vector3(0.0, 0.0, (i - 1) * 6.0))
			for j in 4:
				var angle := j * TAU / 4.0
				_add(parent, _sphere(0.006), accent_material, Vector3(cos(angle) * 0.015, 0.038, sin(angle) * 0.015))
		FoodRecipe.Shape.TOAST:
			var slice := BoxMesh.new()
			slice.size = Vector3(0.09, 0.018, 0.085)
			_add(parent, slice, main_material, Vector3(0.0, 0.009, 0.0))
			var topping := BoxMesh.new()
			topping.size = Vector3(0.075, 0.006, 0.07)
			_add(parent, topping, accent_material, Vector3(0.0, 0.021, 0.0))
		FoodRecipe.Shape.SANDWICH:
			for i in 2:
				var half := PrismMesh.new()
				half.size = Vector3(0.1, 0.08, 0.035)
				half.left_to_right = 0.0
				var side := -1.0 if i == 0 else 1.0
				_add(parent, half, main_material, Vector3(side * 0.012, 0.0175, side * 0.012),
					Vector3(-90.0, 45.0 + i * 180.0, 0.0))
				var filling := PrismMesh.new()
				filling.size = Vector3(0.096, 0.077, 0.008)
				filling.left_to_right = 0.0
				_add(parent, filling, accent_material, Vector3(side * 0.012, 0.0185, side * 0.012),
					Vector3(-90.0, 45.0 + i * 180.0, 0.0))
		FoodRecipe.Shape.TART:
			_add(parent, _cylinder(0.05, 0.045, 0.022), main_material, Vector3(0.0, 0.011, 0.0))
			for j in 6:
				var angle := j * TAU / 6.0
				_add(parent, _sphere(0.011), accent_material, Vector3(cos(angle) * 0.028, 0.025, sin(angle) * 0.028))
			_add(parent, _sphere(0.012), accent_material, Vector3(0.0, 0.026, 0.0))
		FoodRecipe.Shape.MOCHI:
			var colors: Array[Material] = [main_material, accent_material, main_material]
			for i in 3:
				var angle := i * TAU / 3.0
				_add(parent, _sphere(0.024), colors[i], Vector3(cos(angle) * 0.03, 0.02, sin(angle) * 0.03),
					Vector3.ZERO, Vector3(1.0, 0.8, 1.0))
		FoodRecipe.Shape.SHORTCAKE:
			# A square stack: golden sponge, cream and sliced berries, sponge, whipped cream,
			# then strawberries, tip up, on top. main = the cream, accent = the strawberries.
			var sponge := make_material(SPONGE_COLOR)
			_add(parent, _box(0.072, 0.024, 0.062), sponge, Vector3(0.0, 0.012, 0.0))
			_add(parent, _box(0.074, 0.012, 0.064), main_material, Vector3(0.0, 0.03, 0.0))
			for i in 3:
				_add(parent, _box(0.016, 0.009, 0.004), accent_material, Vector3((i - 1) * 0.024, 0.03, 0.033))
			_add(parent, _box(0.072, 0.022, 0.062), sponge, Vector3(0.0, 0.047, 0.0))
			_add(parent, _box(0.074, 0.01, 0.064), main_material, Vector3(0.0, 0.063, 0.0))
			for i in 2:
				var x := -0.016 + i * 0.032
				_add(parent, _sphere(0.011), main_material, Vector3(x, 0.07, -0.016))
				_add(parent, _cylinder(0.002, 0.012, 0.024), accent_material, Vector3(x, 0.08, 0.012))
		FoodRecipe.Shape.CHEESECAKE:
			# A tall smooth wedge on a biscuit crust, with berry sauce on top running down the front.
			# main = the cheesecake, accent = the berry sauce.
			var crust := PrismMesh.new()
			crust.size = Vector3(0.1, 0.11, 0.014)
			crust.left_to_right = 0.5
			_add(parent, crust, make_material(CRUST_COLOR, 0.9), Vector3(0.0, 0.007, 0.0), Vector3(-90.0, 0.0, 0.0))
			var body := PrismMesh.new()
			body.size = Vector3(0.096, 0.106, 0.05)
			body.left_to_right = 0.5
			_add(parent, body, main_material, Vector3(0.0, 0.039, 0.0), Vector3(-90.0, 0.0, 0.0))
			var sauce := PrismMesh.new()
			sauce.size = Vector3(0.098, 0.108, 0.006)
			sauce.left_to_right = 0.5
			_add(parent, sauce, accent_material, Vector3(0.0, 0.067, 0.0), Vector3(-90.0, 0.0, 0.0))
			for i in 3:
				_add(parent, _box(0.008, 0.016 + i * 0.006, 0.003), accent_material,
					Vector3((i - 1) * 0.026, 0.058 - i * 0.003, 0.0545))


const SPONGE_COLOR := Color("e3b866")
const CRUST_COLOR := Color("a8743f")


static func make_material(color: Color, roughness: float = 0.75) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


static func _add(parent: Node3D, mesh: Mesh, material: Material, position: Vector3,
		rotation_degrees: Vector3 = Vector3.ZERO, scale: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	instance.rotation_degrees = rotation_degrees
	instance.scale = scale
	parent.add_child(instance)
	return instance


static func _sphere(radius: float) -> SphereMesh:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 12
	sphere.rings = 6
	return sphere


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
