extends Node3D

const PLAYER_SCRIPT = preload("res://player.gd")

var player: CharacterBody3D
var move_vec: Vector2 = Vector2.ZERO

func _ready() -> void:
	_setup_environment()
	_load_room_mesh()
	_setup_player()
	_setup_touch_ui()

func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.02, 0.03, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.18, 0.18, 0.22, 1.0)
	env.ambient_light_energy = 0.45
	env.fog_enabled = true
	env.fog_light_color = Color(0.03, 0.03, 0.04, 1.0)
	env.fog_density = 0.04

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

func _load_room_mesh() -> void:
	var glb_path: String = _find_first_glb()
	if glb_path != "":
		var packed: PackedScene = load(glb_path)
		if packed:
			var room_instance := packed.instantiate()
			add_child(room_instance)
			_generate_trimesh_collisions(room_instance)
			return

	# أرضية مؤقتة في حال لم يُرفع ملف .glb بعد
	var floor_body := StaticBody3D.new()
	var floor_mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(20.0, 0.5, 20.0)
	floor_mesh.mesh = box
	floor_mesh.position = Vector3(0.0, -0.25, 0.0)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(20.0, 0.5, 20.0)
	col.shape = shape
	col.position = Vector3(0.0, -0.25, 0.0)

	floor_body.add_child(floor_mesh)
	floor_body.add_child(col)
	add_child(floor_body)

func _find_first_glb() -> String:
	for folder in ["res://rooms", "res://"]:
		var dir := DirAccess.open(folder)
		if dir:
			dir.list_dir_begin()
			var file_name := dir.get_next()
			while file_name != "":
				if not dir.current_is_dir() and file_name.to_lower().ends_with(".glb"):
					return folder.path_join(file_name)
				file_name = dir.get_next()
	return ""

func _generate_trimesh_collisions(node: Node) -> void:
	if node is MeshInstance3D and node.mesh != null:
		var static_body := StaticBody3D.new()
		var col_shape := CollisionShape3D.new()
		col_shape.shape = node.mesh.create_trimesh_shape()
		static_body.add_child(col_shape)
		node.add_child(static_body)
	for child in node.get_children():
		_generate_trimesh_collisions(child)

func _setup_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.script = PLAYER_SCRIPT
	player.position = Vector3(0.0, 1.5, 2.0)

	var body_col := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.7
	body_col.shape = capsule
	player.add_child(body_col)

	var cam := Camera3D.new()
	cam.name = "Camera3D"
	cam.position = Vector3(0.0, 0.65, 0.0)
	cam.fov = 75.0
	player.add_child(cam)

	var light := SpotLight3D.new()
	light.name = "Flashlight"
	light.position = Vector3(0.15, -0.1, 0.0)
	light.light_energy = 4.5
	light.spot_range = 18.0
	light.spot_angle = 38.0
	light.shadow_enabled = true
	cam.add_child(light)

	add_child(player)

func _setup_touch_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	# أزرار اتجاه بسيطة في أسفل اليسار للمشي
	_create_dir_button(layer, "▲", Vector2(110, 470), Vector2(0, -1))
	_create_dir_button(layer, "▼", Vector2(110, 610), Vector2(0, 1))
	_create_dir_button(layer, "◀", Vector2(40, 540), Vector2(-1, 0))
	_create_dir_button(layer, "▶", Vector2(180, 540), Vector2(1, 0))

	# زر الكشاف في أعلى اليمين
	var torch_btn := Button.new()
	torch_btn.text = "Flashlight"
	torch_btn.position = Vector2(1060, 40)
	torch_btn.size = Vector2(180, 70)
	torch_btn.pressed.connect(func():
		if player and player.has_method("toggle_flashlight"):
			player.toggle_flashlight()
	)
	layer.add_child(torch_btn)

func _create_dir_button(parent: Node, label: String, pos: Vector2, dir: Vector2) -> void:
	var btn := Button.new()
	btn.text = label
	btn.position = pos
	btn.size = Vector2(65, 65)
	btn.button_down.connect(func():
		move_vec = (move_vec + dir).clamp(Vector2(-1, -1), Vector2(1, 1))
		if player and player.has_method("set_move_vector"):
			player.set_move_vector(move_vec)
	)
	btn.button_up.connect(func():
		move_vec = (move_vec - dir).clamp(Vector2(-1, -1), Vector2(1, 1))
		if player and player.has_method("set_move_vector"):
			player.set_move_vector(move_vec)
	)
	parent.add_child(btn)
