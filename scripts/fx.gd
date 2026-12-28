class_name FX
extends RefCounted
## Shared visual-effect helpers and procedural materials.
## Everything here is intentionally self-contained so the game needs no imported 3D assets.

# ---------------------------------------------------------------- materials / meshes

static func mat(color: Color, roughness: float = 0.7, metallic: float = 0.0, emission: Color = Color.BLACK, energy: float = 0.0, unshaded: bool = false, alpha: float = 1.0, additive: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.roughness = roughness
	m.metallic = metallic
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	if alpha < 1.0 or additive:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.disable_receive_shadows = true
	return m

static func additive_mat(color: Color, alpha: float = 1.0, vertex_color: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.vertex_color_use_as_albedo = vertex_color
	m.disable_receive_shadows = true
	return m

static func glow_mat(color: Color, energy: float = 2.0) -> StandardMaterial3D:
	return mat(color, 0.4, 0.0, color, energy, true, 1.0, false)

static func _attach(parent: Node, node: Node3D, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	parent.add_child(node)
	node.position = pos
	node.rotation = rot

static func box(parent: Node, size: Vector3, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO, name: String = "Box") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = material
	_attach(parent, mi, pos, rot)
	return mi

static func sphere(parent: Node, radius: float, pos: Vector3, material: Material, scale: Vector3 = Vector3.ONE, name: String = "Sphere", segments: int = 16) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segments
	mesh.rings = max(6, segments / 2)
	mi.mesh = mesh
	mi.material_override = material
	_attach(parent, mi, pos)
	mi.scale = scale
	return mi

static func capsule(parent: Node, radius: float, height: float, pos: Vector3, material: Material, scale: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO, name: String = "Capsule") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 4
	mi.mesh = mesh
	mi.material_override = material
	_attach(parent, mi, pos, rot)
	mi.scale = scale
	return mi

static func cylinder(parent: Node, top_radius: float, bottom_radius: float, height: float, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO, sides: int = 12, name: String = "Cylinder") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	mi.mesh = mesh
	mi.material_override = material
	_attach(parent, mi, pos, rot)
	return mi

static func cone(parent: Node, radius: float, height: float, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO, sides: int = 8, name: String = "Cone") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	mi.mesh = mesh
	mi.material_override = material
	_attach(parent, mi, pos, rot)
	return mi


static func cylinder_between(parent: Node, a: Vector3, b: Vector3, radius: float, material: Material, sides: int = 8, name: String = "CylBetween") -> MeshInstance3D:
	var delta: Vector3 = b - a
	var h: float = delta.length()
	if h < 0.001:
		return cylinder(parent, radius, radius, 0.001, a, material, Vector3.ZERO, sides, name)
	var mid: Vector3 = (a + b) * 0.5
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = h
	m.radial_segments = sides
	m.rings = 1
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = m
	mi.material_override = material
	parent.add_child(mi)
	mi.position = mid
	var up := Vector3.UP
	var dir := delta / h
	var axis := up.cross(dir)
	if axis.length() < 0.0001:
		if dir.y < 0.0:
			mi.rotation = Vector3(PI, 0.0, 0.0)
		return mi
	axis = axis.normalized()
	var angle: float = acos(clampf(up.dot(dir), -1.0, 1.0))
	mi.basis = Basis(axis, angle)
	return mi

static func torus(parent: Node, inner: float, outer: float, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO, scale: Vector3 = Vector3.ONE, name: String = "Torus") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 40
	mesh.ring_segments = 8
	mi.mesh = mesh
	mi.material_override = material
	_attach(parent, mi, pos, rot)
	mi.scale = scale
	return mi

static func quad(parent: Node, size: Vector2, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO, name: String = "Quad") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	var mesh := QuadMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = material
	_attach(parent, mi, pos, rot)
	return mi

static func label(parent: Node, text: String, pos: Vector3, font_size: int = 48, color: Color = Color.WHITE, rot: Vector3 = Vector3.ZERO, font: Font = null, pixel_size: float = 0.01) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = font_size
	l.modulate = color
	l.pixel_size = pixel_size
	l.outline_size = 0
	l.shaded = false
	l.double_sided = true
	if font != null:
		l.font = font
	parent.add_child(l)
	l.position = pos
	l.rotation = rot
	return l

# ---------------------------------------------------------------- particles

static func _gradient(colors: Array, offsets: Array) -> Gradient:
	var g := Gradient.new()
	g.colors = PackedColorArray(colors)
	g.offsets = PackedFloat32Array(offsets)
	return g

static func _with_alpha(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)

static func particle_quad(color: Color, additive: bool = true) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_color = color
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	q.material = m
	return q

static func make_particles(parent: Node, pos: Vector3, color: Color, opts: Dictionary = {}) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var one_shot: bool = opts.get("one_shot", true)
	var additive: bool = opts.get("additive", true)
	var lifetime: float = opts.get("lifetime", 0.7)
	p.amount = int(opts.get("amount", 24))
	p.lifetime = lifetime
	p.one_shot = one_shot
	p.explosiveness = opts.get("explosiveness", 0.92 if one_shot else 0.0)
	p.randomness = opts.get("randomness", 0.45)
	p.local_coords = opts.get("local_coords", true)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX if opts.get("shape", "sphere") == "box" else CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = opts.get("radius", 0.25)
	p.emission_box_extents = opts.get("extents", Vector3(0.3, 0.3, 0.3))
	p.direction = opts.get("direction", Vector3.UP)
	p.spread = opts.get("spread", 180.0)
	p.gravity = opts.get("gravity", Vector3(0, -9.0, 0))
	p.initial_velocity_min = opts.get("speed_min", 2.5)
	p.initial_velocity_max = opts.get("speed_max", 7.0)
	p.scale_amount_min = opts.get("scale_min", 0.06)
	p.scale_amount_max = opts.get("scale_max", 0.14)
	p.damping_min = opts.get("damping_min", 0.6)
	p.damping_max = opts.get("damping_max", 2.4)
	p.angular_velocity_min = opts.get("angular_min", -90.0)
	p.angular_velocity_max = opts.get("angular_max", 90.0)
	p.angle_min = 0.0
	p.angle_max = 360.0
	var c_end: Color = opts.get("color_end", _with_alpha(color, 0.0))
	if opts.has("ramp"):
		p.color_ramp = opts["ramp"]
	else:
		if one_shot:
			p.color = Color.WHITE
			p.color_ramp = _gradient([color, color, c_end], [0.0, 0.55, 1.0])
		else:
			p.color = Color.WHITE
			p.color_ramp = _gradient([_with_alpha(color, 0.0), color, color, c_end], [0.0, 0.18, 0.72, 1.0])
	var q := particle_quad(Color.WHITE, additive)
	if opts.has("stretch"):
		q.size = opts["stretch"]
	p.mesh = q
	parent.add_child(p)
	p.position = pos
	p.emitting = true
	if one_shot and opts.get("auto_free", true):
		var life: float = lifetime / max(0.05, p.explosiveness) + 0.2
		var tmr := Timer.new()
		tmr.wait_time = maxf(0.05, life)
		tmr.one_shot = true
		tmr.process_mode = Node.PROCESS_MODE_PAUSABLE
		p.add_child(tmr)
		tmr.timeout.connect(func():
			if is_instance_valid(p):
				p.queue_free()
		)
		if p.is_inside_tree():
			tmr.start()
		else:
			tmr.autostart = true
	return p

static func burst(parent: Node, pos: Vector3, color: Color, opts: Dictionary = {}) -> CPUParticles3D:
	var o := opts.duplicate()
	o["one_shot"] = true
	if not o.has("amount"):
		o["amount"] = 22
	return make_particles(parent, pos, color, o)

static func fire_gradient(core: Color = Color(1.0, 0.62, 0.18), mid: Color = Color(1.0, 0.3, 0.05), tail: Color = Color(0.35, 0.05, 0.01)) -> Gradient:
	return _gradient([_with_alpha(core, 1.0), _with_alpha(mid, 0.9), _with_alpha(tail, 0.0)], [0.0, 0.45, 1.0])

static func make_fire(parent: Node, pos: Vector3, scale: float = 1.0, color: Color = Color(1.0, 0.45, 0.1), with_light: bool = true, light_energy: float = 2.4) -> Node3D:
	var root := Node3D.new()
	root.name = "Fire"
	parent.add_child(root)
	root.position = pos
	# flame body
	var core := fire_gradient(Color(1.0, 0.8, 0.32), Color(1.0, 0.38, 0.06), Color(0.3, 0.04, 0.01))
	make_particles(root, Vector3(0, 0.25 * scale, 0), color, {
		"one_shot": false, "amount": 22, "lifetime": 0.75, "shape": "box",
		"extents": Vector3(0.26 * scale, 0.06, 0.26 * scale), "direction": Vector3.UP,
		"spread": 18.0, "gravity": Vector3(0, 1.8, 0), "speed_min": 1.1 * scale, "speed_max": 2.6 * scale,
		"scale_min": 0.36 * scale, "scale_max": 0.68 * scale, "damping_min": 0.2, "damping_max": 0.6,
		"angular_min": -30.0, "angular_max": 30.0, "ramp": core, "local_coords": false, "auto_free": false
	})
	# embers
	make_particles(root, Vector3(0, 0.4 * scale, 0), Color(1.0, 0.55, 0.15), {
		"one_shot": false, "amount": 8, "lifetime": 2.2, "shape": "sphere", "radius": 0.25 * scale,
		"direction": Vector3.UP, "spread": 35.0, "gravity": Vector3(0.4, 0.8, -0.3), "speed_min": 0.8, "speed_max": 2.2,
		"scale_min": 0.025, "scale_max": 0.07, "damping_min": 0.0, "damping_max": 0.3, "local_coords": false, "auto_free": false
	})
	if with_light:
		var li := FlickerLight.new(pos + Vector3(0, 0.9 * scale, 0), Color(1.0, 0.52, 0.22), light_energy * scale, 9.0 * max(0.7, scale))
		root.add_child(li)
	return root

static func make_smoke(parent: Node, pos: Vector3, scale: float = 1.0, color: Color = Color(0.16, 0.13, 0.13)) -> CPUParticles3D:
	var ramp := _gradient([_with_alpha(color, 0.0), _with_alpha(color, 0.55), _with_alpha(color, 0.35), _with_alpha(color, 0.0)], [0.0, 0.15, 0.65, 1.0])
	return make_particles(parent, pos, Color.WHITE, {
		"one_shot": false, "amount": 16, "lifetime": 4.5, "shape": "box", "extents": Vector3(0.3 * scale, 0.1, 0.3 * scale),
		"direction": Vector3.UP, "spread": 14.0, "gravity": Vector3(0.6, 1.1, -0.45), "speed_min": 1.2 * scale, "speed_max": 2.4 * scale,
		"scale_min": 0.7 * scale, "scale_max": 1.4 * scale, "damping_min": 0.1, "damping_max": 0.4,
		"angular_min": -35.0, "angular_max": 35.0, "additive": false, "ramp": ramp, "local_coords": false, "auto_free": false
	})

static func ambient(parent: Node, pos: Vector3, color: Color, extents: Vector3, amount: int, lifetime: float, opts: Dictionary = {}) -> CPUParticles3D:
	var o := opts.duplicate()
	o["one_shot"] = false
	o["auto_free"] = false
	o["amount"] = amount
	o["lifetime"] = lifetime
	o["shape"] = "box"
	o["extents"] = extents
	if not o.has("additive"):
		o["additive"] = true
	var c_end: Color = o.get("color_end", _with_alpha(color, 0.0))
	if not o.has("ramp"):
		o["ramp"] = _gradient([_with_alpha(color, 0.0), color, color, c_end], [0.0, 0.16, 0.76, 1.0])
	return make_particles(parent, pos, color, o)

# ---------------------------------------------------------------- one-shot effects

static func ring(parent: Node, pos: Vector3, color: Color, start_radius: float = 0.5, end_radius: float = 6.0, duration: float = 0.5, alpha: float = 1.4, thickness: float = 0.16, vertical: bool = false, delay: float = 0.0, rot_y: float = 0.0) -> RingFX:
	var r := RingFX.new()
	r.color = color
	r.start_radius = start_radius
	r.end_radius = end_radius
	r.duration = duration
	r.alpha = alpha
	r.thickness = thickness
	r.delay = delay
	r.vertical = vertical
	r.rot_y = rot_y
	parent.add_child(r)
	if not r.top_level:
		r.position = pos
	else:
		r.global_position = pos
	return r

static func pillar(parent: Node, pos: Vector3, color: Color, radius: float = 0.7, height: float = 5.0, duration: float = 0.6, delay: float = 0.0, alpha: float = 0.85) -> PillarFX:
	var p := PillarFX.new()
	p.color = color
	p.radius = radius
	p.height = height
	p.duration = duration
	p.delay = delay
	p.alpha = alpha
	parent.add_child(p)
	p.position = pos
	return p

static func spikes(parent: Node, center: Vector3, kind: String = "earth", count: int = 9, min_r: float = 1.6, max_r: float = 5.0, seed: int = 4242) -> SpikeBurst:
	var s := SpikeBurst.new()
	s.kind = kind
	s.count = count
	s.min_r = min_r
	s.max_r = max_r
	s.rng_seed = seed
	parent.add_child(s)
	s.position = center
	return s

static func barrier(parent: Node, pos: Vector3, color: Color, width: float = 18.0, height: float = 7.0, intensity: float = 1.8) -> BarrierFX:
	var b := BarrierFX.new()
	b.width = width
	b.height = height
	b.color = color
	b.intensity = intensity
	parent.add_child(b)
	b.position = pos
	return b

static func portal(parent: Node, pos: Vector3, color: Color, radius: float = 1.8, duration: float = 0.0) -> Node3D:
	var root := Node3D.new()
	root.name = "Portal"
	parent.add_child(root)
	root.position = pos
	var m_ring := additive_mat(color, 1.2)
	torus(root, 0.9, 1.0, Vector3(0, 1.2, 0), m_ring, Vector3(PI / 2.0, 0, 0), Vector3(radius, radius, radius))
	torus(root, 0.82, 0.86, Vector3(0, 1.2, 0), m_ring, Vector3(PI / 2.0, 0, 0), Vector3(radius * 0.82, radius * 0.82, radius * 0.82))
	var disc := quad(root, Vector2(radius * 1.7, radius * 1.7), Vector3(0, 1.2, 0), additive_mat(color, 0.28), Vector3(0, 0, 0))
	disc.name = "PortalDisc"
	burst(root, Vector3(0, 0.2, 0), color, {"amount": 24, "speed_min": 1.0, "speed_max": 4.5, "scale_min": 0.05, "scale_max": 0.16, "lifetime": 1.0})
	if duration > 0.0:
		var tmr := Timer.new()
		tmr.wait_time = maxf(0.05, duration)
		tmr.one_shot = true
		root.add_child(tmr)
		tmr.timeout.connect(func():
			if is_instance_valid(root):
				root.queue_free()
		)
		if root.is_inside_tree():
			tmr.start()
		else:
			tmr.autostart = true
	return root

static func delayed_blast(parent: Node, game, pos: Vector3, radius: float, delay: float, damage: float, color: Color, owner_enemy: bool = true, knockback: float = 6.0, sfx_name: String = "explosion") -> DelayedBlast:
	var b := DelayedBlast.new()
	b.game = game
	b.radius = radius
	b.delay = delay
	b.damage = damage
	b.color = color
	b.owner_enemy = owner_enemy
	b.knockback = knockback
	b.sfx_name = sfx_name
	parent.add_child(b)
	b.position = pos
	return b

static func dissolve_node(node: Node, duration: float = 0.5) -> void:
	if not is_instance_valid(node):
		return
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector3(1.3, 0.01, 1.3), duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(node.queue_free)

# ---------------------------------------------------------------- inner effect classes

class FlickerLight extends OmniLight3D:
	var phase: float = 0.0
	var base_energy: float = 2.0

	func _init(pos: Vector3 = Vector3.ZERO, color: Color = Color(1.0, 0.5, 0.2), energy: float = 2.4, light_range: float = 9.0) -> void:
		position = pos
		light_color = color
		light_energy = energy
		base_energy = energy
		omni_range = light_range
		shadow_enabled = false
		phase = randf() * 20.0

	func _process(delta: float) -> void:
		phase += delta * 9.0
		light_energy = base_energy * (0.82 + 0.18 * sin(phase) + 0.08 * sin(phase * 2.7 + 1.3))


class RingFX extends Node3D:
	var color: Color = Color(1, 0.6, 0.2)
	var start_radius: float = 0.5
	var end_radius: float = 6.0
	var duration: float = 0.5
	var alpha: float = 1.2
	var thickness: float = 0.16
	var vertical: bool = false
	var delay: float = 0.0
	var rot_y: float = 0.0
	var t: float = 0.0
	var mi: MeshInstance3D
	var m: StandardMaterial3D

	func _ready() -> void:
		top_level = true
		global_rotation = Vector3(PI / 2.0 if vertical else 0.0, rot_y, 0.0)
		var mesh := TorusMesh.new()
		mesh.inner_radius = 0.94
		mesh.outer_radius = 1.0
		mesh.rings = 48
		mesh.ring_segments = 8
		m = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(color.r, color.g, color.b, 0.0)
		m.disable_receive_shadows = true
		mi = MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		scale = Vector3(start_radius, 1.0, start_radius)

	func _process(delta: float) -> void:
		if delay > 0.0:
			delay -= delta
			return
		t += delta
		var p: float = clampf(t / max(0.01, duration), 0.0, 1.0)
		var e: float = 1.0 - pow(1.0 - p, 2.6)
		var s: float = lerpf(start_radius, end_radius, e)
		scale = Vector3(s, 1.0, s)
		m.albedo_color = Color(color.r, color.g, color.b, alpha * pow(1.0 - p, 1.35))
		if p >= 1.0:
			queue_free()


class PillarFX extends Node3D:
	var color: Color = Color(1, 0.5, 0.1)
	var radius: float = 0.7
	var height: float = 5.0
	var duration: float = 0.6
	var delay: float = 0.0
	var alpha: float = 0.85
	var t: float = 0.0
	var mi: MeshInstance3D
	var m: StandardMaterial3D

	func _ready() -> void:
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.3
		mesh.bottom_radius = 1.0
		mesh.height = 2.0
		mesh.radial_segments = 12
		mesh.rings = 1
		mesh.cap_top = false
		mesh.cap_bottom = false
		m = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(color.r, color.g, color.b, 0.0)
		m.disable_receive_shadows = true
		mi = MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(0, 0.02, 0)
		add_child(mi)
		scale = Vector3(0.1, 0.05, 0.1)

	func _process(delta: float) -> void:
		if delay > 0.0:
			delay -= delta
			return
		t += delta
		var p: float = clampf(t / max(0.01, duration), 0.0, 1.0)
		var grow: float = 1.0 - pow(1.0 - min(1.0, p * 3.5), 3.0)
		var widen: float = 1.0 + p * 0.45
		scale = Vector3(radius * widen, max(0.05, (height * 0.5) * grow), radius * widen)
		m.albedo_color = Color(color.r, color.g, color.b, alpha * pow(1.0 - p, 1.2))
		if p >= 1.0:
			queue_free()


class SpikeBurst extends Node3D:
	var kind: String = "earth"
	var count: int = 8
	var min_r: float = 1.6
	var max_r: float = 5.0
	var rng_seed: int = 4242
	var entries: Array = []
	var t: float = 0.0
	var finished: bool = false

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = rng_seed
		var mat_spike: StandardMaterial3D
		var mesh: Mesh
		if kind == "ice":
			mat_spike = StandardMaterial3D.new()
			mat_spike.albedo_color = Color(0.55, 0.85, 1.0, 0.82)
			mat_spike.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat_spike.roughness = 0.1
			mat_spike.metallic = 0.25
			mat_spike.emission_enabled = true
			mat_spike.emission = Color(0.35, 0.75, 1.0)
			mat_spike.emission_energy_multiplier = 1.4
			var cm := CylinderMesh.new()
			cm.top_radius = 0.0
			cm.bottom_radius = 0.26
			cm.height = 2.0
			cm.radial_segments = 6
			cm.rings = 1
			mesh = cm
		else:
			mat_spike = StandardMaterial3D.new()
			mat_spike.albedo_color = Color(0.34, 0.25, 0.18)
			mat_spike.roughness = 0.92
			mat_spike.metallic = 0.05
			var cm2 := CylinderMesh.new()
			cm2.top_radius = 0.03
			cm2.bottom_radius = 0.4
			cm2.height = 2.0
			cm2.radial_segments = 5
			cm2.rings = 1
			mesh = cm2
		for i in count:
			var ang: float = TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / float(count)
			var r: float = rng.randf_range(min_r, max_r)
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = mat_spike
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			add_child(mi)
			mi.position = Vector3(cos(ang) * r, 0.0, sin(ang) * r)
			mi.rotation = Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(0.0, TAU), rng.randf_range(-0.4, 0.4))
			mi.scale = Vector3(0.01, 0.01, 0.01)
			entries.append({"mi": mi, "delay": rng.randf_range(0.0, 0.14), "h": rng.randf_range(0.7, 1.5), "w": rng.randf_range(0.75, 1.45)})

	func _process(delta: float) -> void:
		t += delta
		var all_done := true
		for e in entries:
			var local_t: float = t - float(e["delay"])
			var mi: MeshInstance3D = e["mi"]
			if local_t < 0.0:
				all_done = false
				continue
			var rise_p: float = clampf(local_t / 0.16, 0.0, 1.0)
			var rise: float = 1.0 - pow(1.0 - rise_p, 3.0)
			var sink_p: float = clampf((local_t - 0.62) / 0.35, 0.0, 1.0)
			var alive_scale: float = rise * (1.0 - sink_p)
			if alive_scale > 0.005:
				all_done = false
			mi.scale = Vector3(float(e["w"]) * max(0.01, rise), max(0.01, float(e["h"]) * alive_scale), float(e["w"]) * max(0.01, rise))
			mi.position.y = -1.0 + 1.0 * float(e["h"]) * alive_scale
		if all_done and t > 0.3 and not finished:
			finished = true
			queue_free()


class BarrierFX extends Node3D:
	var width: float = 18.0
	var height: float = 7.0
	var color: Color = Color(1.0, 0.6, 0.2)
	var intensity: float = 1.8
	var shader_mat: ShaderMaterial
	var mi: MeshInstance3D
	var dissolving: bool = false
	var life: float = 0.0

	func _ready() -> void:
		var mesh := PlaneMesh.new()
		mesh.size = Vector2(width, height)
		mesh.orientation = PlaneMesh.FACE_Z
		mesh.subdivide_width = 8
		mesh.subdivide_depth = 4
		shader_mat = ShaderMaterial.new()
		shader_mat.shader = load("res://shaders/barrier.gdshader")
		shader_mat.set_shader_parameter("tint", color)
		shader_mat.set_shader_parameter("intensity", intensity)
		shader_mat.set_shader_parameter("dissolve", 0.0)
		mi = MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = shader_mat
		mi.position.y = height * 0.5
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		# glowing threshold strip
		var strip := FX.box(self, Vector3(width, 0.08, 0.16), Vector3(0, 0.05, 0), FX.additive_mat(color, 0.9))
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	func _process(delta: float) -> void:
		if dissolving:
			return
		life += delta
		if shader_mat != null:
			shader_mat.set_shader_parameter("intensity", intensity * (0.86 + 0.14 * sin(life * 3.2)))

	func dissolve(fx_parent: Node, duration: float = 0.7) -> void:
		if dissolving:
			return
		dissolving = true
		FX.burst(fx_parent, global_position + Vector3(0, height * 0.45, 0), color, {"amount": 46, "speed_min": 2.0, "speed_max": 9.0, "scale_min": 0.06, "scale_max": 0.2, "lifetime": 1.1, "extents": Vector3(width * 0.35, height * 0.3, 0.2)})
		var tw := create_tween()
		tw.tween_method(func(v: float): shader_mat.set_shader_parameter("dissolve", v), 0.0, 1.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(queue_free)


class BladeTrail extends MeshInstance3D:
	var base_color: Color = Color(1.0, 0.85, 0.55)
	var max_age: float = 0.22
	var points: Array = []
	var im: ImmediateMesh
	var trail_mat: StandardMaterial3D
	var strength_mult: float = 1.0

	func _ready() -> void:
		top_level = true
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		im = ImmediateMesh.new()
		mesh = im
		trail_mat = StandardMaterial3D.new()
		trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		trail_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		trail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		trail_mat.vertex_color_use_as_albedo = true
		trail_mat.disable_receive_shadows = true
		material_override = trail_mat
		global_transform = Transform3D.IDENTITY

	func push(tip: Vector3, base: Vector3, strength: float = 1.0) -> void:
		points.append({"tip": tip, "base": base, "age": 0.0, "s": strength * strength_mult})
		if points.size() > 22:
			points.pop_front()

	func _process(delta: float) -> void:
		for p in points:
			p["age"] = float(p["age"]) + delta
		while points.size() > 0 and float(points[0]["age"]) > max_age:
			points.pop_front()
		im.clear_surfaces()
		if points.size() < 2:
			return
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, trail_mat)
		for p in points:
			var f: float = clampf(1.0 - float(p["age"]) / max_age, 0.0, 1.0)
			var a: float = pow(f, 1.6) * float(p["s"])
			var c := Color(base_color.r * (0.6 + f * 1.6), base_color.g * (0.6 + f * 1.6), base_color.b * (0.6 + f * 1.6), clampf(a, 0.0, 1.0))
			im.surface_set_color(c)
			im.surface_add_vertex(p["base"] + (p["base"] - p["tip"]).normalized() * 0.18)
			im.surface_set_color(c)
			im.surface_add_vertex(p["tip"])
		im.surface_end()


class DelayedBlast extends Node3D:
	var game
	var radius: float = 3.0
	var delay: float = 1.0
	var damage: float = 15.0
	var color: Color = Color(1.0, 0.4, 0.15)
	var owner_enemy: bool = true
	var knockback: float = 6.0
	var sfx_name: String = "explosion"
	var t: float = 0.0
	var exploded: bool = false
	var fill_mi: MeshInstance3D
	var fill_mat: StandardMaterial3D
	var border_mi: MeshInstance3D
	var border_mat: StandardMaterial3D
	var shrink_mi: MeshInstance3D
	var shrink_mat: StandardMaterial3D

	func _ready() -> void:
		var cm := CylinderMesh.new()
		cm.top_radius = 1.0
		cm.bottom_radius = 1.0
		cm.height = 0.03
		cm.radial_segments = 40
		cm.rings = 1
		fill_mat = StandardMaterial3D.new()
		fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fill_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fill_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		fill_mat.albedo_color = Color(color.r, color.g, color.b, 0.12)
		fill_mat.disable_receive_shadows = true
		fill_mi = MeshInstance3D.new()
		fill_mi.mesh = cm
		fill_mi.material_override = fill_mat
		fill_mi.scale = Vector3(radius, 1.0, radius)
		fill_mi.position.y = 0.07
		fill_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fill_mi)

		var tm := TorusMesh.new()
		tm.inner_radius = 0.955
		tm.outer_radius = 1.0
		tm.rings = 48
		tm.ring_segments = 8
		border_mat = StandardMaterial3D.new()
		border_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		border_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		border_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		border_mat.albedo_color = Color(color.r, color.g, color.b, 0.85)
		border_mi = MeshInstance3D.new()
		border_mi.mesh = tm
		border_mi.material_override = border_mat
		border_mi.scale = Vector3(radius, 1.0, radius)
		border_mi.position.y = 0.1
		border_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(border_mi)

		shrink_mat = border_mat.duplicate()
		shrink_mat.albedo_color = Color(1.0, 0.95, 0.85, 0.95)
		shrink_mi = MeshInstance3D.new()
		shrink_mi.mesh = tm
		shrink_mi.material_override = shrink_mat
		shrink_mi.scale = Vector3(radius, 1.0, radius)
		shrink_mi.position.y = 0.12
		shrink_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shrink_mi)

	func _process(delta: float) -> void:
		if exploded:
			return
		if game != null and game.has_method("is_play_active") and not game.is_play_active():
			queue_free()
			return
		t += delta
		var p: float = clampf(t / max(0.01, delay), 0.0, 1.0)
		var pulse: float = 0.65 + 0.35 * sin(t * 18.0)
		fill_mat.albedo_color = Color(color.r, color.g, color.b, 0.10 + 0.13 * p + 0.04 * pulse)
		border_mat.albedo_color = Color(color.r, color.g, color.b, 0.65 + 0.3 * pulse)
		var s: float = radius * lerpf(1.0, 0.04, p)
		shrink_mi.scale = Vector3(s, 1.0, s)
		shrink_mat.albedo_color = Color(1.0, 0.92, 0.8, 0.55 + 0.4 * pulse)
		if t >= delay:
			_explode()

	func _explode() -> void:
		exploded = true
		var parent := get_parent()
		if parent != null:
			FX.ring(parent, global_position, color, radius * 0.25, radius * 1.35, 0.5, 1.7, 0.2)
			FX.ring(parent, global_position, Color(1.0, 0.95, 0.85), radius * 0.15, radius * 0.95, 0.35, 1.2, 0.12)
			FX.burst(parent, global_position + Vector3(0, 0.4, 0), color, {
				"amount": 36, "speed_min": 3.0, "speed_max": max(8.0, radius * 4.0), "scale_min": 0.08, "scale_max": 0.22,
				"lifetime": 0.8, "gravity": Vector3(0, -7.0, 0), "extents": Vector3(radius * 0.35, 0.25, radius * 0.35), "color_end": Color(color.r, color.g * 0.4, color.b * 0.3, 0.0)
			})
			FX.pillar(parent, global_position, color, radius * 0.35, radius * 1.4, 0.45, 0.0, 0.65)
			FX.pillar(parent, global_position + Vector3(radius * 0.25, 0, radius * 0.1), Color(1.0, 0.9, 0.75), radius * 0.15, radius * 1.0, 0.35, 0.03, 0.55)
		if owner_enemy and game != null:
			game.play_sfx(sfx_name, -2.0)
			var hero_pos: Vector3 = game.get_hero_position()
			var d: float = Vector2(hero_pos.x - global_position.x, hero_pos.z - global_position.z).length()
			if d <= radius + 0.35 and game.has_method("damage_hero"):
				game.damage_hero(damage, global_position, knockback, "boss_aoe")
				game.add_shake(clampf(0.25 + radius * 0.035, 0.25, 0.7))
			elif d < radius + 5.0:
				game.add_shake(0.12)
		fill_mi.visible = false
		border_mi.visible = false
		shrink_mi.visible = false
		var tree = get_tree()
		if tree != null:
			tree.create_timer(0.1, false).timeout.connect(queue_free)
		else:
			queue_free()
