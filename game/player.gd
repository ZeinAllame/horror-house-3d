extends CharacterBody3D

@export var move_speed: float = 4.2
@export var look_sensitivity: float = 0.0045
@export var gravity: float = 14.0

var pitch: float = 0.0
var move_dir_2d: Vector2 = Vector2.ZERO
var look_touch_index: int = -1
var last_look_pos: Vector2 = Vector2.ZERO

@onready var camera: Camera3D = $Camera3D
@onready var flashlight: SpotLight3D = $Camera3D/Flashlight

func _ready() -> void:
	if flashlight:
		flashlight.visible = true

func set_move_vector(vec: Vector2) -> void:
	move_dir_2d = vec

func toggle_flashlight() -> void:
	if flashlight:
		flashlight.visible = not flashlight.visible

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		# النصف الأيمن من الشاشة مخصص للنظر وتحريك الكاميرا
		if event.pressed and look_touch_index == -1 and event.position.x > get_viewport().get_visible_rect().size.x * 0.45:
			look_touch_index = event.index
			last_look_pos = event.position
		elif not event.pressed and event.index == look_touch_index:
			look_touch_index = -1
	elif event is InputEventScreenDrag and event.index == look_touch_index:
		var delta: Vector2 = event.position - last_look_pos
		last_look_pos = event.position
		rotate_y(-delta.x * look_sensitivity)
		pitch = clamp(pitch - delta.y * look_sensitivity, deg_to_rad(-75.0), deg_to_rad(75.0))
		if camera:
			camera.rotation.x = pitch

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	var forward: Vector3 = -transform.basis.z
	var right: Vector3 = transform.basis.x
	forward.y = 0.0
	right.y = 0.0
	forward = forward.normalized()
	right = right.normalized()

	var wish_dir: Vector3 = (right * move_dir_2d.x + forward * (-move_dir_2d.y)).normalized()
	velocity.x = wish_dir.x * move_speed
	velocity.z = wish_dir.z * move_speed

	move_and_slide()
