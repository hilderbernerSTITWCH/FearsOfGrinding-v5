extends "res://scripts/level_big.gd"
## Kapitel 2: Supermarkt am Ortsrand. Verkaufsraum vorn, Lager, Kühlraum und Büro hinten.

func _make() -> void:
	half = Vector2(13.0, 10.0)
	rooms = [[0.0, Rect2(-13, -3, 26, 13), "Verkaufsraum", "Sales floor"], [0.0, Rect2(-13, -10, 9, 7), "Lager", "Storage"],
		[0.0, Rect2(-4, -10, 9, 7), "Kühlraum", "Cold room"], [0.0, Rect2(5, -10, 8, 7), "Büro", "Office"], [0.0, Rect2(-21, -3, 8, 10), "Getränkemarkt", "Drinks market"]]
	map_half = Vector2(17.2, 10.0)
	map_mid = Vector2(-4.0, 0.0)
	opening_names = {"front": ["Eingang", "entrance"], "winL": ["Schaufenster links", "left window"], "winR": ["Schaufenster rechts", "right window"],
		"back": ["Hintertür", "back door"], "vent": ["Bürofenster", "office window"], "side": ["Seitenfenster rechts", "right side window"], "side2": ["Seitenfenster links", "left side window"]}
	var spots: Array = []
	for i in 6:
		spots.append(Vector3(-10.0 + i * 4.0, 0, 2.4))
	pt = {"player": [Vector3(6.5, 0.05, 7.5), Vector3(5.0, 0.05, 7.5)], "yaw": 0.0, "dog": Vector3(9.5, 0, 7.5),
		"queue": Vector3(6.6, 0, 5.3), "qstep": Vector3(-0.7, 0, 0), "lane": 4.4, "spots": spots,
		"in": PackedVector3Array([Vector3(0, 0, 10.8), Vector3(0, 0, 9.0), Vector3(0, 0, 4.4)]),
		"out": PackedVector3Array([Vector3(0, 0, 4.4), Vector3(0, 0, 9.0), Vector3(0, 0, 10.8)]),
		"windows": [Vector3(-6, 0, 10.55), Vector3(6, 0, 10.55)], "above": 4.0, "static": Vector3(10.5, 1.0, -9.0), "inside": Vector3(0.4, 0, -7.6)}
	var tiles := Tex.mat("tiles", Color(0.82, 0.84, 0.82), 0.5, 0.35)
	var plaster := Tex.mat("plaster", Color(0.8, 0.82, 0.78), 0.4, 0.95)
	_box_shell(tiles, plaster, Tex.mat("plaster", Color(0.45, 0.46, 0.48), 0.5),
		[[-6.0, 3.0, 0.7, 2.6], [0.0, 2.0, 0.0, 2.4], [6.0, 3.0, 0.7, 2.6]], [[-8.5, 1.3, 0.0, 2.3], [9.0, 1.8, 0.9, 2.3]], [[5.4, 2.2, 0.0, 2.6]], [[3.0, 1.8, 0.9, 2.3]])
	_wall(true, -3.0, -13.0, 13.0, 0.0, H, [[-8.5, 1.8, 0.0, 2.4], [0.5, 1.8, 0.0, 2.4], [9.0, 1.6, 0.0, 2.4]], plaster)
	_wall(false, -4.0, -10.0, -3.1, 0.0, H, [], plaster)
	_wall(false, 5.0, -10.0, -3.1, 0.0, H, [], plaster)
	_openings([["front", Vector3(0, 0, 10.1), Vector3(0, 0, 1), 2.0, true], ["winL", Vector3(-6, 0, 10.1), Vector3(0, 0, 1), 3.0, false],
		["winR", Vector3(6, 0, 10.1), Vector3(0, 0, 1), 3.0, false], ["back", Vector3(-8.5, 0, -10.1), Vector3(0, 0, -1), 1.3, true],
		["vent", Vector3(9, 0, -10.1), Vector3(0, 0, -1), 1.8, false], ["side", Vector3(13.1, 0, 3), Vector3(1, 0, 0), 1.8, false],
		["side2", Vector3(-21.1, 0, 2), Vector3(-1, 0, 0), 1.8, false]])
	_annex(-1.0, -21.0, -3.0, 7.0, tiles, plaster, plaster, [], [], [[2.0, 1.8, 0.9, 2.3]])
	_drinks()
	_secrets2()
	_sales_floor()
	_storage()
	_cold_room()
	_office()
	_yard()
	var neon := B.text3d(self, Vector3(0, 3.9, half.y + 0.3), G.t("NAH & FRISCH · SUPERMARKT", "FRESH · SUPERMARKET"), 140, Color(0.3, 1.0, 0.5))
	neon.shaded = false
	B.box(self, Vector3(0, 3.9, half.y + 0.24), Vector3(10.0, 0.8, 0.05), B.mat(Color(0.02, 0.05, 0.03)), false)
	B.light(self, Vector3(0, 3.6, half.y + 1.2), Color(0.3, 1.0, 0.5), 1.2, 7.0)
	_grid()

func _sales_floor() -> void:
	for x in [-8.0, 0.0, 8.0]:
		_tube(Vector3(x, H - 0.02, 0.6), 1.3, 8.5, x == 0.0)
		_tube(Vector3(x, H - 0.02, 6.6), 1.3, 8.5, x == 8.0)
	var white := Tex.mat("metal", Color(0.85, 0.86, 0.88), 1.0, 0.6, 0.3, 0.3)
	# Sechs Verkaufsregale
	for i in 6:
		var p := Vector3(-10.0 + i * 4.0, 0, 1.2)
		var pr: Array = Ch.data(2)["products"][i]
		_solid(p + Vector3(0, 1.0, -0.3), Vector3(2.4, 2.0, 0.08), white)
		_solid(p + Vector3(0, 0.1, 0), Vector3(2.4, 0.2, 0.65), dark)
		for h in [0.55, 1.05, 1.55]:
			B.box(self, p + Vector3(0, h, 0), Vector3(2.4, 0.04, 0.6), white, false)
		for sx in [-1.22, 1.22]:
			_solid(p + Vector3(sx, 1.0, 0), Vector3(0.06, 2.0, 0.65), white)
		var vis := Node3D.new()
		vis.position = p
		add_child(vis)
		shelf_visuals.append(vis)
		_sign(p + Vector3(0, 2.25, 0), 0.0, G.t(pr[0], pr[1]).to_upper(), Color(1.0, 0.9, 0.4))
		var idx := i
		Interact.make(self, p + Vector3(0, 0.95, 0.35), Vector3(2.3, 1.7, 0.2),
			func(_p: Node) -> String: return game.shelf_prompt(idx), func(_p: Node) -> void: game.restock(idx))
	# Kassentheke mit Laufband
	_solid(Vector3(6.6, 0.45, 6.3), Vector3(3.4, 0.9, 0.8), white)
	B.box(self, Vector3(5.9, 0.93, 6.3), Vector3(1.8, 0.05, 0.6), B.mat(Color(0.04, 0.04, 0.045), 0.7), false)
	_register(Vector3(7.3, 0.9, 6.3), 0.0)
	_computer(Vector3(8.0, 0.9, 6.3))
	_phone(Vector3(5.0, 1.05, 6.4))
	_sign(Vector3(6.6, 2.7, 6.3), 0.0, G.t("KASSE", "CHECKOUT"), Color(0.5, 0.9, 1.0))
	# Kühltheke an der Rückwand und Getränkekisten
	var glow := B.mat(Color(0.55, 0.75, 1.0, 0.25), 0.05, 0.3)
	for x in [-11.3, -5.6, 3.5, 6.2]:
		_solid(Vector3(x, 1.0, -2.55), Vector3(2.0, 2.0, 0.6), white)
		B.box(self, Vector3(x, 1.1, -2.22), Vector3(1.8, 1.6, 0.04), glow, false)
		for i in 15:
			B.cyl(self, Vector3(x - 0.7 + (i % 5) * 0.35, 0.55 + (i / 5) * 0.45, -2.3), 0.07, 0.28, B.mat(Color.from_hsv(rng.randf(), 0.6, 0.7), 0.25))
	for p in [Vector3(-12.3, 0, 8.6), Vector3(-11.4, 0, 8.6), Vector3(-12.3, 0, 7.7), Vector3(12.3, 0, 8.8)]:
		_solid(p + Vector3(0, 0.3, 0), Vector3(0.75, 0.6, 0.75), Tex.mat("fabric", Color(0.75, 0.2, 0.15), 3.0))
	# Einkaufswagen
	for i in 4:
		var c := Vector3(-8.0 + i * 0.55, 0, 8.9)
		B.box(self, c + Vector3(0, 0.7, 0), Vector3(0.45, 0.35, 0.8), B.mat(Color(0.6, 0.62, 0.66, 0.35), 0.3, 0.0, 0.0, 0.8), false)
		B.box(self, c + Vector3(0, 1.0, 0.45), Vector3(0.5, 0.05, 0.05), B.mat(Color(0.8, 0.1, 0.1), 0.4), false)
		for sx in [-0.18, 0.18]:
			B.box(self, c + Vector3(sx, 0.28, 0), Vector3(0.04, 0.5, 0.6), metal, false)
	obstacles.append(Rect2(-8.3, 8.45, 2.2, 0.95))
	_cabinet(Vector3(-12.5, 0, -1.0), PI * 0.5)
	obstacles.append(Rect2(-12.9, -1.5, 0.8, 1.0))
	_cabinet(Vector3(12.5, 0, -1.0), -PI * 0.5)
	obstacles.append(Rect2(12.1, -1.5, 0.8, 1.0))
	_stain(Vector3(-3.0, 0, -1.2), 0.3)
	for i in 6:
		_poster(Vector3(-12.96, 2.0, [-2.4, 0.2, 1.7, 3.2, 7.5, 8.9][i]), PI * 0.5, "angebot%d" % (i % 4), G.t("ANGEBOT", "SPECIAL"))
	# Personal
	_npc(Vector3(9.8, 0, 6.0), -0.7, G.t("Frau Yilmaz", "Mrs Yilmaz"), {"jacket": 2, "pants": 1, "skin": 1, "hair": 0, "hat": 0, "glasses": true, "body": 1},
		[G.t("Fülle die Regale auf, bevor sie leer sind.", "Restock before the shelves run empty."), G.t("Um Ladenschluss bist du allein. Meistens.", "After closing you are alone. Mostly."),
		G.t("Preise kannst du am PC ändern.", "You can change prices at the PC.")], "k2_intro3")
	_npc(Vector3(-3.0, 0, 8.6), 2.6, "Kurt", {"jacket": 4, "pants": 1, "skin": 0, "hair": 4, "hat": 1, "glasses": false, "variant": "om"},
		[G.t("Die Bretter liegen im Lager.", "The planks are in the storage room."), G.t("Die große Frau? Schau sie an, dann bleibt sie stehen.", "The tall woman? Look at her and she stops."),
		G.t("Das Krabbelding ist schnell, aber weich.", "The crawling thing is fast, but soft.")], "k2_sec2")

## Anbau links: der Getränkemarkt.
func _drinks() -> void:
	for x in [-18.8, -15.4]:
		_tube(Vector3(x, H - 0.02, 2.0), 0.8, 7.5, false)
	_sign(Vector3(-12.86, 2.85, 5.4), PI * 0.5, G.t("GETRÄNKEMARKT", "DRINKS MARKET"), Color(0.4, 0.8, 1.0))
	for x in [-19.6, -17.6, -15.4]:
		for z in [-2.4, -1.6]:
			for k in 3:
				var col := Color.from_hsv(rng.randf(), 0.75, 0.55)
				B.box(self, Vector3(x, 0.17 + k * 0.33, z), Vector3(0.75, 0.31, 0.6), Tex.mat("fabric", col, 3.0), false)
		obstacles.append(Rect2(x - 0.4, -2.75, 0.8, 1.5))
		B.body(self, Vector3(x, 0.5, -2.0), Vector3(0.8, 1.0, 1.5))
	for z in [4.6, 6.2]:
		_solid(Vector3(-20.5, 1.05, z), Vector3(0.8, 2.1, 1.1), B.mat(Color(0.08, 0.22, 0.55), 0.35, 0.0, 0.0, 0.2))
		B.box(self, Vector3(-20.08, 1.25, z), Vector3(0.02, 1.2, 0.8), B.mat(Color(0.7, 0.9, 1.0), 0.1, 0.8), false)
	for x in [-18.0, -15.8]:
		_solid(Vector3(x, 0.45, 1.7), Vector3(1.3, 0.9, 0.9), Tex.mat("planks", Color(0.75, 0.55, 0.3), 1.0))
		for i in 12:
			B.cyl(self, Vector3(x - 0.45 + (i % 4) * 0.3, 1.04, 1.45 + (i / 4) * 0.25), 0.055, 0.28, B.mat(Color.from_hsv(rng.randf(), 0.5, 0.6), 0.1))
	_stain(Vector3(-17.0, 0, 4.6), 0.3)
	_web(Vector3(-20.9, 3.0, -2.9), PI * 0.5)

## Drei der Geheimnisse (Schrank und Umsatz regelt das Spiel selbst).
func _secrets2() -> void:
	var night := func() -> bool: return game.is_night
	_secret_spot("k2_kuehl", 3, Vector3(0.5, 1.05, -9.1), Vector3(2.0, 0.5, 0.75), ["E: Die Truhe öffnen", "E: Open the chest"], ["Sie klemmt. Innen raschelt Stoff.", "It sticks. Cloth rustles inside."], night)
	B.cyl(self, Vector3(6.2, 1.02, 6.55), 0.012, 0.22, metal)
	B.ball(self, Vector3(6.2, 1.16, 6.55), 0.05, dark)
	_secret_spot("k2_durchsage", 3, Vector3(6.2, 1.15, 6.55), Vector3(0.35, 0.45, 0.4), ["E: Ins Mikrofon sprechen", "E: Speak into the microphone"], ["Es knackt. Irgendetwas hört zu.", "It crackles. Something is listening."], night)
	_secret_spot("k2_monitor", 4, Vector3(10.5, 1.15, -8.52), Vector3(3.0, 0.6, 0.25), ["E: Monitore prüfen", "E: Check the monitors"], ["Eine Person zu viel.", "One person too many."])

func _storage() -> void:
	_tube(Vector3(-8.5, H - 0.02, -6.5), 0.8, 7.0)
	for z in [-8.6, -6.0]:
		for h in [0.3, 1.1, 1.9]:
			_solid(Vector3(-12.4, h, z), Vector3(0.8, 0.06, 2.0), metal)
			for k in 3:
				B.box(self, Vector3(-12.4, h + 0.25, z - 0.65 + k * 0.65), Vector3(0.6, 0.42, 0.55), Tex.mat("fabric", Color(0.75, 0.55, 0.3), 2.0), false)
	for p in [Vector3(-5.0, 0, -9.2), Vector3(-5.0, 0, -8.3), Vector3(-6.0, 0, -9.2)]:
		_solid(p + Vector3(0, 0.4, 0), Vector3(0.8, 0.8, 0.8), Tex.mat("planks", Color(0.8, 0.6, 0.35), 1.2))
	_planks_pile(Vector3(-6.5, 0, -4.0))
	_fuse_box(Vector3(-12.85, 1.5, -4.0), PI * 0.5)
	_sign(Vector3(-8.5, 2.75, -2.86), 0.0, G.t("LAGER", "STORAGE"), Color(1.0, 0.82, 0.3))

func _cold_room() -> void:
	_tube(Vector3(0.5, H - 0.02, -6.5), 0.7, 7.0, true, Color(0.55, 0.75, 1.0))
	var frost := Tex.mat("metal", Color(0.7, 0.8, 0.9), 0.8, 0.35, 0.5, 0.6)
	B.box(self, Vector3(0.5, 0.006, -6.5), Vector3(8.8, 0.012, 6.8), frost, false)
	for x in [-2.6, 3.6]:
		B.cyl(self, Vector3(x, H - 0.1, -6.5), 0.03, 6.4, metal).rotation.x = PI * 0.5
		for i in 5:
			var p := Vector3(x, 0, -8.8 + i * 1.15)
			B.cyl(self, p + Vector3(0, 2.75, 0), 0.015, 0.7, metal)
			var meat := B.capsule(self, p + Vector3(0, 1.85, 0), 0.24, 1.25, Tex.skinned("skin", Color(0.6, 0.18, 0.16), 2.0, 0.45, 2.0))
			meat.scale = Vector3(0.9, 1.0, 0.65)
	_solid(Vector3(0.5, 0.45, -9.4), Vector3(2.2, 0.9, 0.8), metal)
	_stain(Vector3(1.0, 0, -7.0), 0.45)
	B.text3d(self, Vector3(0.5, 2.3, -9.95), G.t("NICHT ÖFFNEN", "DO NOT OPEN"), 90, Color(0.5, 0.0, 0.0))
	_sign(Vector3(0.5, 2.75, -2.86), 0.0, G.t("KÜHLRAUM", "COLD ROOM"), Color(0.55, 0.8, 1.0))

func _office() -> void:
	_tube(Vector3(9.0, H - 0.02, -6.5), 0.8, 7.0)
	_solid(Vector3(10.8, 0.4, -8.6), Vector3(2.2, 0.8, 0.9), wood)
	for i in 4:
		var x := 9.4 + i * 0.75
		B.box(self, Vector3(x, 1.15, -8.8), Vector3(0.65, 0.5, 0.4), B.mat(Color(0.04, 0.04, 0.05), 0.4), false)
		B.box(self, Vector3(x, 1.16, -8.59), Vector3(0.52, 0.38, 0.01), B.mat(Color(0.3, 0.45, 0.4), 0.2, 0.8), false)
	tv_light = B.light(self, Vector3(10.5, 1.3, -8.0), Color(0.5, 0.8, 0.65), 0.5, 3.5)
	_chair(Vector3(10.5, 0, -7.6), PI, true)
	_cabinet(Vector3(12.4, 0, -4.6), -PI * 0.5)
	obstacles.append(Rect2(12.0, -5.1, 0.9, 1.0))
	_sign(Vector3(9.0, 2.75, -2.86), 0.0, G.t("BÜRO", "OFFICE"), Color(1.0, 0.82, 0.3))

func draw_stock(v: Node3D, i: int, n: int) -> void:
	var col: Color = Ch.data(2)["products"][i][9]
	for k in n:
		var p := Vector3(-0.98 + (k % 8) * 0.28, 0.57 + (k / 8) * 0.5, 0.05)
		match i:
			0:
				B.box(v, p + Vector3(0, 0.14, 0), Vector3(0.16, 0.28, 0.16), B.mat(col, 0.5), false)
				B.box(v, p + Vector3(0, 0.14, 0.082), Vector3(0.16, 0.08, 0.005), B.mat(Color(0.15, 0.35, 0.75), 0.5), false)
			1, 2:
				B.cyl(v, p + Vector3(0, 0.13, 0), 0.072, 0.26, B.mat(col, 0.1, 0.05))
				B.cyl(v, p + Vector3(0, 0.3, 0), 0.028, 0.09, B.mat(col, 0.1, 0.05))
				B.cyl(v, p + Vector3(0, 0.36, 0), 0.032, 0.035, B.mat(Color(0.9, 0.9, 0.9) if i == 1 else Color(0.8, 0.05, 0.05), 0.4))
			3:
				B.capsule(v, p + Vector3(0, 0.09, 0), 0.085, 0.24, Tex.skinned("skin", col, 3.0)).rotation.x = PI * 0.5
			4:
				B.ball(v, p + Vector3(0, 0.15, 0), 0.12, B.mat(col, 0.25, 0.0, 0.0, 0.3)).scale = Vector3(0.95, 1.3, 0.55)
			5:
				for s in 3:
					B.box(v, p + Vector3(0, 0.025 + s * 0.05, 0.05), Vector3(0.2, 0.042, 0.11), B.mat(col, 0.35, 0.0, 0.0, 0.25), false)

func intro_shots() -> Array:
	return [
		{"from": Vector3(-12, 5.0, 24), "to": Vector3(-4, 3.0, 19), "look": Vector3(0, 2.5, 10), "voice": "k2_intro1"},
		{"from": Vector3(6.5, 1.75, 7.8), "to": Vector3(7.6, 1.7, 7.2), "look": Vector3(9.8, 1.55, 6.0), "voice": "k2_intro2"},
		{"from": Vector3(-6.0, 2.4, 5.5), "to": Vector3(0.5, 1.8, -0.5), "look": Vector3(0.5, 1.4, -6), "voice": "k2_intro3", "sound": "creak"},
	]
