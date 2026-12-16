class_name CharacterModel
extends Node3D
## Stylized, rounded character built from primitive meshes (placeholder for a future .glb).
## Used for the barista, customers, people outside and the creator preview.
##
## Colours come from a CharacterAppearance: each mesh joins a colour group in the scene
## (skin, hair, eyes, shirt, apron, pants, shoes, accessory, ...). Every style is a child node
## named after its enum value (see CharacterAppearance.node_name_of) in these folders:
##   HeadPivot/Hair, HeadPivot/Face/Eyes, HeadPivot/Face/Mouths, HeadPivot/Face/Cheeks,
##   HeadPivot/FacialHair, HeadPivot/Accessories, Body/Tops, Body/Aprons, Body/Bottoms.
## Body type scales Body (and moves the arms and legs); height scales the whole model.
##
## To swap in a real model later, keep this script's public methods:
## apply_appearance(), set_walk_speed(), set_look_pitch(), set_sitting(), set_arm_raise()
## and get_hand_anchor().

## Put the body on render layer 2 so the first-person camera skips it (mirrors still show it).
@export var hide_from_first_person: bool = false
## Keep in sync with GameManager.appearance (the player's body does this; previews don't).
@export var follow_saved_appearance: bool = false

const BODY_RENDER_LAYER: int = 2
const COLOR_SLOTS := [&"skin", &"hair", &"eyes", &"shirt", &"apron", &"pants", &"shoes", &"accessory"]
const FIXED_COLORS := {
	&"eye_white": "fbf8f2",
	&"mouth": "6b2b26",
	&"teeth": "fbf8f2",
	&"blush": "e89a8a",
	&"freckles": "a8673e",
	&"flower_center": "f2c94c",
	&"collar": "f6f1e7",
	&"lens": "dfeef2",
}
const ARM_X: float = 0.255
## Height of the leg pivots (hips) in character_model.tscn.
const HIP_Y: float = 0.7
const LEG_X: float = 0.1
const BLINK_SECONDS: float = 0.12

@onready var _body: Node3D = $Body
@onready var _head_pivot: Node3D = $HeadPivot
@onready var _eyes_root: Node3D = $HeadPivot/Face/Eyes
@onready var _left_leg: Node3D = $LeftLegPivot
@onready var _right_leg: Node3D = $RightLegPivot
@onready var _left_knee: Node3D = $LeftLegPivot/Knee
@onready var _right_knee: Node3D = $RightLegPivot/Knee
@onready var _left_arm: Node3D = $LeftArmPivot
@onready var _right_arm: Node3D = $RightArmPivot
@onready var _hand_anchor: Node3D = $RightArmPivot/HandAnchor

var _materials: Dictionary[StringName, StandardMaterial3D] = {}
var _pending_appearance: CharacterAppearance
var _walk_speed: float = 0.0
var _walk_amount: float = 0.0
var _walk_phase: float = 0.0
var _sitting: bool = false
var _low_seat: bool = false
var _arm_raise_target: float = 0.0
var _arm_raise: float = 0.0
var _can_blink: bool = true
var _blink_timer: float = 3.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_blink_timer = _rng.randf_range(1.5, 5.0)
	for slot: StringName in COLOR_SLOTS:
		_materials[slot] = _make_material(Color.WHITE)
	for slot: StringName in FIXED_COLORS:
		_materials[slot] = _make_material(Color(str(FIXED_COLORS[slot])))
	_materials[&"lens"].transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_materials[&"lens"].albedo_color.a = 0.35
	_materials[&"eyes"].roughness = 0.25

	for mesh: Node in find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := mesh as MeshInstance3D
		for slot: StringName in _materials:
			if mesh_instance.is_in_group(slot):
				mesh_instance.material_override = _materials[slot]
		if hide_from_first_person:
			mesh_instance.layers = 1 << (BODY_RENDER_LAYER - 1)

	if _pending_appearance:
		apply_appearance(_pending_appearance)
	else:
		apply_appearance(GameManager.appearance)
	if follow_saved_appearance:
		GameManager.appearance_changed.connect(apply_appearance)


func _process(delta: float) -> void:
	_animate_limbs(delta)
	_animate_blink(delta)


func _animate_limbs(delta: float) -> void:
	_arm_raise = move_toward(_arm_raise, _arm_raise_target, delta * 2.5)
	var raised := deg_to_rad(120.0)
	if _sitting:
		# Perched on a barstool: legs angled forward. On a chair or sofa: thighs level, shins down.
		var thigh := deg_to_rad(85.0 if _low_seat else 40.0)
		var shin := deg_to_rad(-80.0 if _low_seat else -25.0)
		_left_leg.rotation.x = thigh
		_right_leg.rotation.x = thigh
		_left_knee.rotation.x = shin
		_right_knee.rotation.x = shin
		_left_arm.rotation.x = deg_to_rad(20.0)
		_right_arm.rotation.x = lerpf(deg_to_rad(20.0), raised, _arm_raise)
		_body.position.y = 0.0
	else:
		# Simple walk cycle: legs and arms swing in opposite directions, with a little bounce.
		var target_amount := clampf(_walk_speed / 3.0, 0.0, 1.0)
		_walk_amount = move_toward(_walk_amount, target_amount, delta * 4.0)
		_walk_phase += delta * (4.0 + _walk_speed * 2.5)
		var swing := sin(_walk_phase) * deg_to_rad(28.0) * _walk_amount
		_left_leg.rotation.x = swing
		_right_leg.rotation.x = -swing
		# The back leg's knee bends a little as it lifts off.
		_left_knee.rotation.x = -maxf(0.0, -swing) * 0.9
		_right_knee.rotation.x = -maxf(0.0, swing) * 0.9
		_left_arm.rotation.x = -swing * 0.8
		_right_arm.rotation.x = lerpf(swing * 0.8, raised, _arm_raise)
		_body.position.y = absf(sin(_walk_phase)) * 0.015 * _walk_amount
	# Keep whatever is in the hand upright, tipping it a little toward the mouth when raised.
	_hand_anchor.rotation.x = -_right_arm.rotation.x + 0.45 * _arm_raise


func _animate_blink(delta: float) -> void:
	if not _can_blink:
		_eyes_root.scale.y = 1.0
		return
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink_timer = _rng.randf_range(2.0, 5.5)
	_eyes_root.scale.y = 0.12 if _blink_timer < BLINK_SECONDS else 1.0


func apply_appearance(appearance: CharacterAppearance) -> void:
	if appearance == null:
		return
	if not is_node_ready():
		_pending_appearance = appearance
		return
	_materials[&"skin"].albedo_color = appearance.skin_tone
	_materials[&"hair"].albedo_color = appearance.hair_color
	_materials[&"eyes"].albedo_color = appearance.eye_color
	_materials[&"shirt"].albedo_color = appearance.shirt_color
	_materials[&"apron"].albedo_color = appearance.apron_color
	_materials[&"pants"].albedo_color = appearance.pants_color
	_materials[&"shoes"].albedo_color = appearance.shoe_color
	_materials[&"accessory"].albedo_color = appearance.accessory_color

	_show_style(^"HeadPivot/Hair", CharacterAppearance.HairStyle, appearance.hair_style)
	_show_style(^"HeadPivot/Face/Eyes", CharacterAppearance.EyeStyle, appearance.eye_style)
	_show_style(^"HeadPivot/Face/Mouths", CharacterAppearance.Mouth, appearance.mouth)
	_show_style(^"HeadPivot/Face/Cheeks", CharacterAppearance.Cheeks, appearance.cheeks)
	_show_style(^"HeadPivot/FacialHair", CharacterAppearance.FacialHair, appearance.facial_hair)
	_show_style(^"HeadPivot/Accessories", CharacterAppearance.Accessory, appearance.accessory)
	_show_style(^"Body/Tops", CharacterAppearance.Top, appearance.top)
	_show_style(^"Body/Aprons", CharacterAppearance.ApronStyle, appearance.apron_style)
	_show_style(^"Body/Bottoms", CharacterAppearance.Bottoms, appearance.bottoms)
	# Happy and sleepy eyes are already half closed, so they don't blink.
	_can_blink = appearance.eye_style == CharacterAppearance.EyeStyle.ROUND \
		or appearance.eye_style == CharacterAppearance.EyeStyle.WIDE

	# Short sleeves show the forearms; shorts and skirts show the shins.
	var short_sleeves := appearance.top == CharacterAppearance.Top.TEE
	var bare_legs := appearance.bottoms != CharacterAppearance.Bottoms.TROUSERS
	for side: String in ["Left", "Right"]:
		_set_visible("%sArmPivot/ForearmSleeve" % side, not short_sleeves)
		_set_visible("%sArmPivot/ForearmSkin" % side, short_sleeves)
		_set_visible("%sLegPivot/Knee/ShinPants" % side, not bare_legs)
		_set_visible("%sLegPivot/Knee/ShinSkin" % side, bare_legs)
		# A skirt covers the thighs.
		_set_visible("%sLegPivot/Thigh" % side, appearance.bottoms != CharacterAppearance.Bottoms.SKIRT)

	# Body type: wider or narrower body, with arms and legs following.
	var widths := CharacterAppearance.body_scale(appearance.body_type)
	_body.scale = Vector3(widths.x, 1.0, widths.y)
	_left_arm.position.x = -ARM_X * widths.x
	_right_arm.position.x = ARM_X * widths.x
	_left_leg.position.x = -LEG_X * lerpf(1.0, widths.x, 0.6)
	_right_leg.position.x = LEG_X * lerpf(1.0, widths.x, 0.6)
	scale = Vector3.ONE * CharacterAppearance.height_scale(appearance.height)


## Ground speed in m/s. Drives the walk cycle.
func set_walk_speed(speed: float) -> void:
	_walk_speed = speed


## Seated pose for customers. low = a chair or sofa (knees bent), otherwise a barstool.
func set_sitting(value: bool, low: bool = false) -> void:
	_sitting = value
	_low_seat = low


## 0 = arm down, 1 = cup raised to the mouth. Eases toward the target.
func set_arm_raise(amount: float) -> void:
	_arm_raise_target = clampf(amount, 0.0, 1.0)


## Height of the hips above the model's feet (for sitting on barstools), including height scale.
func get_hip_height() -> float:
	return HIP_Y * scale.y


## A spot in the right hand to attach a held cup to.
func get_hand_anchor() -> Node3D:
	return _hand_anchor


## Camera pitch in radians, so your reflection nods when you look up or down.
func set_look_pitch(pitch: float) -> void:
	_head_pivot.rotation.x = clampf(pitch * 0.6, -0.6, 0.5)


func _show_style(folder: NodePath, enum_values: Dictionary, value: int) -> void:
	var root := get_node_or_null(folder) as Node3D
	if root == null:
		return
	var wanted := CharacterAppearance.node_name_of(enum_values, value)
	for child: Node in root.get_children():
		if child is Node3D:
			(child as Node3D).visible = String(child.name) == wanted


func _set_visible(path: String, value: bool) -> void:
	var node := get_node_or_null(path) as Node3D
	if node:
		node.visible = value


static func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	return material
