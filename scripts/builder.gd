class_name B
extends RefCounted
## Hilfsfunktionen zum Bauen aus Primitiven.

static var _cache: Dictionary = {}

static func mat(col: Color, rough := 0.9, emission := 0.0, grain := 0.0, metal := 0.0) -> StandardMaterial3D:
	var key := "%s%s%s%s%s" % [col, rough, emission, grain, metal]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if col.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emission
	if grain > 0.0:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.02
		noise.fractal_octaves = 4
		var tex := NoiseTexture2D.new()
		tex.noise = noise
		tex.seamless = true
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1.0 - grain, 1.0 - grain, 1.0 - grain))
		ramp.set_color(1, Color.WHITE)
		tex.color_ramp = ramp
		m.albedo_texture = tex
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.6, 0.6, 0.6)
	_cache[key] = m
	return m

static func mesh(parent: Node3D, m: Mesh, pos: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = material
	mi.position = pos
	parent.add_child(mi)
	return mi

static func body(parent: Node3D, pos: Vector3, size: Vector3) -> StaticBody3D:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	sb.add_child(cs)
	sb.position = pos
	parent.add_child(sb)
	return sb

## Quader mit abgerundeten Kanten. Wände und Deckenstreifen (bevel = false oder
## sehr groß) bleiben scharf, damit zwischen Teilstücken keine Rillen entstehen.
static func box(parent: Node3D, pos: Vector3, size: Vector3, material: Material, solid := true, bevel := true) -> MeshInstance3D:
	var thin := minf(size.x, minf(size.y, size.z))
	var long := maxf(size.x, maxf(size.y, size.z))
	var m: Mesh
	if bevel and thin >= 0.035 and long <= 2.8:
		m = chamfer(size, minf(0.022, thin * 0.22))
	else:
		var bm := BoxMesh.new()
		bm.size = size
		m = bm
	var mi := mesh(parent, m, pos, material)
	if solid:
		body(mi, Vector3.ZERO, size)
	return mi

static var _chamfers: Dictionary = {}

## Gefaste Box: die Normalen laufen über die Fase weich ineinander, dadurch
## fangen die Kanten Licht wie bei echten Gegenständen.
static func chamfer(size: Vector3, b: float) -> ArrayMesh:
	var key := "%v%f" % [size, b]
	if _chamfers.has(key):
		return _chamfers[key]
	var h := size * 0.5
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	# Für jede der 8 Ecken drei Punkte, je einer auf den drei angrenzenden Flächen.
	var at := {}
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			for sz in [-1, 1]:
				var s := Vector3(sx, sy, sz)
				for axis in 3:
					var p := s * (h - Vector3.ONE * b)
					p[axis] = s[axis] * h[axis]
					var n := Vector3.ZERO
					n[axis] = s[axis]
					at[[Vector3i(sx, sy, sz), axis]] = verts.size()
					verts.append(p)
					norms.append(n)
	var tri := func(i0: int, i1: int, i2: int) -> void:
		var a := verts[i0]
		var out := norms[i0] + norms[i1] + norms[i2]
		# Godot: Vorderseite läuft im Uhrzeigersinn.
		if (verts[i1] - a).cross(verts[i2] - a).dot(out) > 0.0:
			idx.append_array([i0, i2, i1])
		else:
			idx.append_array([i0, i1, i2])
	var quad := func(i0: int, i1: int, i2: int, i3: int) -> void:
		tri.call(i0, i1, i2)
		tri.call(i0, i2, i3)
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		var corner := func(sa: int, su: int, sv: int) -> Vector3i:
			var c := Vector3i.ZERO
			c[axis] = sa
			c[u] = su
			c[v] = sv
			return c
		# Flächen
		for sa in [-1, 1]:
			quad.call(at[[corner.call(sa, -1, -1), axis]], at[[corner.call(sa, 1, -1), axis]],
				at[[corner.call(sa, 1, 1), axis]], at[[corner.call(sa, -1, 1), axis]])
		# Kanten parallel zur Achse
		for su in [-1, 1]:
			for sv in [-1, 1]:
				quad.call(at[[corner.call(-1, su, sv), u]], at[[corner.call(1, su, sv), u]],
					at[[corner.call(1, su, sv), v]], at[[corner.call(-1, su, sv), v]])
	# Ecken
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			for sz in [-1, 1]:
				var c := Vector3i(sx, sy, sz)
				tri.call(at[[c, 0]], at[[c, 1]], at[[c, 2]])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	am.set_meta("is_box", true)
	_chamfers[key] = am
	return am

static func cyl(parent: Node3D, pos: Vector3, r: float, h: float, material: Material, top := -1.0) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r if top < 0.0 else top
	c.height = h
	c.radial_segments = 14
	return mesh(parent, c, pos, material)

static func ball(parent: Node3D, pos: Vector3, r: float, material: Material) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 16
	s.rings = 8
	return mesh(parent, s, pos, material)

static func capsule(parent: Node3D, pos: Vector3, r: float, h: float, material: Material) -> MeshInstance3D:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	return mesh(parent, c, pos, material)

static func text3d(parent: Node3D, pos: Vector3, text: String, size := 48, col := Color.WHITE, yaw := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = col
	l.position = pos
	l.rotation.y = yaw
	l.shaded = true
	parent.add_child(l)
	return l

static func light(parent: Node3D, pos: Vector3, col: Color, energy: float, rng: float, shadow := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = shadow
	parent.add_child(l)
	return l
