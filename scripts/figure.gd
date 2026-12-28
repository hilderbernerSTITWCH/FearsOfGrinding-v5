class_name Figure
extends Node3D
## Mensch mit echtem Körpernetz und Skelett. Blickt Richtung +Z.
## Das Basisnetz stammt aus MakeHuman (CC0), Kleidung und Haare sind darauf aufgebaut.

const ARM_HOLD := {
	"bat": [Vector3(-0.24, -0.95, 0.05), Vector3(-0.05, -0.3, 0.95)],
	"staff_devil": [Vector3(-0.3, -0.92, 0.08), Vector3(-0.12, -0.05, 1.0)],
	"staff_god": [Vector3(-0.3, -0.92, 0.08), Vector3(-0.12, -0.05, 1.0)],
	"cleaver": [Vector3(-0.3, -0.93, 0.1), Vector3(-0.08, -0.45, 0.9)],
	"axe": [Vector3(-0.3, -0.93, 0.1), Vector3(-0.05, -0.2, 0.98)],
	"shotgun": [Vector3(-0.3, -0.82, -0.05), Vector3(0.42, -0.2, 0.86)],
}

var skel: Skeleton3D
var head: BoneAttachment3D
var variant := "m1"
var crouching := false
var holding := ""
var held_skin := 0
var torch_on := false
var aim_pitch := 0.0
var pose_kind := ""
var head_yaw := 0.0
var head_tilt := 0.0
var idle_look := true
var surfaces: Dictionary = {}

var _phase := 0.0
var _speed := 0.0
var _speed_t := 0.0
var _crouch := 0.0
var _swing := 1.0
var _layer := 1
var _held: Node3D
var _held_kind := ""
var _torch: Node3D
var _names: Array = []
var _parents: PackedInt32Array = []
var _rest: PackedVector3Array = []
var _extras: Dictionary = {}
var _idx: Dictionary = {}
var _offs := randf() * 10.0

static var _data: Dictionary = {}
static var _mats: Dictionary = {}

# ------------------------------------------------------------------ Laden

static func _load(v: String) -> Dictionary:
	if _data.has(v):
		return _data[v]
	var f := FileAccess.open("res://assets/humans/%s.bin" % v, FileAccess.READ)
	assert(f != null, "Figur fehlt: " + v)
	f.get_buffer(4)
	var str_ := func() -> String: return f.get_buffer(f.get_16()).get_string_from_utf8()
	var names: Array = []
	var parents := PackedInt32Array()
	var joints := PackedVector3Array()
	for i in f.get_16():
		names.append(str_.call())
		var p := f.get_16()
		parents.append(p if p < 32768 else p - 65536)
		joints.append(Vector3(f.get_float(), f.get_float(), f.get_float()))
	var extras := {}
	for i in f.get_16():
		var key: String = str_.call()
		extras[key] = Vector3(f.get_float(), f.get_float(), f.get_float())
	var meshes := {}
	for i in f.get_16():
		var sname: String = str_.call()
		var nv := f.get_32()
		var ni := f.get_32()
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		var pos := f.get_buffer(nv * 12).to_float32_array()
		var nor := f.get_buffer(nv * 12).to_float32_array()
		var uv := f.get_buffer(nv * 8).to_float32_array()
		var col := f.get_buffer(nv * 16).to_float32_array()
		var vp := PackedVector3Array()
		var vn := PackedVector3Array()
		var vu := PackedVector2Array()
		var vc := PackedColorArray()
		vp.resize(nv)
		vn.resize(nv)
		vu.resize(nv)
		vc.resize(nv)
		for k in nv:
			vp[k] = Vector3(pos[k * 3], pos[k * 3 + 1], pos[k * 3 + 2])
			vn[k] = Vector3(nor[k * 3], nor[k * 3 + 1], nor[k * 3 + 2])
			vu[k] = Vector2(uv[k * 2], uv[k * 2 + 1])
			vc[k] = Color(col[k * 4], col[k * 4 + 1], col[k * 4 + 2], 1.0)
		arr[Mesh.ARRAY_VERTEX] = vp
		arr[Mesh.ARRAY_NORMAL] = vn
		arr[Mesh.ARRAY_TEX_UV] = vu
		arr[Mesh.ARRAY_COLOR] = vc
		arr[Mesh.ARRAY_BONES] = f.get_buffer(nv * 16).to_int32_array()
		arr[Mesh.ARRAY_WEIGHTS] = f.get_buffer(nv * 16).to_float32_array()
		arr[Mesh.ARRAY_INDEX] = f.get_buffer(ni * 4).to_int32_array()
		# Tangenten für die Normal-Texturen berechnen.
		var st := SurfaceTool.new()
		var tmp := ArrayMesh.new()
		tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		st.create_from(tmp, 0)
		st.generate_tangents()
		meshes[sname] = st.commit()
	_data[v] = {"names": names, "parents": parents, "joints": joints, "extras": extras, "meshes": meshes}
	return _data[v]

## Hand mit Ärmel für die Ego-Sicht. Griff im Ursprung, der Unterarm zeigt nach +Z.
static func fp_arm(look: Dictionary, cls_id: String, side: String) -> Node3D:
	var female := int(look.get("body", 0)) == 1
	var tone: int = look["skin"]
	var v: String = (["f1", "f3", "f2", "f2"] if female else ["m1", "m3", "m2", "m2"])[tone]
	var d := _load(v)
	var skin_col: Color = G.SKINS[tone].lerp(Color(0.86, 0.68, 0.56), 0.12)
	var sleeve: Color = (G.jacket(look["jacket"])) * 1.5
	if cls_id == "gott":
		sleeve = Color(0.78, 0.76, 0.7)
	elif cls_id == "teufel":
		sleeve = Color(0.34, 0.02, 0.02)
		skin_col = Color(0.62, 0.09, 0.06)
	var n := Node3D.new()
	var meshes: Dictionary = d["meshes"]
	B.mesh(n, meshes["fp_hand_" + side], Vector3.ZERO, skin_mat(skin_col))
	B.mesh(n, meshes["fp_sleeve_" + side], Vector3.ZERO, cloth_mat(sleeve))
	return n

# ------------------------------------------------------------------ Materialien

static func skin_mat(col: Color, glow := 0.0) -> StandardMaterial3D:
	var key := "s%s%s" % [col, glow]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.52
		m.metallic_specular = 0.35
		m.normal_enabled = true
		m.normal_texture = load("res://assets/textures/skin_n.jpg")
		m.normal_scale = 0.35
		m.uv1_scale = Vector3(9, 9, 9)
		m.subsurf_scatter_enabled = true
		m.subsurf_scatter_strength = 0.18
		m.subsurf_scatter_skin_mode = true
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = col
			m.emission_energy_multiplier = glow
		_mats[key] = m
	return _mats[key]

static func cloth_mat(col: Color, scale := 9.0, rough := 0.95, kind := "fabric") -> StandardMaterial3D:
	var key := "c%s%s%s%s" % [col, scale, rough, kind]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.albedo_texture = load("res://assets/textures/%s_c.jpg" % kind)
		m.normal_enabled = true
		m.normal_texture = load("res://assets/textures/%s_n.jpg" % kind)
		m.normal_scale = 0.8
		m.roughness = rough
		m.uv1_scale = Vector3.ONE * scale
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_mats[key] = m
	return _mats[key]

static func hair_mat(col: Color) -> StandardMaterial3D:
	var m := cloth_mat(col, 14.0, 0.42, "hair")
	m.metallic_specular = 0.3
	return m

static func eye_mat(glow := Color.BLACK) -> StandardMaterial3D:
	var key := "e%s" % glow
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/humans/eye_brown.png")
		m.albedo_color = Color(0.86, 0.85, 0.84)
		m.roughness = 0.04
		m.metallic_specular = 0.6
		if glow != Color.BLACK:
			m.emission_enabled = true
			m.emission = glow
			m.emission_energy_multiplier = 3.0
		_mats[key] = m
	return _mats[key]

# ------------------------------------------------------------------ Aufbau

## Spieler und Menschen aus dem Aussehen-Wörterbuch.
static func make(look: Dictionary, cls_id := "") -> Figure:
	var female := int(look.get("body", 0)) == 1
	var tone: int = look["skin"]
	var v: String = look.get("variant", "")
	if v == "":
		v = (["f1", "f3", "f2", "f2"] if female else ["m1", "m3", "m2", "m2"])[tone]
	var f := Figure.new()
	f._build(v)
	var skin_col: Color = G.SKINS[tone].lerp(Color(0.86, 0.68, 0.56), 0.12)
	var shirt: Color = (G.jacket(look["jacket"])) * 1.5
	var pants: Color = (G.PANTS[look["pants"]] as Color) * 1.7
	var hair: Color = (G.HAIRS[look["hair"]] as Color) * 1.15
	if v == "of" or v == "om":
		hair = hair.lerp(Color(0.72, 0.72, 0.72), 0.7)
	var glow := Color.BLACK
	var robe := false
	if cls_id == "gott":
		shirt = Color(0.78, 0.76, 0.7)
		pants = shirt
		hair = Color(0.82, 0.82, 0.82)
		robe = true
	elif cls_id == "teufel":
		shirt = Color(0.34, 0.02, 0.02)
		pants = Color(0.08, 0.01, 0.01)
		skin_col = Color(0.62, 0.09, 0.06)
		hair = Color(0.06, 0.03, 0.03)
		glow = Color(1.0, 0.65, 0.05)
	f.paint({"skin": skin_col, "shirt": shirt, "pants": pants, "hair": hair, "eyes": glow})
	var style := "long" if female and v != "of" else "short"
	f.show_parts(["skin", "eyes", "brows", "shirt", "shoes"])
	if style == "long":
		f.show_part("hair_long")
		f.show_part("hair_curtain")
	else:
		f.show_part("hair_short")
	if robe:
		f.show_part("robe")
		f.show_part("under_legs", false)
		if not female:
			f.show_part("hair_curtain")
			f.show_part("hair_long")
			f.show_part("hair_short", false)
	else:
		f.show_part("pants")
		f.show_part("under_legs", false)
	f.held_skin = int(look.get("bat", 0))
	f._accessories(look, cls_id, shirt, pants, hair)
	return f

## Frei zusammengestellte Figur (Monster).
static func custom(v: String, colors: Dictionary, parts: Array) -> Figure:
	var f := Figure.new()
	f._build(v)
	f.paint(colors)
	f.show_parts(parts)
	f.idle_look = false
	return f

func _build(v: String) -> void:
	variant = v
	var d := _load(v)
	_names = d["names"]
	_parents = d["parents"]
	_rest = d["joints"]
	_extras = d["extras"]
	skel = Skeleton3D.new()
	add_child(skel)
	for i in _names.size():
		skel.add_bone(_names[i])
		_idx[_names[i]] = i
	for i in _names.size():
		var p := _parents[i]
		var offset := _rest[i] - (_rest[p] if p >= 0 else Vector3.ZERO)
		if p >= 0:
			skel.set_bone_parent(i, p)
		skel.set_bone_rest(i, Transform3D(Basis.IDENTITY, offset))
		skel.set_bone_pose_position(i, offset)
	var skin := skel.create_skin_from_rest_transforms()
	for sname: String in d["meshes"]:
		if sname.begins_with("fp_"):
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = d["meshes"][sname]
		mi.name = sname
		mi.visible = false
		skel.add_child(mi)
		mi.skin = skin
		mi.skeleton = NodePath("..")
		mi.extra_cull_margin = 0.6
		surfaces[sname] = mi
	head = BoneAttachment3D.new()
	head.bone_name = "head"
	skel.add_child(head)
	_apply_pose(0.0)

func paint(c: Dictionary) -> void:
	var skin := skin_mat(c.get("skin", Color(0.8, 0.62, 0.5)))
	var shirt := cloth_mat(c.get("shirt", Color(0.2, 0.2, 0.25)))
	var pants := cloth_mat(c.get("pants", Color(0.1, 0.1, 0.14)), 11.0)
	var hair := hair_mat(c.get("hair", Color(0.1, 0.07, 0.05)))
	var brow := cloth_mat((c.get("hair", Color(0.1, 0.07, 0.05)) as Color).darkened(0.25), 6.0, 0.7)
	var shoe := cloth_mat(Color(0.07, 0.055, 0.045), 8.0, 0.38, "skin")
	var coat := cloth_mat(c.get("coat", c.get("shirt", Color(0.1, 0.1, 0.12))), 7.0)
	for sname: String in surfaces:
		var m: Material = shirt
		if sname == "skin" or sname.begins_with("under"):
			m = skin
		elif sname == "eyes":
			m = eye_mat(c.get("eyes", Color.BLACK))
		elif sname.begins_with("hair"):
			m = hair
		elif sname == "brows":
			m = brow
		elif sname == "pants":
			m = pants
		elif sname == "shoes":
			m = shoe
		elif sname == "coat":
			m = coat
		elif sname == "apron":
			m = cloth_mat(c.get("apron", Color(0.55, 0.45, 0.35)), 5.0, 0.6, "lino")
		elif sname == "skirt":
			m = pants
		elif sname == "bikini":
			m = cloth_mat(c.get("bikini", Color(0.55, 0.04, 0.06)), 14.0, 0.45, "skin")
		elif sname == "sack":
			m = cloth_mat(c.get("sack", Color(0.7, 0.62, 0.45)), 16.0)
		surfaces[sname].material_override = m

func show_part(sname: String, on := true) -> void:
	if surfaces.has(sname):
		surfaces[sname].visible = on

func show_parts(list: Array) -> void:
	for sname: String in surfaces:
		surfaces[sname].visible = sname in list
	# Ohne Kleidung darf kein Loch bleiben.
	show_part("under_top", not ("shirt" in list))
	show_part("under_legs", not ("pants" in list or "robe" in list))
	show_part("under_feet", not ("shoes" in list))

## Punkt am Kopf, relativ zum Kopfknochen.
func on_head(key: String) -> Vector3:
	return _extras[key] - _rest[_idx["head"]]

func _accessories(look: Dictionary, cls_id: String, shirt: Color, pants: Color, hair: Color) -> void:
	var eye := on_head("eye")
	var skull := on_head("skull")
	var size: Vector3 = _extras["skull_size"]
	var top := on_head("top")
	var black := B.mat(Color(0.03, 0.025, 0.025), 0.4)
	var cy := eye.y + 0.052
	var h := top.y - cy
	match int(look.get("hat", 0)):
		1:
			var m := cloth_mat(shirt.lightened(0.05), 3.0)
			_dome(Vector3(0, cy, skull.z), Vector3(size.x + 0.022, h + 0.026, size.z + 0.024), m)
			var brim := B.cyl(head, Vector3(0, cy + 0.008, skull.z + size.z + 0.04), 0.062, 0.008, m)
			brim.scale.z = 0.9
		2:
			var felt := cloth_mat(Color(0.09, 0.07, 0.06), 6.0)
			B.cyl(head, Vector3(0, cy + 0.016, skull.z), size.z + 0.065, 0.009, felt)
			B.cyl(head, Vector3(0, cy + 0.016 + (h + 0.05) * 0.5, skull.z), size.z + 0.016, h + 0.05, felt, size.x + 0.004)
			B.cyl(head, Vector3(0, cy + 0.032, skull.z), size.z + 0.0175, 0.022, black)
		3:
			var wool := cloth_mat(pants.lightened(0.08), 12.0)
			_dome(Vector3(0, cy - 0.012, skull.z - 0.004), Vector3(size.x + 0.024, h + 0.062, size.z + 0.026), wool)
	match int(look.get("hat", 0)):
		4:
			# Stirnlampe
			var band := cloth_mat(Color(0.06, 0.06, 0.07), 10.0)
			var ring := TorusMesh.new()
			ring.inner_radius = size.x + 0.002
			ring.outer_radius = size.x + 0.02
			B.mesh(head, ring, Vector3(0, cy + 0.012, skull.z), band).scale = Vector3(1.0, 1.6, (size.z + 0.01) / (size.x + 0.01))
			var lamp := B.cyl(head, Vector3(0, cy + 0.014, skull.z + size.z + 0.022), 0.024, 0.026, B.mat(Color(0.12, 0.12, 0.13), 0.3, 0.0, 0.0, 0.8))
			lamp.rotation.x = PI * 0.5
			B.cyl(head, Vector3(0, cy + 0.014, skull.z + size.z + 0.037), 0.018, 0.003, B.mat(Color(1.0, 0.97, 0.85), 0.2, 3.0)).rotation.x = PI * 0.5
		5:
			# Zylinder
			var silk := B.mat(Color(0.02, 0.02, 0.025), 0.28)
			B.cyl(head, Vector3(0, cy + 0.022, skull.z), size.z + 0.055, 0.009, silk)
			B.cyl(head, Vector3(0, cy + 0.022 + (h + 0.13) * 0.5, skull.z), size.z + 0.012, h + 0.13, silk, size.z + 0.02)
			B.cyl(head, Vector3(0, cy + 0.045, skull.z), size.z + 0.0145, 0.028, B.mat(Color(0.45, 0.02, 0.02), 0.4))
		6:
			# Kürbiskopf
			var orange := B.mat(Color(0.85, 0.34, 0.02), 0.55, 0.0, 0.25)
			var glow := B.mat(Color(1.0, 0.72, 0.15), 0.5, 2.6)
			var mid := Vector3(0, eye.y + 0.012, skull.z)
			for i in 9:
				var a := TAU * i / 9.0
				B.ball(head, mid + Vector3(sin(a) * 0.052, 0, cos(a) * 0.052), 0.11, orange).scale = Vector3(0.8, 1.22, 0.8)
			B.cyl(head, mid + Vector3(0, 0.15, 0), 0.016, 0.06, B.mat(Color(0.12, 0.18, 0.04), 0.8), 0.01)
			for x in [-0.045, 0.045]:
				B.cyl(head, mid + Vector3(x, 0.022, 0.151), 0.028, 0.012, glow, 0.0).rotation.x = PI * 0.5
			for i in 5:
				B.box(head, mid + Vector3(-0.05 + i * 0.025, -0.05 + (0.012 if i % 2 == 0 else 0.0), 0.15), Vector3(0.022, 0.014, 0.01), glow, false)
		7:
			# Krone
			var gold := B.mat(Color(1.0, 0.76, 0.28), 0.22, 0.0, 0.0, 1.0)
			var y := top.y - 0.022
			for i in 14:
				var a := TAU * i / 14.0
				var at := Vector3(sin(a) * (size.x - 0.01), y, skull.z + cos(a) * (size.z - 0.012))
				B.box(head, at, Vector3(0.042, 0.038, 0.009), gold, false).rotation.y = a
				if i % 2 == 0:
					B.cyl(head, at + Vector3(0, 0.038, 0), 0.012, 0.045, gold, 0.0)
					B.ball(head, at + Vector3(sin(a) * 0.006, 0, cos(a) * 0.006), 0.007, B.mat(Color(0.8, 0.02, 0.06), 0.1, 0.6))
	if look.get("glasses", false):
		var frame := B.mat(Color(0.04, 0.035, 0.03), 0.25, 0.0, 0.0, 0.7)
		for x in [-0.033, 0.033]:
			var ring := TorusMesh.new()
			ring.inner_radius = 0.0205
			ring.outer_radius = 0.0238
			B.mesh(head, ring, Vector3(x, eye.y, eye.z + 0.028), frame).rotation.x = PI * 0.5
			B.box(head, Vector3(x * 1.95, eye.y + 0.003, eye.z - 0.022), Vector3(0.003, 0.004, 0.105), frame, false).rotation.y = -signf(x) * 0.13
		B.box(head, Vector3(0, eye.y + 0.008, eye.z + 0.028), Vector3(0.02, 0.0035, 0.0035), frame, false)
	if cls_id == "gott":
		var halo := TorusMesh.new()
		halo.inner_radius = 0.118
		halo.outer_radius = 0.14
		B.mesh(head, halo, top + Vector3(0, 0.11, -0.02), B.mat(Color(1.0, 0.8, 0.3), 0.3, 1.6)).rotation.x = -0.12
		var mouth := on_head("mouth")
		var white := hair_mat(Color(0.86, 0.86, 0.84))
		loft(head, [[-0.2, 0.008, 0.006], [-0.13, 0.03, 0.018, -0.006], [-0.06, 0.056, 0.032, -0.022], [-0.032, 0.06, 0.028, -0.036]], white, mouth + Vector3(0, -0.006, -0.002))
		for x in [-0.019, 0.019]:
			loft(head, [[-0.006, 0.02, 0.007], [0.006, 0.017, 0.006]], white, mouth + Vector3(x, 0.012, 0.0)).rotation.z = -signf(x) * 0.35
		B.light(self, Vector3(0, 2.25, 0.1), Color(1.0, 0.9, 0.65), 0.25, 2.6)
	elif cls_id == "teufel":
		var horn := B.mat(Color(0.07, 0.035, 0.025), 0.3)
		for side in [-1.0, 1.0]:
			var base := Vector3(side * 0.048, cy + 0.028, skull.z + size.z - 0.025)
			_horn(head, base, [Vector3.ZERO, Vector3(side * 0.028, 0.045, 0.006), Vector3(side * 0.048, 0.092, -0.014), Vector3(side * 0.044, 0.135, -0.052)], 0.022, horn)
		# Schwanz mit Spitze
		var red := B.mat(Color(0.3, 0.02, 0.02), 0.45)
		var at := BoneAttachment3D.new()
		at.bone_name = "hips"
		skel.add_child(at)
		_horn(at, Vector3(0, -0.02, -0.09), [Vector3.ZERO, Vector3(0.02, -0.2, -0.16), Vector3(0.1, -0.42, -0.2), Vector3(0.2, -0.52, -0.3), Vector3(0.24, -0.46, -0.4)], 0.02, red)
		B.cyl(at, Vector3(0.25, -0.43, -0.43), 0.035, 0.08, red, 0.0).rotation = Vector3(-0.9, 0, -0.3)

func _dome(pos: Vector3, scale_: Vector3, m: Material) -> void:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 1.0
	s.is_hemisphere = true
	s.radial_segments = 24
	s.rings = 10
	B.mesh(head, s, pos, m).scale = scale_

static func _horn(parent: Node3D, base: Vector3, pts: Array, radius: float, m: Material) -> void:
	var n := pts.size() - 1
	for i in n:
		var a: Vector3 = base + pts[i]
		var b: Vector3 = base + pts[i + 1]
		var d := b - a
		var r0 := radius * (1.0 - float(i) / n)
		var r1 := radius * (1.0 - float(i + 1) / n)
		var c := B.cyl(parent, (a + b) * 0.5, maxf(r0, 0.002), d.length() * 1.08, m, maxf(r1, 0.001))
		c.quaternion = Quaternion(Vector3.UP, d.normalized())
		if i > 0:
			B.ball(parent, a, r0, m)

# ------------------------------------------------------------------ Bewegung

func walk(speed: float, delta: float) -> void:
	_speed = speed
	_speed_t = 0.15
	if speed > 0.1:
		_phase += delta * speed * (4.2 if crouching else 3.4)

func swing() -> void:
	_swing = 0.0

func _process(delta: float) -> void:
	_speed_t -= delta
	if _speed_t <= 0.0:
		_speed = 0.0
	_crouch = move_toward(_crouch, 1.0 if crouching else 0.0, delta * 5.0)
	_swing = minf(1.0, _swing + delta * 2.6)
	_apply_pose(delta)

func _dir_of(angle: float, side := 0.0) -> Vector3:
	return Vector3(side, -cos(angle), sin(angle)).normalized()

func _apply_pose(_delta: float) -> void:
	var dirs: Dictionary = {}
	var rots: Dictionary = {}
	var c := _crouch
	var amp := minf(0.62, _speed * (0.3 if crouching else 0.23))
	var t := Time.get_ticks_msec() * 0.001 + _offs
	var breathe := sin(t * 1.7) * 0.012
	var drop := 0.0
	var hips_z := 0.0
	var l1 := _rest[_idx["thigh_l"]].distance_to(_rest[_idx["shin_l"]])
	var l2 := _rest[_idx["shin_l"]].distance_to(_rest[_idx["foot_l"]])
	for side: String in ["l", "r"]:
		var sx := 1.0 if side == "l" else -1.0
		var ph := _phase + (0.0 if side == "l" else PI)
		var s := sin(ph)
		var thigh := s * amp + 1.05 * c
		var shin := s * amp - maxf(0.0, cos(ph)) * amp * 1.5 - 0.78 * c
		dirs["thigh_" + side] = _dir_of(thigh, sx * (0.035 + 0.1 * c))
		dirs["shin_" + side] = _dir_of(shin, sx * 0.015)
		var arm := -s * amp * 0.85 + 0.2 * c
		dirs["uarm_" + side] = _dir_of(arm, sx * (0.14 + 0.06 * c))
		dirs["farm_" + side] = _dir_of(arm + 0.24 + maxf(0.0, -s) * amp * 0.5 + 0.5 * c, sx * 0.05)
	drop = (l1 * (1.0 - cos(1.05 * c)) + l2 * (1.0 - cos(0.78 * c))) - absf(cos(_phase)) * amp * 0.03 + amp * 0.02
	hips_z = -0.12 * c
	rots["spine"] = Quaternion(Vector3.RIGHT, 0.34 * c + amp * 0.06)
	rots["chest"] = Quaternion(Vector3.RIGHT, 0.2 * c + breathe)
	var look_yaw := head_yaw
	if idle_look and _speed < 0.1:
		look_yaw += sin(t * 0.55) * 0.2
	rots["neck"] = Quaternion(Vector3.UP, look_yaw * 0.45) * Quaternion(Vector3.RIGHT, -0.22 * c - aim_pitch * 0.3)
	rots["head"] = Quaternion(Vector3.UP, look_yaw * 0.55) * Quaternion(Vector3.BACK, head_tilt) * Quaternion(Vector3.RIGHT, -0.26 * c - aim_pitch * 0.35)
	var pitch := Quaternion(Vector3.RIGHT, -aim_pitch)
	if ARM_HOLD.has(holding):
		var h: Array = ARM_HOLD[holding]
		var up: Vector3 = (h[0] as Vector3).normalized()
		var fore: Vector3 = (h[1] as Vector3).normalized()
		if holding == "shotgun":
			fore = pitch * fore
			dirs["uarm_l"] = (pitch * Vector3(0.1, -0.55, 0.83)).normalized()
			dirs["farm_l"] = (pitch * Vector3(-0.62, 0.02, 0.78)).normalized()
		elif _swing < 1.0:
			var raise := Vector3(-0.45, 0.55, 0.15).normalized()
			var fraise := Vector3(-0.05, 0.75, -0.55).normalized()
			var hit := Vector3(-0.08, -0.35, 0.93).normalized()
			var fhit := Vector3(0.25, -0.35, 0.9).normalized()
			if _swing < 0.3:
				var k := _swing / 0.3
				up = up.slerp(raise, k)
				fore = fore.slerp(fraise, k)
			elif _swing < 0.55:
				var k := (_swing - 0.3) / 0.25
				up = raise.slerp(hit, k)
				fore = fraise.slerp(fhit, k)
			else:
				var k := (_swing - 0.55) / 0.45
				up = hit.slerp(up, k)
				fore = fhit.slerp(fore, k)
		dirs["uarm_r"] = up
		dirs["farm_r"] = fore
	elif _swing < 1.0:
		var k := sin(_swing * PI)
		dirs["uarm_r"] = (dirs["uarm_r"] as Vector3).slerp(Vector3(-0.2, 0.1, 0.97).normalized(), k)
		dirs["farm_r"] = (dirs["farm_r"] as Vector3).slerp(Vector3(0.0, 0.2, 0.98).normalized(), k)
	if torch_on and holding != "shotgun":
		dirs["uarm_l"] = Vector3(0.2, -0.93, 0.16).normalized()
		dirs["farm_l"] = (pitch * Vector3(-0.04, -0.08, 1.0)).normalized()
	if pose_kind == "crawl":
		# Auf allen vieren, der Kopf verdreht nach oben.
		drop = l1 * 0.62
		hips_z = -0.25
		rots["spine"] = Quaternion(Vector3.RIGHT, 1.0)
		rots["chest"] = Quaternion(Vector3.RIGHT, 0.45)
		rots["neck"] = Quaternion(Vector3.RIGHT, -0.9)
		rots["head"] = Quaternion(Vector3.BACK, 2.3 + sin(t * 9.0) * 0.08) * Quaternion(Vector3.RIGHT, -0.45)
		for side: String in ["l", "r"]:
			var sx := 1.0 if side == "l" else -1.0
			var s := sin(_phase + (0.0 if side == "l" else PI))
			dirs["thigh_" + side] = Vector3(sx * 0.55, -0.35, 0.55 + s * 0.3).normalized()
			dirs["shin_" + side] = Vector3(sx * 0.1, -0.75, -0.66 + s * 0.2).normalized()
			dirs["uarm_" + side] = Vector3(sx * 0.75, -0.2, 0.55 - s * 0.35).normalized()
			dirs["farm_" + side] = Vector3(sx * 0.05, -1.0, 0.12 - s * 0.2).normalized()
	var n := _names.size()
	var global_rot: Array[Quaternion] = []
	var global_pos := PackedVector3Array()
	global_rot.resize(n)
	global_pos.resize(n)
	for i in n:
		var bname: String = _names[i]
		var p := _parents[i]
		var parent_rot := global_rot[p] if p >= 0 else Quaternion.IDENTITY
		var local := Quaternion.IDENTITY
		var pos := _rest[i] - (_rest[p] if p >= 0 else Vector3.ZERO)
		if i == 0:
			pos += Vector3(0, -drop, hips_z)
			skel.set_bone_pose_position(0, pos)
		if dirs.has(bname):
			var child := _child_of(i)
			var rest_dir := (_rest[child] - _rest[i]).normalized()
			local = Quaternion(rest_dir, (parent_rot.inverse() * (dirs[bname] as Vector3)).normalized())
		elif bname.begins_with("foot"):
			local = parent_rot.inverse() if pose_kind != "crawl" else Quaternion.IDENTITY
		elif bname.begins_with("fing") or bname.begins_with("tip"):
			local = _curl(i, bname)
		elif rots.has(bname):
			local = rots[bname]
		skel.set_bone_pose_rotation(i, local)
		global_rot[i] = parent_rot * local
		global_pos[i] = pos if p < 0 else global_pos[p] + global_rot[p] * pos
	_place_items(global_rot, global_pos)

func _child_of(i: int) -> int:
	var next: String = {"uarm": "farm", "farm": "hand", "thigh": "shin", "shin": "foot"}[(_names[i] as String).split("_")[0]]
	return _idx[next + "_" + (_names[i] as String).split("_")[1]]

func _curl(i: int, bname: String) -> Quaternion:
	var side: String = bname.split("_")[1]
	var sx := 1.0 if side == "l" else -1.0
	var from := _rest[_idx["fing_" + side]]
	var dir := (_rest[_idx["tip_" + side]] - from).normalized()
	var inward := Vector3(-sx, -0.5, 0.25).normalized()
	var axis := dir.cross(inward).normalized()
	var gripping := (side == "r" and holding != "") or (side == "l" and (torch_on or holding == "shotgun"))
	var angle := 1.15 if gripping else 0.22
	return Quaternion(axis, angle if i == _idx["fing_" + side] else angle * 1.1)

func _place_items(rot: Array[Quaternion], pos: PackedVector3Array) -> void:
	if holding != _held_kind:
		if _held:
			_held.free()
			_held = null
		_held_kind = holding
		if holding != "":
			_held = Weapons.build(holding, held_skin)
			add_child(_held)
			_apply_layer(_held)
	if _held:
		var hand: int = _idx["hand_r"]
		_held.position = pos[hand] + rot[hand] * (_extras["grip_r"] - _rest[hand])
		match holding:
			"shotgun":
				_held.quaternion = Quaternion(Vector3.RIGHT, -aim_pitch)
			"bat", "cleaver", "axe":
				var fore := rot[_idx["farm_r"]] * (_rest[hand] - _rest[_idx["farm_r"]]).normalized()
				_held.quaternion = Quaternion(Vector3.UP, (fore * 0.55 + Vector3(-0.12, 0.85, 0.1)).normalized()) if _swing >= 1.0 else Quaternion(Vector3.UP, (fore + Vector3(0, 0.35, 0.35)).normalized())
			_:
				_held.quaternion = Quaternion(Vector3.RIGHT, 0.1 + (sin(minf(_swing * 1.6, 1.0) * PI) * 1.1))
	if torch_on != (_torch != null):
		if torch_on:
			_torch = Weapons.build("torch")
			add_child(_torch)
			_apply_layer(_torch)
		else:
			_torch.free()
			_torch = null
	if _torch:
		var hand: int = _idx["hand_l"]
		_torch.position = pos[hand] + rot[hand] * (_extras["grip_l"] - _rest[hand])
		_torch.quaternion = Quaternion(Vector3.RIGHT, -aim_pitch)
		_torch.visible = holding != "shotgun"

## Befestigung an einem Knochen; Positionen darin relativ zum Gelenk.
func attach(bone: String) -> BoneAttachment3D:
	var at := BoneAttachment3D.new()
	at.bone_name = bone
	skel.add_child(at)
	return at

func rel(bone: String, key: String) -> Vector3:
	return _extras[key] - _rest[_idx[bone]]

func joint_pos(bone: String) -> Vector3:
	return _rest[_idx[bone]]

## Höhe des Kopfes über dem Boden (für Namensschilder).
func height() -> float:
	return _extras["top"].y - _crouch * 0.45

func set_layer(layer: int) -> void:
	_layer = layer
	_apply_layer(self)

func _apply_layer(node: Node) -> void:
	for m in node.find_children("*", "VisualInstance3D", true, false):
		if not m is Light3D:
			m.layers = _layer

# ------------------------------------------------------------------ Grundformen (Hund, Kleinteile)

static var _mesh_cache: Dictionary = {}

## Glatter Körper aus Querschnitten: rings = [[y, radius_x, radius_z, versatz_z], ...] von unten nach oben.
static func loft(parent: Node3D, rings: Array, m: Material, pos := Vector3.ZERO, seg := 18) -> MeshInstance3D:
	var key := str(rings) + str(seg)
	if not _mesh_cache.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)
		var all: Array = []
		var first: Array = rings[0]
		var last: Array = rings[rings.size() - 1]
		all.append([first[0] - first[1] * 0.35, 0.001, 0.001, first[3] if first.size() > 3 else 0.0])
		all.append_array(rings)
		all.append([last[0] + last[1] * 0.35, 0.001, 0.001, last[3] if last.size() > 3 else 0.0])
		for r: Array in all:
			for i in seg:
				var a := TAU * i / seg
				st.add_vertex(Vector3(cos(a) * r[1], r[0], sin(a) * r[2] + (r[3] if r.size() > 3 else 0.0)))
		for j in all.size() - 1:
			for i in seg:
				var a := j * seg + i
				var b := j * seg + (i + 1) % seg
				for v: int in [a, b, a + seg, b, b + seg, a + seg]:
					st.add_index(v)
		st.generate_normals()
		_mesh_cache[key] = st.commit()
	return B.mesh(parent, _mesh_cache[key], pos, m)

static func pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var p := Node3D.new()
	p.position = pos
	parent.add_child(p)
	return p

## Einfaches Gelenkglied (Hund, Haarsträhnen, Zähne).
static func joint(parent: Node3D, pos: Vector3, length: float, r_top: float, r_bottom: float, m: Material) -> Node3D:
	var p := pivot(parent, pos)
	loft(p, [[-length, r_bottom, r_bottom], [-length * 0.55, (r_top + r_bottom) * 0.55, (r_top + r_bottom) * 0.55], [0.0, r_top, r_top]], m, Vector3.ZERO, 12)
	return p
