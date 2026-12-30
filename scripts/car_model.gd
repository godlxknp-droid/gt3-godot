extends Node3D
## GT3 car model, built from separate named parts.
## Forward is +Z. Origin is the car body centre (about 0.52 m above ground).

const WHEEL_X := 0.87
const WHEEL_Y := -0.05
const WHEEL_Z := 1.45
const WHEEL_RADIUS := 0.36
const RIM_WIDTH := 0.30


static func build() -> Node3D:
	var root := Node3D.new()
	var m: Dictionary = _materials()
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	_build_body(body, m)

	_build_wheels(root, m)
	_build_lights(root, m)
	_build_cockpit(root, m)
	_build_details(root, m)
	return root


# ---------------------------------------------------------------- materials

static func _mat(color: Color, metallic: float, rough: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = rough
	return mat


static func _emissive(color: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.2
	return mat


static func _materials() -> Dictionary:
	var m := {}
	var paint := _mat(Color(0.78, 0.04, 0.05), 0.55, 0.22)
	paint.clearcoat_enabled = true
	paint.clearcoat = 0.8
	paint.clearcoat_roughness = 0.08
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	m["paint"] = paint
	m["carbon"] = _mat(Color(0.025, 0.025, 0.03), 0.4, 0.38)

	var glass := _mat(Color(0.08, 0.12, 0.16, 0.38), 0.3, 0.05)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	m["glass"] = glass

	m["tyre"] = _mat(Color(0.025, 0.025, 0.025), 0.0, 0.92)
	m["rim"] = _mat(Color(0.72, 0.73, 0.76), 0.95, 0.25)
	m["disc"] = _mat(Color(0.35, 0.35, 0.37), 0.8, 0.5)
	m["caliper"] = _mat(Color(0.9, 0.62, 0.05), 0.3, 0.4)
	m["gold"] = _mat(Color(0.85, 0.62, 0.2), 1.0, 0.3)
	m["head"] = _emissive(Color(0.86, 0.93, 1.0), 3.5)
	m["tail"] = _emissive(Color(1.0, 0.03, 0.02), 1.0)
	m["screen"] = _emissive(Color(0.15, 0.45, 0.9), 1.5)
	m["interior"] = _mat(Color(0.06, 0.06, 0.07), 0.0, 0.9)
	m["seat"] = _mat(Color(0.10, 0.10, 0.12), 0.0, 0.85)
	m["cage"] = _mat(Color(0.75, 0.75, 0.78), 0.8, 0.35)
	m["white"] = _mat(Color(0.92, 0.92, 0.92), 0.1, 0.5)
	return m


# ---------------------------------------------------------------- helpers

static func _box_mesh(size: Vector3) -> BoxMesh:
	var bm := BoxMesh.new()
	bm.size = size
	return bm


static func _add_box(parent: Node3D, node_name: String, size: Vector3, pos: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = _box_mesh(size)
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node3D, node_name: String, radius: float, height: float, pos: Vector3, rot: Vector3, mat: Material, segs: int = 16) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = segs
	cm.rings = 1
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


# ---------------------------------------------------------------- body

static func _loft_shell(sections: Array, sides: int, mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: Array in sections:
		var z: float = s[0]
		var hw: float = s[1]
		var yb: float = s[2]
		var yt: float = s[3]
		var n: float = s[4]
		var cy := (yb + yt) * 0.5
		var hh := (yt - yb) * 0.5
		for k in sides:
			var a := TAU * float(k) / float(sides)
			var cx := cos(a)
			var sy := sin(a)
			var x := hw * signf(cx) * pow(absf(cx), 2.0 / n)
			var y := cy + hh * signf(sy) * pow(absf(sy), 2.0 / n)
			st.add_vertex(Vector3(x, y, z))
	for i in sections.size() - 1:
		for k in sides:
			var k2 := (k + 1) % sides
			var a_i := i * sides + k
			var b_i := i * sides + k2
			var c_i := (i + 1) * sides + k2
			var d_i := (i + 1) * sides + k
			st.add_index(a_i)
			st.add_index(c_i)
			st.add_index(b_i)
			st.add_index(a_i)
			st.add_index(d_i)
			st.add_index(c_i)
	# rear cap (-Z)
	for k in range(1, sides - 1):
		st.add_index(0)
		st.add_index(k)
		st.add_index(k + 1)
	# front cap (+Z)
	var last_base := (sections.size() - 1) * sides
	for k in range(1, sides - 1):
		st.add_index(last_base)
		st.add_index(last_base + k + 1)
		st.add_index(last_base + k)
	st.generate_normals()
	return st.commit()


static func _build_body(body: Node3D, m: Dictionary) -> void:
	# [z, half width, bottom y, top y, squareness]
	var sections := [
		[-2.40, 0.68, -0.05, 0.30, 3.0],
		[-2.25, 0.88, -0.16, 0.44, 3.2],
		[-1.85, 0.94, -0.18, 0.52, 3.4],
		[-1.45, 0.95, -0.18, 0.50, 3.4],
		[-1.00, 0.90, -0.18, 0.46, 3.4],
		[-0.55, 0.89, -0.18, 0.44, 3.4],
		[0.10, 0.89, -0.18, 0.44, 3.4],
		[0.70, 0.90, -0.18, 0.42, 3.4],
		[1.05, 0.94, -0.18, 0.40, 3.4],
		[1.45, 0.95, -0.18, 0.38, 3.4],
		[1.95, 0.90, -0.16, 0.28, 3.2],
		[2.22, 0.80, -0.10, 0.16, 3.0],
		[2.38, 0.60, -0.04, 0.04, 2.8],
	]
	var shell := MeshInstance3D.new()
	shell.name = "BodyShell"
	shell.mesh = _loft_shell(sections, 20, m["paint"])
	shell.material_override = m["paint"]
	body.add_child(shell)

	# Glass canopy over the cabin.
	var canopy := MeshInstance3D.new()
	canopy.name = "Canopy"
	canopy.mesh = _canopy_shell()
	canopy.material_override = m["glass"]
	body.add_child(canopy)

	# Painted roof panel on top of the canopy.
	_add_box(body, "Roof", Vector3(1.04, 0.03, 0.80), Vector3(0.0, 0.668, 0.02), Vector3.ZERO, m["paint"])

	# Aero: splitter, side skirts, diffuser, rear wing.
	_add_box(body, "FrontSplitter", Vector3(1.92, 0.035, 0.52), Vector3(0.0, -0.21, 2.08), Vector3(0.04, 0.0, 0.0), m["carbon"])
	_add_box(body, "SideSkirtL", Vector3(0.10, 0.07, 2.0), Vector3(-0.90, -0.215, 0.0), Vector3.ZERO, m["carbon"])
	_add_box(body, "SideSkirtR", Vector3(0.10, 0.07, 2.0), Vector3(0.90, -0.215, 0.0), Vector3.ZERO, m["carbon"])
	_add_box(body, "Diffuser", Vector3(1.60, 0.06, 0.46), Vector3(0.0, -0.22, -2.24), Vector3(-0.35, 0.0, 0.0), m["carbon"])

	var wing := Node3D.new()
	wing.name = "RearWing"
	wing.position = Vector3(0.0, 0.64, -2.20)
	body.add_child(wing)
	_add_box(wing, "WingPlane", Vector3(2.0, 0.04, 0.42), Vector3(0.0, 0.0, 0.0), Vector3(0.18, 0.0, 0.0), m["carbon"])
	_add_box(wing, "EndplateL", Vector3(0.03, 0.30, 0.54), Vector3(-1.0, -0.02, 0.0), Vector3.ZERO, m["carbon"])
	_add_box(wing, "EndplateR", Vector3(0.03, 0.30, 0.54), Vector3(1.0, -0.02, 0.0), Vector3.ZERO, m["carbon"])
	_add_box(wing, "PylonL", Vector3(0.05, 0.26, 0.30), Vector3(-0.34, -0.15, 0.04), Vector3.ZERO, m["carbon"])
	_add_box(wing, "PylonR", Vector3(0.05, 0.26, 0.30), Vector3(0.34, -0.15, 0.04), Vector3.ZERO, m["carbon"])

	# Front grille, bonnet vents and exhausts.
	_add_box(body, "Grille", Vector3(1.15, 0.16, 0.06), Vector3(0.0, -0.01, 2.32), Vector3.ZERO, m["carbon"])
	_add_box(body, "BonnetVentL", Vector3(0.30, 0.02, 0.34), Vector3(-0.34, 0.395, 1.22), Vector3(-0.12, 0.0, 0.0), m["carbon"])
	_add_box(body, "BonnetVentR", Vector3(0.30, 0.02, 0.34), Vector3(0.34, 0.395, 1.22), Vector3(-0.12, 0.0, 0.0), m["carbon"])
	_add_cyl(body, "ExhaustL", 0.048, 0.26, Vector3(-0.28, -0.20, -2.40), Vector3(PI * 0.5, 0.0, 0.0), m["disc"], 12)
	_add_cyl(body, "ExhaustR", 0.048, 0.26, Vector3(0.28, -0.20, -2.40), Vector3(PI * 0.5, 0.0, 0.0), m["disc"], 12)


static func _canopy_shell() -> ArrayMesh:
	# [z, half width, base y, top y]
	var sections := [
		[-1.10, 0.60, 0.44, 0.44],
		[-0.90, 0.66, 0.44, 0.58],
		[-0.55, 0.68, 0.42, 0.64],
		[-0.10, 0.68, 0.42, 0.66],
		[0.30, 0.66, 0.42, 0.63],
		[0.62, 0.64, 0.42, 0.56],
		[0.95, 0.60, 0.40, 0.42],
	]
	var cols := 9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: Array in sections:
		var z: float = s[0]
		var hw: float = s[1]
		var yb: float = s[2]
		var yt: float = s[3]
		for k in cols:
			var t := float(k) / float(cols - 1)
			var a := PI * t
			var x := hw * cos(a)
			var y := yb + (yt - yb) * pow(sin(a), 0.7)
			st.add_vertex(Vector3(x, y, z))
	for i in sections.size() - 1:
		for k in cols - 1:
			var a_i := i * cols + k
			var b_i := i * cols + k + 1
			var c_i := (i + 1) * cols + k + 1
			var d_i := (i + 1) * cols + k
			st.add_index(a_i)
			st.add_index(b_i)
			st.add_index(c_i)
			st.add_index(a_i)
			st.add_index(c_i)
			st.add_index(d_i)
	st.generate_normals()
	return st.commit()


# ---------------------------------------------------------------- wheels

static func _build_wheels(root: Node3D, m: Dictionary) -> void:
	var specs := [
		["WheelFL", Vector3(-WHEEL_X, WHEEL_Y, WHEEL_Z), false],
		["WheelFR", Vector3(WHEEL_X, WHEEL_Y, WHEEL_Z), true],
		["WheelRL", Vector3(-WHEEL_X, WHEEL_Y, -WHEEL_Z), false],
		["WheelRR", Vector3(WHEEL_X, WHEEL_Y, -WHEEL_Z), true],
	]
	for spec: Array in specs:
		var wname: String = spec[0]
		var wpos: Vector3 = spec[1]
		var is_right: bool = spec[2]
		var wheel := Node3D.new()
		wheel.name = wname
		wheel.position = wpos
		root.add_child(wheel)

		var spin := Node3D.new()
		spin.name = "Spin"
		wheel.add_child(spin)

		# Slick tyre.
		_add_cyl(spin, "Tyre", WHEEL_RADIUS, RIM_WIDTH, Vector3.ZERO, Vector3(0.0, 0.0, PI * 0.5), m["tyre"], 24)
		# Rim barrel.
		_add_cyl(spin, "Rim", 0.235, RIM_WIDTH + 0.006, Vector3.ZERO, Vector3(0.0, 0.0, PI * 0.5), m["rim"], 18)
		# Spokes (two crossed bars) so the wheel spin is easy to see.
		_add_box(spin, "SpokesA", Vector3(RIM_WIDTH + 0.012, 0.08, 0.40), Vector3.ZERO, Vector3.ZERO, m["disc"])
		_add_box(spin, "SpokesB", Vector3(RIM_WIDTH + 0.012, 0.40, 0.08), Vector3.ZERO, Vector3.ZERO, m["disc"])
		# Centre-lock nut.
		_add_cyl(spin, "CentreLock", 0.06, RIM_WIDTH + 0.05, Vector3.ZERO, Vector3(0.0, 0.0, PI * 0.5), m["gold"], 6)

		# Brake caliper (does not spin).
		var side := 1.0 if is_right else -1.0
		_add_box(wheel, "Caliper", Vector3(0.10, 0.15, 0.24), Vector3(side * 0.02, 0.02, 0.16), Vector3.ZERO, m["caliper"])


# ---------------------------------------------------------------- lights

static func _build_lights(root: Node3D, m: Dictionary) -> void:
	var lights := Node3D.new()
	lights.name = "Lights"
	root.add_child(lights)
	_add_box(lights, "HeadlightL", Vector3(0.36, 0.09, 0.07), Vector3(-0.52, 0.045, 2.33), Vector3(-0.22, -0.12, 0.0), m["head"])
	_add_box(lights, "HeadlightR", Vector3(0.36, 0.09, 0.07), Vector3(0.52, 0.045, 2.33), Vector3(-0.22, 0.12, 0.0), m["head"])
	_add_box(lights, "TailLightL", Vector3(0.40, 0.06, 0.04), Vector3(-0.50, 0.22, -2.41), Vector3.ZERO, m["tail"])
	_add_box(lights, "TailLightR", Vector3(0.40, 0.06, 0.04), Vector3(0.50, 0.22, -2.41), Vector3.ZERO, m["tail"])
	_add_box(lights, "RainLight", Vector3(0.09, 0.10, 0.03), Vector3(0.0, 0.12, -2.42), Vector3.ZERO, m["tail"])


# ---------------------------------------------------------------- cockpit

static func _build_cockpit(root: Node3D, m: Dictionary) -> void:
	var cockpit := Node3D.new()
	cockpit.name = "Cockpit"
	root.add_child(cockpit)

	# Roll cage bars.
	_add_box(cockpit, "CageMainHoop", Vector3(1.06, 0.05, 0.05), Vector3(0.0, 0.59, -0.52), Vector3.ZERO, m["cage"])
	_add_box(cockpit, "CageRearL", Vector3(0.05, 0.05, 0.85), Vector3(-0.30, 0.45, -0.85), Vector3(-0.5, 0.0, 0.0), m["cage"])
	_add_box(cockpit, "CageRearR", Vector3(0.05, 0.05, 0.85), Vector3(0.30, 0.45, -0.85), Vector3(-0.5, 0.0, 0.0), m["cage"])
	_add_box(cockpit, "CageSideL", Vector3(0.05, 0.05, 1.10), Vector3(-0.58, 0.49, -0.05), Vector3.ZERO, m["cage"])
	_add_box(cockpit, "CageSideR", Vector3(0.05, 0.05, 1.10), Vector3(0.58, 0.49, -0.05), Vector3.ZERO, m["cage"])

	# Bucket seat.
	_add_box(cockpit, "SeatBack", Vector3(0.44, 0.55, 0.12), Vector3(-0.26, 0.42, -0.30), Vector3(-0.15, 0.0, 0.0), m["seat"])
	_add_box(cockpit, "SeatBase", Vector3(0.44, 0.10, 0.50), Vector3(-0.26, 0.33, -0.05), Vector3.ZERO, m["seat"])

	# Dashboard and display.
	_add_box(cockpit, "Dashboard", Vector3(0.95, 0.13, 0.26), Vector3(0.0, 0.43, 0.64), Vector3.ZERO, m["interior"])
	_add_box(cockpit, "DashDisplay", Vector3(0.20, 0.09, 0.02), Vector3(-0.26, 0.50, 0.52), Vector3(-0.3, 0.0, 0.0), m["screen"])

	# Steering wheel (torus) and column.
	var wheel := MeshInstance3D.new()
	wheel.name = "SteeringWheel"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.105
	torus.outer_radius = 0.155
	torus.rings = 20
	torus.ring_segments = 10
	wheel.mesh = torus
	wheel.material_override = m["interior"]
	wheel.position = Vector3(-0.26, 0.48, 0.36)
	wheel.rotation = Vector3(PI * 0.5 - 0.3, 0.0, 0.0)
	cockpit.add_child(wheel)
	_add_cyl(cockpit, "SteeringColumn", 0.03, 0.24, Vector3(-0.26, 0.455, 0.46), Vector3(PI * 0.5 - 0.3, 0.0, 0.0), m["cage"], 10)


# ---------------------------------------------------------------- details

static func _build_details(root: Node3D, m: Dictionary) -> void:
	var details := Node3D.new()
	details.name = "Details"
	root.add_child(details)

	# Mirrors.
	_add_box(details, "MirrorL", Vector3(0.16, 0.07, 0.10), Vector3(-0.93, 0.44, 0.72), Vector3.ZERO, m["carbon"])
	_add_box(details, "MirrorR", Vector3(0.16, 0.07, 0.10), Vector3(0.93, 0.44, 0.72), Vector3.ZERO, m["carbon"])
	_add_box(details, "MirrorStalkL", Vector3(0.10, 0.03, 0.03), Vector3(-0.86, 0.42, 0.72), Vector3.ZERO, m["carbon"])
	_add_box(details, "MirrorStalkR", Vector3(0.10, 0.03, 0.03), Vector3(0.86, 0.42, 0.72), Vector3.ZERO, m["carbon"])

	# Door number panels.
	_add_box(details, "NumberPanelL", Vector3(0.02, 0.26, 0.46), Vector3(-0.895, 0.12, 0.10), Vector3.ZERO, m["white"])
	_add_box(details, "NumberPanelR", Vector3(0.02, 0.26, 0.46), Vector3(0.895, 0.12, 0.10), Vector3.ZERO, m["white"])

	# Tow hooks.
	_add_box(details, "TowHookFront", Vector3(0.06, 0.06, 0.08), Vector3(0.42, 0.0, 2.37), Vector3.ZERO, m["caliper"])
	_add_box(details, "TowHookRear", Vector3(0.06, 0.06, 0.08), Vector3(-0.42, 0.12, -2.40), Vector3.ZERO, m["caliper"])

	# Race number plate on the roof.
	_add_box(details, "RoofNumber", Vector3(0.44, 0.02, 0.30), Vector3(0.0, 0.688, 0.02), Vector3.ZERO, m["white"])
