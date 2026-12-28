class_name Monsters
extends RefCounted
## Die Angreifer: verfremdete Menschen mit echtem Körper.

static func build(kind: String) -> Node3D:
	match kind:
		"bade":
			return swimmer(true)
		"scarecrow":
			return _scarecrow()
		"bellboy":
			return _bellboy()
		"chef":
			return _chef()
		"maid":
			return _maid()
		"diver":
			return _diver()
		"ratking":
			return Creature.ratking()
		"sewerrat":
			return Creature.rat(Color(0.12, 0.1, 0.09), 1.5, true)
		"devourer":
			return Creature.devourer()
		"echo":
			return _echo()
		"crawler":
			return _crawler()
		"lady":
			return _lady()
		"butcher":
			return _butcher()
		"janitor":
			return _janitor()
	return _masked(kind)

static func _glow_eyes(f: Figure, z: float, gap: float, col: Color, r := 0.009) -> void:
	var eye := f.on_head("eye")
	for x in [-gap, gap]:
		var hole := B.ball(f.head, Vector3(x, eye.y, z), r * 2.0, B.mat(Color(0.004, 0.0, 0.0), 1.0))
		hole.scale = Vector3(1.25, 0.55, 0.3)
		hole.rotation.z = -signf(x) * 0.25
		B.ball(f.head, Vector3(x * 0.94, eye.y - 0.001, z + r * 0.65), r * 0.3, B.mat(col, 0.3, 5.0))

static func _teeth(parent: Node3D, pos: Vector3, w: float, n: int) -> void:
	var bone := B.mat(Color(0.7, 0.64, 0.45), 0.35)
	B.ball(parent, pos, w * 0.55, B.mat(Color(0.03, 0.0, 0.0), 0.3)).scale = Vector3(1.0, 0.65, 0.3)
	for i in n:
		var x := pos.x - w * 0.45 + w * 0.9 * i / (n - 1)
		for s in [-1.0, 1.0]:
			Figure.joint(parent, Vector3(x, pos.y + s * w * 0.3, pos.z + w * 0.14), w * (0.2 + 0.12 * ((i * 7) % 3) / 3.0), w * 0.045, 0.001, bone).rotation.x = 0.0 if s > 0 else PI

static func _claws(f: Figure, len_ := 0.09) -> void:
	var nail := B.mat(Color(0.08, 0.05, 0.04), 0.3)
	for side: String in ["l", "r"]:
		var at := f.attach("tip_" + side)
		var seg := f.joint_pos("tip_" + side) - f.joint_pos("fing_" + side)
		var tip := seg * 0.9
		var dir := seg.normalized()
		for i in 4:
			var c := B.cyl(at, tip + Vector3(0, 0, (i - 1.5) * 0.02) + dir * len_ * 0.6, 0.008, len_ * 1.4, nail, 0.0)
			c.quaternion = Quaternion(Vector3.UP, dir)

## Maskierte Männer: Sackmaske, langer Mantel, Beil oder Axt (auch der Boss).
static func _masked(kind: String) -> Figure:
	var coat: Color = {"stalker": Color(0.11, 0.11, 0.13), "breaker": Color(0.24, 0.16, 0.1), "boss": Color(0.09, 0.04, 0.04)}[kind]
	var sack: Color = {"stalker": Color(0.62, 0.55, 0.4), "breaker": Color(0.45, 0.32, 0.18), "boss": Color(0.42, 0.06, 0.04)}[kind]
	var f := Figure.custom("big" if kind != "stalker" else "m1",
		{"skin": Color(0.55, 0.47, 0.42), "shirt": coat.darkened(0.35), "coat": coat, "pants": Color(0.07, 0.065, 0.06), "sack": sack},
		["skin", "shirt", "pants", "shoes", "coat", "sack"])
	var eye := f.on_head("eye")
	_glow_eyes(f, eye.z + 0.038, 0.033, Color(1.0, 0.2, 0.05) if kind == "boss" else Color(0.95, 0.9, 0.65))
	var thread := B.mat(Color(0.035, 0.022, 0.012), 0.9)
	var mouth := f.on_head("mouth") + Vector3(0, 0, 0.033)
	B.box(f.head, mouth, Vector3(0.088, 0.0045, 0.006), thread, false)
	for i in 9:
		B.box(f.head, mouth + Vector3(-0.04 + i * 0.01, 0, -0.001), Vector3(0.003, 0.026, 0.005), thread, false).rotation.z = sin(i * 2.3) * 0.35
	var rope := TorusMesh.new()
	rope.inner_radius = 0.063
	rope.outer_radius = 0.081
	B.mesh(f.attach("neck"), rope, Vector3(0, 0.02, 0.006), thread).rotation.x = 0.15
	if kind != "stalker":
		var felt := B.mat(Color(0.03, 0.022, 0.018), 0.8)
		var top := f.on_head("top")
		B.cyl(f.head, Vector3(0, top.y - 0.045, top.z), 0.19, 0.012, felt)
		B.cyl(f.head, Vector3(0, top.y + 0.035, top.z), 0.105, 0.16, felt, 0.085)
	f.holding = "cleaver" if kind == "stalker" else "axe"
	if kind == "boss":
		f.scale = Vector3.ONE * 1.12
	return f

## Der Krabbler: auf allen vieren, grau, der Kopf steht falsch herum.
static func _crawler() -> Figure:
	var f := Figure.custom("m3", {"skin": Color(0.46, 0.5, 0.44), "pants": Color(0.09, 0.07, 0.05), "hair": Color(0.02, 0.016, 0.014), "eyes": Color(0.85, 0.85, 0.7)},
		["skin", "pants", "eyes", "hair_curtain", "hair_short"])
	f.pose_kind = "crawl"
	var mouth := f.on_head("mouth")
	_teeth(f.head, mouth + Vector3(0, -0.006, -0.006), 0.068, 7)
	_claws(f, 0.035)
	f.scale = Vector3(0.93, 1.04, 0.93)
	return f

## Die lange Frau: viel zu groß, viel zu lange Arme, schwarze Haare, nur ein Mund.
static func _lady() -> Figure:
	var f := Figure.custom("f1", {"skin": Color(0.66, 0.68, 0.66), "shirt": Color(0.42, 0.4, 0.37), "pants": Color(0.42, 0.4, 0.37), "hair": Color(0.012, 0.01, 0.01)},
		["skin", "shirt", "robe", "under_feet", "hair_long", "hair_curtain"])
	f.show_part("under_legs", false)
	for side: String in ["l", "r"]:
		f.skel.set_bone_pose_scale(f.skel.find_bone("uarm_" + side), Vector3.ONE * 1.32)
	var eye := f.on_head("eye")
	var black := B.mat(Color(0.001, 0.001, 0.001), 0.15)
	for x in [-0.032, 0.032]:
		B.ball(f.head, Vector3(x, eye.y, eye.z + 0.004), 0.021, black).scale = Vector3(1.0, 1.25, 0.45)
		B.box(f.head, Vector3(x, eye.y - 0.045, eye.z + 0.014), Vector3(0.005, 0.055, 0.003), black, false)
	var mouth := f.on_head("mouth")
	_teeth(f.head, mouth + Vector3(0, -0.02, 0.0), 0.085, 9)
	_claws(f, 0.05)
	f.head_tilt = -0.32
	f.scale = Vector3(1.12, 1.45, 1.12)
	return f

## Der Metzger: riesig, Schweinekopf, blutige Schürze.
static func _butcher() -> Figure:
	var flesh := Color(0.62, 0.34, 0.31)
	var f := Figure.custom("big", {"skin": Color(0.62, 0.4, 0.34), "shirt": Color(0.4, 0.38, 0.33), "pants": Color(0.06, 0.05, 0.05), "apron": Color(0.36, 0.07, 0.05), "sack": flesh},
		["skin", "shirt", "pants", "shoes", "apron", "sack"])
	var skin := Figure.cloth_mat(flesh, 16.0, 0.55, "skin")
	var black := B.mat(Color(0.015, 0.008, 0.006), 0.4)
	var eye := f.on_head("eye")
	var snout := f.on_head("mouth") + Vector3(0, 0.022, 0.048)
	B.cyl(f.head, snout, 0.05, 0.06, skin, 0.043).rotation.x = PI * 0.5
	for x in [-0.017, 0.017]:
		B.ball(f.head, snout + Vector3(x, 0, 0.031), 0.0105, black).scale.z = 0.4
	var top := f.on_head("top")
	for side in [-1.0, 1.0]:
		var ear := B.cyl(f.head, Vector3(side * 0.09, top.y - 0.005, top.z + 0.01), 0.042, 0.11, skin, 0.0)
		ear.rotation = Vector3(0.5, 0, -side * 0.75)
		ear.scale.z = 0.45
	_glow_eyes(f, eye.z + 0.033, 0.036, Color(1.0, 0.25, 0.08), 0.007)
	f.holding = "cleaver"
	f.scale = Vector3(1.14, 1.1, 1.14)
	return f

## Der Hausmeister: Arbeitskittel, Schlüsselbund, Axt, grüne Augen.
static func _janitor() -> Figure:
	var f := Figure.custom("om", {"skin": Color(0.42, 0.47, 0.4), "shirt": Color(0.14, 0.18, 0.24), "coat": Color(0.13, 0.2, 0.3), "pants": Color(0.07, 0.07, 0.08),
		"hair": Color(0.4, 0.4, 0.4), "eyes": Color(0.35, 1.0, 0.55)},
		["skin", "eyes", "brows", "shirt", "pants", "shoes", "coat", "hair_short"])
	var brass := B.mat(Color(0.75, 0.55, 0.2), 0.3, 0.2, 0.0, 0.9)
	var at := f.attach("hips")
	for i in 7:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.02
		ring.outer_radius = 0.027
		B.mesh(at, ring, Vector3(-0.19 + sin(i) * 0.03, 0.02 - i * 0.018, 0.1), brass).rotation = Vector3(1.4, i, 0)
		B.box(at, Vector3(-0.19 + sin(i) * 0.035, -0.03 - i * 0.018, 0.108), Vector3(0.01, 0.075, 0.006), brass, false)
	var mouth := f.on_head("mouth")
	_teeth(f.head, mouth + Vector3(0, -0.006, -0.004), 0.06, 7)
	f.head_tilt = 0.18
	f.holding = "axe"
	f.scale = Vector3(1.05, 1.12, 1.05)
	return f

## Wassertropfen, die von einer Gestalt fallen.
static func drips(parent: Node3D, col := Color(0.6, 0.75, 0.95, 0.7)) -> void:
	var p := CPUParticles3D.new()
	p.amount = 26
	p.lifetime = 0.55
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.2, 0.55, 0.12)
	p.position = Vector3(0, 0.95, 0)
	p.direction = Vector3.DOWN
	p.spread = 3.0
	p.gravity = Vector3(0, -6.0, 0)
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.4
	var q := QuadMesh.new()
	q.size = Vector2(0.008, 0.026)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)

## Die Badende: eine erwachsene Frau im Bikini, mitten im Winter, klatschnass.
## Tagsüber als Besucherin, nachts als das, was aus dem Weiher kam.
static func swimmer(monster: bool) -> Figure:
	var skin := Color(0.5, 0.62, 0.66) if monster else Color(0.86, 0.68, 0.58)
	var f := Figure.custom("f1", {"skin": skin, "hair": Color(0.03, 0.025, 0.02) if monster else Color(0.16, 0.08, 0.04),
		"bikini": Color(0.16, 0.02, 0.05) if monster else Color(0.6, 0.03, 0.06)},
		["skin", "eyes", "brows", "bikini", "hair_long", "hair_curtain"])
	drips(f)
	if monster:
		var wet: StandardMaterial3D = Figure.skin_mat(skin).duplicate()
		wet.roughness = 0.16
		for sname: String in ["skin", "under_top", "under_legs", "under_feet"]:
			if f.surfaces.has(sname):
				f.surfaces[sname].material_override = wet
		var eye := f.on_head("eye")
		var black := B.mat(Color(0.001, 0.001, 0.001), 0.05)
		for x in [-0.032, 0.032]:
			B.ball(f.head, Vector3(x, eye.y, eye.z + 0.004), 0.02, black).scale = Vector3(1.1, 0.9, 0.45)
			B.box(f.head, Vector3(x, eye.y - 0.05, eye.z + 0.012), Vector3(0.006, 0.07, 0.003), black, false)
		var mouth := f.on_head("mouth")
		_teeth(f.head, mouth + Vector3(0, -0.012, -0.004), 0.05, 7)
		_claws(f, 0.03)
		f.head_tilt = 0.3
		var weed := B.mat(Color(0.03, 0.1, 0.04), 0.3)
		var at := f.attach("chest")
		for i in 7:
			var w := B.box(at, Vector3(-0.15 + i * 0.05, 0.02 - (i % 3) * 0.09, 0.14), Vector3(0.012, 0.16 + (i % 2) * 0.1, 0.004), weed, false)
			w.rotation.z = sin(i * 1.7) * 0.5
	else:
		f.head_tilt = 0.12
		f.idle_look = true
	return f

static func _scarecrow() -> Figure:
	var burlap := Color(0.5, 0.36, 0.17)
	var f := Figure.custom("m3", {"skin": Color(0.36, 0.25, 0.1), "shirt": Color(0.3, 0.09, 0.05), "pants": Color(0.14, 0.11, 0.07), "sack": burlap},
		["shirt", "pants", "shoes", "sack"])
	var straw := B.mat(Color(0.82, 0.66, 0.2), 1.0, 0.08)
	for bone: String in ["hand_l", "hand_r", "neck", "foot_l", "foot_r", "hips"]:
		var at := f.attach(bone)
		for i in 14:
			var a := i * 2.39
			var st := B.cyl(at, Vector3(sin(a) * 0.05, cos(a * 1.3) * 0.04, cos(a) * 0.05), 0.0035, 0.16 + (i % 4) * 0.03, straw)
			st.rotation = Vector3(cos(a) * 1.4, 0, sin(a) * 1.4)
	var eye := f.on_head("eye")
	_glow_eyes(f, eye.z + 0.038, 0.033, Color(1.0, 0.55, 0.05))
	var thread := B.mat(Color(0.02, 0.012, 0.006), 0.9)
	var mouth := f.on_head("mouth") + Vector3(0, 0, 0.033)
	for i in 10:
		B.box(f.head, mouth + Vector3(-0.05 + i * 0.011, sin(i * 1.2) * 0.008, 0), Vector3(0.004, 0.022, 0.005), thread, false).rotation.z = 0.7 if i % 2 == 0 else -0.7
	var felt := B.mat(Color(0.07, 0.045, 0.02), 0.95)
	var top := f.on_head("top")
	B.cyl(f.head, Vector3(0, top.y - 0.03, top.z), 0.22, 0.01, felt)
	B.cyl(f.head, Vector3(0, top.y + 0.04, top.z), 0.1, 0.14, felt, 0.03)
	f.head_tilt = 0.45
	f.holding = "cleaver"
	f.scale = Vector3(1.0, 1.14, 1.0)
	return f

## Weiße Porzellanmaske mit aufgemaltem Lächeln.
static func _mask(f: Figure, eye_col: Color) -> void:
	var china := B.mat(Color(0.9, 0.88, 0.84), 0.12, 0.05)
	var black := B.mat(Color(0.004, 0.003, 0.003), 0.4)
	var eye := f.on_head("eye")
	var mouth := f.on_head("mouth")
	var face := B.ball(f.head, Vector3(0, (eye.y + mouth.y) * 0.5, eye.z + 0.005), 0.085, china)
	face.scale = Vector3(0.92, 1.22, 0.5)
	for x in [-0.03, 0.03]:
		B.ball(f.head, Vector3(x, eye.y, eye.z + 0.047), 0.016, black).scale = Vector3(1.2, 0.75, 0.3)
		B.ball(f.head, Vector3(x, eye.y, eye.z + 0.052), 0.0038, B.mat(eye_col, 0.3, 5.0))
	for i in 9:
		var t := (i - 4) / 4.0
		B.box(f.head, Vector3(t * 0.04, mouth.y + t * t * 0.022 - 0.004, eye.z + 0.047 - t * t * 0.012), Vector3(0.012, 0.006, 0.004), B.mat(Color(0.5, 0.0, 0.0), 0.3), false).rotation.z = t * 0.6

## Der Page: rote Uniform, Käppi, Porzellangesicht.
static func _bellboy() -> Figure:
	var red := Color(0.42, 0.02, 0.02)
	var f := Figure.custom("m1", {"skin": Color(0.6, 0.55, 0.52), "shirt": red, "pants": Color(0.02, 0.02, 0.025), "hair": Color(0.03, 0.02, 0.015)},
		["skin", "shirt", "pants", "shoes", "hair_short"])
	_mask(f, Color(1.0, 0.2, 0.05))
	var gold := B.mat(Color(0.85, 0.65, 0.2), 0.25, 0.2, 0.0, 0.9)
	var top := f.on_head("top")
	B.cyl(f.head, Vector3(0, top.y + 0.02, top.z), 0.085, 0.075, B.mat(red, 0.7))
	B.cyl(f.head, Vector3(0, top.y - 0.005, top.z), 0.087, 0.014, gold)
	var at := f.attach("chest")
	for i in 4:
		for x in [-0.05, 0.05]:
			B.ball(at, Vector3(x, 0.06 - i * 0.075, 0.15), 0.013, gold)
	f.holding = "bat"
	return f

## Der Koch: riesig, hohe Mütze, Schürze voller Flecken.
static func _chef() -> Figure:
	var f := Figure.custom("big", {"skin": Color(0.55, 0.42, 0.38), "shirt": Color(0.72, 0.7, 0.66), "pants": Color(0.08, 0.08, 0.09), "apron": Color(0.6, 0.45, 0.4), "hair": Color(0.05, 0.04, 0.03)},
		["skin", "eyes", "brows", "shirt", "pants", "shoes", "apron"])
	var white := Tex.mat("fabric", Color(0.85, 0.84, 0.8), 5.0, 0.9)
	var top := f.on_head("top")
	B.cyl(f.head, Vector3(0, top.y + 0.07, top.z), 0.1, 0.18, white)
	B.ball(f.head, Vector3(0, top.y + 0.18, top.z), 0.135, white).scale.y = 0.7
	var eye := f.on_head("eye")
	_glow_eyes(f, eye.z + 0.006, 0.032, Color(1.0, 0.85, 0.3), 0.007)
	var mouth := f.on_head("mouth")
	_teeth(f.head, mouth + Vector3(0, -0.005, -0.006), 0.07, 8)
	var at := f.attach("chest")
	for i in 5:
		B.ball(at, Vector3(-0.12 + i * 0.06, -0.05 - (i % 3) * 0.08, 0.2), 0.03 + (i % 2) * 0.02, B.mat(Color(0.18, 0.0, 0.0), 0.15)).scale.z = 0.15
	f.holding = "cleaver"
	f.scale = Vector3(1.12, 1.1, 1.12)
	return f

## Das Zimmermädchen: schwarzes Kleid, weiße Schürze, zugenähter Mund.
static func _maid() -> Figure:
	var black_cloth := Color(0.015, 0.014, 0.018)
	var f := Figure.custom("f3", {"skin": Color(0.66, 0.66, 0.68), "shirt": black_cloth, "pants": black_cloth, "coat": black_cloth, "apron": Color(0.82, 0.8, 0.76), "hair": Color(0.02, 0.015, 0.012)},
		["skin", "shirt", "robe", "apron", "hair_long", "under_feet"])
	f.show_part("under_legs", false)
	var white := B.mat(Color(0.85, 0.83, 0.8), 0.7)
	var top := f.on_head("top")
	B.box(f.head, Vector3(0, top.y - 0.012, top.z + 0.03), Vector3(0.14, 0.03, 0.025), white, false)
	var eye := f.on_head("eye")
	var black := B.mat(Color(0.001, 0.001, 0.001), 0.1)
	for x in [-0.03, 0.03]:
		B.ball(f.head, Vector3(x, eye.y, eye.z + 0.006), 0.019, black).scale = Vector3(1.0, 1.0, 0.45)
	var mouth := f.on_head("mouth") + Vector3(0, 0, 0.012)
	B.box(f.head, mouth, Vector3(0.062, 0.004, 0.004), black, false)
	for i in 6:
		B.box(f.head, mouth + Vector3(-0.025 + i * 0.01, 0, 0.001), Vector3(0.003, 0.022, 0.003), black, false)
	f.head_tilt = -0.4
	_claws(f, 0.06)
	f.scale = Vector3(1.02, 1.12, 1.02)
	return f

## Der Taucher: alter Messinghelm, dahinter leuchtet etwas.
static func _diver() -> Figure:
	var rubber := Color(0.05, 0.075, 0.05)
	var f := Figure.custom("big", {"skin": Color(0.3, 0.42, 0.32), "shirt": rubber, "pants": rubber, "coat": rubber.darkened(0.2)},
		["skin", "shirt", "pants", "shoes"])
	var brass := B.mat(Color(0.5, 0.36, 0.12), 0.3, 0.0, 0.45, 0.9)
	var glass := B.mat(Color(0.05, 0.16, 0.14, 0.55), 0.03, 0.1)
	var eye := f.on_head("eye")
	var mid := Vector3(0, eye.y - 0.02, eye.z - 0.08)
	B.ball(f.head, mid + Vector3(0, 0, -0.02), 0.165, brass)
	B.ball(f.head, mid + Vector3(0, 0, 0.115), 0.085, B.mat(Color(0.003, 0.012, 0.008), 0.05)).scale.z = 0.45
	B.ball(f.head, mid + Vector3(0, 0, 0.13), 0.082, glass).scale.z = 0.35
	var ring := TorusMesh.new()
	ring.inner_radius = 0.078
	ring.outer_radius = 0.098
	B.mesh(f.head, ring, mid + Vector3(0, 0, 0.14), brass).rotation.x = PI * 0.5
	for x in [-0.03, 0.03]:
		B.ball(f.head, mid + Vector3(x, 0.012, 0.158), 0.009, B.mat(Color(0.5, 1.0, 0.6), 0.3, 6.0))
	var at := f.attach("chest")
	B.cyl(at, Vector3(0, 0.14, 0), 0.19, 0.08, brass, 0.14)
	B.cyl(at, Vector3(0.09, -0.02, -0.2), 0.07, 0.4, brass)
	B.cyl(at, Vector3(-0.09, -0.02, -0.2), 0.07, 0.4, brass)
	drips(f, Color(0.45, 0.8, 0.5, 0.7))
	f.holding = "axe"
	f.scale = Vector3(1.08, 1.05, 1.08)
	return f

## Dein Ebenbild: alles wie du, nur ohne Licht.
static func _echo() -> Figure:
	var f := Figure.make(G.looks[0], G.classes[0])
	var void_ := B.mat(Color(0.02, 0.01, 0.05), 0.25, 0.0, 0.0, 0.3)
	for n in f.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_override = void_
	var eye := f.on_head("eye")
	_glow_eyes(f, eye.z + 0.012, 0.032, Color(0.7, 0.3, 1.0), 0.011)
	f.idle_look = false
	f.holding = "bat"
	return f

## Wesen zwischen den Sternen: durchscheinend und leuchtend.
static func spirit(look: Dictionary, hue: float) -> Figure:
	var f := Figure.make(look)
	var col := Color.from_hsv(hue, 0.55, 1.0)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	m.albedo_color = Color(col.r, col.g, col.b, 0.42)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 0.55
	m.roughness = 0.2
	m.rim_enabled = true
	for n in f.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_override = m
	var eye := f.on_head("eye")
	for x in [-0.032, 0.032]:
		B.ball(f.head, Vector3(x, eye.y, eye.z + 0.012), 0.008, B.mat(Color.WHITE, 0.2, 5.0))
	return f
