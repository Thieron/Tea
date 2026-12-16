class_name SpeechBubble
extends Node3D
## A rounded bubble with text that floats above a customer's head and always faces you.
## The bubble resizes itself to fit the text.

const BUBBLE_SHADER: Shader = preload("res://shaders/speech_bubble.gdshader")
const PADDING := Vector2(0.09, 0.06)

var _material := ShaderMaterial.new()
var _quad := QuadMesh.new()
## Frames left before measuring the text (Label3D needs a moment to rebuild).
var _fit_frames: int = 0

@onready var _bubble: MeshInstance3D = $Bubble
@onready var _text: Label3D = $Text


func _ready() -> void:
	_material.shader = BUBBLE_SHADER
	_material.render_priority = 0
	_bubble.mesh = _quad
	_bubble.material_override = _material
	_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()


func show_text(message: String) -> void:
	_text.text = message
	show()
	# Label3D rebuilds its mesh on the next frame; size the bubble once it has.
	_bubble.visible = false
	_fit_frames = 2


func hide_bubble() -> void:
	hide()
	_fit_frames = 0


func _process(_delta: float) -> void:
	if _fit_frames <= 0:
		return
	_fit_frames -= 1
	if _fit_frames > 0:
		return
	var text_size := _text.get_aabb().size
	var bubble_size := Vector2(text_size.x, text_size.y) + PADDING * 2.0
	_quad.size = bubble_size
	_material.set_shader_parameter("size", bubble_size)
	_bubble.visible = true
