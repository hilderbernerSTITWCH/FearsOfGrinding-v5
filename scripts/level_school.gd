extends "res://scripts/level_big.gd"
## Kapitel 3: Die Schule. Pausenhalle mit Theke vorn, Flur, Klassenzimmer und Rektorat hinten.

func _make() -> void:
	half = Vector2(13.0, 10.0)
	rooms = [[0.0, Rect2(-13, 0, 26, 10), "Pausenhalle", "Break hall"], [0.0, Rect2(-13, -3, 26, 3), "Flur", "Corridor"],
		[0.0, Rect2(-13, -10, 9, 7), "Klasse 7a", "Class 7a"], [0.0, Rect2(-4, -10, 9, 7), "Klasse 7b", "Class 7b"], [0.0, Rect2(5, -10, 8, 7), "Rektorat", "Principal"], [0.0, Rect2(13, 1, 9, 8), "Turnhalle", "Gym"]]
	map_half = Vector2(17.6, 10.0)
	map_mid = Vector2(4.5, 0.0)
	opening_names = {"front": ["Haupteingang", "main entrance"], "winL": ["Fenster links", "left window"], "winR": ["Fenster rechts", "right window"],
		"back": ["Fenster 7a", "window 7a"], "back2": ["Fenster 7b", "window 7b"], "vent": ["Fenster im Rektorat", "principal's window"], "gym": ["Turnhallenfenster", "gym window"], "side": ["Nebentür", "side door"]}
	var spots: Array = []
	for i in 6:
		spots.append(Vector3(-6.0 + i * 2.2, 0, 3.8))
	pt = {"player": [Vector3(0, 0.05, 1.3), Vector3(1.4, 0.05, 1.3)], "yaw": PI, "dog": Vector3(-8.0, 0, 2.0),
		"queue": Vector3(7.6, 0, 3.9), "qstep": Vector3(0.25, 0, 0.55), "lane": 5.0, "spots": spots,
		"in": PackedVector3Array([Vector3(0, 0, 10.8), Vector3(0, 0, 9.0), Vector3(0, 0, 5.6)]),
		"out": PackedVector3Array([Vector3(0, 0, 5.8), Vector3(0, 0, 9.0), Vector3(0, 0, 10.8)]),
		"windows": [Vector3(-7, 0, 10.55), Vector3(7, 0, 10.55)], "above": 4.0, "static": Vector3(11.0, 1.0, -9.0), "inside": Vector3(-6.0, 0, -5.0)}
	var lino := Tex.mat("lino", Color(0.55, 0.65, 0.6), 0.5, 0.3)
	var plaster := Tex.mat("plaster", Color(0.92, 0.85, 0.66), 0.4, 0.95)
	_box_shell(lino, plaster, Tex.mat("plaster", Color(0.6, 0.6, 0.6), 0.5),
		[[-7.0, 3.0, 0.9, 2.7], [0.0, 2.2, 0.0, 2.5], [7.0, 3.0, 0.9, 2.7]], [[-8.5, 2.4, 0.9, 2.4], [0.5, 2.4, 0.9, 2.4], [9.0, 1.8, 0.9, 2.4]], [], [[-1.5, 1.3, 0.0, 2.3], [5.0, 2.4, 0.0, 2.7]])
	_wall(true, 0.0, -13.0, 13.0, 0.0, H, [[-9.0, 2.0, 0.0, 2.5], [0.0, 2.0, 0.0, 2.5], [9.0, 2.0, 0.0, 2.5]], plaster)
	_wall(true, -3.0, -13.0, 13.0, 0.0, H, [[-8.5, 1.4, 0.0, 2.3], [0.5, 1.4, 0.0, 2.3], [9.0, 1.4, 0.0, 2.3]], plaster)
	_wall(false, -4.0, -10.0, -3.1, 0.0, H, [], plaster)
	_wall(false, 5.0, -10.0, -3.1, 0.0, H, [], plaster)
	_openings([["front", Vector3(0, 0, 10.1), Vector3(0, 0, 1), 2.2, true], ["winL", Vector3(-7, 0, 10.1), Vector3(0, 0, 1), 3.0, false],
		["winR", Vector3(7, 0, 10.1), Vector3(0, 0, 1), 3.0, false], ["back", Vector3(-8.5, 0, -10.1), Vector3(0, 0, -1), 2.4, false],
		["back2", Vector3(0.5, 0, -10.1), Vector3(0, 0, -1), 2.4, false], ["vent", Vector3(9, 0, -10.1), Vector3(0, 0, -1), 1.8, false],
		["side", Vector3(13.1, 0, -1.5), Vector3(1, 0, 0), 1.3, true], ["gym", Vector3(22.1, 0, 5), Vector3(1, 0, 0), 2.4, false]])
	_annex(1.0, 22.0, 1.0, 9.0, Tex.mat("planks", Color(0.95, 0.72, 0.45), 0.8, 0.3), plaster, plaster, [], [], [[5.0, 2.4, 0.9, 2.4]])
	_gym()
	_secrets3()
	_hall()
	_corridor()
	_classroom(-8.5, "7a")
	_classroom(0.5, "7b")
	_principal()
	_yard()
	var sign_ := B.text3d(self, Vector3(0, 3.9, half.y + 0.3), G.t("GESAMTSCHULE AM WALD", "FOREST SCHOOL"), 130, Color(1.0, 0.9, 0.6))
	sign_.shaded = false
	B.box(self, Vector3(0, 3.9, half.y + 0.24), Vector3(9.5, 0.8, 0.05), B.mat(Color(0.06, 0.04, 0.02)), false)
	B.light(self, Vector3(0, 3.6, half.y + 1.2), Color(1.0, 0.85, 0.55), 1.0, 7.0)
	_grid()

func _hall() -> void:
	var warm := Color(1.0, 0.9, 0.72)
	for x in [-8.0, 0.0, 8.0]:
		_tube(Vector3(x, H - 0.02, 2.0), 1.1, 8.0, x == 0.0, warm)
		_tube(Vector3(x, H - 0.02, 7.0), 1.2, 8.5, x == -8.0, warm)
	# Pausentheke
	var front := Tex.mat("planks", Color(0.9, 0.55, 0.3), 1.0, 0.7)
	_solid(Vector3(0.9, 0.47, 2.6), Vector3(15.0, 0.94, 0.7), front)
	B.box(self, Vector3(0.9, 0.96, 2.6), Vector3(15.2, 0.05, 0.85), dark, false)
	_sign(Vector3(0.5, 2.75, 2.6), 0.0, G.t("PAUSENTHEKE", "BREAK COUNTER"), Color(1.0, 0.85, 0.35))
	for x in [-6.6, 8.3]:
		B.cyl(self, Vector3(x, 1.95, 2.6), 0.04, 2.5, metal)
	for i in 6:
		var p := Vector3(-6.0 + i * 2.2, 0.99, 2.6)
		var pr: Array = Ch.data(3)["products"][i]
		B.box(self, p, Vector3(1.3, 0.03, 0.66), metal, false)
		var vis := Node3D.new()
		vis.position = p
		add_child(vis)
		shelf_visuals.append(vis)
		B.text3d(self, p + Vector3(0, -0.3, 0.37), G.t(pr[0], pr[1]), 38, Color(1.0, 0.95, 0.8))
		var idx := i
		Interact.make(self, p + Vector3(0, 0.12, -0.2), Vector3(1.4, 0.45, 0.55),
			func(_p: Node) -> String: return game.shelf_prompt(idx), func(_p: Node) -> void: game.restock(idx))
	_register(Vector3(7.5, 0.99, 2.6), PI)
	_computer(Vector3(-7.0, 0.99, 2.55))
	_phone(Vector3(6.8, 1.14, 2.6))
	_planks_pile(Vector3(-11.8, 0, 0.6))
	# Bänke und Tische
	for p in [Vector3(-9.0, 0, 6.0), Vector3(-9.0, 0, 8.4), Vector3(10.0, 0, 7.0)]:
		_table(p, 2.0, 0.9)
		obstacles.append(Rect2(p.x - 1.0, p.z - 0.45, 2.0, 0.9))
		for s in [-0.75, 0.75]:
			B.box(self, p + Vector3(0, 0.45, s), Vector3(2.0, 0.07, 0.3), wood, false)
	# Getränkeautomat, Pflanzen, Plakate
	_solid(Vector3(12.5, 1.0, 7.6), Vector3(0.8, 2.0, 1.0), B.mat(Color(0.7, 0.08, 0.08), 0.35, 0.0, 0.0, 0.2))
	B.box(self, Vector3(12.08, 1.2, 7.6), Vector3(0.02, 1.2, 0.7), B.mat(Color(0.7, 0.85, 1.0), 0.1, 0.6), false)
	for x in [-12.3, 12.3]:
		_solid(Vector3(x, 0.3, 9.3), Vector3(0.5, 0.6, 0.5), B.mat(Color(0.5, 0.22, 0.12), 0.8))
		for i in 7:
			B.ball(self, Vector3(x + rng.randf_range(-0.2, 0.2), 0.8 + i * 0.12, 9.3 + rng.randf_range(-0.2, 0.2)), 0.2, B.mat(Color(0.06, 0.2, 0.07), 0.8))
	for i in 5:
		_poster(Vector3(-12.96, 1.8, 2.0 + i * 1.6), PI * 0.5, ["schulfest", "ag", "helm", "vermisst", "chor"][i], [G.t("SCHULFEST", "SCHOOL FETE"), "AG", G.t("HELM!", "HELMET!"), G.t("VERMISST", "MISSING"), G.t("CHOR", "CHOIR")][i])
	# Schüler zum Quatschen am Morgen
	var kids := [["Mia", Vector3(-9.0, 0, 5.0), 0.3], ["Ben", Vector3(-7.6, 0, 6.3), -1.6], ["Ayla", Vector3(9.6, 0, 5.8), 0.6], ["Jonas", Vector3(11.2, 0, 8.0), -2.4]]
	var talk := [G.t("Guten Morgen! Gibt es heute Brezeln?", "Morning! Any pretzels today?"), G.t("Haben Sie die Hausaufgaben schon korrigiert?", "Did you mark our homework yet?"),
		G.t("Nachts brennt in der 7a Licht. Ehrlich.", "There's a light in 7a at night. Honestly."), G.t("Herr Brandt zählt jeden Abend die Kasse.", "Mr Brandt counts the money every evening."),
		G.t("Der Hausmeister war früher nett.", "The caretaker used to be nice.")]
	for i in kids.size():
		var k: Array = kids[i]
		var f := _npc(k[1], k[2], k[0], {"jacket": (i * 3 + 1) % 7, "pants": i % 4, "skin": (i + 1) % 4, "hair": (i * 2) % 5, "hat": [0, 3, 0, 1][i], "glasses": i == 2, "body": 1 if i % 2 == 0 else 0, "variant": "kf" if i % 2 == 0 else "km"}, talk, "k3_schueler1" if i % 2 == 0 else "k3_schueler2")

## Anbau rechts: die Turnhalle.
func _gym() -> void:
	for x in [15.5, 19.5]:
		_tube(Vector3(x, H - 0.02, 5.0), 0.9, 7.5, false, Color(1.0, 0.95, 0.85))
	_sign(Vector3(12.86, 2.9, 5.0), -PI * 0.5, G.t("TURNHALLE", "GYM"), Color(0.6, 1.0, 0.6))
	var line := B.mat(Color(0.85, 0.85, 0.82), 0.5)
	for z in [2.0, 8.0]:
		B.box(self, Vector3(17.5, 0.006, z), Vector3(7.6, 0.006, 0.07), line, false)
	for x in [13.7, 17.5, 21.3]:
		B.box(self, Vector3(x, 0.006, 5.0), Vector3(0.07, 0.006, 6.0), line, false)
	# Basketballkorb
	B.box(self, Vector3(21.9, 2.75, 7.6), Vector3(0.05, 0.7, 1.0), B.mat(Color(0.85, 0.85, 0.85), 0.4), false)
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.2
	hoop.outer_radius = 0.24
	B.mesh(self, hoop, Vector3(21.6, 2.5, 7.6), B.mat(Color(0.9, 0.35, 0.05), 0.4))
	# Matten, Kasten, Bälle, Seile
	for k in 3:
		B.box(self, Vector3(20.8, 0.08 + k * 0.15, 2.0), Vector3(1.8, 0.14, 1.2), Tex.mat("fabric", Color(0.1, 0.2, 0.55), 2.0), false)
	obstacles.append(Rect2(19.9, 1.4, 1.8, 1.2))
	B.body(self, Vector3(20.8, 0.3, 2.0), Vector3(1.8, 0.6, 1.2))
	for k in 4:
		_solid(Vector3(15.6, 0.14 + k * 0.26, 7.6), Vector3(1.4 - k * 0.1, 0.25, 0.6), wood)
	for i in 6:
		B.ball(self, Vector3(rng.randf_range(14.0, 20.0), 0.14, rng.randf_range(2.0, 8.4)), 0.14, B.mat(Color(0.8, 0.35, 0.08), 0.6, 0.0, 0.6))
	for x in [18.6, 19.6]:
		B.cyl(self, Vector3(x, 2.0, 1.6), 0.025, 2.4, B.mat(Color(0.6, 0.5, 0.3), 1.0))
	_corpse(Vector3(20.6, 0, 8.3), PI * 0.5)

## Vier Geheimnisse (das Geld zählt das Spiel selbst).
func _secrets3() -> void:
	var night := func() -> bool: return game.is_night
	_secret_spot("k3_tafel", 10, Vector3(-11.95, 1.6, -6.5), Vector3(0.35, 1.2, 3.0), ["E: An die Tafel schreiben", "E: Write on the blackboard"], ["Ich darf nicht wegsehen.", "I must not look away."])
	var brass := B.mat(Color(0.75, 0.55, 0.2), 0.3, 0.0, 0.0, 0.9)
	B.box(self, Vector3(2.5, 1.1, -2.8), Vector3(0.6, 0.05, 0.3), wood, false)
	B.cyl(self, Vector3(2.5, 1.22, -2.8), 0.11, 0.18, brass, 0.03)
	B.cyl(self, Vector3(2.5, 1.37, -2.8), 0.02, 0.14, dark)
	_secret_spot("k3_glocke", 5, Vector3(2.5, 1.3, -2.7), Vector3(0.6, 0.45, 0.4), ["E: Glocke läuten", "E: Ring the bell"], ["Es schallt durch den ganzen Flur.", "It echoes down the whole corridor."],
		func() -> bool:
			Audio.play_at_local("bell", game, Vector3(2.5, 1.4, -2.7), 2.0, 0.8)
			return true)
	B.box(self, Vector3(8.4, 0.87, -7.2), Vector3(0.34, 0.05, 0.44), B.mat(Color(0.55, 0.12, 0.08), 0.7), false)
	_secret_spot("k3_akte", 3, Vector3(8.4, 0.95, -7.15), Vector3(0.5, 0.3, 0.55), ["E: Akte lesen", "E: Read the file"], ["Die Unterschrift kommt dir bekannt vor.", "That signature looks familiar."], night)
	# Schlüssel in der 7b
	var key := Node3D.new()
	key.position = Vector3(3.1, 0.82, -8.8)
	key.set_meta("skey", true)
	add_child(key)
	B.cyl(key, Vector3(0, 0.01, 0), 0.05, 0.015, brass)
	B.box(key, Vector3(0.1, 0.01, 0), Vector3(0.14, 0.015, 0.025), brass, false)
	Interact.make(self, Vector3(3.1, 0.9, -8.75), Vector3(0.5, 0.3, 0.45),
		func(_p: Node) -> String: return "" if G.state.get("skey", false) else G.t("E: Kleinen Schlüssel nehmen", "E: Take the small key"),
		func(p: Node) -> void: game.act("skey", 0, p))
	# Spind 13
	B.text3d(self, Vector3(-3.78, 1.55, -0.49), "13", 80, Color(0.95, 0.85, 0.5), PI)
	Interact.make(self, Vector3(-3.78, 1.0, -0.6), Vector3(0.85, 1.6, 0.25),
		func(_p: Node) -> String: return "" if game.secret_count("k3_spind") > 0 else (G.t("E: Spind 13 aufschließen", "E: Unlock locker 13") if G.state.get("skey", false) else G.t("Spind 13. Abgeschlossen.", "Locker 13. Locked.")),
		func(_p: Node) -> void:
			if G.state.get("skey", false):
				game.secret_step("k3_spind"))

func act(what: String, arg: int, p: Node3D) -> void:
	if what == "skey":
		if not G.state.get("skey", false):
			G.state["skey"] = true
			Audio.play("click")
			game.hud.say(G.t("Ein Schlüssel mit einer 13.", "A key marked 13."), 2.5)
			on_state()
		return
	super(what, arg, p)

func on_state() -> void:
	super()
	for n in get_children():
		if n.has_meta("skey"):
			n.visible = not G.state.get("skey", false)

func _corridor() -> void:
	var warm := Color(1.0, 0.88, 0.7)
	for x in [-7.0, 6.0]:
		_tube(Vector3(x, H - 0.02, -1.5), 0.7, 7.0, false, warm)
	for i in 26:
		var x := -12.6 + i * 0.98
		if absf(x + 9.0) < 1.4 or absf(x) < 1.4 or absf(x - 9.0) < 1.4 or x > 11.8:
			continue
		var c := Color(0.16, 0.3, 0.42) if i % 2 == 0 else Color(0.2, 0.34, 0.46)
		B.box(self, Vector3(x, 0.95, -0.3), Vector3(0.9, 1.9, 0.35), Tex.mat("metal", c, 1.0, 0.6, 0.4, 0.5))
		B.box(self, Vector3(x + 0.28, 1.0, -0.49), Vector3(0.05, 0.14, 0.02), metal, false)
	obstacles.append(Rect2(-13.0, -0.5, 26.0, 0.45).intersection(Rect2(-7.6, -0.5, 6.2, 0.45)))
	obstacles.append(Rect2(1.4, -0.5, 6.2, 0.45))
	_cabinet(Vector3(-4.5, 0, -2.55), 0.0)
	_cabinet(Vector3(4.5, 0, -2.55), 0.0)
	obstacles.append(Rect2(-5.0, -2.9, 1.0, 0.8))
	obstacles.append(Rect2(4.0, -2.9, 1.0, 0.8))
	_fuse_box(Vector3(-12.85, 1.5, -1.5), PI * 0.5)
	_stain(Vector3(-11.0, 0, -1.6), 0.2)

func _classroom(cx: float, name_: String) -> void:
	_tube(Vector3(cx, H - 0.02, -6.5), 0.85, 7.5, false, Color(1.0, 0.92, 0.78))
	var top := Tex.mat("planks", Color(0.95, 0.75, 0.5), 1.4, 0.55)
	for i in 3:
		for j in 2:
			var p := Vector3(cx - 2.4 + i * 2.4, 0, -6.6 + j * 1.8)
			_table(p, 1.1, 0.6)
			obstacles.append(Rect2(p.x - 0.55, p.z - 0.3, 1.1, 0.6))
			_chair(p + Vector3(0, 0, 0.6), PI, (i * 2 + j + int(cx)) % 5 == 0)
	_solid(Vector3(cx + 2.6, 0.4, -8.9), Vector3(1.4, 0.8, 0.6), top)
	B.box(self, Vector3(cx - 3.6, 1.6, -6.5), Vector3(0.06, 1.3, 3.4), B.mat(Color(0.04, 0.16, 0.1), 0.65), false)
	var words := G.t("WER FEHLT HEUTE?", "WHO IS MISSING TODAY?") if name_ == "7a" else G.t("ICH DARF NICHT WEGSEHEN\nICH DARF NICHT WEGSEHEN", "I MUST NOT LOOK AWAY\nI MUST NOT LOOK AWAY")
	B.text3d(self, Vector3(cx - 3.55, 1.7, -6.5), words, 50, Color(0.85, 0.88, 0.82), PI * 0.5)
	_sign(Vector3(cx, 2.75, -2.86), 0.0, G.t("KLASSE ", "CLASS ") + name_, Color(1.0, 0.82, 0.3))

func _principal() -> void:
	_tube(Vector3(9.0, H - 0.02, -6.5), 0.85, 7.5, true, Color(1.0, 0.85, 0.65))
	B.box(self, Vector3(9.0, 0.008, -6.5), Vector3(4.5, 0.015, 3.6), Tex.mat("fabric", Color(0.4, 0.08, 0.08), 1.5), false)
	_solid(Vector3(9.0, 0.42, -7.4), Vector3(2.4, 0.84, 1.0), dark)
	tv_light = B.light(self, Vector3(9.8, 1.2, -7.4), Color(0.9, 0.75, 0.4), 0.5, 3.0)
	B.ball(self, Vector3(9.8, 1.05, -7.4), 0.12, B.mat(Color(0.95, 0.8, 0.4), 0.5, 1.5))
	for y in [0.4, 1.2, 2.0]:
		_solid(Vector3(12.6, y, -7.0), Vector3(0.5, 0.06, 3.0), wood)
		_rows(Vector3(12.6, y + 0.2, -8.3), 18, Vector3(0, 0, 0.15), Vector3(0.28, 0.32, 0.09), 0.05)
	for i in 4:
		_picture(Vector3(5.12, 1.9, -8.5 + i * 1.2), PI * 0.5)
	_npc(Vector3(9.0, 0, -8.4), 0.0, G.t("Schulleiter Brandt", "Principal Brandt"), {"jacket": 4, "pants": 1, "skin": 0, "hair": 4, "hat": 0, "glasses": true, "variant": "om"},
		[G.t("Dreitausend Euro. Nicht weniger.", "Three thousand euros. Not a cent less."), G.t("Die Nachtaufsicht wird gesondert vergütet.", "Night supervision is paid extra."),
		G.t("Den Hausmeister erwähnen wir nicht mehr.", "We do not mention the caretaker any more.")], "k3_intro2")
	_sign(Vector3(9.0, 2.75, -2.86), 0.0, G.t("REKTORAT", "PRINCIPAL"), Color(1.0, 0.45, 0.3))

func draw_stock(v: Node3D, i: int, n: int) -> void:
	var col: Color = Ch.data(3)["products"][i][9]
	for k in n:
		var p := Vector3(-0.52 + (k % 6) * 0.208, 0.02, -0.22 + (k / 6) * 0.15)
		match i:
			0:
				B.ball(v, p + Vector3(0, 0.055, 0), 0.058, B.mat(col if k % 3 else Color(0.75, 0.1, 0.05), 0.25))
				B.cyl(v, p + Vector3(0, 0.12, 0), 0.006, 0.035, dark)
			1:
				var t := TorusMesh.new()
				t.inner_radius = 0.028
				t.outer_radius = 0.07
				B.mesh(v, t, p + Vector3(0, 0.025, 0), Tex.skinned("skin", col, 5.0, 0.5))
			2:
				B.box(v, p + Vector3(0, 0.025, 0), Vector3(0.17, 0.042, 0.07), B.mat(col, 0.35, 0.0, 0.0, 0.3), false)
			3, 4:
				B.box(v, p + Vector3(0, 0.09, 0), Vector3(0.09, 0.18, 0.065), B.mat(col, 0.5), false)
				B.cyl(v, p + Vector3(0.02, 0.21, 0), 0.006, 0.07, B.mat(Color.WHITE))
			5:
				B.ball(v, p + Vector3(0, 0.04, 0), 0.075, Tex.skinned("skin", col, 5.0, 0.55)).scale = Vector3(1.0, 0.6, 0.85)

func intro_shots() -> Array:
	return [
		{"from": Vector3(-12, 5.0, 24), "to": Vector3(-4, 3.0, 19), "look": Vector3(0, 2.5, 10), "voice": "k3_intro1"},
		{"from": Vector3(8.0, 1.8, -4.0), "to": Vector3(8.7, 1.7, -5.4), "look": Vector3(9.0, 1.55, -8.4), "voice": "k3_intro2"},
		{"from": Vector3(3.0, 2.6, 8.5), "to": Vector3(-5.0, 1.8, 7.0), "look": Vector3(-8.6, 1.1, 5.4), "voice": "k3_schueler1", "sound": "bell"},
	]
