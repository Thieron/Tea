class_name Player
extends CharacterBody3D
## First-person barista: mouse look, WASD, sprint, jump, and E / Left-Click to use things.
##
## The body (CharacterModel) is on render layer 2, which the first-person camera doesn't draw.
## Mirrors do draw it, so you see yourself there.
##
## Other systems talk to the player through:
##   set_ui_mode(true/false)  - free the mouse for menus / take it back
##   get_focused_interactable() - what the crosshair is on
##   hold() / release_held()  - carrying items (used by Step 3 brewing)

signal focused_interactable_changed(target: Interactable)

@export_group("Movement")
@export var walk_speed: float = 3.0
@export var sprint_speed: float = 4.8
## How quickly you reach full speed (m/s²). Higher feels snappier.
@export var acceleration: float = 14.0
## How quickly you stop after letting go of the keys (m/s²).
@export var friction: float = 18.0
@export var jump_velocity: float = 3.8

@export_group("Mouse Look")
## Degrees turned per pixel of mouse movement.
@export_range(0.01, 1.0, 0.01) var mouse_sensitivity: float = 0.12
@export var invert_y: bool = false
@export_range(10.0, 89.0) var max_look_angle: float = 85.0

@export_group("Head Bob")
@export var head_bob: bool = true
## Footsteps per metre walked.
@export var bob_frequency: float = 1.6
@export var bob_amplitude: float = 0.035

@export_group("Interaction")
## How far away (metres) you can use things.
@export var reach: float = 2.2

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var interact_ray: RayCast3D = $Head/Camera3D/InteractRay
@onready var hold_point: Marker3D = $Head/Camera3D/HoldPoint
@onready var character_model: CharacterModel = $CharacterModel

var held_item: Node3D = null
var in_ui: bool = false

var _focused: Interactable = null
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var _bob_distance: float = 0.0
var _step_distance: float = 0.0
var _spawn_transform: Transform3D


func _ready() -> void:
	PlayerInput.ensure_actions()
	interact_ray.target_position = Vector3(0.0, 0.0, -reach)
	interact_ray.add_exception(self)
	_spawn_transform = global_transform
	set_ui_mode(false)


func _unhandled_input(event: InputEvent) -> void:
	if in_ui:
		return
	var motion := event as InputEventMouseMotion
	if motion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(motion.relative)
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		# Clicking back into the window after alt-tabbing recaptures the mouse.
		var click := event as InputEventMouseButton
		if click and click.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact"):
		_try_interact()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("swap"):
		_try_swap()
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta

	var input := Vector2.ZERO
	var wants_sprint := false
	if not in_ui:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		wants_sprint = Input.is_action_pressed("sprint")
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = jump_velocity

	var direction := global_transform.basis * Vector3(input.x, 0.0, input.y)
	var target_speed := sprint_speed if wants_sprint else walk_speed
	var target_velocity := Vector2(direction.x, direction.z) * target_speed
	var horizontal := Vector2(velocity.x, velocity.z)
	var rate := acceleration if input != Vector2.ZERO else friction
	horizontal = horizontal.move_toward(target_velocity, rate * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.y
	move_and_slide()

	var ground_speed := Vector2(velocity.x, velocity.z).length() if is_on_floor() else 0.0
	_update_head_bob(delta, ground_speed)
	_update_footsteps(delta, ground_speed)
	character_model.set_walk_speed(ground_speed)
	character_model.set_look_pitch(head.rotation.x)
	_update_focus()

	if global_position.y < -20.0:
		respawn()


# --- Public API -------------------------------------------------------------

## true = menus are open: free the mouse, stop moving and looking.
func set_ui_mode(enabled: bool) -> void:
	in_ui = enabled
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if enabled else Input.MOUSE_MODE_CAPTURED
	if enabled:
		_set_focus(null)  # The ray picks a new target on the next physics frame after closing.


func get_focused_interactable() -> Interactable:
	return _focused if is_instance_valid(_focused) else null


func respawn() -> void:
	global_transform = _spawn_transform
	velocity = Vector3.ZERO


func is_holding() -> bool:
	return is_instance_valid(held_item)


## Puts an object in the player's hands. Holdable.pick_up() calls this for cups, tins and the teapot.
func hold(item: Node3D) -> void:
	if item == null or is_holding():
		return
	held_item = item
	if item.get_parent():
		item.reparent(hold_point, false)
	else:
		hold_point.add_child(item)
	item.transform = Transform3D.IDENTITY


## Lets go of the held object and returns it, so the caller can place it somewhere.
func release_held() -> Node3D:
	var item := held_item
	held_item = null
	return item


# --- Internals --------------------------------------------------------------

func _look(relative: Vector2) -> void:
	rotate_y(deg_to_rad(-relative.x * mouse_sensitivity))
	var pitch_direction := 1.0 if invert_y else -1.0
	var limit := deg_to_rad(max_look_angle)
	var pitch := head.rotation.x + deg_to_rad(relative.y * mouse_sensitivity) * pitch_direction
	head.rotation.x = clampf(pitch, -limit, limit)


func _update_head_bob(delta: float, ground_speed: float) -> void:
	var target := Vector3.ZERO
	if head_bob and ground_speed > 0.2:
		_bob_distance += ground_speed * delta
		var steps := _bob_distance * bob_frequency
		target = Vector3(sin(PI * steps) * bob_amplitude * 0.6, sin(TAU * steps) * bob_amplitude, 0.0)
	camera.position = camera.position.lerp(target, minf(delta * 12.0, 1.0))


const STEP_LENGTH: float = 0.75


func _update_footsteps(delta: float, ground_speed: float) -> void:
	if ground_speed < 0.3:
		_step_distance = STEP_LENGTH * 0.6  # The first step comes quickly after starting.
		return
	_step_distance += ground_speed * delta
	if _step_distance >= STEP_LENGTH:
		_step_distance -= STEP_LENGTH
		Audio.play(&"step", self, -14.0, 0.12)


## Runs every physics frame. The first interactable the ray hits becomes the focus.
## Interactables that can't be focused right now (an empty counter spot while your hands
## are empty) are looked straight through, so they never hide the kettle behind them.
## Walls and other world geometry stop the ray.
func _update_focus() -> void:
	var target: Interactable = null
	if not in_ui:
		var skipped: Array[CollisionObject3D] = []
		for _attempt in 4:
			interact_ray.force_raycast_update()
			if not interact_ray.is_colliding():
				break
			var candidate := interact_ray.get_collider() as Interactable
			if candidate == null:
				break
			if candidate.is_focusable(self):
				target = candidate
				break
			interact_ray.add_exception(candidate)
			skipped.append(candidate)
		for skipped_object: CollisionObject3D in skipped:
			interact_ray.remove_exception(skipped_object)
	_set_focus(target)


func _set_focus(target: Interactable) -> void:
	if not is_instance_valid(_focused):
		_focused = null
	if target == _focused:
		return
	if _focused:
		_focused.set_focused(false)
	_focused = target
	if _focused:
		_focused.set_focused(true)
	focused_interactable_changed.emit(_focused)


func _try_interact() -> void:
	var target := get_focused_interactable()
	if target:
		target.interact(self)


## The item you're looking at, if R (swap) would trade it for the one in your hands: it sits on
## a counter spot that also takes what you're holding. Customers' serving spots don't count.
func get_swap_target() -> Holdable:
	var target := get_focused_interactable() as Holdable
	var held := held_item as Holdable
	if target == null or held == null or target == held or target.is_delivered():
		return null
	var spot := target.current_spot
	if spot == null or spot is ServingSpot or not target.is_focusable(self):
		return null
	if not spot.is_visible_in_tree() or not spot.accepts_item(held):
		return null
	return target


## Puts down what you're holding where the item you're looking at was, and picks that one up.
func _try_swap() -> void:
	var target := get_swap_target()
	if target == null:
		return
	var spot := target.current_spot
	var held := release_held() as Holdable
	target.pick_up(self)
	spot.place(held)
	Audio.play(&"place", spot, -3.0)
