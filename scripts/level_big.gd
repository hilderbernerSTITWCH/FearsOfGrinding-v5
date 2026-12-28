extends "res://scripts/level.gd"
## Gemeinsame Bausteine der großen, ebenerdigen Karten (Supermarkt und Schule).

const H := 3.2
var npcs: Array = []

func _solid(pos: Vector3, size: Vector3, m: Material) -> MeshInstance3D:
	var mi := B.box(self, pos, size, m)
	if pos.y - size.y * 0.5 < 1.0:
		obstacles.append(Rect2(pos.x - size.x * 0.5, pos.z - size.z * 0.5, size.x, size.z))
	return mi

func _box_shell(floor_mat: Material, wall_mat: Material, ceil_mat: Material, front: Array, back: Array, left: Array, right: Array) -> void:
	B.box(self, Vector3(0, -0.1, 0), Vector3(half.x * 2.0, 0.2, half.y * 2.0), floor_mat)
	B.box(self, Vector3(0, H + 0.1, 0), Vector3(half.x * 2.0, 0.2, half.y * 2.0), ceil_mat)
	_wall(true, half.y + 0.1, -half.x - 0.2, half.x + 0.2, 0.0, H, front, wall_mat)
	_wall(true, -half.y - 0.1, -half.x - 0.2, half.x + 0.2, 0.0, H, back, wall_mat)
	_wall(false, -half.x - 0.1, -half.y, half.y, 0.0, H, left, wall_mat)
	_wall(false, half.x + 0.1, -half.y, half.y, 0.0, H, right, wall_mat)

## Lange Deckenlampe (Leuchtstoffröhre).
func _tube(pos: Vector3, energy := 1.0, range_m := 8.0, shadow := false, col := Color(0.86, 0.93, 1.0)) -> void:
	var l := B.light(self, pos + Vector3(0, -0.25, 0), col, energy, range_m, G.quality > 1 or (G.quality == 1 and shadow))
	l.set_meta("base", energy)
	lamps.append(l)
	B.box(self, pos + Vector3(0, -0.02, 0), Vector3(1.35, 0.05, 0.22), metal, false).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bulb := B.box(self, pos + Vector3(0, -0.06, 0), Vector3(1.25, 0.04, 0.14), B.mat(col, 0.5, 2.2), false)
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp_bulbs.append(bulb)

## Person, die tagsüber da ist und mit der man reden kann.
func _npc(pos: Vector3, yaw: float, who: String, look: Dictionary, lines: Array, voice := "", size := 1.0) -> Figure:
	var f := Figure.make(look)
	f.position = pos
	f.rotation.y = yaw
	f.scale = Vector3.ONE * size
	add_child(f)
	var tag := B.text3d(f, Vector3(0, 2.05, 0), who, 34, Color(0.75, 0.9, 1.0))
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var area := Interact.make(self, pos + Vector3(0, 1.0 * size, 0), Vector3(0.7, 1.8 * size, 0.7),
		func(_p: Node) -> String: return "" if game.is_night else G.t("E: Mit %s reden", "E: Talk to %s") % who,
		func(_p: Node) -> void: game.talk(who, lines, voice))
	npcs.append([f, area])
	return f

func set_time(night: bool) -> void:
	super(night)
	for n: Array in npcs:
		n[0].visible = not night
		n[1].collision_layer = 0 if night else 2

func _register(pos: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	add_child(n)
	B.box(n, Vector3(0, 0.12, 0), Vector3(0.45, 0.24, 0.35), metal, false)
	B.box(n, Vector3(0, 0.33, 0.05), Vector3(0.3, 0.16, 0.04), B.mat(Color(0.2, 0.9, 0.4), 0.5, 1.2), false)
	Interact.make(n, Vector3(0, 0.2, 0), Vector3(0.7, 0.55, 0.9),
		func(_p: Node) -> String: return game.register_prompt(), func(_p: Node) -> void: game.serve())

func _computer(pos: Vector3) -> void:
	B.box(self, pos + Vector3(0, 0.25, 0), Vector3(0.6, 0.42, 0.05), B.mat(Color(0.25, 0.5, 0.9), 0.4, 1.0), false)
	B.box(self, pos + Vector3(0, 0.25, 0.04), Vector3(0.66, 0.48, 0.04), dark, false)
	Interact.make(self, pos + Vector3(0, 0.25, 0), Vector3(0.7, 0.55, 0.6),
		func(_p: Node) -> String: return G.t("E: PC (bestellen, Preise, Ausrüstung)", "E: PC (orders, prices, gear)"),
		func(p: Node) -> void: game.open_pc(p))

func _phone(pos: Vector3) -> void:
	var red := B.mat(Color(0.35, 0.02, 0.02), 0.3)
	B.box(self, pos + Vector3(0, -0.08, 0), Vector3(0.24, 0.1, 0.2), red, false)
	B.box(self, pos, Vector3(0.3, 0.05, 0.06), red, false)
	pt["phone"] = pos

func _fuse_box(pos: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	add_child(n)
	B.box(n, Vector3.ZERO, Vector3(0.8, 1.0, 0.18), metal, false)
	B.text3d(n, Vector3(0, 0.66, 0.1), G.t("SICHERUNGEN", "FUSES"), 40, Color(1, 0.8, 0.2))
	Interact.make(n, Vector3(0, 0, 0.3), Vector3(0.9, 1.1, 0.4),
		func(_p: Node) -> String: return "" if power else G.t("E: Sicherung wieder einschalten", "E: Flip the fuse back on"),
		func(_p: Node) -> void: game.restore_power())

func _planks_pile(pos: Vector3) -> void:
	for i in 6:
		B.box(self, pos + Vector3(0, 0.05 + i * 0.07, 0), Vector3(1.5 - i * 0.04, 0.06, 0.3), wood, false).rotation.y = rng.randf_range(-0.08, 0.08)
	Interact.make(self, pos + Vector3(0, 0.4, 0), Vector3(1.6, 0.8, 0.7),
		func(_p: Node) -> String: return G.t("E: Holzbretter nehmen (3 pro Nacht)", "E: Take planks (3 per night)"),
		func(p: Node) -> void: game.take_planks(p))

func _yard() -> void:
	var snow := Tex.mat("snow", Color(0.7, 0.76, 0.9), 0.2, 0.9)
	var ox := half.x + 0.2
	var oz := half.y + 0.2
	for r in [[0.0, oz + 18.0, 80.0, 36.0], [0.0, -oz - 18.0, 80.0, 36.0], [-ox - 16.0, 0.0, 32.0, oz * 2.0], [ox + 16.0, 0.0, 32.0, oz * 2.0]]:
		B.box(self, Vector3(r[0], -0.12, r[1]), Vector3(r[2], 0.2, r[3]), snow)
	B.box(self, Vector3(0, -0.005, half.y + 6.0), Vector3(36.0, 0.02, 7.0), Tex.mat("asphalt", Color(0.35, 0.37, 0.42), 0.35, 0.55), false)
	var bark := B.mat(Color(0.07, 0.05, 0.04), 1.0, 0.0, 0.5)
	var pine := B.mat(Color(0.04, 0.09, 0.07), 1.0, 0.0, 0.5)
	for i in 120:
		var a := rng.randf() * TAU
		var d := rng.randf_range(24.0, 40.0)
		var p := Vector3(cos(a) * d, 0, sin(a) * d)
		var h := rng.randf_range(3.5, 7.5)
		B.cyl(self, p + Vector3(0, h * 0.2, 0), 0.18, h * 0.4, bark)
		for k in 3:
			B.cyl(self, p + Vector3(0, h * (0.4 + k * 0.2), 0), h * (0.24 - k * 0.05), h * 0.34, pine, 0.02)
	for x in [-8.0, 8.0]:
		var z := half.y + 9.0
		B.cyl(self, Vector3(x, 2.0, z), 0.08, 4.0, metal)
		B.ball(self, Vector3(x, 4.1, z), 0.18, B.mat(Color(1.0, 0.75, 0.35), 0.5, 3.0))
		B.light(self, Vector3(x, 3.9, z), Color(1.0, 0.68, 0.32), 1.8, 11.0, G.quality > 0)
	car = make_car()
	car.position = Vector3(-10.0, 0, half.y + 4.5)
	car.rotation.y = PI * 0.5
	add_child(car)
	var flakes := CPUParticles3D.new()
	flakes.amount = 1100
	flakes.lifetime = 7.0
	flakes.preprocess = 7.0
	flakes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	flakes.emission_ring_axis = Vector3.UP
	flakes.emission_ring_radius = 32.0
	flakes.emission_ring_inner_radius = 17.5
	flakes.emission_ring_height = 1.0
	flakes.position.y = 8.0
	flakes.direction = Vector3(0.2, -1, 0)
	flakes.spread = 8.0
	flakes.gravity = Vector3.ZERO
	flakes.initial_velocity_min = 1.0
	flakes.initial_velocity_max = 1.6
	var q := QuadMesh.new()
	q.size = Vector2(0.04, 0.04)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.albedo_color = Color(0.7, 0.75, 0.85)
	q.material = fm
	flakes.mesh = q
	add_child(flakes)
	for r in [[0.0, half.y + 12.0, 60.0, 0.4], [0.0, -half.y - 9.0, 60.0, 0.4], [-half.x - 9.0, 0.0, 0.4, 50.0], [half.x + 9.0, 0.0, 0.4, 50.0]]:
		B.body(self, Vector3(r[0], 1.5, r[1]), Vector3(r[2], 3.0, r[3]))

## Wegpunkte als Raster; alles, was auf einem Möbel oder in einer Wand liegt, fällt weg.
func _grid() -> void:
	var grown: Array[Rect2] = []
	for r in obstacles:
		grown.append(r.grow(0.32))
	var main_rect := Rect2(-half.x, -half.y, half.x * 2.0, half.y * 2.0)
	var bounds := main_rect
	for r in areas:
		bounds = bounds.merge(r)
	var free := func(v: Vector2) -> bool:
		if not main_rect.has_point(v) and not areas.any(func(r: Rect2) -> bool: return r.has_point(v)):
			return false
		if not _walkable(v):
			return false
		return not grown.any(func(r: Rect2) -> bool: return r.has_point(v))
	var step := 0.8
	# Raster so legen, dass es auf der Hauptkarte bei -half + 0.4 beginnt (auch mit Anbauten).
	var x0 := -half.x + 0.4 - ceilf((-half.x - bounds.position.x) / step) * step
	var z0 := -half.y + 0.4 - ceilf((-half.y - bounds.position.y) / step) * step
	var nx := int((bounds.end.x - 0.4 - x0) / step) + 1
	var nz := int((bounds.end.y - 0.4 - z0) / step) + 1
	var cell := {}
	for i in nx:
		for j in nz:
			var v := Vector2(x0 + i * step, z0 + j * step)
			if free.call(v):
				cell[Vector2i(i, j)] = graph.get_point_count()
				_n("g%d_%d" % [i, j], Vector3(v.x, 0, v.y))
	for c: Vector2i in cell:
		for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1)]:
			if not cell.has(c + d):
				continue
			var a := graph.get_point_position(cell[c])
			var b := graph.get_point_position(cell[c + d])
			var clear := true
			for k in 5:
				var v := Vector2(a.x, a.z).lerp(Vector2(b.x, b.z), k / 4.0)
				clear = clear and free.call(v)
			if clear:
				graph.connect_points(cell[c], cell[c + d])

## Karten mit Lücken im Boden sperren hier einzelne Punkte.
func _walkable(_v: Vector2) -> bool:
	return true

## Anbau an einer Seitenwand (side: -1 links, +1 rechts) mit eigenem Boden, Decke und Wänden.
func _annex(side: float, x_far: float, z0: float, z1: float, floor_mat: Material, wall_mat: Material, ceil_mat: Material, south: Array, north: Array, far_holes: Array) -> void:
	var near := side * (half.x + 0.2)
	var lo := minf(near, x_far)
	var hi := maxf(near, x_far)
	B.box(self, Vector3((lo + hi) * 0.5, -0.1, (z0 + z1) * 0.5), Vector3(hi - lo, 0.2, z1 - z0), floor_mat)
	B.box(self, Vector3((lo + hi) * 0.5, H + 0.1, (z0 + z1) * 0.5), Vector3(hi - lo, 0.2, z1 - z0), ceil_mat)
	_wall(true, z1 + 0.1, lo - 0.1, hi + 0.1, 0.0, H, south, wall_mat)
	_wall(true, z0 - 0.1, lo - 0.1, hi + 0.1, 0.0, H, north, wall_mat)
	_wall(false, x_far + side * 0.1, z0, z1, 0.0, H, far_holes, wall_mat)
	var a := side * (half.x - 0.5)
	areas.append(Rect2(minf(a, x_far - side * 0.2), z0 + 0.2, absf(x_far - side * 0.2 - a), z1 - z0 - 0.4))

func intro_shots() -> Array:
	return []

func ending_shots(voice: String) -> Array:
	var z := half.y
	return [
		{"from": Vector3(-7, 4.0, z + 14), "to": Vector3(-3, 2.6, z + 9), "look": Vector3(0, 2, z), "voice": voice},
		{"from": Vector3(2, 1.8, z - 2.5), "to": Vector3(0.5, 1.7, z - 1.0), "look": Vector3(0, 1.6, z + 6), "dur": 4.0, "sound": "creak"},
	]
