extends Node3D
## Drive test scene: chase camera, HUD, touch buttons, textured ground and road,
## and instanced trees (MultiMeshInstance3D).

@export var cam_distance: float = 7.2
@export var cam_height: float = 2.8
@export var cam_look_height: float = 1.0
@export var cam_stiffness: float = 5.0
@export var tree_count: int = 500

@onready var car: RigidBody3D = $Car
@onready var cam: Camera3D = $ChaseCamera

var speed_label: Label
var _cam_pos: Vector3
var _orbit: bool = false
var _orbit_t: float = 0.0


func _ready() -> void:
	_orbit = "--orbit" in OS.get_cmdline_user_args()
	_cam_pos = car.global_position - Vector3(0.0, 0.0, cam_distance) + Vector3.UP * cam_height
	cam.global_position = _cam_pos
	_texture_ground()
	_build_markers()
	_build_trees()
	_build_hud()


func _process(delta: float) -> void:
	if _orbit:
		_orbit_t += delta * 0.45
		cam.global_position = car.global_position + Vector3(sin(_orbit_t) * 4.6, 1.25, cos(_orbit_t) * 4.6)
		cam.look_at(car.global_position + Vector3.UP * 0.15, Vector3.UP)
		return
	var b := car.global_transform.basis
	var flat_fwd := Vector3(b.z.x, 0.0, b.z.z)
	if flat_fwd.length() < 0.01:
		flat_fwd = Vector3(0.0, 0.0, 1.0)
	flat_fwd = flat_fwd.normalized()
	var target := car.global_position - flat_fwd * cam_distance + Vector3.UP * cam_height
	_cam_pos = _cam_pos.lerp(target, clampf(cam_stiffness * delta, 0.0, 1.0))
	cam.global_position = _cam_pos
	cam.look_at(car.global_position + flat_fwd * 3.0 + Vector3.UP * cam_look_height, Vector3.UP)
	if speed_label:
		speed_label.text = "%d km/h" % int(round(car.linear_velocity.length() * 3.6))


func _noise_texture(ramp: Gradient, freq: float, seed_value: int, size: int) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = freq
	noise.seed = seed_value
	noise.fractal_octaves = 4
	var tex := NoiseTexture2D.new()
	tex.width = size
	tex.height = size
	tex.seamless = true
	tex.noise = noise
	tex.color_ramp = ramp
	return tex


func _gradient(colors: Array, offsets: Array) -> Gradient:
	var g := Gradient.new()
	g.colors = PackedColorArray(colors)
	g.offsets = PackedFloat32Array(offsets)
	return g


func _texture_ground() -> void:
	# Grass: green noise, tiled over the big ground plane.
	var grass := ($Ground/GroundMesh as MeshInstance3D).get_surface_override_material(0) as StandardMaterial3D
	var grass_ramp := _gradient([Color(0.13, 0.24, 0.09), Color(0.24, 0.38, 0.16), Color(0.34, 0.47, 0.2)], [0.0, 0.5, 1.0])
	grass.albedo_color = Color(1.0, 1.0, 1.0)
	grass.albedo_texture = _noise_texture(grass_ramp, 0.035, 11, 512)
	grass.uv1_scale = Vector3(260.0, 260.0, 1.0)
	grass.roughness = 0.95


func _build_markers() -> void:
	var ground: Node3D = $Ground
	var road_ramp := _gradient([Color(0.11, 0.11, 0.12), Color(0.17, 0.17, 0.18), Color(0.24, 0.24, 0.25)], [0.0, 0.55, 1.0])
	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_texture = _noise_texture(road_ramp, 0.09, 5, 512)
	road_mat.uv1_scale = Vector3(3.0, 200.0, 1.0)
	road_mat.roughness = 0.85
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.9, 0.9, 0.9)
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.8, 0.08, 0.08)

	var road := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(15.0, 0.02, 1000.0)
	road.mesh = rm
	road.position = Vector3(0.0, 0.006, 400.0)
	road.material_override = road_mat
	ground.add_child(road)

	for sx: float in [-1.0, 1.0]:
		var line := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.18, 0.02, 1000.0)
		line.mesh = lm
		line.position = Vector3(sx * 7.2, 0.018, 400.0)
		line.material_override = white
		ground.add_child(line)

	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.4, 1.1, 0.4)
	for k in 28:
		var z := 25.0 + k * 25.0
		for sx2: float in [-1.0, 1.0]:
			var post := MeshInstance3D.new()
			post.mesh = post_mesh
			post.position = Vector3(sx2 * 8.6, 0.55, z)
			post.material_override = red if k % 2 == 0 else white
			ground.add_child(post)

	var start_line := MeshInstance3D.new()
	var sl := BoxMesh.new()
	sl.size = Vector3(15.0, 0.02, 0.6)
	start_line.mesh = sl
	start_line.position = Vector3(0.0, 0.02, 8.0)
	start_line.material_override = white
	ground.add_child(start_line)


func _build_trees() -> void:
	# One MultiMesh for trunks and one for canopies. All trees draw in 2 batches.
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261230

	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.14
	trunk_mesh.bottom_radius = 0.26
	trunk_mesh.height = 3.0
	trunk_mesh.radial_segments = 6
	trunk_mesh.rings = 1
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.28, 0.19, 0.11)
	trunk_mat.roughness = 0.9
	trunk_mesh.material = trunk_mat

	var leaf_mesh := CylinderMesh.new()
	leaf_mesh.top_radius = 0.05
	leaf_mesh.bottom_radius = 2.3
	leaf_mesh.height = 5.6
	leaf_mesh.radial_segments = 7
	leaf_mesh.rings = 1
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(1.0, 1.0, 1.0)
	leaf_mat.vertex_color_use_as_albedo = true
	leaf_mat.roughness = 0.95
	leaf_mesh.material = leaf_mat

	var trunk_mm := MultiMesh.new()
	trunk_mm.transform_format = MultiMesh.TRANSFORM_3D
	trunk_mm.mesh = trunk_mesh
	trunk_mm.instance_count = tree_count

	var leaf_mm := MultiMesh.new()
	leaf_mm.transform_format = MultiMesh.TRANSFORM_3D
	leaf_mm.use_colors = true
	leaf_mm.mesh = leaf_mesh
	leaf_mm.instance_count = tree_count

	for i in tree_count:
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var x := side * rng.randf_range(12.0, 160.0)
		var z := rng.randf_range(-60.0, 760.0)
		var s := rng.randf_range(0.75, 1.55)
		var tilt := rng.randf_range(-0.06, 0.06)

		var t_trunk := Transform3D(Basis.from_euler(Vector3(tilt, rng.randf() * TAU, tilt)).scaled(Vector3(s, s, s)), Vector3(x, 1.5 * s, z))
		trunk_mm.set_instance_transform(i, t_trunk)
		var t_leaf := Transform3D(Basis.from_euler(Vector3(0.0, rng.randf() * TAU, 0.0)).scaled(Vector3(s, s, s)), Vector3(x, 5.6 * s, z))
		leaf_mm.set_instance_transform(i, t_leaf)

		var shade := rng.randf_range(0.75, 1.1)
		leaf_mm.set_instance_color(i, Color(0.13 * shade, 0.34 * shade, 0.12 * shade))

	var trunk_node := MultiMeshInstance3D.new()
	trunk_node.name = "TreeTrunks"
	trunk_node.multimesh = trunk_mm
	add_child(trunk_node)

	var leaf_node := MultiMeshInstance3D.new()
	leaf_node.name = "TreeCanopies"
	leaf_node.multimesh = leaf_mm
	add_child(leaf_node)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)

	speed_label = Label.new()
	speed_label.position = Vector2(24, 14)
	speed_label.add_theme_font_size_override("font_size", 36)
	speed_label.text = "0 km/h"
	layer.add_child(speed_label)

	var hint := Label.new()
	hint.position = Vector2(24, 62)
	hint.add_theme_font_size_override("font_size", 16)
	hint.text = "W/S or arrows, or touch buttons"
	layer.add_child(hint)

	_touch_button(layer, "LEFT", 0.0, 1.0, 24, -176, 144, -32, "touch_left")
	_touch_button(layer, "RIGHT", 0.0, 1.0, 156, -176, 276, -32, "touch_right")
	_touch_button(layer, "BRAKE", 1.0, 1.0, -276, -176, -156, -32, "touch_brake")
	_touch_button(layer, "GAS", 1.0, 1.0, -144, -176, -24, -32, "touch_throttle")


func _touch_button(layer: CanvasLayer, text: String, ax: float, ay: float, l: float, t: float, r: float, b: float, prop: String) -> void:
	var btn := Button.new()
	btn.text = text
	btn.anchor_left = ax
	btn.anchor_right = ax
	btn.anchor_top = ay
	btn.anchor_bottom = ay
	btn.offset_left = l
	btn.offset_top = t
	btn.offset_right = r
	btn.offset_bottom = b
	btn.focus_mode = Control.FOCUS_NONE
	btn.modulate = Color(1.0, 1.0, 1.0, 0.75)
	btn.add_theme_font_size_override("font_size", 26)
	btn.button_down.connect(func() -> void: car.set(prop, true))
	btn.button_up.connect(func() -> void: car.set(prop, false))
	layer.add_child(btn)
