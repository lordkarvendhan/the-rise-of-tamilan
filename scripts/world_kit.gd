extends RefCounted
## Procedural set-dressing kit used by the chapter decorators.

const FX = preload("res://scripts/fx.gd")

# ---------------------------------------------------------------- materials / custom meshes

static func vcol_material(roughness: float = 0.96) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = roughness
	m.metallic = 0.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	return m

static func _peak_threshold(t: float, snow_line: float) -> float:
	return smoothstep(snow_line, snow_line + 0.18, t)

static func peak_mesh(radius: float, height: float, rng: RandomNumberGenerator, col_a: Color, col_b: Color, col_c: Color, snow_line: float = 0.6, snow_amt: float = 0.5, segments: int = 10, rings: int = 5, jitter: float = 0.22, sharpness: float = 1.0) -> ArrayMesh:
	var pts: Array = []
	var col_rows: Array = []
	var phase: float = rng.randf_range(0.0, TAU)
	for j in rings:
		var t: float = float(j) / float(rings)
		var base_r: float = radius * pow(1.0 - t, 0.92 * sharpness)
		var row: Array = []
		var crow: Array = []
		for s in segments + 1:
			var ss: int = s % segments
			var ang: float = TAU * float(ss) / float(segments)
			var rad: float = base_r * (1.0 + sin(ang * 3.0 + phase + t * 2.0) * jitter * 0.45 + rng.randf_range(-jitter, jitter) * 0.55)
			var y: float = height * t
			if j > 0:
				y += rng.randf_range(-1.0, 1.0) * height * 0.035
			row.append(Vector3(cos(ang) * rad, y, sin(ang) * rad))
			var tt: float = clampf(t + rng.randf_range(-0.05, 0.05), 0.0, 1.0)
			var c: Color = col_a.lerp(col_b, smoothstep(0.05, 0.62, tt))
			var snow: float = _peak_threshold(tt, snow_line) * snow_amt
			c = c.lerp(col_c, clampf(snow, 0.0, 1.0))
			crow.append(c)
		row[segments] = row[0]
		crow[segments] = crow[0]
		pts.append(row)
		col_rows.append(crow)

	var apex: Vector3 = Vector3(rng.randf_range(-0.12, 0.12) * radius, height * 1.03, rng.randf_range(-0.12, 0.12) * radius)
	var ca: Color = col_b.lerp(col_c, clampf(snow_amt, 0.0, 1.0))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rings - 1:
		for s in segments:
			var a: Vector3 = pts[j][s]
			var b: Vector3 = pts[j][s + 1]
			var d: Vector3 = pts[j + 1][s]
			var c2: Vector3 = pts[j + 1][s + 1]
			var ca1: Color = col_rows[j][s]
			var cb1: Color = col_rows[j][s + 1]
			var cc1: Color = col_rows[j + 1][s + 1]
			var cd1: Color = col_rows[j + 1][s]
			# tri 1: a, b, c2
			st.set_color(ca1); st.add_vertex(a)
			st.set_color(cb1); st.add_vertex(b)
			st.set_color(cc1); st.add_vertex(c2)
			# tri 2: b, d, c2
			st.set_color(cb1); st.add_vertex(b)
			st.set_color(cd1); st.add_vertex(d)
			st.set_color(cc1); st.add_vertex(c2)
	for s in segments:
		var a2: Vector3 = pts[rings - 1][s]
		var b2: Vector3 = pts[rings - 1][s + 1]
		st.set_color(col_rows[rings - 1][s]); st.add_vertex(a2)
		st.set_color(col_rows[rings - 1][s + 1]); st.add_vertex(b2)
		st.set_color(ca); st.add_vertex(apex)
	st.generate_normals()
	return st.commit()

static func add_peak(parent: Node, pos: Vector3, radius: float, height: float, rng: RandomNumberGenerator, theme: Dictionary, snow_scale: float = 1.0, segments: int = 9, rings: int = 5, jitter: float = 0.24, snow_line_override: float = -1.0, sharpness: float = 1.0, material: Material = null) -> MeshInstance3D:
	var sl: float = float(theme["snow_line"]) if snow_line_override < 0.0 else snow_line_override
	var snow_amt: float = float(theme["peak_snow"]) * snow_scale
	var mesh: ArrayMesh = peak_mesh(radius, height, rng, theme["peak_a"], theme["peak_b"], theme["peak_c"], sl, snow_amt, segments, rings, jitter, sharpness)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if material == null:
		mi.material_override = vcol_material()
	else:
		mi.material_override = material
	parent.add_child(mi)
	mi.position = pos
	mi.rotation.y = rng.randf_range(0.0, TAU)
	return mi

static func add_rock(parent: Node, pos: Vector3, radius: float, height: float, rng: RandomNumberGenerator, theme: Dictionary, snow_scale: float = 0.5, material: Material = null) -> MeshInstance3D:
	return add_peak(parent, pos, radius, height, rng, theme, snow_scale, 7, 4, 0.28, -1.0, 0.75, material)

static func cylinder_between(parent: Node, a: Vector3, b: Vector3, radius: float, material: Material, sides: int = 6) -> MeshInstance3D:
	var mid: Vector3 = (a + b) * 0.5
	var length: float = a.distance_to(b)
	var mi: MeshInstance3D = FX.cylinder(parent, radius, radius, length, mid, material, Vector3.ZERO, sides)
	var dir: Vector3 = (b - a).normalized()
	if dir.length() > 0.001:
		mi.quaternion = Quaternion(Vector3.UP, dir)
	return mi

# ---------------------------------------------------------------- materials pack

static func materials(theme: Dictionary, glow_color: Color = Color(0.9, 0.65, 0.3)) -> Dictionary:
	var m := {}
	m["stone"] = FX.mat(theme["rock_b"].lerp(Color(0.55, 0.46, 0.38), 0.35), 0.93)
	m["stone_dark"] = FX.mat(theme["rock_a"], 0.95)
	m["stone_light"] = FX.mat(theme["rock_c"], 0.9)
	m["trim"] = FX.mat(Color(0.62, 0.47, 0.24), 0.42, 0.72)
	m["gold"] = FX.mat(Color(0.85, 0.64, 0.28), 0.32, 0.85)
	m["iron"] = FX.mat(Color(0.11, 0.11, 0.13), 0.55, 0.7)
	m["wood"] = FX.mat(Color(0.24, 0.15, 0.09), 0.86)
	m["wood_dark"] = FX.mat(Color(0.12, 0.08, 0.06), 0.9)
	m["rope"] = FX.mat(Color(0.38, 0.29, 0.18), 0.95)
	m["glow"] = FX.glow_mat(glow_color, 2.2)
	m["glow_soft"] = FX.mat(glow_color, 0.4, 0.0, glow_color, 0.8)
	m["ice"] = crystal_material(Color(0.45, 0.78, 1.0), 0.78, 1.1)
	m["ice_deep"] = crystal_material(Color(0.25, 0.5, 0.95), 0.86, 0.7)
	return m

static func crystal_material(color: Color, alpha: float = 0.8, energy: float = 1.2) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.metallic = 0.3
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

# ---------------------------------------------------------------- architecture

static func pillar(parent: Node, pos: Vector3, height: float, mats: Dictionary, broken: bool = false, thickness: float = 1.0) -> Node3D:
	var root := Node3D.new()
	root.name = "Pillar"
	parent.add_child(root)
	root.position = pos
	var sm: Material = mats["stone"]
	var trim: Material = mats["trim"]
	var shaft_h: float = block_size(height - 1.7, 1.2 if not broken else 0.6)
	FX.box(root, Vector3(1.55 * thickness, 0.45, 1.55 * thickness), Vector3(0, 0.225, 0), mats["stone_dark"])
	FX.box(root, Vector3(1.25 * thickness, 0.28, 1.25 * thickness), Vector3(0, 0.59, 0), sm)
	FX.cylinder(root, 0.43 * thickness, 0.52 * thickness, shaft_h, Vector3(0, 0.75 + shaft_h * 0.5, 0), sm, Vector3.ZERO, 10)
	# carved bands
	var bands: int = 3 if not broken else 1
	for i in bands:
		var by: float = 0.75 + shaft_h * (0.2 + 0.28 * float(i))
		FX.torus(root, 0.46 * thickness, 0.57 * thickness, Vector3(0, by, 0), trim, Vector3.ZERO, Vector3(1, 0.42, 1))
	if broken:
		FX.box(root, Vector3(0.7 * thickness, 0.3, 0.5 * thickness), Vector3(0.15, 0.75 + shaft_h + 0.05, 0), sm, Vector3(0.2, 0.4, 0.35))
		FX.box(root, Vector3(0.8, 0.45, 0.7), Vector3(1.0, 0.22, 0.5), sm, Vector3(0.1, 0.6, 0.2))
	else:
		var top_y: float = 0.75 + shaft_h
		FX.box(root, Vector3(1.28 * thickness, 0.28, 1.28 * thickness), Vector3(0, top_y + 0.14, 0), sm)
		FX.torus(root, 0.46 * thickness, 0.58 * thickness, Vector3(0, top_y - 0.04, 0), trim, Vector3.ZERO, Vector3(1, 0.45, 1))
		FX.box(root, Vector3(1.58 * thickness, 0.2, 1.58 * thickness), Vector3(0, top_y + 0.4, 0), mats["stone_dark"])
		FX.box(root, Vector3(1.7 * thickness, 0.1, 1.7 * thickness), Vector3(0, top_y + 0.55, 0), trim)
	return root

static func block_size(h: float, minimum: float) -> float:
	return max(minimum, h)

static func pillar_base_only(parent: Node, mats: Dictionary) -> void:
	FX.box(parent, Vector3(2.1, 0.4, 2.1), Vector3(0, 0.2, 0), mats["stone_dark"])
	FX.box(parent, Vector3(1.65, 0.35, 1.65), Vector3(0, 0.575, 0), mats["stone"])
	FX.cylinder(parent, 0.52, 0.68, 0.5, Vector3(0, 1.0, 0), mats["stone"], Vector3.ZERO, 10)
	FX.torus(parent, 0.54, 0.7, Vector3(0, 1.24, 0), mats["trim"], Vector3.ZERO, Vector3(1, 0.45, 1))

static func arch(parent: Node, z: float, mats: Dictionary, x_span: float = 9.0, height: float = 7.2, full: bool = true, emblem_mat: Material = null, thickness: float = 1.0, broken_left: bool = false) -> Node3D:
	var root := Node3D.new()
	root.name = "Arch"
	parent.add_child(root)
	pillar(root, Vector3(-x_span, 0, z), height, mats, broken_left, thickness)
	pillar(root, Vector3(x_span, 0, z), height, mats, false, thickness)
	if full:
		var lintel_y: float = height + 0.55
		FX.box(root, Vector3(x_span * 2.0 + 2.4 * thickness, 0.8, 1.25 * thickness), Vector3(0, lintel_y, z), mats["stone"])
		FX.box(root, Vector3(x_span * 2.0 + 1.2 * thickness, 0.3, 1.5 * thickness), Vector3(0, lintel_y + 0.52, z), mats["stone_dark"])
		FX.box(root, Vector3(x_span * 2.0 + 2.7 * thickness, 0.16, 1.42 * thickness), Vector3(0, lintel_y - 0.46, z), mats["trim"])
		# stepped crest
		for i in 5:
			var w: float = 2.4 - i * 0.42
			FX.box(root, Vector3(w, 0.22, 0.9), Vector3(0, lintel_y + 0.78 + i * 0.19, z), mats["stone_dark"] if i < 3 else mats["gold"])
		if emblem_mat != null:
			FX.torus(root, 0.62, 0.82, Vector3(0, lintel_y, z + 0.68 * thickness), emblem_mat, Vector3(PI / 2.0, 0, 0))
			FX.sphere(root, 0.34, Vector3(0, lintel_y, z + 0.7 * thickness), emblem_mat, Vector3(1.0, 1.0, 0.35), "Emblem")
			FX.torus(root, 0.2, 0.27, Vector3(0, lintel_y, z + 0.78 * thickness), mats["gold"], Vector3(PI / 2.0, 0, 0))
		# hanging banners at sides
		for sx in [-1.0, 1.0]:
			FX.box(root, Vector3(0.08, 2.1, 0.08), Vector3(sx * x_span * 0.62, lintel_y - 1.65, z + 0.55), mats["gold"])
			FX.box(root, Vector3(0.9, 1.6, 0.05), Vector3(sx * x_span * 0.62 - 0.48, lintel_y - 1.95, z + 0.55), mats["stone_dark"])
			FX.box(root, Vector3(0.9, 0.14, 0.07), Vector3(sx * x_span * 0.62 - 0.48, lintel_y - 1.22, z + 0.55), mats["trim"])
	return root

static func brazier(parent: Node, pos: Vector3, color: Color, mats: Dictionary, height: float = 1.3, with_light: bool = true, flame_scale: float = 0.9, pedestal: bool = true) -> Node3D:
	var root := Node3D.new()
	root.name = "Brazier"
	parent.add_child(root)
	root.position = pos
	if pedestal:
		FX.cylinder(root, 0.42, 0.62, 0.25, Vector3(0, 0.125, 0), mats["stone_dark"], Vector3.ZERO, 8)
		FX.cylinder(root, 0.2, 0.3, height - 0.35, Vector3(0, 0.25 + (height - 0.35) * 0.5, 0), mats["stone"], Vector3.ZERO, 8)
		FX.torus(root, 0.22, 0.32, Vector3(0, height * 0.62, 0), mats["trim"], Vector3.ZERO, Vector3(1, 0.55, 1))
	FX.cylinder(root, 0.62, 0.34, 0.34, Vector3(0, height + 0.02, 0), mats["iron"] if mats.has("iron") else mats["stone_dark"], Vector3.ZERO, 10)
	FX.torus(root, 0.56, 0.7, Vector3(0, height + 0.2, 0), mats["trim"], Vector3.ZERO, Vector3(1, 0.5, 1))
	FX.sphere(root, 0.3, Vector3(0, height + 0.14, 0), FX.glow_mat(color, 2.6), Vector3(1.0, 0.35, 1.0), "Coals")
	FX.make_fire(root, Vector3(0, height + 0.2, 0), flame_scale, color, with_light)
	return root

static func portal_arch(parent: Node, z: float, mats: Dictionary, glow_color: Color, mats_glow: Material = null) -> void:
	arch(parent, z, mats, 8.8, 7.2, true, mats_glow if mats_glow != null else mats["glow"])
	var p: Node3D = FX.portal(parent, Vector3(0, 0.9, z), glow_color, 2.9)
	p.scale = Vector3(1.0, 1.15, 1.0)
	var li := FX.FlickerLight.new(Vector3(0, 2.8, z), glow_color, 2.2, 14.0)
	parent.add_child(li)

# ---------------------------------------------------------------- nature / village props

static func boulder(parent: Node, pos: Vector3, rng: RandomNumberGenerator, theme: Dictionary, scale: float = 1.0, snow_scale: float = 0.4, mat: Material = null) -> MeshInstance3D:
	var r: float = rng.randf_range(0.8, 1.7) * scale
	var h: float = rng.randf_range(0.7, 1.5) * scale
	return add_rock(parent, pos, r, h, rng, theme, snow_scale, mat)

static func palm(parent: Node, pos: Vector3, rng: RandomNumberGenerator, height: float = 6.6) -> Node3D:
	var root := Node3D.new()
	root.name = "Palm"
	parent.add_child(root)
	root.position = pos
	var trunk_mat := FX.mat(Color(0.25, 0.17, 0.11), 0.92)
	var trunk_light := FX.mat(Color(0.36, 0.26, 0.16), 0.9)
	var leaf_mat := FX.mat(Color(0.10, 0.24, 0.10), 0.82)
	var leaf_dark := FX.mat(Color(0.05, 0.14, 0.07), 0.86)
	var lean_x: float = rng.randf_range(-0.22, 0.22)
	var lean_z: float = rng.randf_range(-0.12, 0.12)
	var segs: int = 5
	var seg_h: float = height / float(segs)
	var prev_p := Vector3.ZERO
	for i in segs:
		var t1: float = float(i + 1) / float(segs)
		var next_p := Vector3(lean_x * t1 * t1 * 1.8, seg_h * float(i + 1), lean_z * t1 * t1 * 1.8)
		FX.cylinder_between(root, prev_p, next_p, 0.17 - 0.015 * i, trunk_mat if i % 2 == 0 else trunk_light, 7)
		prev_p = next_p
	var p: Vector3 = prev_p
	var crown := Node3D.new()
	root.add_child(crown)
	crown.position = p
	FX.sphere(crown, 0.3, Vector3.ZERO, leaf_dark, Vector3(1, 0.8, 1))
	for i in 8:
		var yaw: float = TAU * float(i) / 8.0 + rng.randf_range(-0.2, 0.2)
		var pivot := Node3D.new()
		crown.add_child(pivot)
		pivot.rotation = Vector3(rng.randf_range(-0.55, -0.15), yaw, 0)
		var l1: MeshInstance3D = FX.box(pivot, Vector3(0.52, 0.035, 1.9), Vector3(0, 0, -0.95), leaf_mat if i % 2 == 0 else leaf_dark, Vector3.ZERO)
		var p2 := Node3D.new()
		p2.position = Vector3(0, 0, -1.9)
		pivot.add_child(p2)
		p2.rotation.x = rng.randf_range(0.25, 0.6)
		FX.box(p2, Vector3(0.4, 0.03, 1.7), Vector3(0, 0, -0.85), leaf_mat if i % 2 == 0 else leaf_dark)
	return root

static func pine(parent: Node, pos: Vector3, rng: RandomNumberGenerator, scale: float = 1.0, snow: float = 0.0) -> Node3D:
	var root := Node3D.new()
	root.name = "Pine"
	parent.add_child(root)
	root.position = pos
	var h: float = rng.randf_range(5.5, 8.5) * scale
	var trunk_mat := FX.mat(Color(0.20, 0.15, 0.11), 0.92)
	var needle_a := FX.mat(Color(0.08, 0.20, 0.13), 0.9)
	var needle_b := FX.mat(Color(0.12, 0.27, 0.18), 0.88)
	var snow_mat := FX.mat(Color(0.86, 0.91, 0.98), 0.72, 0.0, Color(0.6, 0.7, 0.9), 0.08)
	FX.cylinder(root, 0.12 * scale, 0.22 * scale, h * 0.55, Vector3(0, h * 0.27, 0), trunk_mat, Vector3.ZERO, 7)
	var tiers: int = 4
	for i in tiers:
		var t: float = float(i) / float(tiers)
		var rad: float = (1.65 - t * 1.05) * scale
		var ch: float = (2.5 - t * 0.55) * scale
		var cy: float = h * (0.35 + t * 0.16) + ch * 0.4
		FX.cone(root, rad, ch, Vector3(0, cy, 0), needle_a if i % 2 == 0 else needle_b, Vector3.ZERO, 8)
		if snow > 0.0 and i >= 1:
			FX.cone(root, rad * 0.62, ch * 0.5, Vector3(0, cy + ch * 0.24, 0), snow_mat, Vector3.ZERO, 8)
	return root

static func hut(parent: Node, pos: Vector3, scale: float, rng: RandomNumberGenerator, burning: bool = true, big_fire: bool = true) -> Node3D:
	var root := Node3D.new()
	root.name = "Hut"
	parent.add_child(root)
	root.position = pos
	root.rotation.y = rng.randf_range(-0.25, 0.25)
	root.scale = Vector3.ONE * scale
	var wall := FX.mat(Color(0.33, 0.24, 0.16), 0.95)
	var wall_dark := FX.mat(Color(0.19, 0.13, 0.09), 0.95)
	var roof := FX.mat(Color(0.36, 0.26, 0.12), 0.96)
	var roof_dark := FX.mat(Color(0.20, 0.14, 0.07), 0.97)
	var wood := FX.mat(Color(0.16, 0.10, 0.06), 0.92)
	# raised floor + walls
	FX.box(root, Vector3(4.0, 0.35, 3.6), Vector3(0, 0.17, 0), wall_dark)
	FX.box(root, Vector3(3.4, 2.1, 3.0), Vector3(0, 1.35, 0), wall)
	FX.box(root, Vector3(3.5, 0.25, 3.1), Vector3(0, 2.45, 0), wood)
	# door
	FX.box(root, Vector3(0.95, 1.65, 0.12), Vector3(0, 1.15, 1.52), FX.mat(Color(0.05, 0.035, 0.025), 1.0))
	# corner posts
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			FX.cylinder(root, 0.13, 0.15, 2.7, Vector3(sx * 1.8, 1.35, sz * 1.6), wood, Vector3.ZERO, 6)
	# thatched roof: layered cones
	FX.cone(root, 3.05, 2.1, Vector3(0, 3.55, 0), roof, Vector3.ZERO, 10)
	FX.cone(root, 2.35, 1.5, Vector3(0, 4.1, 0), roof_dark, Vector3.ZERO, 10)
	FX.cone(root, 1.45, 1.1, Vector3(0, 4.65, 0), roof, Vector3.ZERO, 10)
	FX.sphere(root, 0.18, Vector3(0, 5.24, 0), FX.mat(Color(0.55, 0.4, 0.18), 0.5, 0.7), Vector3.ONE, "Finial")
	# roof beams sticking out
	for i in 6:
		var a: float = TAU * float(i) / 6.0
		FX.cylinder_between(root, Vector3(cos(a) * 2.3, 2.9, sin(a) * 2.3), Vector3(cos(a) * 3.5, 2.3, sin(a) * 3.5), 0.055, wood, 5)
	# fallen charred beams
	FX.box(root, Vector3(0.24, 0.22, 3.2), Vector3(2.4, 0.2, 0.9), wood, Vector3(0.15, 0.55, 0.0))
	FX.box(root, Vector3(0.22, 0.2, 2.7), Vector3(-2.2, 0.22, 1.3), wood, Vector3(-0.1, -0.7, 0.2))
	if burning:
		FX.make_fire(root, Vector3(0, 3.1, 0.4), 2.2 if big_fire else 1.3, Color(1.0, 0.42, 0.1), big_fire, 3.0 if big_fire else 2.2)
		FX.make_fire(root, Vector3(0.9, 1.7, 1.5), 1.1, Color(1.0, 0.45, 0.12), false)
		FX.make_smoke(root, Vector3(0, 4.6, 0), 1.7)
		FX.make_smoke(root, Vector3(0.6, 4.0, 0.3), 1.2)
	return root

static func memorial(parent: Node, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "IntroMemorial"
	parent.add_child(root)
	root.position = pos
	var gold := FX.mat(Color(1.0, 0.72, 0.32), 0.4, 0.0, Color(1.0, 0.62, 0.25), 1.4, true, 0.55, true)
	var gold_soft := FX.mat(Color(1.0, 0.8, 0.45), 0.4, 0.0, Color(1.0, 0.68, 0.3), 0.9, true, 0.38, true)
	# Tamilan's wife — tall, saree silhouette, hands joined
	var wife := Node3D.new()
	root.add_child(wife)
	wife.position = Vector3(0.22, 0, 0)
	FX.cone(wife, 0.46, 1.35, Vector3(0, 0.675, 0), gold_soft, Vector3.ZERO, 10)
	FX.capsule(wife, 0.22, 0.85, Vector3(0, 1.35, 0), gold_soft)
	FX.sphere(wife, 0.22, Vector3(0, 1.9, 0), gold_soft, Vector3(0.92, 1.1, 0.9))
	FX.box(wife, Vector3(0.08, 0.45, 0.12), Vector3(0, 1.25, -0.2), gold, Vector3(-0.4, 0, 0.4))
	FX.sphere(wife, 0.3, Vector3(0, 1.98, 0.04), gold, Vector3(1.0, 0.45, 1.0))
	# child holding her hand
	var child := Node3D.new()
	root.add_child(child)
	child.position = Vector3(-0.5, 0, 0.08)
	FX.cone(child, 0.25, 0.72, Vector3(0, 0.36, 0), gold_soft, Vector3.ZERO, 8)
	FX.capsule(child, 0.14, 0.52, Vector3(0, 0.85, 0), gold_soft, Vector3(1.0, 1.0, 0.9))
	FX.sphere(child, 0.16, Vector3(0, 1.21, 0), gold_soft)
	FX.box(child, Vector3(0.07, 0.28, 0.1), Vector3(0.2, 0.82, 0), gold, Vector3(0, 0, -0.8))
	# soft ground ring of remembrance
	var ring_mat: StandardMaterial3D = FX.additive_mat(Color(1.0, 0.65, 0.3), 0.65)
	FX.torus(root, 0.56, 0.62, Vector3(0, 0.05, 0), ring_mat, Vector3.ZERO, Vector3(1.5, 0.5, 1.2))
	FX.make_particles(root, Vector3(0, 0.25, 0), Color(1.0, 0.72, 0.35), {
		"one_shot": false, "amount": 26, "lifetime": 3.2, "shape": "box", "extents": Vector3(0.9, 0.15, 0.6),
		"direction": Vector3.UP, "spread": 22.0, "gravity": Vector3(0.05, 0.75, 0.0), "speed_min": 0.4, "speed_max": 1.3,
		"scale_min": 0.035, "scale_max": 0.09, "damping_min": 0.05, "damping_max": 0.2, "local_coords": false, "auto_free": false
	})
	return root

# ---------------------------------------------------------------- sky / weather decor

static func flags_line(parent: Node, z: float, x_span: float, height: float, mats: Dictionary, sag: float = 1.0) -> void:
	var pole_mat: Material = mats["wood_dark"]
	var left := Vector3(-x_span, 0, z)
	var right := Vector3(x_span, 0, z)
	FX.cylinder(parent, 0.11, 0.16, height + 0.8, Vector3(-x_span, (height + 0.8) * 0.5, z), pole_mat, Vector3.ZERO, 7)
	FX.cylinder(parent, 0.11, 0.16, height + 0.8, Vector3(x_span, (height + 0.8) * 0.5, z), pole_mat, Vector3.ZERO, 7)
	FX.sphere(parent, 0.16, Vector3(-x_span, height + 0.85, z), mats["gold"])
	FX.sphere(parent, 0.16, Vector3(x_span, height + 0.85, z), mats["gold"])
	var n: int = 15
	var colors: Array = [Color(0.16, 0.42, 0.72), Color(0.9, 0.9, 0.88), Color(0.78, 0.18, 0.14), Color(0.16, 0.52, 0.28), Color(0.92, 0.72, 0.22)]
	for line_i in 2:
		var zoff: float = (line_i - 0.5) * 0.35
		var prev := Vector3(-x_span, height, z + zoff)
		for i in range(1, n + 1):
			var t: float = float(i) / float(n)
			var x: float = lerpf(-x_span, x_span, t)
			var y: float = height - sag * sin(t * PI) - 0.25
			var cur := Vector3(x, y, z + zoff)
			cylinder_between(parent, prev, cur, 0.025, mats["rope"], 5)
			if i < n:
				var fm: StandardMaterial3D = FX.mat(colors[(i + line_i * 2) % colors.size()], 0.85)
				fm.cull_mode = BaseMaterial3D.CULL_DISABLED
				FX.box(parent, Vector3(0.55, 0.46, 0.03), Vector3(x, y - 0.25, z + zoff), fm, Vector3(0.0, 0.0, 0.12 * sin(float(i) * 1.7 + line_i)))
			prev = cur

static func waterfall(parent: Node, pos: Vector3, width: float, height: float, rot_y: float, tint: Color = Color(0.65, 0.85, 1.0, 1.0), speed: float = 2.6) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(width, height)
	mesh.orientation = PlaneMesh.FACE_Z
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/fall.gdshader")
	sm.set_shader_parameter("tint", tint)
	sm.set_shader_parameter("speed", speed)
	sm.set_shader_parameter("density", 22.0)
	sm.set_shader_parameter("intensity", 1.15)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = sm
	parent.add_child(mi)
	mi.position = pos
	mi.rotation.y = rot_y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func ice_cluster(parent: Node, pos: Vector3, rng: RandomNumberGenerator, mats: Dictionary, scale: float = 1.0, count: int = 5) -> Node3D:
	var root := Node3D.new()
	root.name = "IceCluster"
	parent.add_child(root)
	root.position = pos
	for i in count:
		var a: float = TAU * float(i) / float(count) + rng.randf_range(-0.4, 0.4)
		var r: float = rng.randf_range(0.0, 0.8) * scale
		var h: float = rng.randf_range(2.0, 5.2) * scale * (1.25 if i == 0 else 0.85)
		var rad: float = rng.randf_range(0.22, 0.5) * scale
		var c := FX.cone(root, rad, h, Vector3(cos(a) * r, h * 0.42, sin(a) * r), mats["ice"] if i % 2 == 0 else mats["ice_deep"], Vector3(rng.randf_range(-0.18, 0.18), rng.randf_range(0, TAU), rng.randf_range(-0.2, 0.2)), 6)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return root

static func dead_tree(parent: Node, pos: Vector3, rng: RandomNumberGenerator, scale: float = 1.0, mat: Material = null) -> Node3D:
	var root := Node3D.new()
	root.name = "DeadTree"
	parent.add_child(root)
	root.position = pos
	if mat == null:
		mat = FX.mat(Color(0.06, 0.05, 0.05), 0.95)
	var h: float = rng.randf_range(4.0, 6.5) * scale
	FX.cylinder(root, 0.12 * scale, 0.34 * scale, h * 0.62, Vector3(0, h * 0.31, 0), mat, Vector3.ZERO, 6)
	for i in 5:
		var a: float = rng.randf_range(0, TAU)
		var y0: float = h * rng.randf_range(0.34, 0.6)
		var start := Vector3(0, y0, 0)
		var mid := Vector3(cos(a) * rng.randf_range(0.8, 1.6) * scale, y0 + rng.randf_range(0.7, 1.5) * scale, sin(a) * rng.randf_range(0.8, 1.6) * scale)
		var end := mid + Vector3(cos(a + rng.randf_range(-0.8, 0.8)) * rng.randf_range(0.5, 1.1) * scale, rng.randf_range(0.4, 1.1) * scale, sin(a + rng.randf_range(-0.8, 0.8)) * rng.randf_range(0.5, 1.1) * scale)
		cylinder_between(root, start, mid, 0.11 * scale, mat, 5)
		cylinder_between(root, mid, end, 0.065 * scale, mat, 5)
	return root

static func aurora_mesh(width: float, base_z: float, base_y: float, curtain_h: float, phase: float, color_a: Color, color_b: Color, alpha_scale: float = 0.24) -> ArrayMesh:
	var cols: int = 56
	var rows: int = 9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grid: Array = []
	for i in cols + 1:
		var u: float = float(i) / float(cols)
		var row: Array = []
		for j in rows + 1:
			var v: float = float(j) / float(rows)
			var y: float = base_y + v * curtain_h + sin(u * TAU * 1.35 + phase) * 6.0 * (0.35 + v)
			var z: float = base_z + sin(u * TAU * 0.85 + phase * 0.7) * 14.0 + v * 6.0
			var x: float = (u - 0.5) * width
			row.append(Vector3(x, y, z))
		grid.append(row)
	for i in cols:
		for j in rows:
			var a: Vector3 = grid[i][j]
			var b: Vector3 = grid[i + 1][j]
			var c: Vector3 = grid[i + 1][j + 1]
			var d: Vector3 = grid[i][j + 1]
			var u0: float = float(i) / float(cols)
			var u1: float = float(i + 1) / float(cols)
			var v0: float = float(j) / float(rows)
			var v1: float = float(j + 1) / float(rows)
			var col00: Color = _aurora_color(u0, v0, phase, color_a, color_b, alpha_scale)
			var col10: Color = _aurora_color(u1, v0, phase, color_a, color_b, alpha_scale)
			var col11: Color = _aurora_color(u1, v1, phase, color_a, color_b, alpha_scale)
			var col01: Color = _aurora_color(u0, v1, phase, color_a, color_b, alpha_scale)
			st.set_color(col00); st.add_vertex(a)
			st.set_color(col10); st.add_vertex(b)
			st.set_color(col11); st.add_vertex(c)
			st.set_color(col00); st.add_vertex(a)
			st.set_color(col11); st.add_vertex(c)
			st.set_color(col01); st.add_vertex(d)
	return st.commit()

static func _aurora_color(u: float, v: float, phase: float, color_a: Color, color_b: Color, alpha_scale: float) -> Color:
	var streak: float = 0.55 + 0.45 * sin(u * 92.0 + phase * 3.0 + sin(v * 5.0 + phase) * 1.6)
	var edge_fade: float = smoothstep(0.0, 0.26, v) * smoothstep(1.0, 0.42, v)
	var side_fade: float = smoothstep(0.0, 0.12, u) * smoothstep(1.0, 0.88, u)
	var a: float = alpha_scale * streak * edge_fade * side_fade
	var c: Color = color_a.lerp(color_b, smoothstep(0.25, 0.9, v))
	return Color(c.r * 1.25, c.g * 1.25, c.b * 1.25, clampf(a, 0.0, 1.0))

static func aurora(parent: Node, layers: int = 3) -> void:
	var mat: StandardMaterial3D = FX.additive_mat(Color.WHITE, 1.0, true)
	for i in layers:
		var mesh: ArrayMesh = aurora_mesh(250.0 - i * 28.0, -135.0 - i * 22.0, 46.0 + i * 7.0, 40.0 + i * 8.0, 0.8 + i * 2.1, Color(0.2, 1.0, 0.72) if i != 1 else Color(0.3, 0.9, 0.85), Color(0.55, 0.3, 1.0) if i != 2 else Color(0.85, 0.35, 0.9), 0.22 - i * 0.04)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
