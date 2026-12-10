extends Node3D

const PLAYER_SCRIPT = preload("res://player.gd")

var player: CharacterBody3D
var debug_label: Label
var room_info: String = ""

var joystick_touch_index: int = -1
var joystick_center: Vector2 = Vector2(165.0, 520.0)
var joystick_radius: float = 85.0
var knob_radius: float = 34.0
var knob_pos: Vector2 = Vector2(165.0, 520.0)

func _ready() -> void:
	_setup_environment()
	var room_bounds := _load_room_mesh()
	_setup_player(room_bounds)
	_setup_touch_ui()

func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.08, 0.1, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.8, 1.0)
	env.ambient_light_energy = 1.2

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var dir_light := DirectionalLight3D.new()
	dir_light.rotation_degrees = Vector3(-45.0, 35.0, 0.0)
	dir_light.light_energy = 1.5
	add_child(dir_light)

func _load_room_mesh() -> AABB:
	var glb_path: String = _find_first_glb()
	if glb_path != "":
		var packed: PackedScene = load(glb_path)
		if packed:
			var room_instance := packed.instantiate()
			add_child(room_instance)
			_prepare_room_meshes(room_instance)
			var total_aabb := _calculate_aabb(room_instance)
			room_info = "GLB: %s | Size: (%.1f, %.1f, %.1f)" % [
				glb_path.get_file(),
				total_aabb.size.x,
				total_aabb.size.y,
				total_aabb.size.z
			]
			if total_aabb.size != Vector3.ZERO:
				return total_aabb
	else:
		room_info = "No GLB found (using fallback floor)"

	var floor_body := StaticBody3D.new()
	var floor_mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(24.0, 0.5, 24.0)
	floor_mesh.mesh = box
	floor_mesh.position = Vector3(0.0, -0.25, 0.0)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(24.0, 0.5, 24.0)
	col.shape = shape
	col.position = Vector3(0.0, -0.25, 0.0)

	floor_body.add_child(floor_mesh)
	floor_body.add_child(col)
	add_child(floor_body)
	return AABB(Vector3(-12.0, 0.0, -12.0), Vector3(24.0, 1.0, 24.0))

func _find_first_glb() -> String:
	for folder in ["res://rooms", "res://"]:
		var dir := DirAccess.open(folder)
		if dir:
			dir.list_dir_begin()
			var file_name := dir.get_next()
			while file_name != "":
				var lower := file_name.to_lower()
				if not dir.current_is_dir():
					if lower.ends_with(".glb"):
						return folder.path_join(file_name)
					if lower.ends_with(".glb.import"):
						return folder.path_join(file_name.trim_suffix(".import"))
				file_name = dir.get_next()
	return ""

func _prepare_room_meshes(node: Node) -> void:
	if node is MeshInstance3D and node.mesh != null:
		var mesh_node: MeshInstance3D = node
		for surf_idx in range(mesh_node.mesh.get_surface_count()):
			var mat : Material = mesh_node.mesh.surface_get_material(surf_idx)
			if mat is BaseMaterial3D:
				mat.cull_mode = BaseMaterial3D.CULL_DISABLED

		var static_body := StaticBody3D.new()
		var col_shape := CollisionShape3D.new()
		col_shape.shape = mesh_node.mesh.create_trimesh_shape()
		static_body.add_child(col_shape)
		mesh_node.add_child(static_body)

	for child in node.get_children():
		_prepare_room_meshes(child)

func _calculate_aabb(node: Node) -> AABB:
	var combined := AABB()
	var has_any := false
	if node is MeshInstance3D and node.mesh != null:
		var mesh_node: MeshInstance3D = node
		var local_aabb : AABB = mesh_node.mesh.get_aabb()
		var global_aabb : AABB = mesh_node.global_transform * local_aabb
		combined = global_aabb
		has_any = true

	for child in node.get_children():
		var child_aabb := _calculate_aabb(child)
		if child_aabb.size != Vector3.ZERO:
			if not has_any:
				combined = child_aabb
				has_any = true
			else:
				combined = combined.merge(child_aabb)
	return combined

func _setup_player(room_bounds: AABB) -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.script = PLAYER_SCRIPT

	var body_col := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.25
	capsule.height = 1.4
	body_col.shape = capsule
	player.add_child(body_col)

	var cam := Camera3D.new()
	cam.name = "Camera3D"
	cam.position = Vector3(0.0, 0.5, 0.0)
	cam.fov = 75.0
	cam.near = 0.05
	cam.far = 500.0
	cam.current = true
	player.add_child(cam)

	var light := SpotLight3D.new()
	light.name = "Flashlight"
	light.position = Vector3(0.15, -0.1, 0.0)
	light.light_energy = 5.0
	light.spot_range = 25.0
	light.spot_angle = 42.0
	cam.add_child(light)

	add_child(player)

	var center_x := room_bounds.position.x + room_bounds.size.x * 0.5
	var center_z := room_bounds.position.z + room_bounds.size.z * 0.5
	var safe_y := room_bounds.position.y + room_bounds.size.y * 0.5 + 1.0
	player.set_spawn(Vector3(center_x, safe_y, center_z))

func _setup_touch_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	debug_label = Label.new()
	debug_label.position = Vector2(20, 20)
	debug_label.add_theme_font_size_override("font_size", 22)
	layer.add_child(debug_label)

	var joy_draw := Control.new()
	joy_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	joy_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_draw.draw.connect(func():
		joy_draw.draw_circle(joystick_center, joystick_radius, Color(1.0, 1.0, 1.0, 0.16))
		joy_draw.draw_arc(joystick_center, joystick_radius, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.55), 3.0)
		joy_draw.draw_circle(knob_pos, knob_radius, Color(1.0, 1.0, 1.0, 0.65))
	)
	layer.add_child(joy_draw)

	var torch_btn := Button.new()
	torch_btn.text = "Flashlight"
	torch_btn.position = Vector2(1060, 40)
	torch_btn.size = Vector2(180, 70)
	torch_btn.pressed.connect(func():
		if player and player.has_method("toggle_flashlight"):
			player.toggle_flashlight()
	)
	layer.add_child(torch_btn)

	set_process(true)

func _process(_delta: float) -> void:
	if debug_label and player:
		debug_label.text = "%s | Pos: (%.1f, %.1f, %.1f)" % [
			room_info,
			player.global_position.x,
			player.global_position.y,
			player.global_position.z
		]
	for child in get_children():
		if child is CanvasLayer:
			for sub in child.get_children():
				if sub is Control and sub.mouse_filter == Control.MOUSE_FILTER_IGNORE:
					sub.queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and joystick_touch_index == -1:
			if event.position.x < get_viewport().get_visible_rect().size.x * 0.45:
				joystick_touch_index = event.index
				joystick_center = event.position
				_update_joystick(event.position)
		elif not event.pressed and event.index == joystick_touch_index:
			joystick_touch_index = -1
			knob_pos = joystick_center
			if player and player.has_method("set_move_vector"):
				player.set_move_vector(Vector2.ZERO)
	elif event is InputEventScreenDrag and event.index == joystick_touch_index:
		_update_joystick(event.position)

func _update_joystick(touch_pos: Vector2) -> void:
	var offset := touch_pos - joystick_center
	if offset.length() > joystick_radius:
		offset = offset.normalized() * joystick_radius
	knob_pos = joystick_center + offset
	var norm_vec := offset / joystick_radius
	if player and player.has_method("set_move_vector"):
		player.set_move_vector(norm_vec)
