extends Node3D
## Das Haus: Keller, Laden, Wohnung, Dachboden, dazu der verschneite Hof.
## Baut auch den Wegpunkt-Graphen für Kunden und Mörder.

var game: Node3D
var graph := AStar3D.new()
var ids: Dictionary = {}
var openings: Array[Dictionary] = []
var lamps: Array[OmniLight3D] = []
var lamp_bulbs: Array[MeshInstance3D] = []
var shelf_visuals: Array[Node3D] = []
var attic_door: Node3D
var env: Environment
var moon: DirectionalLight3D
var power := true

var wall: StandardMaterial3D
var wood: StandardMaterial3D
var dark: StandardMaterial3D
var floor_m: StandardMaterial3D
var stone: StandardMaterial3D
var metal: StandardMaterial3D
var cloth: StandardMaterial3D
var blood: StandardMaterial3D
var rng := RandomNumberGenerator.new()
var half := Vector2(9.0, 7.0)
var rooms: Array = []
var pt: Dictionary = {}
var obstacles: Array[Rect2] = []
var opening_names: Dictionary = {}
var tv_light: OmniLight3D
var car: Node3D
var stair_boxes: Array[AABB] = []   # Raum der Treppen, hier darf nichts stehen
var map_half := Vector2.ZERO        # Kartenausschnitt (0 = half)
var map_mid := Vector2.ZERO
var areas: Array[Rect2] = []      # begehbare Anbauten außerhalb von half

func build(g: Node3D) -> void:
	game = g
	rng.seed = 31031922
	wall = Tex.mat("wallpaper", Color(0.85, 0.74, 0.58), 0.6)
	wood = Tex.mat("planks", Color(0.85, 0.66, 0.46), 0.9, 0.7)
	dark = Tex.mat("planks", Color(0.4, 0.29, 0.2), 0.9, 0.8)
	floor_m = Tex.mat("planks", Color(0.75, 0.56, 0.38), 0.5, 0.55)
	stone = Tex.mat("brick", Color(0.75, 0.62, 0.55), 0.5, 1.0, 1.4)
	metal = Tex.mat("metal", Color(0.45, 0.46, 0.5), 1.0, 0.7, 0.6, 0.75)
	cloth = Tex.mat("fabric", Color(0.55, 0.1, 0.1), 2.0)
	blood = B.mat(Color(0.16, 0.0, 0.0), 0.12)
	_environment()
	_make()

## Jedes Kapitel baut hier seine eigene Karte.
func _make() -> void:
	rooms = ROOMS.duplicate()
	rooms.append([0.0, Rect2(4.5, -14.1, 9.6, 6.9), "Scheune", "Barn"])
	map_half = Vector2(11.8, 10.8)
	map_mid = Vector2(2.4, -3.5)
	opening_names = {"front": ["Vordertür", "front door"], "winL": ["Schaufenster links", "left shop window"], "winR": ["Schaufenster rechts", "right shop window"],
		"back": ["Hintertür", "back door"], "store": ["Lagerfenster", "storage window"], "side": ["Seitenfenster", "side window"],
		"barn": ["Scheunentor", "barn door"], "barnwin": ["Scheunenfenster", "barn window"]}
	pt = {"player": [Vector3(1.0, 0.05, 2.4), Vector3(-0.4, 0.05, 2.4)], "yaw": 0.0, "dog": Vector3(5.6, 0, 1.6), "phone": Vector3(2.45, 1.2, 0.9),
		"queue": Vector3(3.0, 0, 2.0), "qstep": Vector3(-0.7, 0, 0), "lane": 2.4,
		"spots": [Vector3(-5.0, 0, 4.5), Vector3(-2.3, 0, 4.5), Vector3(5.2, 0, 5.0)],
		"in": PackedVector3Array([Vector3(0, 0, 7.8), Vector3(0, 0, 6.2), Vector3(0, 0, 4.5)]),
		"out": PackedVector3Array([Vector3(0, 0, 3.0), Vector3(0, 0, 6.2), Vector3(0, 0, 7.8)]),
		"windows": [Vector3(-4.5, 0, 7.55), Vector3(4.5, 0, 7.55)], "above": 6.2, "static": Vector3(0.6, 1.0, -2.1)}
	_shell()
	_stairs()
	_openings([["front", Vector3(0, 0, 7.1), Vector3(0, 0, 1), 1.5, true],
		["winL", Vector3(-4.5, 0, 7.1), Vector3(0, 0, 1), 2.0, false],
		["winR", Vector3(4.5, 0, 7.1), Vector3(0, 0, 1), 2.0, false],
		["back", Vector3(3.0, 0, -7.1), Vector3(0, 0, -1), 1.3, true],
		["store", Vector3(-3.5, 0, -7.1), Vector3(0, 0, -1), 1.6, false],
		["side", Vector3(9.1, 0, 3.0), Vector3(1, 0, 0), 1.6, false],
		["barn", Vector3(10.0, 0, -14.1), Vector3(0, 0, -1), 1.4, true],
		["barnwin", Vector3(14.1, 0, -10.5), Vector3(1, 0, 0), 1.6, false]])
	_shop()
	_back_rooms()
	_upstairs()
	_attic()
	_cellar()
	_outside()
	_barn()
	_decor()
	_secrets()
	_graph()
	pt["inside"] = node_pos("cS")

# ------------------------------------------------------------ Haken für die Kapitel

func tick(_delta: float) -> void:
	pass

func time_up() -> void:
	game.win_night()

func on_night() -> void:
	pass

## Spielstand wurde vom Host übernommen: Sichtbares angleichen.
func on_state() -> void:
	for n in get_children():
		if n.has_meta("tkey"):
			n.visible = not G.state.get("tkey", false)

## Handlung einer Karte (rechnet immer der Host).
func act(what: String, _arg: int, _p: Node3D) -> void:
	if what == "tkey" and not G.state.get("tkey", false):
		G.state["tkey"] = true
		Audio.play("click")
		game.hud.say(G.t("Zündschlüssel. Wofür wohl?", "An ignition key. For what, I wonder?"))
		on_state()
	elif what == "coin" and G.state["money"] >= 1:
		G.state["money"] -= 1
		Audio.play_at("splash", game, Vector3(6.2, 0.5, -12.9), -6.0, 1.4)
		game.secret_step("k1_brunnen", 3, G.t("Die Münze fällt lange.", "The coin falls for a long time."))

func night_music() -> String:
	return "night"

func night_objective() -> String:
	return G.t("Überlebe bis 6:00. Vernagle Fenster und Türen (E).", "Survive until 6 a.m. Board up windows and doors (E).")

func clock_label(frac: float) -> String:
	var m := int(frac * 360.0)
	return "%02d:%02d" % [m / 60, m % 60]

func win_title() -> String:
	return "6:00"

func win_text() -> String:
	return G.t("Die Sonne geht auf. Du lebst. %s: +%d €.", "The sun rises. You're alive. %s: +%d €.")

func death_text() -> String:
	return G.t("Morgen steht ein neues Schild an der Tür. Jemand anderes wird den Laden kaufen.", "Tomorrow there's a new sign on the door. Someone else will buy the shop.")

## Steht die Karte in einem Hof? Dann kommt er in der Szene vom Wald her.
func yard_intro() -> bool:
	return true

func spawn_point() -> Vector3:
	return pt["inside"]

## Hier tauchen Kunden auf, bevor sie hereinkommen.
func customer_spawn() -> Vector3:
	var out: PackedVector3Array = pt["out"]
	return out[out.size() - 1] + Vector3(randf_range(-2, 2), 0, 4.2)

func map_center(_pos: Vector3) -> Vector2:
	return map_mid

func map_extent() -> Vector2:
	return half if map_half == Vector2.ZERO else map_half

func is_outside(pos: Vector3) -> bool:
	if absf(pos.x) <= half.x + 0.2 and absf(pos.z) <= half.y + 0.2:
		return false
	return not rooms.any(func(r: Array) -> bool: return (r[1] as Rect2).has_point(Vector2(pos.x, pos.z)))

## Stelle, an der ein geheimes Ende Schritt für Schritt ausgelöst wird.
func _secret_spot(id: String, need: int, pos: Vector3, size: Vector3, prompt: Array, step: Array = ["", ""], when := Callable()) -> Interact:
	return Interact.make(self, pos, size,
		func(_p: Node) -> String:
			if (when.is_valid() and not when.call()) or game.secret_count(id) >= need:
				return ""
			return G.t(prompt[0], prompt[1]),
		func(_p: Node) -> void:
			if not when.is_valid() or when.call():
				game.secret_step(id, need, G.t(step[0], step[1])))

## Ware im Regal anzeigen.
func draw_stock(v: Node3D, i: int, n: int) -> void:
	var size: Vector3 = [Vector3(0.16, 0.26, 0.035), Vector3(0.21, 0.28, 0.12), Vector3(0.36, 0.3, 0.3)][i]
	var foil: Array = [Color(0.55, 0.58, 0.65), Color(0.1, 0.1, 0.14), Color(0.55, 0.38, 0.08)]
	for k in n:
		var p := Vector3(-0.65 + (k % 4) * 0.43, 0.175 + size.y * 0.5 + (k / 4) * 0.5, 0.05)
		var pack := Node3D.new()
		pack.position = p
		pack.rotation.y = ((k * 37) % 9 - 4) * 0.03
		v.add_child(pack)
		B.box(pack, Vector3.ZERO, size, B.mat(foil[i], 0.25, 0.0, 0.0, 0.7), false)
		_art_quad(pack, Vector3(0, 0, size.z * 0.5 + 0.002), Vector2(size.x * 0.88, size.y * 0.92), "karte%d" % ((k + i) % 4), 0.3)

func _environment() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 4.0
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.04
	env.fog_enabled = true
	var fplus := RenderingServer.get_current_rendering_method() == "forward_plus"
	env.ssao_enabled = G.quality > 0
	env.ssao_radius = 0.8
	env.ssao_intensity = 2.5
	env.ssil_enabled = fplus and G.quality > 0
	env.ssr_enabled = fplus and G.quality > 0
	env.ssr_max_steps = 48
	env.sdfgi_enabled = fplus and G.quality > 1
	env.sdfgi_use_occlusion = true
	env.sdfgi_energy = 0.6
	env.volumetric_fog_enabled = fplus and G.quality > 0
	env.volumetric_fog_density = 0.022
	env.volumetric_fog_albedo = Color(0.6, 0.65, 0.75)
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 0.94
	we.environment = env
	add_child(we)
	moon = DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38, 35, 0)
	moon.shadow_enabled = true
	add_child(moon)
	get_viewport().msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][G.quality]

func set_time(night: bool) -> void:
	env.background_color = Color(0.008, 0.012, 0.025) if night else Color(0.45, 0.49, 0.56)
	env.ambient_light_color = Color(0.25, 0.3, 0.5) if night else Color(0.7, 0.65, 0.6)
	env.ambient_light_energy = 0.18 if night else 0.45
	env.fog_light_color = Color(0.02, 0.03, 0.06) if night else Color(0.45, 0.49, 0.56)
	env.fog_density = 0.028 if night else 0.008
	moon.light_color = Color(0.45, 0.55, 0.9) if night else Color(1.0, 0.85, 0.7)
	moon.light_energy = 0.22 if night else 0.7
	set_power(power)

func set_power(on: bool) -> void:
	power = on
	var night: bool = game.is_night
	for i in lamps.size():
		lamps[i].visible = on
		lamps[i].light_energy = lamps[i].get_meta("base") * (0.55 if night else 1.0)
		lamp_bulbs[i].visible = on

func _lamp(pos: Vector3, energy := 1.3, rng_m := 8.0, shadow := false) -> void:
	var l := B.light(self, pos + Vector3(0, -0.15, 0), Color(1.0, 0.74, 0.46), energy * 1.15, rng_m, G.quality > 1 or (G.quality == 1 and shadow))
	l.shadow_blur = 1.5
	l.set_meta("base", energy * 1.15)
	lamps.append(l)
	B.cyl(self, pos + Vector3(0, 0.1, 0), 0.01, 0.3, dark)
	B.cyl(self, pos + Vector3(0, -0.03, 0), 0.2, 0.12, metal, 0.05).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp_bulbs.append(B.ball(self, pos + Vector3(0, -0.11, 0), 0.05, B.mat(Color(1.0, 0.8, 0.5), 0.5, 3.0)))

## Feine Staubflocken, die im Lampenlicht treiben.
func _dust(pos: Vector3, extents: Vector3, amount: int) -> void:
	if G.quality == 0:
		return
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.direction = Vector3(1, -0.15, 0.3)
	p.spread = 180.0
	p.gravity = Vector3(0, -0.006, 0)
	p.initial_velocity_min = 0.01
	p.initial_velocity_max = 0.05
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.3
	var q := QuadMesh.new()
	q.size = Vector2(0.007, 0.007)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(0.95, 0.88, 0.75, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	q.material = m
	p.mesh = q
	p.position = pos
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)

func _slab(y: float, holes: Array, m: Material) -> void:
	# Deckenplatte in Streifen um die Treppenlöcher herum.
	var zs: Array[float] = [-7.0, 7.0]
	for h: Rect2 in holes:
		zs.append(h.position.y)
		zs.append(h.end.y)
	zs.sort()
	for i in zs.size() - 1:
		var z0 := zs[i]
		var z1 := zs[i + 1]
		if z1 - z0 < 0.01:
			continue
		var spans: Array = [Vector2(-9.0, 9.0)]
		for h: Rect2 in holes:
			if h.position.y < z1 - 0.005 and h.end.y > z0 + 0.005:
				var next: Array = []
				for s: Vector2 in spans:
					if h.position.x > s.x:
						next.append(Vector2(s.x, minf(s.y, h.position.x)))
					if h.end.x < s.y:
						next.append(Vector2(maxf(s.x, h.end.x), s.y))
				spans = next
		for s: Vector2 in spans:
			if s.y - s.x > 0.01:
				B.box(self, Vector3((s.x + s.y) * 0.5, y - 0.1, (z0 + z1) * 0.5), Vector3(s.y - s.x, 0.2, z1 - z0), m, true, false)

## Wand entlang X oder Z mit Öffnungen [mitte, breite, unten, oben].
func _wall(along_x: bool, fixed: float, a: float, b: float, y: float, h: float, holes: Array, m: Material) -> void:
	holes.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var cur := a
	var seg := func(s0: float, s1: float, y0: float, y1: float) -> void:
		if s1 - s0 < 0.01 or y1 - y0 < 0.01:
			return
		var c := Vector3((s0 + s1) * 0.5, y + (y0 + y1) * 0.5, fixed) if along_x else Vector3(fixed, y + (y0 + y1) * 0.5, (s0 + s1) * 0.5)
		var sz := Vector3(s1 - s0, y1 - y0, 0.2) if along_x else Vector3(0.2, y1 - y0, s1 - s0)
		B.box(self, c, sz, m, true, false)
		if y0 < 1.0:
			obstacles.append(Rect2(c.x - sz.x * 0.5, c.z - sz.z * 0.5, sz.x, sz.z))
	for o: Array in holes:
		var h0: float = o[0] - o[1] * 0.5
		var h1: float = o[0] + o[1] * 0.5
		seg.call(cur, h0, 0.0, h)
		seg.call(h0, h1, 0.0, o[2])
		seg.call(h0, h1, o[3], h)
		cur = h1
	seg.call(cur, b, 0.0, h)

const HOLE_CELLAR := Rect2(-9.0, -5.5, 1.65, 4.5)
const HOLE_BACK := Rect2(7.35, -5.5, 1.65, 4.5)
const HOLE_FRONT := Rect2(-9.0, 0.6, 1.65, 4.5)
const HOLE_ATTIC := Rect2(7.35, 0.6, 1.65, 4.5)

func _shell() -> void:
	_slab(-3.0, [], stone)
	_slab(0.0, [HOLE_CELLAR], floor_m)
	_slab(3.0, [HOLE_BACK, HOLE_FRONT], floor_m)
	_slab(6.0, [HOLE_ATTIC], wood)
	_slab(9.0, [], dark)
	var outer := B.mat(Color(0.3, 0.24, 0.2), 0.95, 0.0, 0.22)
	for level in [[-3.0, stone], [3.0, wall], [6.0, wood]]:
		var y: float = level[0]
		var m: Material = level[1]
		_wall(true, -7.1, -9.2, 9.2, y, 3.0, [], m)
		_wall(true, 7.1, -9.2, 9.2, y, 3.0, [], m)
		_wall(false, -9.1, -7.0, 7.0, y, 3.0, [], m)
		_wall(false, 9.1, -7.0, 7.0, y, 3.0, [], m)
	_wall(true, 7.1, -9.2, 9.2, 0.0, 3.0, [[-4.5, 2.0, 0.8, 2.3], [0.0, 1.5, 0.0, 2.3], [4.5, 2.0, 0.8, 2.3]], outer)
	_wall(true, -7.1, -9.2, 9.2, 0.0, 3.0, [[-3.5, 1.6, 0.9, 2.2], [3.0, 1.3, 0.0, 2.3], [8.1, 1.4, 0.0, 2.3]], outer)
	_wall(false, -9.1, -7.0, 7.0, 0.0, 3.0, [], outer)
	_wall(false, 9.1, -7.0, 7.0, 0.0, 3.0, [[3.0, 1.6, 0.9, 2.2]], outer)
	# Innenwände
	_wall(true, -1.0, -7.35, 9.0, 0.0, 2.8, [[-3.5, 1.4, 0.0, 2.2], [3.5, 1.4, 0.0, 2.2]], wall)
	_wall(false, 0.0, -7.0, -1.1, 0.0, 2.8, [[-4.0, 1.2, 0.0, 2.2]], wall)
	_wall(true, -1.0, -7.3, 7.3, 3.0, 2.8, [[-3.5, 1.4, 0.0, 2.2], [3.5, 1.4, 0.0, 2.2]], wall)
	_wall(false, 0.0, -7.0, -1.1, 3.0, 2.8, [[-4.0, 1.2, 0.0, 2.2]], wall)
	_wall(false, -2.0, -7.0, 7.0, -3.0, 2.8, [[0.0, 1.5, 0.0, 2.2]], stone)
	# Deckenbalken
	for x in [-6.0, -2.0, 2.0, 6.0]:
		B.box(self, Vector3(x, 2.7, 3.0), Vector3(0.22, 0.2, 7.9), dark, false)
		B.box(self, Vector3(x, 8.7, 0.0), Vector3(0.22, 0.3, 14.0), dark, false)

## Treppe: sichtbare Stufen, unsichtbare Rampe, Brüstung an der offenen Seite.
func _flight(x: float, y: float, z0: float, open_side: float) -> void:
	var run := 4.5
	for i in 16:
		var h := (i + 1) * 3.0 / 16.0
		B.box(self, Vector3(x, y + h - 0.1, z0 + (i + 0.5) * run / 16.0), Vector3(1.5, 0.2, run / 16.0), wood, false).set_meta("stair", true)
		var sx := x + open_side * 0.78
		B.box(self, Vector3(sx, y + (h + 0.55) * 0.5, z0 + (i + 0.5) * run / 16.0), Vector3(0.1, h + 0.55, run / 16.0), dark, true, false).set_meta("stair", true)
	var angle := atan2(3.0, run)
	var ramp := B.body(self, Vector3(x, y + 1.5 - 0.1 / cos(angle), z0 + run * 0.5), Vector3(1.5, 0.2, sqrt(9.0 + run * run)))
	ramp.rotation.x = -angle
	B.box(self, Vector3(x, y + 1.3, z0 + run - 0.05), Vector3(1.5, 2.6, 0.1), dark).set_meta("stair", true)
	stair_boxes.append(AABB(Vector3(x - 0.7, y + 0.1, z0 + 0.05), Vector3(1.4, 2.6, run - 0.2)))

func _stairs() -> void:
	_flight(-8.2, -3.0, -5.5, 1.0)
	_flight(8.2, 0.0, -5.5, -1.0)
	_flight(-8.2, 0.0, 0.6, 1.0)
	_flight(8.2, 3.0, 0.6, -1.0)
	for r in [[-7.3, 0.0, HOLE_CELLAR], [7.3, 3.0, HOLE_BACK], [-7.3, 3.0, HOLE_FRONT], [7.3, 6.0, HOLE_ATTIC]]:
		var x: float = r[0]
		var y: float = r[1]
		var h: Rect2 = r[2]
		B.box(self, Vector3(x, y + 0.5, h.position.y + h.size.y * 0.5), Vector3(0.08, 1.0, h.size.y), dark)
		B.box(self, Vector3(signf(x) * 8.2, y + 0.5, h.position.y - 0.04), Vector3(1.7, 1.0, 0.08), dark)

func _openings(defs: Array) -> void:
	# [name, pos, Außenrichtung, breite, ist Tür]
	for d: Array in defs:
		var node := Node3D.new()
		node.position = d[1]
		var out: Vector3 = d[2]
		node.rotation.y = atan2(out.x, out.z)
		add_child(node)
		var w: float = d[3]
		var door: bool = d[4]
		var panel := Node3D.new()
		node.add_child(panel)
		if door:
			B.box(panel, Vector3(0, 1.15, 0), Vector3(w, 2.3, 0.1), dark, false)
			B.box(panel, Vector3(0, 1.7, -0.06), Vector3(w * 0.55, 0.6, 0.02), B.mat(Color(0.2, 0.3, 0.45, 0.45), 0.1), false)
			B.ball(panel, Vector3(w * 0.35, 1.05, -0.1), 0.05, metal)
		else:
			B.box(panel, Vector3(0, 1.55, 0), Vector3(w, 1.4 if d[0] != "store" and d[0] != "side" else 1.3, 0.03), B.mat(Color(0.3, 0.45, 0.65, 0.22), 0.05, 0.15), false)
			B.box(panel, Vector3(0, 1.55, 0), Vector3(0.06, 1.4, 0.06), dark, false)
			B.box(panel, Vector3(0, 1.55, 0), Vector3(w, 0.06, 0.06), dark, false)
		var blocker := B.body(node, Vector3(0, 1.3, 0), Vector3(w, 2.6, 0.18))
		var o := {"name": d[0], "pos": d[1], "out": out, "door": door, "panel": panel, "node": node, "blocker": blocker,
			"hp": 60.0, "boards": 0, "broken": false, "planks": []}
		openings.append(o)
		Interact.make(node, Vector3(0, 1.4, -0.3), Vector3(w, 1.6, 0.25),
			func(_p: Node) -> String: return game.board_prompt(o),
			func(p: Node) -> void: game.board(o, p))

func add_plank(o: Dictionary) -> void:
	var i: int = o["planks"].size()
	var w: float = 2.3 if o["door"] else 2.4
	if o["name"] == "back":
		w = 1.9
	var p := B.box(o["node"], Vector3(0, 0.75 + i * 0.34, -0.16), Vector3(w, 0.2, 0.05), B.mat(Color(0.42, 0.29, 0.15), 0.85, 0.0, 0.6), false)
	p.rotation.z = rng.randf_range(-0.09, 0.09)
	o["planks"].append(p)

func _cabinet(pos: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	add_child(n)
	B.box(n, Vector3(0, 1.0, -0.35), Vector3(1.0, 2.0, 0.08), dark)
	B.box(n, Vector3(-0.5, 1.0, 0), Vector3(0.08, 2.0, 0.75), dark)
	B.box(n, Vector3(0.5, 1.0, 0), Vector3(0.08, 2.0, 0.75), dark)
	B.box(n, Vector3(0, 2.02, 0), Vector3(1.08, 0.08, 0.8), dark)
	B.box(n, Vector3(-0.29, 1.0, 0.36), Vector3(0.4, 1.95, 0.05), wood, false)
	B.box(n, Vector3(0.29, 1.0, 0.36), Vector3(0.4, 1.95, 0.05), wood, false)
	Interact.make(n, Vector3(0, 1.1, 0.45), Vector3(1.0, 1.8, 0.2),
		func(_p: Node) -> String: return G.t("E: Im Schrank verstecken", "E: Hide in the wardrobe"),
		func(p: Node) -> void: game.hide_in(p, n.to_global(Vector3(0, 0, 0)), n.to_global(Vector3(0, 0, 1.2))))

func _crate(pos: Vector3, s: float) -> void:
	var c := B.box(self, pos + Vector3(0, s * 0.5, 0), Vector3(s, s, s), B.mat(Color(0.38, 0.27, 0.14), 0.9, 0.0, 0.6))
	c.rotation.y = rng.randf_range(-0.4, 0.4)

func _table(pos: Vector3, w: float, d: float) -> void:
	B.box(self, pos + Vector3(0, 0.78, 0), Vector3(w, 0.08, d), wood)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			B.box(self, pos + Vector3(sx * (w * 0.5 - 0.08), 0.37, sz * (d * 0.5 - 0.08)), Vector3(0.08, 0.74, 0.08), dark, false)

func _chair(pos: Vector3, yaw: float, fallen := false) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation = Vector3(-PI * 0.5 if fallen else 0.0, yaw, 0)
	if fallen:
		n.position.y += 0.25
	add_child(n)
	B.box(n, Vector3(0, 0.45, 0), Vector3(0.45, 0.06, 0.45), wood, false)
	B.box(n, Vector3(0, 0.75, -0.2), Vector3(0.45, 0.6, 0.05), wood, false)
	for sx in [-0.18, 0.18]:
		for sz in [-0.18, 0.18]:
			B.box(n, Vector3(sx, 0.22, sz), Vector3(0.05, 0.44, 0.05), dark, false)

var _photo_no := 0

func _picture(pos: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation = Vector3(0, yaw, rng.randf_range(-0.07, 0.07))
	n.set_meta("wall_item", Vector3(0.55, 0.7, 0.04))
	add_child(n)
	B.box(n, Vector3.ZERO, Vector3(0.55, 0.7, 0.04), dark, false)
	_art_quad(n, Vector3(0, 0, 0.022), Vector2(0.46, 0.575), "foto%d" % (_photo_no % 6), 0.55)
	_photo_no += 1

## Bildfläche mit einem Motiv aus assets/art/.
func _art_quad(parent: Node3D, pos: Vector3, size: Vector2, art: String, rough := 0.6) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = size
	return B.mesh(parent, q, pos, Tex.art(art, rough))

func _barrel(pos: Vector3) -> void:
	B.cyl(self, pos + Vector3(0, 0.5, 0), 0.36, 1.0, wood)
	for h in [0.18, 0.5, 0.82]:
		B.cyl(self, pos + Vector3(0, h, 0), 0.375, 0.05, metal)
	B.body(self, pos + Vector3(0, 0.5, 0), Vector3(0.6, 1.0, 0.6))

func _corpse(pos: Vector3, yaw: float) -> void:
	# Verhüllte Gestalt unter einem Laken, eine Hand ragt heraus.
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	add_child(n)
	var sheet := B.mat(Color(0.55, 0.53, 0.48), 1.0, 0.0, 0.4)
	var t := B.capsule(n, Vector3(0, 0.17, 0), 0.24, 1.5, sheet)
	t.rotation.z = PI * 0.5
	t.scale = Vector3(1, 1, 1.15)
	B.ball(n, Vector3(0.82, 0.19, 0), 0.2, sheet)
	var arm := B.capsule(n, Vector3(0.2, 0.06, 0.42), 0.05, 0.45, B.mat(Color(0.5, 0.45, 0.4)))
	arm.rotation.x = PI * 0.5
	if G.blood:
		_splat(n, Vector3(0.5, 0.0, 0.1), 1.5, 0)

func _stain(pos: Vector3, r: float) -> void:
	if G.blood:
		_splat(self, pos, r * 4.5, rng.randi() % Gore.VARIANTS)

## Blutlache als Projektion: liegt sauber auf Boden und Teppich, ohne Flimmern.
func _splat(parent: Node3D, pos: Vector3, size: float, variant: int) -> void:
	var d := Decal.new()
	d.size = Vector3(size, 0.16, size)
	d.texture_albedo = Gore.albedo(variant)
	d.texture_orm = Gore.orm()
	d.normal_fade = 0.4
	d.upper_fade = 0.05
	d.lower_fade = 0.05
	d.position = pos + Vector3(0, 0.03, 0)
	d.rotation.y = rng.randf() * TAU
	d.add_to_group("blood")
	parent.add_child(d)

func _web(pos: Vector3, yaw: float) -> void:
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in 8:
		var a := Vector3(cos(i * 0.22) * 0.8, -sin(i * 0.22) * 0.8, 0)
		im.surface_add_vertex(Vector3.ZERO)
		im.surface_add_vertex(a)
		for k in [0.35, 0.65, 0.9]:
			if i < 7:
				im.surface_add_vertex(a * k)
				im.surface_add_vertex(Vector3(cos((i + 1) * 0.22), -sin((i + 1) * 0.22), 0) * 0.8 * k)
	im.surface_end()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.25, 0.25, 0.27)
	var mi := B.mesh(self, im, pos, m)
	mi.rotation.y = yaw

func _rows(pos: Vector3, count: int, step: Vector3, size: Vector3, tint: float) -> void:
	for i in count:
		var c := Color.from_hsv(fmod(tint + rng.randf() * 0.25, 1.0), 0.65, rng.randf_range(0.25, 0.6))
		var b := B.box(self, pos + step * i, size * rng.randf_range(0.85, 1.1), B.mat(c, 0.6), false)
		b.rotation.y = rng.randf_range(-0.2, 0.2)

## Offen liegende Sammelkarten.
func _cards(pos: Vector3, count: int, step: Vector3) -> void:
	for i in count:
		var q := _art_quad(self, pos + step * i, Vector2(0.11, 0.153), "karte%d" % (i % 4), 0.25)
		q.rotation = Vector3(-PI * 0.5, rng.randf_range(-0.35, 0.35), 0)

func _shop() -> void:
	for p in [Vector3(-4.0, 2.55, 3.0), Vector3(4.0, 2.55, 3.0), Vector3(0, 2.55, 1.0)]:
		_lamp(p, 1.5, 8.0, p.x == 0.0)
	B.box(self, Vector3(0, 0.006, 3.2), Vector3(3.0, 0.012, 4.5), Tex.mat("fabric", Color(0.33, 0.07, 0.06), 1.5, 1.0), false)
	_dust(Vector3(0, 1.6, 3.0), Vector3(7.0, 1.1, 3.6), 130)
	# Verkaufstheke mit Kasse
	B.box(self, Vector3(3.6, 0.5, 0.9), Vector3(2.6, 1.0, 0.7), wood)
	B.box(self, Vector3(3.6, 1.03, 0.9), Vector3(2.8, 0.06, 0.85), dark)
	B.box(self, Vector3(3.0, 1.18, 0.9), Vector3(0.45, 0.24, 0.35), metal, false)
	B.box(self, Vector3(3.0, 1.38, 0.85), Vector3(0.3, 0.14, 0.04), B.mat(Color(0.2, 0.9, 0.4), 0.5, 1.2), false)
	Interact.make(self, Vector3(3.0, 1.25, 0.9), Vector3(0.7, 0.55, 0.9),
		func(_p: Node) -> String: return game.register_prompt(), func(_p: Node) -> void: game.serve())
	# Laden-PC
	B.box(self, Vector3(4.4, 1.3, 0.85), Vector3(0.6, 0.42, 0.06), B.mat(Color(0.25, 0.5, 0.9), 0.4, 1.0), false)
	B.box(self, Vector3(4.4, 1.3, 0.9), Vector3(0.66, 0.48, 0.05), dark, false)
	Interact.make(self, Vector3(4.4, 1.3, 0.9), Vector3(0.7, 0.55, 0.9),
		func(_p: Node) -> String: return G.t("E: Laden-PC (bestellen, Preise, Ausrüstung, Booster)", "E: Shop PC (orders, prices, gear, boosters)"),
		func(p: Node) -> void: game.open_pc(p))
	# Drei Regale: Booster, Decks, Sammlerboxen
	var spots := [Vector3(-5.0, 0, 3.6), Vector3(-2.3, 0, 3.6), Vector3(5.2, 0, 4.2)]
	for i in 3:
		var p: Vector3 = spots[i]
		B.box(self, p + Vector3(0, 0.9, -0.25), Vector3(1.8, 1.8, 0.06), dark)
		for h in [0.15, 0.65, 1.15, 1.65]:
			B.box(self, p + Vector3(0, h, 0), Vector3(1.8, 0.05, 0.55), wood)
		for sx in [-0.9, 0.9]:
			B.box(self, p + Vector3(sx, 0.9, 0), Vector3(0.06, 1.8, 0.55), wood)
		var vis := Node3D.new()
		vis.position = p
		add_child(vis)
		shelf_visuals.append(vis)
		var idx := i
		B.text3d(self, p + Vector3(0, 1.95, 0.05), [G.t("BOOSTER", "BOOSTERS"), "DECKS", G.t("SAMMLERBOXEN", "COLLECTOR BOXES")][i], 44, Color(1, 0.85, 0.5))
		Interact.make(self, p + Vector3(0, 0.9, 0.3), Vector3(1.8, 1.7, 0.2),
			func(_p: Node) -> String: return game.shelf_prompt(idx), func(_p: Node) -> void: game.restock(idx))
	# Vitrine
	B.box(self, Vector3(-6.3, 0.45, 5.8), Vector3(1.6, 0.9, 0.8), dark)
	B.box(self, Vector3(-6.3, 1.1, 5.8), Vector3(1.6, 0.4, 0.8), B.mat(Color(0.5, 0.7, 0.9, 0.15), 0.05), false)
	_cards(Vector3(-6.8, 0.906, 5.8), 5, Vector3(0.25, 0, 0))
	B.light(self, Vector3(-6.3, 1.25, 5.8), Color(0.5, 0.7, 1.0), 0.3, 1.5)
	# Spieltische
	for x in [-1.8, 1.8]:
		_table(Vector3(x, 0, 5.2), 1.1, 0.8)
		_chair(Vector3(x, 0, 6.0), PI, x > 0.0)
		_cards(Vector3(x - 0.3, 0.826, 5.2), 4, Vector3(0.2, 0.0005, 0))
	# Schild (Laden schließen)
	B.box(self, Vector3(1.35, 1.5, 6.95), Vector3(0.55, 0.35, 0.04), B.mat(Color(0.7, 0.65, 0.5)), false)
	B.text3d(self, Vector3(1.35, 1.5, 6.92), G.t("OFFEN", "OPEN"), 36, Color(0.5, 0.0, 0.0), PI)
	Interact.make(self, Vector3(1.35, 1.5, 6.75), Vector3(0.6, 0.45, 0.2),
		func(_p: Node) -> String: return "" if game.is_night else G.t("E: Laden schließen (die Nacht beginnt)", "E: Close the shop (night begins)"),
		func(_p: Node) -> void: game.close_shop())
	for x in [-6.4, -5.3, -2.0, -0.9]:
		_picture(Vector3(x, 1.8, -0.875), 0.0)
	B.text3d(self, Vector3(0, 2.45, 6.95), "FEARS OF GRINDING", 80, Color(0.9, 0.75, 0.4), PI)
	_cabinet(Vector3(6.6, 0, -0.5), 0.0)
	_web(Vector3(-7.3, 2.75, 6.95), PI)
	_web(Vector3(9.0, 2.75, 6.9), PI)
	B.box(self, Vector3(8.4, 0.6, 6.2), Vector3(0.5, 1.2, 0.5), dark)
	B.cyl(self, Vector3(8.4, 1.4, 6.2), 0.16, 0.4, B.mat(Color(0.2, 0.15, 0.08)))

func _back_rooms() -> void:
	_lamp(Vector3(-3.5, 2.55, -4.0), 0.9, 6.0)
	_lamp(Vector3(3.5, 2.55, -4.0), 0.9, 6.0)
	# Lager mit Lieferkisten
	for p in [Vector3(-6.6, 0, -6.4), Vector3(-5.8, 0, -6.4), Vector3(-6.2, 0.7, -6.4), Vector3(-1.0, 0, -6.3), Vector3(-0.7, 0, -5.4)]:
		_crate(p, 0.7)
	_rows(Vector3(-6.9, 1.2, -2.0), 6, Vector3(0, 0, -0.5), Vector3(0.3, 0.3, 0.35), 0.6)
	B.box(self, Vector3(-6.9, 1.0, -3.2), Vector3(0.45, 0.05, 3.0), wood)
	_table(Vector3(-2.0, 0, -2.0), 1.2, 0.7)
	_rows(Vector3(-2.4, 0.95, -2.0), 3, Vector3(0.4, 0, 0), Vector3(0.3, 0.22, 0.3), 0.02)
	Interact.make(self, Vector3(-2.0, 1.0, -2.0), Vector3(1.3, 0.5, 0.8),
		func(_p: Node) -> String: return G.t("E: Holzbrett nehmen (kostenlos, 1x pro Nacht 3 Stück)", "E: Take spare planks (3, once per night)"),
		func(p: Node) -> void: game.take_planks(p))
	B.box(self, Vector3(-2.0, 0.85, -1.6), Vector3(1.3, 0.05, 0.2), wood, false)
	# Pausenraum
	_table(Vector3(4.0, 0, -4.0), 1.4, 0.9)
	_chair(Vector3(4.0, 0, -4.8), 0.0)
	_chair(Vector3(4.9, 0, -3.3), -2.3, true)
	for i in 4:
		B.cyl(self, Vector3(3.6 + i * 0.25, 0.9, -4.0 + rng.randf_range(-0.2, 0.2)), 0.05, 0.16, metal)
	B.box(self, Vector3(1.0, 0.9, -6.6), Vector3(1.6, 0.9, 0.6), stone)
	B.box(self, Vector3(6.2, 0.95, -6.5), Vector3(0.8, 1.9, 0.7), metal)
	B.box(self, Vector3(1.0, 1.5, -6.9), Vector3(1.4, 0.04, 0.2), wood, false)
	_rows(Vector3(0.5, 1.6, -6.85), 5, Vector3(0.25, 0, 0), Vector3(0.12, 0.18, 0.12), 0.3)
	_picture(Vector3(0.12, 1.7, -2.5), PI * 0.5)
	_picture(Vector3(5.5, 1.7, -1.13), PI)
	_web(Vector3(0.12, 2.75, -6.95), 0.0)

func _upstairs() -> void:
	_lamp(Vector3(0, 5.55, 3.0), 1.0, 8.0, true)
	_lamp(Vector3(-3.5, 5.55, -4.0), 0.7, 5.0)
	_lamp(Vector3(3.5, 5.55, -4.0), 0.7, 5.0)
	# Schlafzimmer
	B.box(self, Vector3(-5.5, 3.3, -5.5), Vector3(1.5, 0.35, 2.3), dark)
	B.box(self, Vector3(-5.5, 3.55, -5.4), Vector3(1.4, 0.18, 2.1), cloth, false)
	B.box(self, Vector3(-5.5, 3.7, -6.4), Vector3(0.8, 0.14, 0.4), B.mat(Color(0.7, 0.68, 0.62)), false)
	B.box(self, Vector3(-5.5, 3.8, -6.7), Vector3(1.6, 1.0, 0.1), dark)
	B.box(self, Vector3(-4.3, 3.3, -6.5), Vector3(0.5, 0.6, 0.5), wood)
	B.cyl(self, Vector3(-4.3, 3.75, -6.5), 0.09, 0.25, B.mat(Color(0.9, 0.7, 0.4), 0.8, 0.6), 0.05)
	_cabinet(Vector3(-1.0, 3.0, -6.4), 0.0)
	_chair(Vector3(-1.5, 3.0, -2.2), 2.5)
	B.box(self, Vector3(-3.0, 3.008, -4.0), Vector3(2.2, 0.012, 1.6), cloth, false)
	for i in 3:
		_picture(Vector3(-6.0 + i * 1.6, 4.7, -6.96), 0.0)
	_stain(Vector3(-2.5, 3.0, -3.2), 0.3)
	# Büro
	_table(Vector3(4.0, 3.0, -5.8), 1.8, 0.8)
	_chair(Vector3(4.0, 3.0, -5.0), PI)
	B.box(self, Vector3(3.7, 3.95, -5.8), Vector3(0.45, 0.25, 0.3), metal, false)
	for i in 8:
		var paper := B.box(self, Vector3(rng.randf_range(1.0, 6.5), 3.006 + i * 0.001, rng.randf_range(-6.0, -2.0)), Vector3(0.21, 0.002, 0.3), B.mat(Color(0.65, 0.62, 0.52)), false)
		paper.rotation.y = rng.randf() * TAU
	for y in [3.6, 4.2, 4.8]:
		B.box(self, Vector3(6.6, y, -6.75), Vector3(1.2, 0.05, 0.3), wood, false)
		_rows(Vector3(6.1, y + 0.17, -6.75), 9, Vector3(0.12, 0, 0), Vector3(0.07, 0.3, 0.22), 0.05)
	Interact.make(self, Vector3(4.6, 3.9, -5.8), Vector3(0.4, 0.3, 0.4),
		func(_p: Node) -> String: return "" if G.state["attic_key"] else G.t("E: Rostigen Schlüssel nehmen", "E: Take the rusty key"),
		func(_p: Node) -> void: game.take_key())
	B.box(self, Vector3(4.6, 3.84, -5.8), Vector3(0.16, 0.02, 0.05), B.mat(Color(0.7, 0.5, 0.2), 0.3, 0.3, 0.0, 0.8), false)
	# Wohnzimmer
	B.box(self, Vector3(-3.5, 3.35, 5.8), Vector3(2.4, 0.5, 0.9), cloth)
	B.box(self, Vector3(-3.5, 3.85, 6.3), Vector3(2.4, 0.7, 0.3), cloth)
	_table(Vector3(-3.5, 3.0, 3.8), 1.0, 0.6)
	B.box(self, Vector3(3.0, 4.1, 6.7), Vector3(0.6, 2.2, 0.4), dark)
	B.cyl(self, Vector3(3.0, 4.8, 6.46), 0.2, 0.04, B.mat(Color(0.75, 0.7, 0.55))).rotation.x = PI * 0.5
	_cabinet(Vector3(6.3, 3.0, 6.4), PI)
	B.text3d(self, Vector3(0, 4.5, 6.97), "31 · III · 1922", 64, Color(0.25, 0.02, 0.02), PI)
	for i in 3:
		_picture(Vector3(-1.0 + i * 1.4, 4.7, -0.87), 0.0)
	_web(Vector3(-7.0, 5.75, 6.9), PI)

func _attic() -> void:
	_lamp(Vector3(0, 8.4, 0), 1.2, 11.0, true)
	for p in [Vector3(-6, 6, -5), Vector3(-5.1, 6, -5.4), Vector3(-5.6, 6.8, -5.2), Vector3(5, 6, -5.5), Vector3(-7, 6, 4), Vector3(2, 6, 5.5)]:
		_crate(p, 0.8)
	for i in 5:
		var p := Vector3(rng.randf_range(-6, 5), 6.0, rng.randf_range(-6, -3))
		B.capsule(self, p + Vector3(0, 0.22, 0), 0.1, 0.4, B.mat(Color(0.5, 0.42, 0.35)))
		B.ball(self, p + Vector3(0, 0.52, 0), 0.11, B.mat(Color(0.75, 0.68, 0.6)))
		for sx in [-0.04, 0.04]:
			B.ball(self, p + Vector3(sx, 0.54, 0.1), 0.018, B.mat(Color.BLACK))
	# Lager eines Fremden: Matratze, Dosen, Fotos von dir
	B.box(self, Vector3(-6.5, 6.1, 0), Vector3(1.2, 0.2, 2.2), B.mat(Color(0.25, 0.22, 0.17), 1.0, 0.0, 0.7))
	for i in 7:
		B.cyl(self, Vector3(-5.6 + rng.randf() * 0.7, 6.07, rng.randf_range(-1.2, 1.2)), 0.06, 0.13, metal)
	for i in 6:
		_picture(Vector3(-8.96, 7.0 + (i % 2) * 0.8, -1.5 + i * 0.6), PI * 0.5)
	B.text3d(self, Vector3(-8.95, 8.3, 0), G.t("ICH SEHE DICH", "I SEE YOU"), 110, Color(0.45, 0.0, 0.0), PI * 0.5)
	_corpse(Vector3(1.0, 6.0, -5.8), 0.3)
	_web(Vector3(-8.9, 8.8, -6.9), 0.0)
	_web(Vector3(8.9, 8.8, -6.9), PI)
	# Gitter vor der Dachbodentreppe
	attic_door = Node3D.new()
	attic_door.position = Vector3(8.2, 3.0, 0.45)
	add_child(attic_door)
	for i in 7:
		B.box(attic_door, Vector3(-0.72 + i * 0.24, 1.3, 0), Vector3(0.05, 2.6, 0.05), metal, false)
	B.body(attic_door, Vector3(0, 1.3, 0), Vector3(1.6, 2.6, 0.1))
	Interact.make(attic_door, Vector3(0, 1.3, -0.1), Vector3(1.6, 2.0, 0.15),
		func(_p: Node) -> String: return G.t("E: Gitter aufschließen", "E: Unlock the gate") if G.state["attic_key"] else G.t("Verschlossen. Du brauchst einen Schlüssel.", "Locked. You need a key."),
		func(_p: Node) -> void: game.open_attic())

func _cellar() -> void:
	_lamp(Vector3(-5.5, -0.55, 0), 0.6, 6.0)
	_lamp(Vector3(3.5, -0.55, 0), 0.8, 8.0, true)
	for p in [Vector3(8.2, -3, -6), Vector3(8.2, -3, -5.1), Vector3(7.3, -3, -6.2), Vector3(-8.2, -3, 6), Vector3(-7.3, -3, 6.3)]:
		_barrel(p)
	for z in [-5.0, -2.0, 2.0, 5.0]:
		var pipe := B.cyl(self, Vector3(3.5, -0.45, z), 0.09, 10.8, metal)
		pipe.rotation.z = PI * 0.5
	# Kessel
	B.cyl(self, Vector3(5.5, -1.9, 4.5), 0.9, 2.2, B.mat(Color(0.18, 0.1, 0.07), 0.6, 0.0, 0.7, 0.6))
	B.body(self, Vector3(5.5, -1.9, 4.5), Vector3(1.6, 2.2, 1.6))
	B.box(self, Vector3(5.5, -2.3, 3.58), Vector3(0.4, 0.3, 0.05), B.mat(Color(1.0, 0.35, 0.05), 0.5, 2.0), false)
	B.light(self, Vector3(5.5, -2.3, 3.2), Color(1.0, 0.4, 0.1), 0.7, 3.5)
	# Sicherungskasten
	B.box(self, Vector3(8.9, -1.5, 0), Vector3(0.18, 1.0, 0.8), metal, false)
	B.text3d(self, Vector3(8.79, -0.85, 0), G.t("SICHERUNGEN", "FUSES"), 40, Color(1, 0.8, 0.2), -PI * 0.5)
	Interact.make(self, Vector3(8.6, -1.5, 0), Vector3(0.4, 1.1, 0.9),
		func(_p: Node) -> String: return "" if power else G.t("E: Sicherung wieder einschalten", "E: Flip the fuse back on"),
		func(_p: Node) -> void: game.restore_power())
	_table(Vector3(1.0, -3.0, -6.2), 2.0, 0.8)
	for i in 6:
		B.box(self, Vector3(0.3 + i * 0.3, -2.15, -6.2), Vector3(0.05, 0.03, 0.4), metal, false)
	_cabinet(Vector3(1.0, -3.0, 6.4), PI)
	for p in [Vector3(-3, -3, -6.3), Vector3(-3, -3, 6.2), Vector3(-4, -3, 6.4), Vector3(7.8, -3, 6.2)]:
		_crate(p, 0.8)
	_corpse(Vector3(6.8, -3.0, -3.0), 1.9)
	_stain(Vector3(2.5, -3.0, 1.5), 0.5)
	for i in 6:
		B.cyl(self, Vector3(-5.0 + rng.randf() * 0.2, -0.75, -5.0 + i * 0.3), 0.02, 1.0, metal)
	_web(Vector3(-1.9, -0.25, 6.9), PI)
	_web(Vector3(8.95, -0.25, -6.9), PI)

func _outside() -> void:
	var snow := Tex.mat("snow", Color(0.7, 0.76, 0.9), 0.2, 0.9)
	for r in [[0.0, 23.6, 60.0, 32.8], [0.0, -23.6, 60.0, 32.8], [-19.6, 0.0, 20.8, 14.4], [19.6, 0.0, 20.8, 14.4]]:
		B.box(self, Vector3(r[0], -0.12, r[1]), Vector3(r[2], 0.2, r[3]), snow)
	var bark := B.mat(Color(0.07, 0.05, 0.04), 1.0, 0.0, 0.5)
	var pine := B.mat(Color(0.04, 0.09, 0.07), 1.0, 0.0, 0.5)
	for i in 110:
		var a := rng.randf() * TAU
		var d := rng.randf_range(17.0, 32.0)
		var p := Vector3(cos(a) * d, 0, sin(a) * d)
		var h := rng.randf_range(3.5, 7.5)
		if p.x > 2.0 and p.x < 17.0 and p.z < -4.0 and p.z > -18.0:
			continue  # dort steht die Scheune
		B.cyl(self, p + Vector3(0, h * 0.2, 0), 0.18, h * 0.4, bark)
		for k in 3:
			B.cyl(self, p + Vector3(0, h * (0.4 + k * 0.2), 0), h * (0.24 - k * 0.05), h * 0.34, pine, 0.02)
	# Fußspuren vom Wald zur Tür, keine zurück
	var print_m := B.mat(Color(0.16, 0.19, 0.27), 1.0)
	for i in 24:
		var k := i / 23.0
		var p := Vector3(lerpf(-13.0, -0.2, k) + (0.16 if i % 2 == 0 else -0.16), -0.012, lerpf(20.0, 7.8, k))
		B.box(self, p, Vector3(0.14, 0.01, 0.3), print_m, false).rotation.y = 2.35
	# Laterne und Ladenschild
	B.cyl(self, Vector3(3.0, 1.5, 10.5), 0.07, 3.0, metal)
	B.ball(self, Vector3(3.0, 3.1, 10.5), 0.16, B.mat(Color(1.0, 0.7, 0.3), 0.5, 3.0))
	B.light(self, Vector3(3.0, 3.0, 10.5), Color(1.0, 0.65, 0.3), 1.6, 9.0, true)
	var flakes := CPUParticles3D.new()
	flakes.amount = 900
	flakes.lifetime = 7.0
	flakes.preprocess = 7.0
	flakes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	flakes.emission_ring_axis = Vector3.UP
	flakes.emission_ring_radius = 24.0
	flakes.emission_ring_inner_radius = 12.5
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
	# Unsichtbarer Zaun um das Grundstück
	for r in [[0.0, 16.0, 34.0, 0.4], [0.0, -16.0, 34.0, 0.4], [-17.0, 0.0, 0.4, 32.0], [17.0, 0.0, 0.4, 32.0]]:
		B.body(self, Vector3(r[0], 1.5, r[1]), Vector3(r[2], 3.0, r[3]))

## Anbau hinten rechts: die alte Scheune mit Traktor und Brunnen.
func _barn() -> void:
	var boards := Tex.mat("planks", Color(0.5, 0.34, 0.22), 0.7, 0.85)
	B.box(self, Vector3(9.3, -0.1, -10.65), Vector3(9.8, 0.2, 7.0), Tex.mat("planks", Color(0.42, 0.32, 0.2), 0.4, 0.9), true, false)
	B.box(self, Vector3(9.3, 3.1, -10.65), Vector3(9.8, 0.2, 7.1), dark, true, false)
	_wall(true, -14.1, 4.4, 14.2, 0.0, 3.0, [[10.0, 1.4, 0.0, 2.3]], boards)
	_wall(false, 4.5, -14.1, -7.2, 0.0, 3.0, [], boards)
	_wall(false, 14.1, -14.1, -7.2, 0.0, 3.0, [[-10.5, 1.6, 0.9, 2.2]], boards)
	_wall(true, -7.1, 9.2, 14.2, 0.0, 3.0, [], boards)
	for x in [6.5, 9.0, 11.5]:
		B.box(self, Vector3(x, 2.85, -10.65), Vector3(0.18, 0.22, 6.9), dark, false)
	_lamp(Vector3(9.0, 2.7, -10.4), 0.9, 8.0, true)
	_sign(Vector3(8.1, 2.5, -6.87), 0.0, G.t("SCHEUNE", "BARN"), Color(1.0, 0.82, 0.3))
	# Traktor
	var t := Node3D.new()
	t.position = Vector3(12.3, 0, -12.5)
	t.rotation.y = -0.5
	add_child(t)
	var paint := Tex.mat("metal", Color(0.5, 0.07, 0.04), 1.0, 0.55, 0.5, 0.3)
	var tire := B.mat(Color(0.015, 0.015, 0.015), 0.9)
	B.box(t, Vector3(0, 0.85, 0.35), Vector3(0.62, 0.45, 1.5), paint, false)
	B.box(t, Vector3(0, 0.7, -0.7), Vector3(0.9, 0.2, 0.8), paint, false)
	for x in [-0.62, 0.62]:
		var rear := B.cyl(t, Vector3(x, 0.62, -0.7), 0.62, 0.28, tire)
		rear.rotation.z = PI * 0.5
		B.cyl(t, Vector3(x * 1.26, 0.62, -0.7), 0.24, 0.05, paint).rotation.z = PI * 0.5
		var front := B.cyl(t, Vector3(x * 0.8, 0.32, 0.85), 0.32, 0.18, tire)
		front.rotation.z = PI * 0.5
	B.box(t, Vector3(0, 1.0, -0.85), Vector3(0.4, 0.09, 0.36), dark, false)
	B.box(t, Vector3(0, 1.2, -1.02), Vector3(0.4, 0.34, 0.06), dark, false)
	B.cyl(t, Vector3(0.2, 1.35, 0.8), 0.045, 0.7, metal)
	B.body(t, Vector3(0, 0.7, -0.1), Vector3(1.5, 1.4, 2.2))
	Interact.make(t, Vector3(0, 1.1, -0.2), Vector3(1.7, 1.2, 2.4),
		func(_p: Node) -> String:
			if not game.is_night:
				return G.t("Ein alter Traktor. Er riecht noch nach Diesel.", "An old tractor. It still smells of diesel.")
			return G.t("E: Traktor starten", "E: Start the tractor") if G.state.get("tkey", false) else G.t("Der Zündschlüssel fehlt.", "The ignition key is missing."),
		func(_p: Node) -> void:
			if game.is_night and G.state.get("tkey", false):
				game.secret_step("k1_traktor"))
	# Brunnen
	var w := Vector3(6.2, 0, -12.9)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.55
	ring.outer_radius = 0.8
	for i in 4:
		B.mesh(self, ring, w + Vector3(0, 0.12 + i * 0.2, 0), stone)
	B.cyl(self, w + Vector3(0, 0.02, 0), 0.56, 0.02, B.mat(Color(0.0, 0.0, 0.0), 0.02))
	for x in [-0.75, 0.75]:
		B.box(self, w + Vector3(x, 1.2, 0), Vector3(0.1, 1.6, 0.1), dark, false)
	B.box(self, w + Vector3(0, 2.02, 0), Vector3(1.7, 0.1, 0.1), dark, false)
	B.body(self, w + Vector3(0, 0.45, 0), Vector3(1.6, 0.9, 1.6))
	Interact.make(self, w + Vector3(0, 0.95, 0), Vector3(1.6, 0.5, 1.6),
		func(_p: Node) -> String: return "" if game.secret_count("k1_brunnen") >= 3 else G.t("E: Münze in den Brunnen werfen (1 €)", "E: Drop a coin into the well (1 €)"),
		func(_p: Node) -> void: game.act("coin"))
	# Heu, Werkbank, Werkzeug
	var hay := Tex.mat("fabric", Color(0.78, 0.6, 0.18), 5.0, 1.0)
	for p in [Vector3(5.1, 0.25, -8.0), Vector3(5.1, 0.75, -8.05), Vector3(5.2, 0.25, -9.2), Vector3(13.3, 0.25, -8.0), Vector3(13.3, 0.25, -9.1), Vector3(13.35, 0.75, -8.5)]:
		B.box(self, p, Vector3(0.95, 0.5, 0.95), hay).rotation.y = rng.randf_range(-0.2, 0.2)
	B.box(self, Vector3(11.4, 0.9, -7.55), Vector3(2.2, 0.09, 0.6), wood)
	for x in [10.4, 12.4]:
		B.box(self, Vector3(x, 0.43, -7.55), Vector3(0.09, 0.86, 0.5), dark, false)
	for i in 5:
		var x := 10.5 + i * 0.45
		B.box(self, Vector3(x, 1.75, -7.23), Vector3(0.05, 0.75, 0.04), dark, false)
		B.box(self, Vector3(x, 2.12, -7.25), Vector3(0.24, 0.1, 0.05), metal, false)
	_crate(Vector3(5.2, 0, -13.4), 0.8)
	_barrel(Vector3(13.4, 0, -13.4))
	_web(Vector3(4.65, 2.75, -14.0), 0.0)
	_web(Vector3(14.0, 2.75, -14.0), PI)
	_stain(Vector3(8.2, 0.0, -12.6), 0.3)

## Die geheimen Enden dieses Kapitels (Hund, Telefon, Traktor und Brunnen zählen anderswo).
func _secrets() -> void:
	# Die feuchte Zeitung auf der Theke
	B.box(self, Vector3(3.72, 1.066, 0.92), Vector3(0.34, 0.012, 0.44), B.mat(Color(0.68, 0.63, 0.5), 0.55), false).rotation.y = 0.25
	B.text3d(self, Vector3(3.72, 1.076, 0.84), "1922", 26, Color(0.1, 0.08, 0.05)).rotation = Vector3(-PI * 0.5, 0.25, 0)
	_secret_spot("k1_zeitung", 5, Vector3(3.72, 1.14, 0.92), Vector3(0.38, 0.2, 0.55), ["E: Zeitung lesen", "E: Read the newspaper"], ["Du liest weiter. Das Papier ist feucht.", "You read on. The paper is damp."])
	Interact.make(self, pt["phone"], Vector3(0.36, 0.34, 0.6),
		func(_p: Node) -> String: return G.t("E: Abnehmen", "E: Answer") if game.is_night and game.clock <= game.ringing_until else "",
		func(_p: Node) -> void: game.answer_phone())
	# Zündschlüssel im Keller
	var key := B.box(self, Vector3(1.75, -2.17, -6.2), Vector3(0.14, 0.02, 0.05), B.mat(Color(0.75, 0.75, 0.8), 0.25, 0.2, 0.0, 0.9), false)
	Interact.make(self, Vector3(1.75, -2.05, -6.2), Vector3(0.4, 0.3, 0.5),
		func(_p: Node) -> String: return "" if G.state.get("tkey", false) else G.t("E: Zündschlüssel nehmen", "E: Take the ignition key"),
		func(_p: Node) -> void: game.act("tkey"))
	key.visible = not G.state.get("tkey", false)
	key.set_meta("tkey", true)

func _n(name_: String, pos: Vector3) -> void:
	var id := ids.size()
	ids[name_] = id
	graph.add_point(id, pos)

func _e(chain: Array) -> void:
	for i in chain.size() - 1:
		graph.connect_points(ids[chain[i]], ids[chain[i + 1]])

const ROOMS := [
	# [Etage y, Rechteck (x, z, b, t), deutsch, englisch]
	[0.0, Rect2(-9, -1, 18, 8), "Laden", "Shop"], [0.0, Rect2(-9, -7, 9, 6), "Lager", "Storage"], [0.0, Rect2(0, -7, 9, 6), "Pausenraum", "Break room"],
	[3.0, Rect2(-9, -7, 9, 6), "Schlafzimmer", "Bedroom"], [3.0, Rect2(0, -7, 9, 6), "Büro", "Office"], [3.0, Rect2(-9, -1, 18, 8), "Wohnzimmer", "Living room"],
	[6.0, Rect2(-9, -7, 18, 14), "Dachboden", "Attic"], [-3.0, Rect2(-2, -7, 11, 14), "Heizungskeller", "Boiler room"], [-3.0, Rect2(-9, -7, 7, 14), "Vorkeller", "Cellar hall"]]

func room_name(pos: Vector3) -> String:
	var y := floorf((pos.y + 0.7) / 3.0) * 3.0
	for r: Array in rooms:
		if r[0] == y and (r[1] as Rect2).has_point(Vector2(pos.x, pos.z)):
			return G.t(r[2], r[3])
	return G.t("Draußen", "Outside") if is_outside(pos) else ""

## Großes beleuchtetes Schild.
func _sign(pos: Vector3, yaw: float, text: String, col: Color) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	n.set_meta("wall_item", Vector3(maxf(0.9, text.length() * 0.115), 0.26, 0.04))
	add_child(n)
	B.box(n, Vector3.ZERO, Vector3(maxf(0.9, text.length() * 0.115), 0.26, 0.04), B.mat(Color(0.03, 0.03, 0.03), 0.6), false)
	var l := B.text3d(n, Vector3(0, 0, 0.026), text, 44, col)
	l.shaded = false
	l.outline_size = 0

func _poster(pos: Vector3, yaw: float, art: String, text: String) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	n.set_meta("wall_item", Vector3(0.72, 0.95, 0.03))
	add_child(n)
	B.box(n, Vector3.ZERO, Vector3(0.72, 0.95, 0.016), B.mat(Color(0.05, 0.04, 0.035), 0.8), false)
	_art_quad(n, Vector3(0, 0, 0.0095), Vector2(0.71, 0.938), art, 0.55)
	var l := B.text3d(n, Vector3(0, -0.34, 0.012), text, 24 if text.length() > 11 else 30, Color(0.97, 0.92, 0.76))
	l.outline_size = 6

func _rack(pos: Vector3, label: String) -> void:
	for sx in [-0.7, 0.7]:
		B.box(self, pos + Vector3(sx, 1.0, 0), Vector3(0.06, 2.0, 0.5), metal)
	for h in [0.25, 0.9, 1.55]:
		B.box(self, pos + Vector3(0, h, 0), Vector3(1.4, 0.04, 0.5), metal, false)
		for k in 3:
			var c := B.box(self, pos + Vector3(-0.43 + k * 0.43, h + 0.2, 0), Vector3(0.36, 0.34, 0.4), Tex.mat("fabric", Color(0.55, 0.4, 0.22), 2.0, 0.9), false)
			c.rotation.y = rng.randf_range(-0.12, 0.12)
			B.box(self, c.position + Vector3(0, 0, 0.205), Vector3(0.18, 0.08, 0.005), B.mat(Color(0.8, 0.78, 0.7)), false)
	_sign(pos + Vector3(0, 2.15, 0.1), 0.0, label, Color(1.0, 0.85, 0.3))

func _decor() -> void:
	# Schilder über den Türen
	var yellow := Color(1.0, 0.82, 0.3)
	_sign(Vector3(-3.5, 2.45, -0.87), 0.0, G.t("LAGER", "STORAGE"), yellow)
	_sign(Vector3(3.5, 2.45, -0.87), 0.0, G.t("PAUSENRAUM", "BREAK ROOM"), yellow)
	_sign(Vector3(-3.5, 5.45, -0.87), 0.0, G.t("SCHLAFZIMMER", "BEDROOM"), yellow)
	_sign(Vector3(3.5, 5.45, -0.87), 0.0, G.t("BÜRO", "OFFICE"), yellow)
	_sign(Vector3(-8.2, 2.45, -0.85), 0.0, G.t("KELLER", "CELLAR"), Color(1.0, 0.35, 0.25))
	_sign(Vector3(-8.2, 2.55, 0.62), PI, G.t("WOHNUNG", "APARTMENT"), Color(0.5, 0.9, 0.6))
	_sign(Vector3(8.2, 2.55, -5.6), PI, G.t("BÜRO & BETT", "OFFICE & BED"), Color(0.5, 0.9, 0.6))
	_sign(Vector3(8.2, 5.55, 0.395), PI, G.t("DACHBODEN", "ATTIC"), Color(1.0, 0.35, 0.25))
	_sign(Vector3(-2.12, -0.55, 0), -PI * 0.5, G.t("HEIZUNG", "BOILER"), yellow)
	_sign(Vector3(3.6, 2.2, 0.55), 0.0, G.t("KASSE & PC", "REGISTER & PC"), Color(0.5, 0.9, 1.0))
	# Lager: Metallregale und gelbe Markierung
	_rack(Vector3(-5.6, 0, -6.55), G.t("WARENLAGER: BOOSTER", "STOCK: BOOSTERS"))
	_rack(Vector3(-1.7, 0, -6.55), G.t("WARENLAGER: DECKS", "STOCK: DECKS"))
	var tape := B.mat(Color(0.85, 0.65, 0.05), 0.6, 0.12)
	for z in [-5.7, -1.4]:
		B.box(self, Vector3(-3.6, 0.008, z), Vector3(6.6, 0.01, 0.08), tape, false)
	# Fliesen im Pausenraum, Beton im Keller
	B.box(self, Vector3(4.55, 0.004, -4.05), Vector3(8.9, 0.008, 5.9), Tex.mat("tiles", Color(0.55, 0.58, 0.55), 0.8, 0.35), false)
	B.box(self, Vector3(0, -2.995, 0), Vector3(17.9, 0.008, 13.9), Tex.mat("concrete", Color(0.34, 0.34, 0.35), 0.4, 0.6), false)
	# Sockelleisten und Türrahmen
	for y in [0.0, 3.0]:
		for x: float in [-3.5, 3.5]:
			for sx in [-0.74, 0.74]:
				B.box(self, Vector3(x + sx, y + 1.1, -1.0), Vector3(0.1, 2.2, 0.28), dark, false)
			B.box(self, Vector3(x, y + 2.24, -1.0), Vector3(1.58, 0.1, 0.28), dark, false)
		for z in [-0.87, 6.97]:
			B.box(self, Vector3(0, y + 0.07, z), Vector3(14.0 if z < 0.0 else 17.8, 0.14, 0.03), dark, false)
	# Holzvertäfelung im Laden
	for x in [-8.97, 8.97]:
		B.box(self, Vector3(x, 0.55, 3.0), Vector3(0.04, 1.1, 7.9), wood, false)
	_poster(Vector3(0.4, 1.8, -0.885), 0.0, "drache", G.t("FEUERDÄMON", "FIRE DEMON"))
	_poster(Vector3(1.6, 1.8, -0.885), 0.0, "frau", G.t("DIE GROSSE FRAU", "THE TALL WOMAN"))
	_poster(Vector3(5.3, 1.8, -0.885), 0.0, "turnier", G.t("TURNIER: SA", "TOURNAMENT: SAT"))
	_poster(Vector3(-6.7, 1.8, 6.985), PI, "koenigin", G.t("EISKÖNIGIN", "ICE QUEEN"))
	_poster(Vector3(8.985, 1.75, 1.2), -PI * 0.5, "krabbler", G.t("NEU!", "NEW!"))
	_poster(Vector3(8.985, 1.75, 5.2), -PI * 0.5, "vermisst", G.t("VERMISST", "MISSING"))
	# Telefon, Fernseher, Radio
	B.box(self, Vector3(2.45, 1.12, 0.9), Vector3(0.24, 0.1, 0.2), B.mat(Color(0.35, 0.02, 0.02), 0.3), false)
	B.box(self, Vector3(2.45, 1.2, 0.9), Vector3(0.3, 0.05, 0.06), B.mat(Color(0.35, 0.02, 0.02), 0.3), false)
	# Fernseher an der freien Westwand des Pausenraums (stand früher in der Treppe).
	B.box(self, Vector3(0.45, 0.35, -2.1), Vector3(0.6, 0.7, 1.0), dark)
	B.box(self, Vector3(0.45, 0.98, -2.1), Vector3(0.5, 0.55, 0.75), B.mat(Color(0.05, 0.05, 0.05), 0.4), false)
	B.box(self, Vector3(0.71, 0.99, -2.1), Vector3(0.01, 0.42, 0.6), B.mat(Color(0.45, 0.55, 0.65), 0.2, 0.9), false)
	tv_light = B.light(self, Vector3(1.15, 1.0, -2.1), Color(0.55, 0.65, 0.9), 0.5, 3.5)
	# Fensterrahmen und Vorhänge
	for x in [-4.5, 4.5]:
		for sx in [-1.08, 1.08]:
			B.box(self, Vector3(x + sx, 1.55, 6.96), Vector3(0.12, 1.62, 0.1), dark, false)
			B.box(self, Vector3(x + sx * 1.16, 1.5, 6.9), Vector3(0.24, 1.9, 0.07), Tex.mat("fabric", Color(0.22, 0.04, 0.05), 3.0, 1.0), false)
		for y in [0.76, 2.36]:
			B.box(self, Vector3(x, y, 6.95), Vector3(2.3, 0.1, 0.16), dark, false)
	# Hundekörbchen
	B.cyl(self, Vector3(6.2, 0.07, 1.4), 0.45, 0.14, Tex.mat("fabric", Color(0.25, 0.12, 0.1), 3.0))
	# Draußen: Straße, Auto, Strommasten, Leuchtreklame
	B.box(self, Vector3(0, -0.005, 13.0), Vector3(33.0, 0.02, 4.0), Tex.mat("concrete", Color(0.12, 0.13, 0.15), 0.5, 0.35), false)
	for i in 8:
		B.box(self, Vector3(-14.0 + i * 4.0, 0.01, 13.0), Vector3(1.6, 0.005, 0.12), B.mat(Color(0.6, 0.55, 0.3)), false)
	car = make_car()
	car.position = Vector3(-7.0, 0, 11.2)
	car.rotation.y = PI * 0.5
	add_child(car)
	for x in [-14.0, 9.0]:
		B.cyl(self, Vector3(x, 3.5, 15.6), 0.12, 7.0, dark)
		B.box(self, Vector3(x, 6.6, 15.6), Vector3(1.4, 0.1, 0.1), dark, false)
	var neon := B.text3d(self, Vector3(0, 3.35, 7.25), G.t("KARTEN · 24h", "CARDS · 24h"), 120, Color(1.0, 0.15, 0.35))
	neon.shaded = false
	B.box(self, Vector3(0, 3.35, 7.21), Vector3(3.6, 0.65, 0.04), B.mat(Color(0.03, 0.02, 0.03)), false)
	B.light(self, Vector3(0, 3.0, 8.0), Color(1.0, 0.15, 0.4), 1.2, 6.0)

static func make_car() -> Node3D:
	var n := Node3D.new()
	var paint := B.mat(Color(0.16, 0.22, 0.2), 0.3, 0.0, 0.2, 0.6)
	var glass := B.mat(Color(0.08, 0.12, 0.18), 0.05, 0.0, 0.0, 0.7)
	var tire := B.mat(Color(0.02, 0.02, 0.02), 0.9)
	B.box(n, Vector3(0, 0.62, 0), Vector3(1.7, 0.5, 3.9), paint, false)
	B.box(n, Vector3(0, 1.08, -0.35), Vector3(1.55, 0.45, 2.0), glass, false)
	B.box(n, Vector3(0, 1.33, -0.35), Vector3(1.6, 0.07, 1.8), paint, false)
	for x in [-0.85, 0.85]:
		for z in [-1.3, 1.3]:
			var w := B.cyl(n, Vector3(x, 0.35, z), 0.35, 0.22, tire)
			w.rotation.z = PI * 0.5
	for x in [-0.6, 0.6]:
		B.ball(n, Vector3(x, 0.66, 1.95), 0.11, B.mat(Color(1.0, 0.9, 0.65), 0.3, 3.0))
		B.ball(n, Vector3(x, 0.66, -1.95), 0.08, B.mat(Color(0.8, 0.02, 0.02), 0.3, 1.5))
	return n

func _graph() -> void:
	# Erdgeschoss
	var p := {"front": Vector3(0, 0, 6.3), "winL": Vector3(-4.5, 0, 6.3), "winR": Vector3(4.0, 0, 6.3),
		"hall": Vector3(0, 0, 4.4), "mid": Vector3(0, 0, 1.9), "lw": Vector3(-3.6, 0, 6.0), "rw": Vector3(3.3, 0, 5.8),
		"shopL": Vector3(-3.6, 0, 1.9), "shopW": Vector3(-6.6, 0, 1.6), "nw": Vector3(-7.0, 0, -0.1),
		"shopR": Vector3(1.6, 0, -0.1), "shopE": Vector3(6.4, 0, 2.6), "side": Vector3(8.0, 0, 3.0), "reg": Vector3(3.3, 0, 2.0),
		"doorL": Vector3(-3.5, 0, -0.4), "doorLb": Vector3(-3.5, 0, -1.8), "store": Vector3(-3.5, 0, -4.0), "storeW": Vector3(-3.5, 0, -6.2),
		"doorR": Vector3(3.5, 0, -0.4), "doorRb": Vector3(3.5, 0, -1.8), "break": Vector3(2.4, 0, -4.0), "back": Vector3(3.0, 0, -6.2),
		"breakE": Vector3(6.0, 0, -2.6), "eastS": Vector3(5.2, 0, -5.5), "se": Vector3(7.0, 0, 5.6), "cl": Vector3(1.7, 0, 1.9), "midwall": Vector3(0.0, 0, -4.0),
		# Treppen
		"c0": Vector3(-8.2, -3, -6.2), "c1": Vector3(-8.2, -3, -5.6), "c2": Vector3(-8.2, 0, -0.9), "c3": Vector3(-8.2, 0, -0.2),
		"b0": Vector3(8.2, 0, -6.2), "b1": Vector3(8.2, 0, -5.6), "b2": Vector3(8.2, 3, -0.9), "b3": Vector3(8.2, 3, -0.3),
		"f0": Vector3(-8.2, 0, 0.0), "f1": Vector3(-8.2, 0, 0.5), "f2": Vector3(-8.2, 3, 5.2), "f3": Vector3(-8.2, 3, 6.0),
		"a0": Vector3(8.2, 3, 0.0), "a1": Vector3(8.2, 3, 0.5), "a2": Vector3(8.2, 6, 5.2), "a3": Vector3(8.2, 6, 6.0),
		# Keller
		"cA": Vector3(-6.4, -3, -6.2), "cB": Vector3(-5.0, -3, 0), "cDoor": Vector3(-2.0, -3, 0), "cMid": Vector3(3.0, -3, 0),
		"cFuse": Vector3(7.8, -3, 0), "cN": Vector3(3.0, -3, -4.5), "cS": Vector3(2.0, -3, 4.5),
		# Obergeschoss
		"uTop": Vector3(-6.5, 3, 6.0), "uL": Vector3(-6.0, 3, 2.0), "uMid": Vector3(0, 3, 2.0), "uR": Vector3(5.5, 3, 2.0),
		"uD1": Vector3(-3.5, 3, -0.2), "uBed": Vector3(-3.0, 3, -3.5), "uD2": Vector3(3.5, 3, -0.2), "uOff": Vector3(2.5, 3, -3.5), "uE": Vector3(6.8, 3, -0.2),
		# Scheune
		"bn0": Vector3(8.1, 0, -7.1), "bn1": Vector3(8.1, 0, -8.6), "bnMid": Vector3(9.5, 0, -10.5), "bnN": Vector3(10.0, 0, -12.9),
		"bnE": Vector3(12.6, 0, -10.3), "bnW": Vector3(6.3, 0, -10.8),
		# Dachboden
		"tTop": Vector3(6.5, 6, 6.2), "tMid": Vector3(0, 6, 1.0), "tW": Vector3(-4.5, 6, 0), "tN": Vector3(0, 6, -4.0)}
	for k: String in p:
		_n(k, p[k])
	for chain in [["front", "hall", "mid"], ["winL", "lw", "hall", "rw", "winR"], ["mid", "shopL", "shopW", "nw"], ["mid", "cl", "reg", "shopE", "side"], ["shopR", "cl"],
		["rw", "se", "shopE"], ["shopR", "doorR", "doorRb", "break", "back"], ["mid", "doorL"], ["shopL", "doorL", "doorLb", "store", "storeW"],
		["break", "midwall", "store"], ["break", "breakE"], ["back", "eastS", "b0"], ["shopW", "f0"], ["nw", "f0"], ["nw", "c3"],
		["c0", "c1", "c2", "c3"], ["b0", "b1", "b2", "b3"], ["f0", "f1", "f2", "f3"], ["a1", "a2", "a3"],
		["c0", "cA", "cB", "cDoor", "cMid", "cFuse"], ["cMid", "cN"], ["cMid", "cS"],
		["f3", "uTop", "uL", "uMid", "uR"], ["uMid", "uD1", "uBed"], ["uMid", "uD2", "uOff"], ["uR", "uE", "b3"], ["uE", "a0"],
		["a3", "tTop", "tMid", "tW"], ["tMid", "tN"], ["b0", "bn0", "bn1", "bnMid", "bnN"], ["bnMid", "bnE"], ["bnMid", "bnW"], ["bn1", "bnW"]]:
		_e(chain)

## Erst wenn das Gitter offen ist, führt ein Weg auf den Dachboden.
func unlock_attic() -> void:
	graph.connect_points(ids["a0"], ids["a1"])

func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var a := _closest(from)
	var b := _closest(to)
	var out := graph.get_point_path(a, b)
	if out.is_empty() and a != b:
		return out  # kein Weg: stehen bleiben statt durch Wände zu gehen
	out.append(to)
	# Ersten Punkt überspringen, wenn man schon auf der Strecke dahinter ist.
	if out.size() > 2 and from.distance_to(out[1]) < out[0].distance_to(out[1]):
		out.remove_at(0)
	return out

## Nächster Wegpunkt, der ohne Wand dazwischen erreichbar ist.
func _closest(pos: Vector3) -> int:
	var space := get_world_3d().direct_space_state
	var list: Array = []
	for id in graph.get_point_ids():
		if graph.is_point_disabled(id):
			continue
		var q := graph.get_point_position(id)
		list.append([Vector2(q.x - pos.x, q.z - pos.z).length() + absf(q.y - pos.y) * 4.0, id])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in list.slice(0, 6):
		var up := Vector3(0, 1.0, 0)
		var ray := PhysicsRayQueryParameters3D.create(pos + up, graph.get_point_position(e[1]) + up, 1)
		if space.intersect_ray(ray).is_empty():
			return e[1]
	return list[0][1]

func node_pos(name_: String) -> Vector3:
	return graph.get_point_position(ids[name_])
