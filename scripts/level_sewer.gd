extends "res://scripts/level_big.gd"
## Kapitel 5: Der Kanal. Ratten zahlen für Käse. Vorn der Käsemarkt, hinten Wasser und Nest.

const BRIDGES := [-6.0, 6.0]

var _paddle: Node3D
var _drip := 2.0
var _water: MeshInstance3D

func _make() -> void:
	half = Vector2(13.0, 10.0)
	rooms = [[0.0, Rect2(-13, -1.6, 26, 11.6), "Käsemarkt", "Cheese market"], [0.0, Rect2(-13, -3.4, 26, 1.8), "Kanal", "Channel"],
		[0.0, Rect2(-13, -10, 9, 6.6), "Pumpenraum", "Pump room"], [0.0, Rect2(-4, -10, 9, 6.6), "Rattennest", "Rat nest"], [0.0, Rect2(5, -10, 8, 6.6), "Lager", "Storage"]]
	opening_names = {"front": ["Hauptrohr", "main pipe"], "winL": ["Linkes Gitter", "left grate"], "winR": ["Rechtes Gitter", "right grate"],
		"back": ["Pumpengitter", "pump grate"], "vent": ["Lagergitter", "storage grate"], "side": ["Seitenrohr", "side pipe"]}
	var spots: Array = []
	for i in 6:
		spots.append(Vector3(-10.0 + i * 4.0, 0, 2.4))
	pt = {"player": [Vector3(6.5, 0.05, 7.8), Vector3(5.0, 0.05, 7.8)], "yaw": 0.0, "dog": Vector3(9.5, 0, 7.5),
		"queue": Vector3(6.6, 0, 5.3), "qstep": Vector3(-0.7, 0, 0), "lane": 4.4, "spots": spots,
		"in": PackedVector3Array([Vector3(-16.0, 0, 4.4), Vector3(-13.6, 0, 4.4), Vector3(-11.0, 0, 4.4)]),
		"out": PackedVector3Array([Vector3(-11.0, 0, 4.4), Vector3(-13.6, 0, 4.4), Vector3(-17.5, 0, 4.4)]),
		"windows": [], "above": 3.6, "static": Vector3(11.0, 1.0, -8.0), "inside": Vector3(0.0, 0, -5.0)}
	var brick := Tex.mat("brick", Color(0.42, 0.45, 0.36), 0.5, 0.55, 1.4)
	var ground := Tex.mat("brick", Color(0.34, 0.34, 0.3), 0.4, 0.3, 1.0)
	_outer(ground, brick)
	_box_shell(ground, brick, brick,
		[[-6.0, 1.8, 0.0, 2.3], [0.0, 1.8, 0.0, 2.3], [6.0, 1.8, 0.0, 2.3]], [[-6.0, 1.8, 0.0, 2.3], [6.0, 1.8, 0.0, 2.3]],
		[[4.4, 1.8, 0.0, 2.4]], [[4.0, 1.8, 0.0, 2.3]])
	# Durch den Tunnel der Ratten passt man selbst nicht.
	B.body(self, Vector3(-13.3, 1.3, 4.4), Vector3(0.2, 2.6, 1.9))
	_openings([["front", Vector3(0, 0, 10.1), Vector3(0, 0, 1), 1.8, true], ["winL", Vector3(-6, 0, 10.1), Vector3(0, 0, 1), 1.8, true],
		["winR", Vector3(6, 0, 10.1), Vector3(0, 0, 1), 1.8, true], ["back", Vector3(-6, 0, -10.1), Vector3(0, 0, -1), 1.8, true],
		["vent", Vector3(6, 0, -10.1), Vector3(0, 0, -1), 1.8, true], ["side", Vector3(13.1, 0, 4), Vector3(1, 0, 0), 1.8, true]])
	_bars()
	_channel()
	_market()
	_back()
	_pipes()
	_grid()

## Gänge hinter den Gittern, damit draußen nichts in der Luft steht.
func _outer(ground: Material, brick: Material) -> void:
	var ox := half.x + 0.2
	var oz := half.y + 0.2
	for r in [[0.0, oz + 5.0, ox * 2.0 + 20.0, 10.0], [0.0, -oz - 5.0, ox * 2.0 + 20.0, 10.0], [-ox - 5.0, 0.0, 10.0, oz * 2.0], [ox + 5.0, 0.0, 10.0, oz * 2.0]]:
		B.box(self, Vector3(r[0], -0.1, r[1]), Vector3(r[2], 0.2, r[3]), ground)
		B.box(self, Vector3(r[0], H + 0.1, r[1]), Vector3(r[2], 0.2, r[3]), brick, false)
	for z in [-oz - 10.0, oz + 10.0]:
		B.box(self, Vector3(0, H * 0.5, z), Vector3(ox * 2.0 + 20.0, H, 0.2), brick)
	for x in [-ox - 10.0, ox + 10.0]:
		B.box(self, Vector3(x, H * 0.5, 0), Vector3(0.2, H, oz * 2.0 + 20.0), brick)

## Aus den Türen werden rostige Gitter.
func _bars() -> void:
	var rust := Tex.mat("metal", Color(0.42, 0.24, 0.14), 1.0, 0.75, 0.5, 0.6)
	for o: Dictionary in openings:
		var panel: Node3D = o["panel"]
		for c in panel.get_children():
			c.visible = false
		for i in 9:
			B.cyl(panel, Vector3(-0.8 + i * 0.2, 1.15, 0), 0.028, 2.3, rust)
		for y in [0.25, 1.2, 2.15]:
			B.box(panel, Vector3(0, y, 0), Vector3(1.8, 0.06, 0.06), rust, false)

func _channel() -> void:
	var water := B.mat(Color(0.06, 0.17, 0.11, 0.82), 0.04, 0.12)
	_water = B.box(self, Vector3(0, 0.02, -2.5), Vector3(26.0, 0.03, 1.8), water, false)
	var curb := Tex.mat("brick", Color(0.5, 0.5, 0.45), 0.8, 0.7)
	var edges := [-13.0, BRIDGES[0] - 1.1, BRIDGES[0] + 1.1, BRIDGES[1] - 1.1, BRIDGES[1] + 1.1, 13.0]
	for i in [0, 2, 4]:
		var a: float = edges[i]
		var b: float = edges[i + 1]
		for z in [-3.35, -1.65]:
			B.box(self, Vector3((a + b) * 0.5, 0.09, z), Vector3(b - a, 0.18, 0.16), curb, false)
		# Niedrige unsichtbare Sperre: man fällt nicht ins Wasser, sieht und greift aber darüber.
		B.body(self, Vector3((a + b) * 0.5, 0.35, -2.5), Vector3(b - a, 0.7, 1.7))
		obstacles.append(Rect2(a, -3.4, b - a, 1.8))
	for x: float in BRIDGES:
		for i in 7:
			B.box(self, Vector3(x, 0.05, -3.3 + i * 0.27), Vector3(2.2, 0.05, 0.23), wood, false)
		for sx in [-1.05, 1.05]:
			B.box(self, Vector3(x + sx, 0.55, -2.5), Vector3(0.07, 0.07, 1.9), dark, false)
			for z in [-3.3, -1.7]:
				B.box(self, Vector3(x + sx, 0.3, z), Vector3(0.08, 0.6, 0.08), dark, false)
	for i in 14:
		B.ball(self, Vector3(rng.randf_range(-12.5, 12.5), 0.04, rng.randf_range(-3.0, -2.0)), rng.randf_range(0.04, 0.1), B.mat(Color(0.35, 0.42, 0.2), 0.3))

func _market() -> void:
	for x in [-8.0, 0.0, 8.0]:
		_tube(Vector3(x, H - 0.02, 1.0), 1.0, 8.0, x == 0.0, Color(1.0, 0.82, 0.55))
		_tube(Vector3(x, H - 0.02, 6.6), 0.9, 8.0, x == 8.0, Color(1.0, 0.82, 0.55))
	# Sechs Käsestände
	var stripes := [Color(0.55, 0.08, 0.06), Color(0.75, 0.68, 0.5)]
	for i in 6:
		var p := Vector3(-10.0 + i * 4.0, 0, 1.2)
		var pr: Array = Ch.data(5)["products"][i]
		_solid(p + Vector3(0, 1.0, -0.3), Vector3(2.4, 2.0, 0.08), dark)
		_solid(p + Vector3(0, 0.22, 0), Vector3(2.4, 0.44, 0.65), wood)
		for h in [0.55, 1.05, 1.55]:
			B.box(self, p + Vector3(0, h, 0), Vector3(2.4, 0.05, 0.6), wood, false)
		for sx in [-1.22, 1.22]:
			_solid(p + Vector3(sx, 1.15, 0), Vector3(0.08, 2.3, 0.65), dark)
		for k in 8:
			var flap := B.box(self, p + Vector3(-1.05 + k * 0.3, 2.34, 0.25), Vector3(0.3, 0.04, 0.8), B.mat(stripes[k % 2], 0.9), false)
			flap.rotation.x = 0.28
		var vis := Node3D.new()
		vis.position = p
		add_child(vis)
		shelf_visuals.append(vis)
		_sign(p + Vector3(0, 2.65, 0), 0.0, G.t(pr[0], pr[1]).to_upper(), Color(1.0, 0.85, 0.3))
		var idx := i
		Interact.make(self, p + Vector3(0, 0.95, 0.35), Vector3(2.3, 1.7, 0.2),
			func(_p: Node) -> String: return game.shelf_prompt(idx), func(_p: Node) -> void: game.restock(idx))
	# Kassentisch aus Fässern und Brett
	for x in [5.4, 7.0, 8.4]:
		_barrel(Vector3(x, 0, 6.3))
		obstacles.append(Rect2(x - 0.4, 5.9, 0.8, 0.8))
	B.box(self, Vector3(6.7, 0.98, 6.3), Vector3(3.7, 0.08, 0.85), wood)
	_register(Vector3(7.3, 1.02, 6.3), 0.0)
	_computer(Vector3(8.2, 1.02, 6.3))
	_phone(Vector3(5.0, 1.18, 6.4))
	_sign(Vector3(6.6, 2.7, 6.3), 0.0, G.t("KASSE · NUR BARES UND KRÜMEL", "CHECKOUT · CASH AND CRUMBS"), Color(0.6, 1.0, 0.6))
	# Probiertisch
	_table(Vector3(-11.8, 0, 7.0), 1.1, 0.8)
	obstacles.append(Rect2(-12.35, 6.6, 1.1, 0.8))
	var wax := B.mat(Color(0.95, 0.72, 0.15), 0.4)
	B.cyl(self, Vector3(-11.8, 0.93, 7.0), 0.28, 0.14, wax)
	B.box(self, Vector3(-11.55, 1.01, 7.05), Vector3(0.16, 0.02, 0.1), B.mat(Color(1.0, 0.9, 0.55), 0.5), false)
	_secret_spot("k5_probieren", 5, Vector3(-11.8, 1.05, 7.0), Vector3(0.9, 0.45, 0.8), ["E: Ein Stück Käse probieren", "E: Taste a piece of cheese"], ["Würzig. Deine Nase juckt.", "Sharp. Your nose itches."])
	for p in [Vector3(-12.3, 0, -0.6), Vector3(12.3, 0, -0.6), Vector3(12.3, 0, 8.8), Vector3(-12.3, 0, 9.0), Vector3(-2.6, 0, 9.3)]:
		_crate(p, 0.7)
		obstacles.append(Rect2(p.x - 0.4, p.z - 0.4, 0.8, 0.8))
	_stain(Vector3(3.0, 0, 8.2), 0.25)
	# Käpt'n Schnurr, der erste Stammkunde
	var cap := Creature.rat(Color(0.42, 0.38, 0.34), 1.5, false, Color(0.1, 0.25, 0.5))
	cap.position = Vector3(9.9, 0, 5.6)
	cap.rotation.y = -0.8
	add_child(cap)
	var who := G.t("Käpt'n Schnurr", "Captain Whiskers")
	var tag := B.text3d(cap, Vector3(0, 0.95, 0), who, 30, Color(0.75, 0.9, 1.0))
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var lines := [G.t("Gouda geht immer. Stinkkäse nur für Kenner.", "Gouda always sells. Stink cheese is for connoisseurs."),
		G.t("Wackelt ein Gitter, nimm Bretter aus dem Lager.", "If a grate rattles, take planks from storage."),
		G.t("Der Taucher mag keine Taschenlampen. Glaube ich. Probier es.", "The diver dislikes torches. I think. Try it."),
		G.t("Die Kleine im Nest hat kein Geld. Sag ich nur so.", "The little one in the nest has no money. Just saying.")]
	var area := Interact.make(self, cap.position + Vector3(0, 0.5, 0), Vector3(0.8, 1.0, 0.8),
		func(_p: Node) -> String: return "" if game.is_night else G.t("E: Mit %s reden", "E: Talk to %s") % who,
		func(_p: Node) -> void: game.talk(who, lines, "k5_warn"))
	npcs.append([cap, area])

func _back() -> void:
	for x in [-8.5, 0.5, 9.0]:
		_tube(Vector3(x, H - 0.02, -6.8), 1.0 if x == 0.5 else 0.6, 7.5, x == 0.5, Color(0.55, 1.0, 0.7))
	_wall(false, -4.0, -10.0, -6.2, 0.0, H, [], Tex.mat("brick", Color(0.4, 0.4, 0.34), 0.5, 0.6, 1.4))
	_wall(false, 5.0, -10.0, -6.2, 0.0, H, [], Tex.mat("brick", Color(0.4, 0.4, 0.34), 0.5, 0.6, 1.4))
	# Pumpenraum
	for x in [-11.3, -9.5]:
		_solid(Vector3(x, 0.6, -9.2), Vector3(1.0, 1.2, 1.0), metal)
		B.cyl(self, Vector3(x, 1.45, -9.2), 0.28, 0.5, metal)
		B.ball(self, Vector3(x, 0.95, -8.66), 0.05, B.mat(Color(1.0, 0.2, 0.1), 0.4, 3.0))
	_fuse_box(Vector3(-12.85, 1.5, -6.0), PI * 0.5)
	_sign(Vector3(-8.5, 2.7, -3.6), 0.0, G.t("PUMPENRAUM", "PUMP ROOM"), Color(0.6, 1.0, 0.7))
	# Rattennest: Stroh, Lumpen, schlafende Ratten, die ganz Kleine
	for i in 60:
		var s := B.box(self, Vector3(rng.randf_range(-2.8, 3.8), 0.03 + rng.randf() * 0.06, rng.randf_range(-9.6, -7.6)), Vector3(0.5, 0.025, 0.03), B.mat(Color(0.65, 0.52, 0.2), 1.0), false)
		s.rotation.y = rng.randf() * TAU
	for i in 4:
		var r := Creature.rat(Color.from_hsv(0.07, rng.randf_range(0.1, 0.5), rng.randf_range(0.2, 0.5)), rng.randf_range(0.6, 0.9))
		r.position = Vector3(-2.4 + i * 1.4, 0, -9.0 + rng.randf_range(-0.3, 0.3))
		r.rotation.y = rng.randf() * TAU
		add_child(r)
	var baby := Creature.rat(Color(0.75, 0.66, 0.6), 0.4)
	baby.position = Vector3(3.4, 0, -7.4)
	baby.rotation.y = -0.4
	add_child(baby)
	Interact.make(self, baby.position + Vector3(0, 0.3, 0), Vector3(0.6, 0.7, 0.6), _baby_prompt, func(p: Node) -> void: game.act("baby", 0, p))
	_sign(Vector3(0.5, 2.7, -3.6), 0.0, G.t("NEST", "NEST"), Color(1.0, 0.7, 0.5))
	# Lager mit Brettern und Paddel
	for z in [-9.0, -7.0]:
		for h in [0.4, 1.2]:
			_solid(Vector3(12.4, h, z), Vector3(0.8, 0.06, 1.6), wood)
			for k in 2:
				B.box(self, Vector3(12.4, h + 0.24, z - 0.35 + k * 0.7), Vector3(0.6, 0.4, 0.5), Tex.mat("fabric", Color(0.6, 0.5, 0.3), 2.0), false)
	_planks_pile(Vector3(9.0, 0, -4.4))
	obstacles.append(Rect2(8.2, -4.6, 1.6, 0.4))
	_paddle = Node3D.new()
	_paddle.position = Vector3(10.6, 0, -9.7)
	_paddle.rotation.z = -0.25
	add_child(_paddle)
	B.cyl(_paddle, Vector3(0, 0.85, 0), 0.035, 1.5, wood)
	B.box(_paddle, Vector3(0, 1.72, 0), Vector3(0.24, 0.5, 0.04), wood, false)
	var grab := Interact.make(self, Vector3(10.6, 1.1, -9.5), Vector3(0.7, 1.6, 0.5),
		func(_p: Node) -> String: return "" if G.state.get("paddle", false) else G.t("E: Paddel nehmen", "E: Take the paddle"),
		func(p: Node) -> void: game.act("paddle", 0, p))
	grab.set_meta("paddle", true)
	_sign(Vector3(9.0, 2.7, -3.6), 0.0, G.t("LAGER", "STORAGE"), Color(1.0, 0.82, 0.3))
	# Das Boot am Ufer
	var hull := Tex.mat("planks", Color(0.5, 0.3, 0.18), 1.2, 0.6)
	B.box(self, Vector3(-10.0, 0.1, -2.5), Vector3(1.9, 0.12, 0.9), hull, false)
	for z in [-0.48, 0.48]:
		B.box(self, Vector3(-10.0, 0.27, -2.5 + z), Vector3(2.1, 0.3, 0.07), hull, false)
	for x in [-1.05, 1.05]:
		B.box(self, Vector3(-10.0 + x, 0.27, -2.5), Vector3(0.07, 0.3, 1.0), hull, false)
	B.box(self, Vector3(-10.0, 0.3, -2.5), Vector3(0.25, 0.05, 0.95), wood, false)
	Interact.make(self, Vector3(-10.0, 0.7, -2.2), Vector3(1.9, 1.0, 1.7), _boat_prompt, func(p: Node) -> void: game.act("boat", 0, p))
	# Leiter zum Gullydeckel
	for z in [-7.3, -6.7]:
		B.box(self, Vector3(-3.85, 1.6, z), Vector3(0.06, 3.2, 0.06), metal, false)
	for i in 10:
		B.box(self, Vector3(-3.85, 0.3 + i * 0.3, -7.0), Vector3(0.06, 0.035, 0.6), metal, false)
	B.cyl(self, Vector3(-3.4, H - 0.02, -7.0), 0.45, 0.05, metal)
	B.light(self, Vector3(-3.4, H - 0.4, -7.0), Color(0.7, 0.8, 1.0), 0.5, 3.0)
	_secret_spot("k5_gully", 3, Vector3(-3.6, 1.5, -7.0), Vector3(0.4, 1.8, 0.8), ["E: Gegen den Deckel klopfen", "E: Knock on the manhole"], ["Klonk. Oben bleibt es still.", "Clonk. Silence above."],
		func() -> bool:
			if game.is_night:
				Audio.play_at("knock", game, Vector3(-3.4, 3.0, -7.0), 2.0)
			return game.is_night)
	_web(Vector3(12.9, 3.0, -9.9), 0.0)
	_corpse(Vector3(12.0, 0, -0.2), PI * 0.5)

func _pipes() -> void:
	var rust := Tex.mat("metal", Color(0.36, 0.26, 0.18), 1.0, 0.6, 0.6, 0.7)
	for z in [-9.8, 9.75]:
		for y in [2.75, 3.02]:
			B.cyl(self, Vector3(0, y, z), 0.1, 25.8, rust).rotation.z = PI * 0.5
	for x in [-12.8, 12.8]:
		B.cyl(self, Vector3(x, 2.9, 0), 0.14, 19.8, rust).rotation.x = PI * 0.5
	var slime := B.mat(Color(0.18, 0.3, 0.08, 0.75), 0.08, 0.2)
	for i in 26:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := rng.randf_range(-12.0, 12.0)
		B.box(self, Vector3(x, rng.randf_range(1.6, 2.9), side * 9.97), Vector3(rng.randf_range(0.04, 0.14), rng.randf_range(0.3, 1.1), 0.02), slime, false)
	for x in [-9.0, 3.0]:
		_stain(Vector3(x, 0, -4.6), 0.3)

func draw_stock(v: Node3D, i: int, n: int) -> void:
	var col: Color = Ch.data(5)["products"][i][9]
	for k in n:
		var p := Vector3(-0.95 + (k % 7) * 0.315, 0.575 + (k / 7) * 0.5, 0.05)
		match i:
			0:
				B.cyl(v, p + Vector3(0, 0.07, 0), 0.14, 0.13, B.mat(col, 0.35))
				B.cyl(v, p + Vector3(0, 0.07, 0), 0.142, 0.03, B.mat(Color(0.65, 0.08, 0.05), 0.35))
			1:
				B.box(v, p + Vector3(0, 0.1, 0), Vector3(0.24, 0.2, 0.2), B.mat(col, 0.5), false)
				for h: Vector2 in [Vector2(-0.06, 0.06), Vector2(0.05, 0.13), Vector2(0.07, 0.04)]:
					B.ball(v, p + Vector3(h.x, h.y, 0.1), 0.024, B.mat(col.darkened(0.45), 0.6))
			2:
				B.cyl(v, p + Vector3(0, 0.04, 0), 0.13, 0.075, B.mat(col, 0.9, 0.0, 0.5))
				B.cyl(v, p + Vector3(0, 0.12, 0), 0.13, 0.075, B.mat(col, 0.9, 0.0, 0.5))
			3:
				B.ball(v, p + Vector3(0, 0.09, 0), 0.12, B.mat(col, 0.7, 0.0, 0.8)).scale = Vector3(1.0, 0.75, 1.0)
				B.ball(v, p + Vector3(0.03, 0.24, 0), 0.028, B.mat(Color(0.4, 0.9, 0.2, 0.45), 1.0, 1.0))
			4:
				B.box(v, p + Vector3(0, 0.08, 0), Vector3(0.22, 0.16, 0.2), B.mat(col, 0.7), false)
				for h: Vector2 in [Vector2(-0.05, 0.05), Vector2(0.04, 0.11), Vector2(0.06, 0.03), Vector2(-0.02, 0.13)]:
					B.ball(v, p + Vector3(h.x, h.y, 0.1), 0.016, B.mat(Color(0.12, 0.28, 0.35), 0.5))
			5:
				B.cyl(v, p + Vector3(0, 0.09, 0), 0.13, 0.17, B.mat(col, 0.18, 0.35, 0.0, 0.9))

# ------------------------------------------------------------ Geheimnisse und Ablauf

func _baby_prompt(_p: Node) -> String:
	if game.is_night or game.secret_count("k5_baby") >= 3:
		return ""
	if G.state.get("baby_day", -1) == G.night:
		return G.t("Sie ist satt und schläft.", "It is full and asleep.")
	return G.t("E: Der kleinen Ratte ein Stück Gouda schenken", "E: Give the little rat a piece of gouda")

func _boat_prompt(_p: Node) -> String:
	if not G.state.get("paddle", false):
		return G.t("Ein Boot ohne Paddel.", "A boat without a paddle.")
	if not game.is_night:
		return G.t("Tagsüber hast du Kundschaft.", "You have customers during the day.")
	return G.t("E: Ins Boot steigen und ablegen", "E: Get into the boat and cast off")

func act(what: String, arg: int, p: Node3D) -> void:
	match what:
		"baby":
			if game.is_night or G.state.get("baby_day", -1) == G.night:
				return
			if G.state["shelf"][0] <= 0:
				game.hud.say(G.t("Du hast keinen Gouda im Regal.", "You have no gouda on the shelf."), 2.5)
				return
			G.state["shelf"][0] -= 1
			G.state["baby_day"] = G.night
			game.refresh_shelves()
			Audio.play_at("squeak", game, Vector3(3.4, 0.3, -7.4), 0.0, 1.5)
			game.secret_step("k5_baby", 3, G.t("Sie schmatzt glücklich.", "It munches happily."))
		"paddle":
			G.state["paddle"] = true
			Audio.play("click")
			game.hud.say(G.t("Ein Paddel.", "A paddle."), 2.0)
		"boat":
			if game.is_night and G.state.get("paddle", false):
				Audio.play_at("splash", game, Vector3(-10, 0.3, -2.5), 2.0)
				game.secret_step("k5_boot")
		_:
			super(what, arg, p)
			return
	on_state()

func on_state() -> void:
	super()
	if _paddle:
		_paddle.visible = not G.state.get("paddle", false)

## Es tropft überall.
func tick(delta: float) -> void:
	_drip -= delta
	if _drip <= 0.0:
		_drip = randf_range(0.8, 3.5)
		Audio.play_at_local("drip", game, Vector3(randf_range(-12, 12), 2.8, randf_range(-9, 9)), -4.0, randf_range(0.8, 1.3))
	_water.position.y = 0.02 + sin(Time.get_ticks_msec() * 0.0012) * 0.006

func night_objective() -> String:
	return G.t("Überlebe bis 6:00. Vernagle die Gitter mit Brettern aus dem Lager (E).", "Survive until 6 a.m. Board up the grates with planks from storage (E).")

func night_music() -> String:
	return "sewer"

func win_text() -> String:
	return G.t("Oben geht die Sonne auf. Unten klatschen kleine Pfoten. %s: +%d €.", "Up there the sun rises. Down here little paws applaud. %s: +%d €.")

func death_text() -> String:
	return G.t("Am Morgen steht am Käsestand eine Ratte. Sie trägt deine Jacke.", "In the morning a rat runs the cheese stall. It wears your jacket.")

func yard_intro() -> bool:
	return false

func customer_spawn() -> Vector3:
	return Vector3(-17.5, 0, 4.4 + randf_range(-0.5, 0.5))

func intro_shots() -> Array:
	return [
		{"from": Vector3(0.5, 3.0, 9.6), "to": Vector3(0.0, 1.9, 7.0), "look": Vector3(0, 0.6, -2.5), "voice": "k5_intro1", "sound": "splash", "title": G.t("Der Kanal", "The sewer"), "shake": 0.015},
		{"from": Vector3(2.0, 1.2, -6.4), "to": Vector3(3.0, 0.75, -6.9), "look": Vector3(3.4, 0.25, -7.4), "voice": "k5_intro2", "sound": "squeak"},
		{"from": Vector3(-11.0, 2.4, 6.0), "to": Vector3(-5.0, 2.2, 6.5), "look": Vector3(-3.0, 1.0, 1.0), "voice": "k5_intro3"},
	]

func ending_shots(voice: String) -> Array:
	return [
		{"from": Vector3(2.0, 1.8, -5.0), "to": Vector3(-1.0, 1.6, -6.2), "look": Vector3(-3.8, 1.4, -7.0), "voice": voice, "sound": "squeak"},
		{"from": Vector3(-2.6, 0.5, -7.0), "look": Vector3(-3.4, 3.2, -7.0), "to": Vector3(-3.0, 2.4, -7.0), "dur": 4.0, "sound": "creak", "flash": true},
	]
