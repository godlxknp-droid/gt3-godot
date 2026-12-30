extends Node3D
## Drive test scene: chase camera, HUD, touch buttons and road markers.

@export var cam_distance: float = 7.2
@export var cam_height: float = 2.8
@export var cam_look_height: float = 1.0
@export var cam_stiffness: float = 5.0

@onready var car: RigidBody3D = $Car
@onready var cam: Camera3D = $ChaseCamera

var speed_label: Label
var _cam_pos: Vector3


func _ready() -> void:
	_cam_pos = car.global_position - Vector3(0.0, 0.0, cam_distance) + Vector3.UP * cam_height
	cam.global_position = _cam_pos
	_build_markers()
	_build_hud()


func _process(delta: float) -> void:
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


func _build_markers() -> void:
	var ground: Node3D = $Ground
	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_color = Color(0.16, 0.17, 0.18)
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
