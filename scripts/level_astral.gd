extends "res://scripts/level_big.gd"
## Kapitel 6: Die Astraldimension. Ein Laden auf einer Insel zwischen den Sternen, ein Portal, Nächte von einer Minute.

const FAR := 60.0                       # Mitte der zweiten Insel
const PORTAL := Vector3(0, 0, -5.6)     # Portal im Laden
const SHARDS := [Vector3(54.0, 0, -4.0), Vector3(66.5, 0, -3.0), Vector3(57.0, 0, 3.5), Vector3(65.0, 0, 5.5), Vector3(53.0, 0, 1.0), Vector3(61.5, 0, -1.5), Vector3(67.0, 0, 1.5)]

var _spin: Array[Node3D] = []           # alles, was sich dreht
var _float: Array = []                  # [Knoten, Grundhöhe, Phase]
var _shards: Array = []                 # [Knoten, Fläche]
var _red: Node3D
var _red_area: Interact
var _t := 0.0

func _make() -> void:
	half = Vector2(16.0, 13.0)
	rooms = [[0.0, Rect2(-9, -7, 18, 14), "Sternenladen", "Star shop"], [0.0, Rect2(50, -10, 20, 20), "Zweite Insel", "Second island"]]
	opening_names = {"front": ["Sternentor", "star gate"], "winL": ["linker Kristall", "left crystal"], "winR": ["rechter Kristall", "right crystal"],
		"back": ["hinterer Kristall", "back crystal"], "side": ["Ostkristall", "east crystal"], "side2": ["Westkristall", "west crystal"]}
	var spots: Array = []
	for x in [-7.4, -5.2, -3.0, 3.0, 5.2, 7.4]:
		spots.append(Vector3(x, 0, 1.7))
	pt = {"player": [Vector3(5.8, 0.05, 6.3), Vector3(4.4, 0.05, 6.3)], "yaw": 0.0, "dog": Vector3(7.8, 0, 6.0),
		"queue": Vector3(5.8, 0, 4.4), "qstep": Vector3(-0.8, 0, 0), "lane": 3.2, "spots": spots,
		"in": PackedVector3Array([Vector3(0, 0, 11.5), Vector3(0, 0, 8.6), Vector3(0, 0, 3.2)]),
		"out": PackedVector3Array([Vector3(0, 0, 3.2), Vector3(0, 0, 8.6), Vector3(0, 0, 11.5)]),
		"windows": [], "above": 4.0, "static": Vector3(-7.6, 1.0, -5.6), "inside": Vector3(0, 0, -3.5)}
	_islands()
	_walls()
	_stars()
	_shop()
	_far_island()
	_portal(self, PORTAL + Vector3(0, 1.35, 0), Color(0.35, 0.7, 1.0))
	Interact.make(self, PORTAL + Vector3(0, 1.2, 0), Vector3(1.7, 2.0, 0.7),
		func(_p: Node) -> String: return G.t("E: Durch das Portal gehen", "E: Step through the portal"),
		func(p: Node) -> void: _travel(p, Vector3(FAR, 0.05, 4.0), 0.0))
	_grid()

# ------------------------------------------------------------ Aufbau

func _islands() -> void:
	var rock := Tex.mat("plaster", Color(0.13, 0.1, 0.22), 0.5, 0.25)
	var under := Tex.mat("brick", Color(0.16, 0.1, 0.24), 0.3, 0.9, 1.5)
	var rim := B.mat(Color(0.5, 0.35, 1.0), 0.2, 2.0)
	for c: Array in [[0.0, half.x, half.y], [FAR, 10.0, 10.0]]:
		var x: float = c[0]
		var hx: float = c[1]
		var hz: float = c[2]
		B.box(self, Vector3(x, -0.15, 0), Vector3(hx * 2.0, 0.3, hz * 2.0), rock)
		for i in 4:
			var k := 1.0 - (i + 1) * 0.2
			B.box(self, Vector3(x, -1.0 - i * 1.3, 0), Vector3(hx * 2.0 * k, 1.4, hz * 2.0 * k), under, false)
		# Leuchtender Rand; unsichtbare Wände, damit niemand hinunterfällt.
		for s in [-1.0, 1.0]:
			B.box(self, Vector3(x, 0.02, s * hz), Vector3(hx * 2.0, 0.05, 0.1), rim, false)
			B.box(self, Vector3(x + s * hx, 0.02, 0), Vector3(0.1, 0.05, hz * 2.0), rim, false)
			B.body(self, Vector3(x, 1.5, s * (hz + 0.2)), Vector3(hx * 2.0, 3.0, 0.3))
			B.body(self, Vector3(x + s * (hx + 0.2), 1.5, 0), Vector3(0.3, 3.0, hz * 2.0))
		for i in 70:
			B.ball(self, Vector3(x + rng.randf_range(-hx, hx), 0.0, rng.randf_range(-hz, hz)), 0.022, B.mat(Color(0.7, 0.8, 1.0), 0.3, 2.5)).scale = Vector3(1.0, 0.2, 1.0)

func _walls() -> void:
	var glass := B.mat(Color(0.3, 0.22, 0.7, 0.2), 0.08, 0.15)
	_wall(true, 7.1, -9.2, 9.2, 0.0, H, [[-5.0, 1.8, 0.0, 2.3], [0.0, 1.8, 0.0, 2.3], [5.0, 1.8, 0.0, 2.3]], glass)
	_wall(true, -7.1, -9.2, 9.2, 0.0, H, [[0.0, 2.2, 0.0, 3.0]], glass)
	_wall(false, -9.1, -7.0, 7.0, 0.0, H, [[0.0, 1.8, 0.0, 2.3]], glass)
	_wall(false, 9.1, -7.0, 7.0, 0.0, H, [[0.0, 1.8, 0.0, 2.3]], glass)
	_openings([["front", Vector3(0, 0, 7.1), Vector3(0, 0, 1), 1.8, true], ["winL", Vector3(-5, 0, 7.1), Vector3(0, 0, 1), 1.8, true],
		["winR", Vector3(5, 0, 7.1), Vector3(0, 0, 1), 1.8, true], ["back", Vector3(0, 0, -7.1), Vector3(0, 0, -1), 2.2, true],
		["side", Vector3(9.1, 0, 0), Vector3(1, 0, 0), 1.8, true], ["side2", Vector3(-9.1, 0, 0), Vector3(-1, 0, 0), 1.8, true]])
	var crystal := B.mat(Color(0.55, 0.85, 1.0, 0.45), 0.05, 0.45)
	for o: Dictionary in openings:
		var panel: Node3D = o["panel"]
		for c in panel.get_children():
			c.visible = false
		for i in 5:
			var shard := B.cyl(panel, Vector3(-0.7 + i * 0.35, 1.1 + (i % 2) * 0.12, 0), 0.11, 2.1, crystal, 0.02)
			shard.rotation.z = (i - 2) * 0.05
	# Eckkristalle
	for p in [Vector3(-9.1, 0, -7.1), Vector3(9.1, 0, -7.1), Vector3(-9.1, 0, 7.1), Vector3(9.1, 0, 7.1)]:
		B.cyl(self, p + Vector3(0, 2.3, 0), 0.35, 4.6, crystal, 0.03)
		var l := B.light(self, p + Vector3(0, 3.4, 0), Color(0.55, 0.6, 1.0), 0.8, 7.0)
		l.set_meta("base", 0.8)

func _stars() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var star := SphereMesh.new()
	star.radius = 0.11
	star.height = 0.22
	star.radial_segments = 4
	star.rings = 2
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.disable_fog = true
	star.material = m
	mm.mesh = star
	mm.instance_count = 2200
	for i in mm.instance_count:
		var dir := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		var at := dir * rng.randf_range(55.0, 80.0) + Vector3(FAR * 0.5, 0, 0)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.4, 1.8)), at))
		mm.set_instance_color(i, Color.from_hsv(rng.randf_range(0.5, 0.85), rng.randf_range(0.0, 0.5), rng.randf_range(0.5, 1.0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# Planeten
	for d: Array in [[Vector3(-38, 14, -46), 9.0, Color(0.5, 0.25, 0.6)], [Vector3(52, 22, -52), 5.0, Color(0.2, 0.5, 0.65)], [Vector3(10, -34, 30), 14.0, Color(0.55, 0.3, 0.15)]]:
		var planet := B.ball(self, d[0], d[1], B.mat(d[2], 0.8, 0.25, 0.9))
		planet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ring := TorusMesh.new()
	ring.inner_radius = 12.0
	ring.outer_radius = 15.0
	var r := B.mesh(self, ring, Vector3(-38, 14, -46), B.mat(Color(0.8, 0.7, 0.5, 0.5), 0.6, 0.5))
	r.scale.y = 0.08
	r.rotation = Vector3(0.35, 0, 0.25)
	# Schwebende Brocken
	for i in 26:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a) * rng.randf_range(19.0, 30.0), rng.randf_range(-6.0, 7.0), sin(a) * rng.randf_range(16.0, 26.0))
		var rock := B.ball(self, p, rng.randf_range(0.3, 1.4), Tex.mat("brick", Color(0.22, 0.14, 0.32), 0.6, 0.9))
		rock.scale = Vector3(1.0, rng.randf_range(0.4, 0.8), rng.randf_range(0.6, 1.3))
		_float.append([rock, p.y, rng.randf() * TAU])

func _portal(parent: Node3D, at: Vector3, col: Color) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	for i in 3:
		var torus := TorusMesh.new()
		torus.inner_radius = 1.0 - i * 0.24
		torus.outer_radius = 1.14 - i * 0.24
		var wheel := Node3D.new()
		n.add_child(wheel)
		var t := B.mesh(wheel, torus, Vector3.ZERO, B.mat(col.lightened(i * 0.15), 0.3, 0.75))
		t.rotation.x = PI * 0.5
		for k in 4:
			var a := k * TAU / 4.0 + i
			B.ball(wheel, Vector3(cos(a), sin(a), 0) * (1.07 - i * 0.24), 0.07, B.mat(Color.WHITE, 0.3, 1.2))
		_spin.append(wheel)
	var disc := B.cyl(n, Vector3.ZERO, 0.62, 0.02, B.mat(Color(col.r, col.g, col.b, 0.3), 0.1, 0.6))
	disc.rotation.x = PI * 0.5
	B.light(n, Vector3(0, 0, 0.6), col, 1.0, 7.0)
	return n

func _shop() -> void:
	for x in [-5.0, 5.0]:
		_tube(Vector3(x, H - 0.02, 1.0), 0.8, 9.0, false, Color(0.7, 0.75, 1.0))
		_tube(Vector3(x, H - 0.02, -4.0), 0.6, 8.0, false, Color(0.8, 0.6, 1.0))
	_tube(Vector3(0, H - 0.02, 4.6), 0.9, 8.0, true, Color(0.9, 0.85, 1.0))
	var stone_ := B.mat(Color(0.2, 0.16, 0.34), 0.25, 0.0, 0.4, 0.3)
	var edge := B.mat(Color(0.6, 0.45, 1.0), 0.2, 1.4)
	var xs := [-7.4, -5.2, -3.0, 3.0, 5.2, 7.4]
	for i in 6:
		var p := Vector3(xs[i], 0, 0.4)
		var pr: Array = Ch.data(6)["products"][i]
		_solid(p + Vector3(0, 0.2, 0), Vector3(2.0, 0.4, 0.6), stone_)
		for h in [0.55, 1.05, 1.55]:
			B.box(self, p + Vector3(0, h, 0), Vector3(2.0, 0.035, 0.55), stone_, false)
			B.box(self, p + Vector3(0, h, 0.28), Vector3(2.0, 0.035, 0.015), edge, false)
		for sx in [-1.0, 1.0]:
			_solid(p + Vector3(sx, 1.0, 0), Vector3(0.05, 2.0, 0.6), stone_)
		var vis := Node3D.new()
		vis.position = p
		add_child(vis)
		shelf_visuals.append(vis)
		_sign(p + Vector3(0, 2.3, 0), 0.0, G.t(pr[0], pr[1]).to_upper(), Color(0.75, 0.85, 1.0))
		var idx := i
		Interact.make(self, p + Vector3(0, 0.95, 0.35), Vector3(1.9, 1.7, 0.2),
			func(_p: Node) -> String: return game.shelf_prompt(idx), func(_p: Node) -> void: game.restock(idx))
	_solid(Vector3(5.8, 0.45, 5.4), Vector3(3.2, 0.9, 0.7), stone_)
	B.box(self, Vector3(5.8, 0.92, 5.4), Vector3(3.3, 0.04, 0.8), edge, false)
	_register(Vector3(6.4, 0.94, 5.4), 0.0)
	_computer(Vector3(7.2, 0.94, 5.4))
	_phone(Vector3(4.4, 1.08, 5.45))
	_sign(Vector3(5.8, 2.6, 5.4), 0.0, G.t("KASSE", "CHECKOUT"), Color(0.6, 0.9, 1.0))
	_planks_pile(Vector3(-7.0, 0, 5.4))
	obstacles.append(Rect2(-7.8, 5.2, 1.6, 0.4))
	_sign(Vector3(-7.0, 1.4, 5.4), 0.0, G.t("Bretter", "Planks"), Color(1.0, 0.85, 0.5))
	# Standuhr ohne Zeiger
	_solid(Vector3(7.8, 1.2, -5.8), Vector3(0.8, 2.4, 0.5), dark)
	B.cyl(self, Vector3(7.8, 1.9, -5.53), 0.3, 0.04, B.mat(Color(0.95, 0.92, 0.8), 0.4, 0.5)).rotation.x = PI * 0.5
	B.text3d(self, Vector3(7.8, 2.65, -5.5), "22 — 0", 60, Color(1.0, 0.85, 0.4))
	# Ein alter Fernseher rauscht
	_solid(Vector3(-7.6, 0.35, -5.8), Vector3(0.9, 0.7, 0.6), wood)
	B.box(self, Vector3(-7.6, 1.0, -5.8), Vector3(0.75, 0.55, 0.45), dark, false)
	B.box(self, Vector3(-7.6, 1.0, -5.56), Vector3(0.58, 0.4, 0.01), B.mat(Color(0.55, 0.6, 0.7), 0.2, 1.4), false)
	tv_light = B.light(self, Vector3(-7.6, 1.0, -5.0), Color(0.6, 0.7, 1.0), 0.5, 3.0)
	# Sternenhändlerin
	var seller := Monsters.spirit({"jacket": 6, "pants": 3, "skin": 0, "hair": 4, "hat": 0, "glasses": false, "body": 1, "variant": "of"}, 0.6)
	seller.position = Vector3(-4.0, 0, 5.2)
	seller.rotation.y = PI * 0.8
	add_child(seller)
	var who := G.t("Die Sternenfrau", "The star woman")
	var tag := B.text3d(seller, Vector3(0, 2.05, 0), who, 34, Color(0.75, 0.9, 1.0))
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var lines := [G.t("Eine Nacht dauert hier eine Minute. Nutze den Tag.", "A night lasts one minute here. Use the day."),
		G.t("Hinter dem Portal liegt, was andere verloren haben.", "Beyond the portal lies what others have lost."),
		G.t("Kurz vor Mitternacht geschieht dort drüben etwas Rotes.", "Shortly before midnight something red happens over there."),
		G.t("Wer früh schläft, träumt anders.", "Those who sleep early dream differently.")]
	var area := Interact.make(self, seller.position + Vector3(0, 1.0, 0), Vector3(0.7, 1.8, 0.7),
		func(_p: Node) -> String: return "" if game.is_night else G.t("E: Mit %s reden", "E: Talk to %s") % who,
		func(_p: Node) -> void: game.talk(who, lines, "k6_intro3"))
	npcs.append([seller, area])
	# Der leuchtende Stein am Rand
	var glow := B.mat(Color(0.3, 1.0, 0.75), 0.25, 2.2)
	B.ball(self, Vector3(-15.0, 0.1, 10.5), 0.42, glow).scale = Vector3(1.0, 0.35, 0.85)
	B.light(self, Vector3(-15.0, 0.7, 10.5), Color(0.3, 1.0, 0.75), 0.9, 4.0)
	_secret_spot("k6_sprung", 3, Vector3(-15.0, 0.5, 10.5), Vector3(1.0, 0.9, 1.0), ["E: Auf den Stein treten", "E: Step on the stone"], ["Unter dir bewegt sich etwas.", "Something moves beneath you."])

func _far_island() -> void:
	var stone_ := B.mat(Color(0.24, 0.2, 0.38), 0.5, 0.0, 0.6)
	for i in 9:
		var a := i * TAU / 9.0 + 0.2
		var p := Vector3(FAR + cos(a) * 8.6, 0, sin(a) * 8.6)
		var h := 1.4 + fmod(i * 1.7, 2.6)
		B.cyl(self, p + Vector3(0, h * 0.5, 0), 0.34, h, stone_, 0.26)
		B.body(self, p + Vector3(0, 1.0, 0), Vector3(0.6, 2.0, 0.6))
	for x in [FAR - 5.0, FAR + 5.0]:
		var l := B.light(self, Vector3(x, 3.6, 0), Color(0.6, 0.5, 1.0), 0.9, 12.0)
		l.set_meta("base", 0.9)
	_portal(self, Vector3(FAR, 1.35, 6.4), Color(0.35, 0.7, 1.0))
	Interact.make(self, Vector3(FAR, 1.2, 6.4), Vector3(1.7, 2.0, 0.7),
		func(_p: Node) -> String: return G.t("E: Zurück in den Laden", "E: Back to the shop"),
		func(p: Node) -> void: _travel(p, PORTAL + Vector3(0, 0.05, 1.4), PI))
	_red = _portal(self, Vector3(FAR, 1.35, -7.0), Color(1.0, 0.08, 0.12))
	_red.visible = false
	_red_area = Interact.make(self, Vector3(FAR, 1.2, -7.0), Vector3(1.7, 2.0, 0.7),
		func(_p: Node) -> String: return G.t("E: Durch das rote Portal", "E: Through the red portal"),
		func(_p: Node) -> void:
			if _red.visible:
				game.secret_step("k6_rot"))
	_red_area.collision_layer = 0
	# Sieben Sternsplitter
	var gold := B.mat(Color(1.0, 0.82, 0.3), 0.15, 2.4, 0.0, 0.5)
	for i in SHARDS.size():
		var n := Node3D.new()
		n.position = SHARDS[i]
		add_child(n)
		var body_ := Node3D.new()
		n.add_child(body_)
		B.cyl(body_, Vector3(0, 0.55, 0), 0.1, 0.2, gold, 0.0)
		B.cyl(body_, Vector3(0, 0.35, 0), 0.0, 0.2, gold, 0.1)
		_spin.append(body_)
		var area := Interact.make(n, Vector3(0, 0.5, 0), Vector3(0.6, 0.8, 0.6),
			func(_p: Node) -> String: return G.t("E: Sternsplitter nehmen", "E: Take the star shard"),
			func(p: Node) -> void: game.act("shard", i, p))
		_shards.append([n, area])
	# Das Bett unter den Sternen
	_solid(Vector3(FAR + 4.0, 0.25, 1.0), Vector3(1.3, 0.5, 2.1), dark)
	B.box(self, Vector3(FAR + 4.0, 0.56, 1.0), Vector3(1.22, 0.14, 2.0), B.mat(Color(0.32, 0.3, 0.6), 1.0, 0.1), false)
	B.box(self, Vector3(FAR + 4.0, 0.68, 1.75), Vector3(0.85, 0.12, 0.38), B.mat(Color(0.85, 0.85, 0.95), 1.0, 0.2), false)
	Interact.make(self, Vector3(FAR + 4.0, 0.8, 1.0), Vector3(1.4, 0.7, 2.1),
		func(_p: Node) -> String: return G.t("E: Jetzt schon schlafen gehen", "E: Go to sleep now") if _early() else "",
		func(p: Node) -> void: game.act("bed", 0, p))

# ------------------------------------------------------------ Ablauf

func _frac() -> float:
	return clampf(game.clock / maxf(1.0, game.night_length()), 0.0, 1.0)

func _early() -> bool:
	return game.is_night and _frac() < 0.25

func _travel(p: Node3D, to: Vector3, yaw: float) -> void:
	Audio.play_local("portal", -4.0)
	p.position = to
	p.rotation.y = yaw
	if game.hud:
		game.hud.flash(Color(0.5, 0.4, 1.0))

func act(what: String, arg: int, p: Node3D) -> void:
	match what:
		"shard":
			var got: Array = G.state.get("shards", [])
			if arg < 0 or arg >= SHARDS.size() or arg in got:
				return
			got.append(arg)
			G.state["shards"] = got
			Audio.play_at("portal", game, SHARDS[arg] + Vector3(0, 0.5, 0), -8.0, 1.6)
			game.secret_step("k6_sterne", SHARDS.size(), G.t("Ein Sternsplitter.", "A star shard."))
		"bed":
			if not _early():
				return
			if game.secret_count("k6_bett") >= 2:
				game.secret_step("k6_bett", 3)
			else:
				game.secret_step("k6_bett", 3, G.t("Ausgeschlafen ist halb gewonnen.", "Well rested is half the battle."))
				game.speak("k6_schlaf")
				game.win_night()
		_:
			super(what, arg, p)
			return
	on_state()

func on_state() -> void:
	super()
	var got: Array = G.state.get("shards", [])
	for i in _shards.size():
		_shards[i][0].visible = not i in got
		_shards[i][1].collision_layer = 0 if i in got else 2

func set_time(night: bool) -> void:
	super(night)
	# Hier gibt es keine Sonne: Tag und Nacht unterscheiden sich nur im Licht.
	env.background_color = Color(0.012, 0.004, 0.04) if night else Color(0.05, 0.02, 0.13)
	env.ambient_light_color = Color(0.4, 0.3, 0.75) if night else Color(0.65, 0.6, 0.95)
	env.ambient_light_energy = 0.3 if night else 0.55
	env.fog_light_color = Color(0.06, 0.02, 0.14)
	env.fog_density = 0.008 if night else 0.003
	env.volumetric_fog_enabled = false
	env.glow_intensity = 1.0
	moon.light_color = Color(0.65, 0.5, 1.0)
	moon.light_energy = 0.3 if night else 0.6
	# Wer beim Aufwachen noch drüben ist, liegt wieder im Laden.
	if not night:
		for pl in game.players:
			if is_instance_valid(pl) and pl.local and pl.position.x > FAR * 0.5:
				pl.position = pt["player"][pl.idx]

func tick(delta: float) -> void:
	_t += delta
	for i in _spin.size():
		var n := _spin[i]
		if n.get_child_count() == 2:
			n.rotate_y(delta * 2.0)
		else:
			n.rotate_z(delta * (0.6 + (i % 3) * 0.5) * (-1.0 if i % 2 else 1.0))
	for f: Array in _float:
		f[0].position.y = f[1] + sin(_t * 0.4 + f[2]) * 0.5
	var late: bool = game.is_night and _frac() >= 0.75
	if late != _red.visible:
		_red.visible = late
		_red_area.collision_layer = 2 if late else 0
		if late:
			Audio.play_at_local("portal", game, Vector3(FAR, 1.5, -7.0), 4.0, 0.6)

## Monster kommen nicht durch das Portal: sie warten davor.
func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	if to.x > FAR * 0.5 and from.x < FAR * 0.5:
		to = PORTAL + Vector3(0, 0, 1.0)
	return super(from, to)

func map_center(pos: Vector3) -> Vector2:
	return Vector2(FAR, 0) if pos.x > FAR * 0.5 else Vector2.ZERO

func draw_stock(v: Node3D, i: int, n: int) -> void:
	var col: Color = Ch.data(6)["products"][i][9]
	for k in n:
		var p := Vector3(-0.78 + (k % 6) * 0.31, 0.575 + (k / 6) * 0.5, 0.05)
		match i:
			0:
				B.cyl(v, p + Vector3(0, 0.1, 0), 0.08, 0.2, B.mat(Color(0.8, 0.9, 1.0, 0.3), 0.05))
				for s in 4:
					B.ball(v, p + Vector3((s % 2) * 0.05 - 0.025, 0.04 + s * 0.04, 0), 0.024, B.mat(col, 0.3, 2.0))
			1:
				B.cyl(v, p + Vector3(0, 0.12, 0), 0.085, 0.24, B.mat(col, 0.2, 0.5))
				B.cyl(v, p + Vector3(0, 0.27, 0), 0.04, 0.07, B.mat(Color(0.4, 0.45, 0.8), 0.4, 0.4))
			2:
				B.ball(v, p + Vector3(0, 0.11, 0), 0.11, B.mat(Color(col.r, col.g, col.b, 0.6), 0.05, 1.4))
				B.cyl(v, p + Vector3(0, 0.25, 0), 0.035, 0.08, B.mat(Color(0.6, 0.45, 0.25), 0.9))
			3:
				B.cyl(v, p + Vector3(0, 0.15, 0), 0.09, 0.3, B.mat(col, 0.1, 1.5), 0.0)
			4:
				var card := B.box(v, p + Vector3(0, 0.16, 0), Vector3(0.2, 0.3, 0.015), B.mat(col, 0.3, 0.8), false)
				card.rotation.y = ((k * 37) % 9 - 4) * 0.05
				B.ball(v, p + Vector3(0, 0.17, 0.012), 0.045, B.mat(Color.WHITE, 0.3, 2.0)).scale = Vector3(1.0, 1.4, 0.2)
			5:
				for y in [0.075, 0.225]:
					B.cyl(v, p + Vector3(0, y, 0), 0.085 if y < 0.1 else 0.012, 0.14, B.mat(col, 0.15, 1.2), 0.012 if y < 0.1 else 0.085)
				for y in [0.0, 0.31]:
					B.cyl(v, p + Vector3(0, y, 0), 0.1, 0.022, B.mat(Color(0.45, 0.3, 0.15), 0.5))

func night_objective() -> String:
	return G.t("Halte eine Minute durch. Um 0:00 schläfst du ein.", "Hold out for one minute. At midnight you fall asleep.")

func night_music() -> String:
	return "astral"

func clock_label(frac: float) -> String:
	var m := 22 * 60 + int(frac * 120.0)
	return "%02d:%02d" % [(m / 60) % 24, m % 60]

func time_up() -> void:
	game.speak("k6_schlaf")
	game.win_night()

func win_title() -> String:
	return "0:00"

func win_text() -> String:
	return G.t("Mitternacht. Du pennst zwischen den Sternen ein. %s: +%d €.", "Midnight. You doze off among the stars. %s: +%d €.")

func death_text() -> String:
	return G.t("Ein neuer Stern leuchtet am Himmel. Er sieht ein bisschen aus wie du.", "A new star shines in the sky. It looks a little like you.")

func yard_intro() -> bool:
	return false

func customer_spawn() -> Vector3:
	return Vector3(randf_range(-2.0, 2.0), 0, 12.4)

func room_name(pos: Vector3) -> String:
	var n := super(pos)
	return G.t("Am Rand", "At the edge") if n == "" else n

func is_outside(_pos: Vector3) -> bool:
	return false

func intro_shots() -> Array:
	return [
		{"from": Vector3(-20, 12, 24), "to": Vector3(-9, 6, 17), "look": Vector3(0, 1, 0), "voice": "k6_intro1", "sound": "portal", "title": G.t("Die Astraldimension", "The astral dimension"), "fov": 62.0, "fov_to": 74.0},
		{"from": Vector3(1.5, 1.7, 0.0), "to": Vector3(0.0, 1.6, -2.6), "look": PORTAL + Vector3(0, 1.3, 0), "voice": "k6_intro2", "shake": 0.02},
		{"from": Vector3(8.0, 2.4, -2.0), "to": Vector3(6.4, 2.1, -3.0), "look": Vector3(7.8, 1.9, -5.8), "voice": "k6_intro3"},
	]

func ending_shots(voice: String) -> Array:
	return [
		{"from": PORTAL + Vector3(0, 1.6, 5.0), "to": PORTAL + Vector3(0, 1.5, 1.2), "look": PORTAL + Vector3(0, 1.35, 0), "voice": voice, "sound": "portal", "fov": 70.0, "fov_to": 95.0},
		{"from": Vector3(14, 9, 18), "to": Vector3(30, 26, 40), "look": Vector3(0, 0, 0), "dur": 4.5, "flash": true},
	]
