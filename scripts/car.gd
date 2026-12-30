extends RigidBody3D
## GT3 drive test: 4 ray-cast wheels, rear-wheel drive, brakes, steering and downforce.

@export_group("Engine")
@export var engine_force: float = 7200.0
@export var reverse_force: float = 3200.0
@export var brake_force: float = 15000.0
@export var top_speed: float = 85.0
@export_group("Steering")
@export var max_steer: float = 0.50
@export var steer_rate: float = 3.2
@export var steer_return: float = 5.0
@export_group("Car")
@export var wheel_base: float = 2.9
@export var track_width: float = 1.74
@export var wheel_radius: float = 0.36
@export var rim_width: float = 0.30
@export_group("Suspension")
@export var rest_length: float = 0.16
@export var spring_stiffness: float = 60000.0
@export var spring_damping: float = 3800.0
@export var max_suspension_force: float = 34000.0
@export_group("Tyres and aero")
@export var grip: float = 7.5
@export var tyre_mu: float = 1.5
@export var downforce: float = 3.2
@export var air_drag: float = 0.42
@export var rolling_drag: float = 60.0

# Touch flags. The HUD sets these.
var touch_throttle: bool = false
var touch_brake: bool = false
var touch_left: bool = false
var touch_right: bool = false

var throttle: float = 0.0
var brake: float = 0.0
var steer_input: float = 0.0
var steer: float = 0.0
var forward_speed: float = 0.0

var _mounts: Array[Vector3] = []
var _front: Array[bool] = []
var _wheels: Array[Node3D] = []
var _spins: Array[Node3D] = []
var _grounded: Array[bool] = [false, false, false, false]
var _dist: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _spin_angle: float = 0.0

var _autotest: bool = false
var _auto_t: float = 0.0
var _auto_next: float = 0.5
var _auto_peak: float = 0.0
var _auto_start_z: float = 0.0
var _auto_steer: bool = false


func _ready() -> void:
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, -0.14, 0.0)
	_autotest = "--autotest" in OS.get_cmdline_user_args()
	_auto_steer = "--steer" in OS.get_cmdline_user_args()
	_build_wheels()
	if _autotest:
		_auto_start_z = global_position.z
		print("[AUTO] autotest start")


func _build_wheels() -> void:
	var tyre_mat := StandardMaterial3D.new()
	tyre_mat.albedo_color = Color(0.03, 0.03, 0.03)
	tyre_mat.roughness = 0.9
	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color(0.75, 0.76, 0.78)
	rim_mat.metallic = 0.9
	rim_mat.roughness = 0.3

	var hx := track_width * 0.5
	var hz := wheel_base * 0.5
	_mounts = [
		Vector3(-hx, -0.05, hz),
		Vector3(hx, -0.05, hz),
		Vector3(-hx, -0.05, -hz),
		Vector3(hx, -0.05, -hz),
	]
	_front = [true, true, false, false]

	for i in 4:
		var mount := Node3D.new()
		mount.name = "Wheel%d" % i
		mount.position = _mounts[i]
		add_child(mount)
		var sp := Node3D.new()
		sp.name = "Spin"
		mount.add_child(sp)

		var tyre := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = wheel_radius
		cm.bottom_radius = wheel_radius
		cm.height = rim_width
		cm.radial_segments = 24
		tyre.mesh = cm
		tyre.rotation.z = PI * 0.5
		tyre.material_override = tyre_mat
		sp.add_child(tyre)

		var hub := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(rim_width + 0.03, wheel_radius * 1.3, 0.09)
		hub.mesh = bm
		hub.material_override = rim_mat
		sp.add_child(hub)

		_wheels.append(mount)
		_spins.append(sp)


func _read_input(delta: float) -> void:
	var t_in := 0.0
	var b_in := 0.0
	var s_in := 0.0
	if _autotest:
		_auto_t += delta
		if _auto_t < 5.0:
			t_in = 1.0
		elif _auto_t < 7.0:
			b_in = 1.0
		if _auto_steer and _auto_t > 3.0 and _auto_t < 3.6:
			s_in = 0.3
	else:
		if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W) or touch_throttle:
			t_in = 1.0
		if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S) or touch_brake:
			b_in = 1.0
		if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A) or touch_left:
			s_in -= 1.0
		if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D) or touch_right:
			s_in += 1.0
	throttle = t_in
	brake = b_in
	steer_input = clampf(s_in, -1.0, 1.0)


func _physics_process(delta: float) -> void:
	_read_input(delta)

	var fwd_flat := Vector3(global_transform.basis.z.x, 0.0, global_transform.basis.z.z)
	if fwd_flat.length() < 0.01:
		fwd_flat = Vector3(0.0, 0.0, 1.0)
	fwd_flat = fwd_flat.normalized()
	forward_speed = linear_velocity.dot(fwd_flat)

	var speed_ratio := clampf(absf(forward_speed) / 70.0, 0.0, 1.0)
	var target_steer := steer_input * max_steer * (1.0 - 0.6 * speed_ratio)
	var rate := steer_rate if absf(steer_input) > 0.01 else steer_return
	steer = move_toward(steer, target_steer, rate * delta)

	var down := -global_transform.basis.y.normalized()
	var ray_len := rest_length + wheel_radius
	var space := get_world_3d().direct_space_state
	var wheel_load_ref := mass * 9.8 / 4.0
	_spin_angle = wrapf(_spin_angle - forward_speed / wheel_radius * delta, -PI, PI)

	for i in 4:
		var wpos: Vector3 = global_transform * _mounts[i]
		_dist[i] = ray_len
		_grounded[i] = false
		var q := PhysicsRayQueryParameters3D.create(wpos, wpos + down * ray_len, 1, [get_rid()])
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var hit_pos: Vector3 = hit.position
		var n: Vector3 = hit.normal
		var dist := wpos.distance_to(hit_pos)
		_dist[i] = dist
		_grounded[i] = true
		var comp := clampf(ray_len - dist, 0.0, ray_len)
		var off := hit_pos - global_position
		var vel := linear_velocity + angular_velocity.cross(off)
		var vn := vel.dot(n)

		var f_susp := clampf(spring_stiffness * comp - spring_damping * vn, 0.0, max_suspension_force)
		apply_force(n * f_susp, off)

		var load_scale := clampf(f_susp / wheel_load_ref, 0.2, 2.0)
		var wd := fwd_flat
		if _front[i]:
			wd = fwd_flat.rotated(Vector3.UP, steer)
		wd = (wd - n * wd.dot(n)).normalized()
		var wr := n.cross(wd).normalized()
		var vf := vel.dot(wd)
		var vl := vel.dot(wr)

		var lat_f := clampf(-vl * grip * (mass / 4.0) * load_scale, -tyre_mu * f_susp, tyre_mu * f_susp)
		apply_force(wr * lat_f, off)

		var force_long := 0.0
		if not _front[i]:
			if throttle > 0.0 and forward_speed < top_speed:
				force_long += engine_force * throttle * clampf(1.0 - forward_speed / top_speed, 0.0, 1.0)
			elif brake > 0.0 and forward_speed < 1.0:
				force_long -= reverse_force * brake * clampf(1.0 - (-forward_speed) / 14.0, 0.0, 1.0)
		if brake > 0.0 and forward_speed > 1.0:
			force_long -= signf(vf) * brake_force * brake * 0.25
		var drive_limit := tyre_mu * f_susp * (1.25 if force_long > 0.0 else 1.0)
		force_long = clampf(force_long, -drive_limit, drive_limit)
		apply_force(wd * force_long, off)

	# Downforce, air drag and rolling drag.
	apply_central_force(-global_transform.basis.y.normalized() * downforce * forward_speed * forward_speed)
	apply_central_force(-linear_velocity * air_drag * linear_velocity.length())
	if throttle < 0.01 and brake < 0.01:
		apply_central_force(-linear_velocity * rolling_drag)

	_update_wheels()

	if _autotest:
		_auto_log()


func _update_wheels() -> void:
	for i in 4:
		var center_y := -rest_length
		if _grounded[i]:
			center_y = -clampf(_dist[i] - wheel_radius, 0.0, rest_length)
		_wheels[i].position.y = _mounts[i].y + center_y
		_wheels[i].rotation.y = steer if _front[i] else 0.0
		_spins[i].rotation.x = _spin_angle


func _auto_log() -> void:
	_auto_peak = maxf(_auto_peak, linear_velocity.length())
	if _auto_t >= _auto_next:
		_auto_next += 0.5
		var g := 0
		for x in _grounded:
			if x:
				g += 1
		print("[AUTO] t=%.1f speed=%.1f km/h steer=%.2f grounded=%d x=%.1f y=%.2f z=%.1f" % [
			_auto_t, linear_velocity.length() * 3.6, steer, g,
			global_position.x, global_position.y, global_position.z])
	if _auto_t >= 9.0:
		var ok := _auto_peak > 25.0 and global_position.y > 0.2 and global_position.z - _auto_start_z > 20.0
		print("[AUTO] RESULT %s peak=%.1f km/h dz=%.1f y=%.2f" % [
			"PASS" if ok else "FAIL", _auto_peak * 3.6, global_position.z - _auto_start_z, global_position.y])
		get_tree().quit(0 if ok else 1)
