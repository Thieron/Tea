class_name Mirror
extends Node3D
## A real planar mirror. A second camera sits at your eye position reflected through the
## glass and renders the room into a texture on the glass. Its near plane lies exactly on the
## glass, so the wall behind the mirror never gets in the way.
##
## The node's origin is the centre of the glass and its +Z axis points into the room.
## Using the mirror opens the Character Creator (Main listens to customize_requested).

signal customize_requested

@export var mirror_size: Vector2 = Vector2(0.8, 1.5)
## Reflection texture height in pixels. Lower is cheaper.
@export_range(128, 2048, 32) var resolution: int = 768
## The reflection stops updating when you're farther away than this (metres).
@export var max_render_distance: float = 9.0

@onready var _glass: MeshInstance3D = $Glass
@onready var _frame: CSGBox3D = $Frame
@onready var _viewport: SubViewport = $SubViewport
@onready var _mirror_camera: Camera3D = $SubViewport/MirrorCamera
@onready var _on_screen: VisibleOnScreenNotifier3D = $OnScreenNotifier
@onready var _interactable: Interactable = $Interactable
@onready var _interact_shape: CollisionShape3D = $Interactable/CollisionShape3D


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = mirror_size
	_glass.mesh = quad
	_frame.size = Vector3(mirror_size.x + 0.12, mirror_size.y + 0.12, 0.05)

	var box := BoxShape3D.new()
	box.size = Vector3(mirror_size.x, mirror_size.y, 0.3)
	_interact_shape.shape = box
	_on_screen.aabb = AABB(
		Vector3(-mirror_size.x * 0.5, -mirror_size.y * 0.5, -0.05),
		Vector3(mirror_size.x, mirror_size.y, 0.1))

	_viewport.size = Vector2i(roundi(resolution * mirror_size.x / mirror_size.y), resolution)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = _viewport.get_texture()
	# The reflection camera looks out of the glass, so its picture is left-right flipped.
	material.uv1_scale = Vector3(-1.0, 1.0, 1.0)
	material.uv1_offset = Vector3(1.0, 0.0, 0.0)
	_glass.material_override = material

	_mirror_camera.projection = Camera3D.PROJECTION_FRUSTUM
	_mirror_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_mirror_camera.size = mirror_size.y
	_interactable.interacted.connect(_on_interacted)


func _process(_delta: float) -> void:
	var eye_camera := get_viewport().get_camera_3d()
	if eye_camera == null:
		_set_rendering(false)
		return
	var mirror_xform := global_transform.orthonormalized()
	var normal := mirror_xform.basis.z
	var center := mirror_xform.origin
	var eye := eye_camera.global_position
	var distance := (eye - center).dot(normal)
	var active := distance > 0.02 \
		and eye.distance_to(center) < max_render_distance \
		and _on_screen.is_on_screen()
	_set_rendering(active)
	if not active:
		return

	var reflected_eye := eye - 2.0 * distance * normal
	var camera_basis := Basis(-mirror_xform.basis.x, mirror_xform.basis.y, -normal)
	_mirror_camera.global_transform = Transform3D(camera_basis, reflected_eye)
	var to_center := center - reflected_eye
	_mirror_camera.frustum_offset = Vector2(to_center.dot(camera_basis.x), to_center.dot(camera_basis.y))
	_mirror_camera.near = distance
	_mirror_camera.far = max_render_distance * 2.0


func _set_rendering(enabled: bool) -> void:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if enabled else SubViewport.UPDATE_DISABLED


func _on_interacted(_player: Player) -> void:
	customize_requested.emit()
