extends CharacterBody3D

@export var move_speed: float = 4.5
@export var look_sensitivity: float = 0.0045
@export var gravity: float = 16.0
@export var respawn_height: float = -15.0

var pitch: float = 0.0
var move_dir_2d: Vector2 = Vector2.ZERO
var look_touch_index: int = -1
var last_look_pos: Vector2 = Vector2.ZERO
var spawn_position: Vector3 = Vector3(0.0, 1.8, 0.0)

@onready var camera: Camera3D = $Camera3D
@onready var flashlight: SpotLight3D = $Camera3D/Flashlight

func _ready() -> void:
	spawn_position = global_position
	if flashlight:
		flashlight.visible = true

func set_spawn(pos: Vector3) -> void:
	spawn_position = pos
	global_position = pos
	velocity = Vector3.ZERO

func set_move_vector(vec: Vector2) -> void:
	move_dir_2d = vec

func toggle_flashlight() -> void:
	if flashlight:
		flashlight.visible = not flashlight.visible

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		# النصف الأيمن من الشاشة للنظر وتحريك الكاميرا
		if event.pressed and look_touch_index == -1 and event.position.x > get_viewport().get_visible_rect().size.x * 0.45:
			look_touch_index = event.index
			last_look_pos = event.position
		elif not event.pressed and event.index == look_touch_index:
			look_touch_index = -1
	elif event is InputEventScreenDrag and event.index == look_touch_index:
		var delta: Vector2 = event.position - last_look_pos
		last_look_pos = event.position
		rotate_y(-delta.x * look_sensitivity)
		pitch = clamp(pitch - delta.y * look_sensitivity, deg_to_rad(-80.0), deg_to_rad(80.0))
		if camera:
			camera.rotation.x = pitch

func _physics_process(delta: float) -> void:
	# حماية من السقوط اللانهائي: إذا وقع اللاعب تحت المستوى المحدد يرجع لنقطة البداية
	if global_position.y < respawn_height:
		global_position = spawn_position
		velocity = Vector3.ZERO
		return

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

	var wish_dir: Vector3 = (right * move_dir_2d.x + forward * (-move_dir_2d.y))
	if wish_dir.length() > 1.0:
		wish_dir = wish_dir.normalized()

	velocity.x = wish_dir.x * move_speed
	velocity.z = wish_dir.z * move_speed

	move_and_slide()
