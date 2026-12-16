class_name ProgressRing
extends MeshInstance3D
## A small ring that always faces the camera and fills up clockwise.
## Used for the teapot's steeping and the kettle's boiling. Needs a QuadMesh.

const RING_SHADER: Shader = preload("res://shaders/progress_ring.gdshader")

var _material := ShaderMaterial.new()


func _ready() -> void:
	_material.shader = RING_SHADER
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## progress 0..1, and the colour of the filled part.
func set_ring(progress: float, color: Color) -> void:
	_material.set_shader_parameter("progress", clampf(progress, 0.0, 1.0))
	_material.set_shader_parameter("fill_color", color)
