extends "res://scripts/level_big.gd"
## Kapitel 4: Du bist in deinem eigenen Hotel eingesperrt und musst raus.
## Nacht 1: aus Zimmer 7 bis zur Rezeption. Nacht 2: der Safe. Nacht 3: die Vordertür.

const ROOM_X := [-10.5, -3.5, 3.5, 10.5]   # Mitte der Zimmer 7, 8, 9, 13
const NAMES := {"key": ["Zimmerschlüssel", "room key"], "fuse": ["Sicherung", "fuse"], "card": ["Schlüsselkarte", "key card"],
	"note1": ["Notizzettel", "note"], "note2": ["Notizzettel", "note"], "note3": ["Notizzettel", "note"], "bar": ["Brecheisen", "crowbar"]}

var doors: Dictionary = {}      # id -> {node, pos, open}
var spots: Array = []           # Durchsuch-Stellen: {room, pos}
var cash: Array = []            # Umschläge: {area, pos, node}
var boards: Array = []          # Bretter vor der Vordertür
var _done := false
var _safe_door: Node3D

func _make() -> void:
	half = Vector2(14.0, 11.0)
	rooms = [[0.0, Rect2(-14, 4, 7, 7), "Zimmer 7", "Room 7"], [0.0, Rect2(-7, 4, 7, 7), "Zimmer 8", "Room 8"],
		[0.0, Rect2(0, 4, 7, 7), "Zimmer 9", "Room 9"], [0.0, Rect2(7, 4, 7, 7), "Zimmer 13", "Room 13"],
		[0.0, Rect2(-14, 0, 28, 4), "Flur", "Corridor"], [0.0, Rect2(-14, -11, 5, 11), "Wäschekammer", "Linen room"],
		[0.0, Rect2(-9, -11, 10, 11), "Empfang", "Reception"], [0.0, Rect2(1, -11, 7, 11), "Küche", "Kitchen"], [0.0, Rect2(8, -11, 6, 11), "Speisesaal", "Dining room"]]
	var starts := [Vector3(-11.5, 0.05, 7.5), Vector3(-4.6, 0.05, 2.0), Vector3(-5.5, 0.05, -3.0)]
	var start: Vector3 = starts[mini(G.night, 3) - 1]
	pt = {"player": [start, start + Vector3(1.0, 0, 0)], "yaw": PI if G.night > 1 else -PI * 0.5, "dog": start + Vector3(-0.9, 0, 0.6),
		"queue": Vector3(-4, 0, -4), "qstep": Vector3(-0.7, 0, 0), "lane": -4.0, "spots": [], "in": PackedVector3Array(), "out": PackedVector3Array(),
		"windows": [], "above": 4.0, "static": Vector3(12.0, 1.0, -9.0), "inside": Vector3(11.0, 0, -5.0)}
	var carpet := Tex.mat("fabric", Color(0.32, 0.07, 0.08), 1.2, 1.0)
	var parquet := Tex.mat("planks", Color(0.6, 0.42, 0.26), 0.6, 0.45)
	var paper := Tex.mat("wallpaper", Color(0.6, 0.66, 0.52), 0.6)
	_box_shell(parquet, paper, Tex.mat("plaster", Color(0.5, 0.47, 0.42), 0.5), [], [[-4.0, 1.8, 0.0, 2.5]], [], [])
	B.box(self, Vector3(0, 0.006, 2.0), Vector3(27.6, 0.012, 2.2), carpet, false)
	_wall(true, 4.0, -14.0, 14.0, 0.0, H, [[-10.5, 1.4, 0.0, 2.3], [-3.5, 1.4, 0.0, 2.3], [3.5, 1.4, 0.0, 2.3], [10.5, 1.4, 0.0, 2.3]], paper)
	for x in [-7.0, 0.0, 7.0]:
		_wall(false, x, 4.1, 11.0, 0.0, H, [], paper)
	_wall(true, 0.0, -14.0, 14.0, 0.0, H, [[-11.5, 1.3, 0.0, 2.3], [-4.0, 1.8, 0.0, 2.5], [4.5, 1.4, 0.0, 2.3], [11.0, 1.4, 0.0, 2.3]], paper)
	_wall(false, -9.0, -11.0, -0.1, 0.0, H, [], paper)
	_wall(false, 1.0, -11.0, -0.1, 0.0, H, [], paper)
	_wall(false, 8.0, -11.0, -0.1, 0.0, H, [[-6.0, 1.4, 0.0, 2.3]], paper)
	_guest_rooms()
	_corridor()
	_linen()
	_reception()
	_kitchen()
	_dining()
	_cash_spots()
	_grid()
	for id: String in doors:
		_block(id, not doors[id]["open"])

# ------------------------------------------------------------ Bausteine

func _door(id: String, pos: Vector3, label: String, open: bool, prompt: Callable, use: Callable) -> void:
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	B.box(n, Vector3(0, 1.15, 0), Vector3(1.4, 2.3, 0.09), dark, false)
	B.ball(n, Vector3(0.45, 1.05, 0.09), 0.05, B.mat(Color(0.8, 0.65, 0.25), 0.25, 0.0, 0.0, 0.9))
	B.text3d(n, Vector3(0, 1.75, 0.055), label, 60, Color(0.85, 0.7, 0.35))
	var body_ := B.body(n, Vector3(0, 1.3, 0), Vector3(1.4, 2.6, 0.14))
	var area := Interact.make(n, Vector3(0, 1.2, 0), Vector3(1.3, 1.8, 0.5), prompt, use)
	doors[id] = {"node": n, "pos": pos, "open": open, "body": body_, "area": area}
	if open:
		_hide_door(id)

func _hide_door(id: String) -> void:
	var d: Dictionary = doors[id]
	d["node"].visible = false
	d["body"].collision_layer = 0
	d["area"].collision_layer = 0

## Wegpunkte in einer Tür sperren oder freigeben.
func _block(id: String, on: bool) -> void:
	var at: Vector3 = doors[id]["pos"]
	for i in graph.get_point_ids():
		var p := graph.get_point_position(i)
		if absf(p.x - at.x) < 0.9 and absf(p.z - at.z) < 0.6:
			graph.set_point_disabled(i, on)

func open_door(id: String) -> void:
	if doors[id]["open"]:
		return
	doors[id]["open"] = true
	_hide_door(id)
	_block(id, false)
	Audio.play_at("creak", game, doors[id]["pos"] + Vector3(0, 1.2, 0), 4.0)

func _spot(room: String, pos: Vector3, size := Vector3(0.6, 0.5, 0.6)) -> void:
	var idx := spots.size()
	spots.append({"room": room, "pos": pos})
	Interact.make(self, pos, size,
		func(_p: Node) -> String: return "" if _searched(idx) else G.t("E: Durchsuchen", "E: Search"),
		func(p: Node) -> void:
			if not _searched(idx):
				game.act("search", idx, p))

func _bed(pos: Vector3) -> void:
	_solid(pos + Vector3(0, 0.25, 0), Vector3(1.4, 0.5, 2.2), dark)
	B.box(self, pos + Vector3(0, 0.56, 0.05), Vector3(1.32, 0.14, 2.05), B.mat(Color(0.62, 0.6, 0.55), 1.0, 0.0, 0.5), false)
	B.box(self, pos + Vector3(0, 0.68, 0.8), Vector3(0.9, 0.12, 0.4), B.mat(Color(0.75, 0.73, 0.68), 1.0), false)
	B.box(self, pos + Vector3(0, 0.75, 1.14), Vector3(1.5, 1.1, 0.1), dark)

func _night_table(pos: Vector3) -> void:
	_solid(pos + Vector3(0, 0.3, 0), Vector3(0.55, 0.6, 0.5), wood)
	B.ball(self, pos + Vector3(0, 0.66, 0.1), 0.04, metal)

# ------------------------------------------------------------ Räume

func _guest_rooms() -> void:
	var numbers := ["7", "8", "9", "13"]
	for i in 4:
		var x: float = ROOM_X[i]
		var room: String = "r" + numbers[i]
		_tube(Vector3(x, H - 0.02, 7.5), 0.6, 6.5, false, Color(1.0, 0.82, 0.6))
		_bed(Vector3(x - 2.4, 0, 9.4))
		_night_table(Vector3(x - 1.2, 0, 10.4))
		_chair(Vector3(x + 1.6, 0, 6.0), 2.4, i % 2 == 0)
		_table(Vector3(x + 2.4, 0, 9.8), 1.0, 0.7)
		obstacles.append(Rect2(x + 1.9, 9.45, 1.0, 0.7))
		B.cyl(self, Vector3(x + 2.4, 0.98, 9.8), 0.1, 0.32, B.mat(Color(0.15, 0.3, 0.4), 0.15), 0.06)
		_cabinet(Vector3(x + 2.9, 0, 6.6), -PI * 0.5)
		obstacles.append(Rect2(x + 2.5, 6.1, 0.9, 1.0))
		# Vergittertes Fenster: draußen nur Nacht.
		B.box(self, Vector3(x, 1.6, 10.98), Vector3(1.6, 1.2, 0.03), B.mat(Color(0.12, 0.2, 0.36), 0.1, 0.8), false)
		for k in 5:
			B.box(self, Vector3(x - 0.64 + k * 0.32, 1.6, 10.9), Vector3(0.035, 1.3, 0.035), metal, false)
		_picture(Vector3(x + (3.48 if i == 3 else 3.38), 1.8, 8.4), -PI * 0.5)
		_sign(Vector3(x, 2.6, 3.86), PI, G.t("ZIMMER ", "ROOM ") + numbers[i], Color(1.0, 0.82, 0.3))
		if i < 3:
			_spot(room, Vector3(x - 1.2, 0.7, 10.3), Vector3(0.55, 0.4, 0.5))
			_spot(room, Vector3(x - 2.4, 0.85, 10.0), Vector3(0.9, 0.35, 0.6))
			_spot(room, Vector3(x + 2.4, 1.0, 9.75), Vector3(0.6, 0.5, 0.6))
	_stain(Vector3(-12.0, 0, 6.0), 0.25)
	# Zimmer 9: die Uniform mit Maske
	B.box(self, Vector3(1.0, 1.25, 6.4), Vector3(0.08, 1.1, 0.6), B.mat(Color(0.35, 0.02, 0.03), 0.8), false)
	B.ball(self, Vector3(1.08, 1.95, 6.4), 0.15, B.mat(Color(0.82, 0.78, 0.68), 0.4)).scale = Vector3(0.6, 1.0, 0.85)
	for s in [-0.05, 0.05]:
		B.ball(self, Vector3(1.17, 1.98, 6.4 + s), 0.022, B.mat(Color(0.0, 0.0, 0.0), 0.2))
	Interact.make(self, Vector3(1.15, 1.4, 6.4), Vector3(0.3, 1.3, 0.7),
		func(_p: Node) -> String: return "" if G.state.get("mask", false) else G.t("E: Uniform und Maske anziehen", "E: Put on uniform and mask"),
		func(_p: Node) -> void: game.act("mask"))
	_door("d7", Vector3(-10.5, 0, 4.0), "7", G.night > 1,
		func(_p: Node) -> String: return G.t("E: Tür aufschließen", "E: Unlock the door") if _found("key") else G.t("Abgeschlossen. Der Schlüssel muss hier im Zimmer sein.", "Locked. The key must be somewhere in this room."),
		func(p: Node) -> void: game.act("door7", 0, p))
	_door("d13", Vector3(10.5, 0, 4.0), "13", "k4_gast" in G.state.get("opened", []),
		func(_p: Node) -> String: return G.t("E: Mit der Haarnadel öffnen", "E: Open with the hairpin") if G.state.get("pin", false) else G.t("Von innen klopft jemand. Abgeschlossen.", "Someone knocks from inside. Locked."),
		func(p: Node) -> void: game.act("door13", 0, p))
	# Die Frau in Zimmer 13
	var f := Figure.make({"jacket": 6, "pants": 3, "skin": 0, "hair": 4, "hat": 0, "glasses": false, "body": 1, "variant": "of"})
	f.position = Vector3(9.0, 0, 8.6)
	f.rotation.y = PI * 0.85
	f.idle_look = false
	add_child(f)

func _corridor() -> void:
	for x in [-9.0, 0.0, 9.0]:
		_tube(Vector3(x, H - 0.02, 2.0), 0.55, 7.0, x == 0.0, Color(1.0, 0.78, 0.55))
	_fuse_box(Vector3(0.2, 1.5, 3.86), PI)
	# Kartenleser und Sicherungsfach neben der Tür zum Empfang
	B.box(self, Vector3(-2.75, 1.35, 0.14), Vector3(0.22, 0.34, 0.08), metal, false)
	B.box(self, Vector3(-2.75, 1.44, 0.19), Vector3(0.1, 0.05, 0.02), B.mat(Color(1.0, 0.1, 0.05), 0.4, 2.0), false)
	_door("dlobby", Vector3(-4.0, 0, 0.0), G.t("EMPFANG", "RECEPTION"), G.night > 1, _lobby_prompt, func(p: Node) -> void: game.act("lobby", 0, p))
	Interact.make(self, Vector3(-2.75, 1.35, 0.3), Vector3(0.4, 0.5, 0.3), _lobby_prompt, func(p: Node) -> void: game.act("lobby", 0, p))
	# Teewagen, Koffer, ein Leintuch über etwas
	_solid(Vector3(6.0, 0.45, 0.6), Vector3(1.0, 0.9, 0.55), metal)
	for i in 3:
		B.box(self, Vector3(-13.3, 0.2 + i * 0.36, 3.3), Vector3(0.7 - i * 0.08, 0.34, 0.45), Tex.mat("fabric", Color(0.3, 0.18, 0.1).lightened(i * 0.12), 3.0), false)
	obstacles.append(Rect2(-13.7, 3.05, 0.8, 0.5))
	_corpse(Vector3(13.0, 0, 1.0), PI * 0.5)
	for x in [-7.4, -1.6, 1.4, 7.0, 9.0]:
		_picture(Vector3(x, 1.8, 0.12), 0.0)
	_web(Vector3(-13.9, 3.0, 0.2), PI * 0.5)

func _linen() -> void:
	_tube(Vector3(-11.5, H - 0.02, -5.0), 0.6, 7.0, false, Color(0.9, 0.95, 1.0))
	for z in [-3.0, -6.0, -9.0]:
		_solid(Vector3(-13.6, 1.0, z), Vector3(0.6, 0.08, 1.8), wood)
		for k in 3:
			B.box(self, Vector3(-13.6, 1.18, z - 0.55 + k * 0.55), Vector3(0.45, 0.26, 0.45), B.mat(Color(0.75, 0.73, 0.68), 1.0, 0.0, 0.6), false)
	_solid(Vector3(-9.7, 0.45, -9.8), Vector3(1.0, 0.9, 1.2), metal)
	_cabinet(Vector3(-11.6, 0, -10.4), 0.0)
	obstacles.append(Rect2(-12.1, -10.8, 1.0, 0.9))
	_spot("linen", Vector3(-13.4, 1.3, -3.0), Vector3(0.6, 0.5, 1.6))
	_spot("linen", Vector3(-13.4, 1.3, -9.0), Vector3(0.6, 0.5, 1.6))
	_spot("linen", Vector3(-9.7, 1.05, -9.8), Vector3(0.9, 0.4, 1.1))
	# Haarnadel
	var pin := B.box(self, Vector3(-13.35, 1.1, -6.0), Vector3(0.02, 0.012, 0.14), B.mat(Color(0.9, 0.75, 0.35), 0.2, 0.4, 0.0, 0.9), false)
	pin.set_meta("pin", true)
	Interact.make(self, Vector3(-13.3, 1.2, -6.0), Vector3(0.5, 0.35, 0.6),
		func(_p: Node) -> String: return "" if G.state.get("pin", false) else G.t("E: Haarnadel nehmen", "E: Take the hairpin"),
		func(_p: Node) -> void: game.act("pin"))
	# Dachluke mit Leiter
	for x in [-10.3, -9.7]:
		B.box(self, Vector3(x, 1.6, -0.5), Vector3(0.06, 3.2, 0.06), wood, false)
	for i in 9:
		B.box(self, Vector3(-10.0, 0.3 + i * 0.32, -0.5), Vector3(0.62, 0.04, 0.08), wood, false)
	B.box(self, Vector3(-10.0, 3.17, -0.7), Vector3(0.9, 0.05, 0.9), dark, false)
	_secret_spot("k4_dach", 3, Vector3(-10.0, 1.7, -0.6), Vector3(0.8, 1.6, 0.4), ["E: An der Dachluke rütteln", "E: Shake the roof hatch"], ["Die Luke gibt ein Stück nach.", "The hatch gives a little."])

func _reception() -> void:
	_tube(Vector3(-4.0, H - 0.02, -5.5), 1.0, 9.0, true, Color(1.0, 0.85, 0.62))
	var front := Tex.mat("planks", Color(0.55, 0.25, 0.14), 1.0, 0.45)
	_solid(Vector3(-4.0, 0.55, -6.4), Vector3(3.6, 1.1, 0.7), front)
	B.box(self, Vector3(-4.0, 1.13, -6.4), Vector3(3.8, 0.06, 0.85), dark, false)
	_sign(Vector3(-4.0, 2.75, -6.4), 0.0, G.t("REZEPTION", "RECEPTION"), Color(1.0, 0.82, 0.3))
	for x in [-4.65, -3.35]:
		B.cyl(self, Vector3(x, 2.95, -6.4), 0.02, 0.5, metal)
	_computer(Vector3(-5.2, 1.16, -6.4))
	_phone(Vector3(-2.8, 1.3, -6.4))
	# Klingel
	var gold := B.mat(Color(0.85, 0.65, 0.2), 0.2, 0.0, 0.0, 0.9)
	B.ball(self, Vector3(-3.6, 1.19, -6.15), 0.085, gold).scale = Vector3(1.0, 0.6, 1.0)
	B.cyl(self, Vector3(-3.6, 1.27, -6.15), 0.012, 0.05, gold)
	_secret_spot("k4_klingel", 7, Vector3(-3.6, 1.25, -6.1), Vector3(0.3, 0.3, 0.4), ["E: Klingel drücken", "E: Ring the bell"], ["Pling. Irgendwo flucht jemand.", "Ding. Somewhere someone swears."],
		func() -> bool:
			Audio.play_local("bell", -8.0)
			return true)
	# Schlüsselbrett
	B.box(self, Vector3(-4.0, 1.7, -10.9), Vector3(2.4, 1.0, 0.05), wood, false)
	for i in 12:
		B.box(self, Vector3(-5.0 + (i % 6) * 0.4, 1.95 - (i / 6) * 0.45, -10.85), Vector3(0.04, 0.16, 0.02), B.mat(Color(0.75, 0.6, 0.2), 0.3, 0.0, 0.0, 0.9), false)
	# Safe
	_solid(Vector3(-8.3, 0.5, -9.8), Vector3(1.0, 1.0, 1.0), metal)
	_safe_door = B.box(self, Vector3(-7.76, 0.5, -9.8), Vector3(0.06, 0.82, 0.82), B.mat(Color(0.14, 0.15, 0.17), 0.35, 0.0, 0.2, 0.8), false)
	B.cyl(self, Vector3(-7.71, 0.55, -9.8), 0.13, 0.04, metal).rotation.z = PI * 0.5
	Interact.make(self, Vector3(-7.6, 0.6, -9.8), Vector3(0.4, 0.9, 0.9), _safe_prompt, func(p: Node) -> void: game.act("safe", 0, p))
	# Sitzecke
	_solid(Vector3(-0.3, 0.35, -2.6), Vector3(0.9, 0.7, 2.2), cloth)
	B.box(self, Vector3(0.1, 0.85, -2.6), Vector3(0.25, 0.7, 2.2), cloth, false)
	_table(Vector3(-1.9, 0, -2.6), 0.9, 0.9)
	obstacles.append(Rect2(-2.35, -3.05, 0.9, 0.9))
	for x in [-8.4, 0.4]:
		_solid(Vector3(x, 0.35, -0.7), Vector3(0.6, 0.7, 0.6), B.mat(Color(0.45, 0.2, 0.1), 0.8))
		for i in 7:
			B.ball(self, Vector3(x + rng.randf_range(-0.2, 0.2), 0.9 + i * 0.1, -0.7 + rng.randf_range(-0.2, 0.2)), 0.2, B.mat(Color(0.08, 0.14, 0.06), 0.9))
	B.text3d(self, Vector3(-4.0, 2.85, -10.86), G.t("HOTEL ZUM STILLEN GAST", "HOTEL OF THE QUIET GUEST"), 70, Color(0.95, 0.75, 0.35))
	# Die Vordertür: Glas, Kette, Bretter
	B.box(self, Vector3(-4.0, 1.25, -11.1), Vector3(1.8, 2.5, 0.06), B.mat(Color(0.2, 0.32, 0.5, 0.5), 0.05, 0.35), false)
	B.box(self, Vector3(-4.0, 1.25, -11.06), Vector3(0.07, 2.5, 0.05), dark, false)
	B.body(self, Vector3(-4.0, 1.25, -11.1), Vector3(1.9, 2.6, 0.2))
	B.box(self, Vector3(-4.0, -0.1, -12.6), Vector3(5.0, 0.18, 3.0), Tex.mat("snow", Color(0.7, 0.76, 0.9), 0.3, 0.9))
	B.light(self, Vector3(-4.0, 2.0, -12.4), Color(0.5, 0.65, 1.0), 1.4, 6.0)
	if G.night >= 3:
		for i in 3:
			var plank := B.box(self, Vector3(-4.0, 0.6 + i * 0.65, -10.9), Vector3(2.3, 0.22, 0.07), B.mat(Color(0.42, 0.29, 0.15), 0.85, 0.0, 0.6), false)
			plank.rotation.z = [0.12, -0.09, 0.05][i]
			boards.append(plank)
	Interact.make(self, Vector3(-4.0, 1.2, -10.7), Vector3(1.9, 1.9, 0.3), _front_prompt, func(p: Node) -> void: game.act("front", 0, p))
	_web(Vector3(-8.9, 3.0, -10.9), 0.0)

func _kitchen() -> void:
	_tube(Vector3(4.5, H - 0.02, -5.0), 0.8, 7.5, false, Color(0.9, 0.95, 1.0))
	B.box(self, Vector3(4.5, 0.005, -5.5), Vector3(6.8, 0.01, 10.8), Tex.mat("tiles", Color(0.6, 0.62, 0.6), 0.8, 0.3), false)
	var steel := Tex.mat("metal", Color(0.6, 0.62, 0.66), 1.0, 0.35, 0.6, 0.8)
	_solid(Vector3(4.5, 0.45, -10.5), Vector3(5.4, 0.9, 0.8), steel)
	_solid(Vector3(4.2, 0.45, -5.2), Vector3(2.6, 0.9, 1.0), steel)
	for i in 4:
		B.cyl(self, Vector3(2.6 + i * 0.55, 0.93, -10.5), 0.2, 0.03, B.mat(Color(0.02, 0.02, 0.02), 0.5))
		B.cyl(self, Vector3(2.0 + i * 0.6, 2.2, -10.8), 0.16, 0.09, steel)
	B.cyl(self, Vector3(3.15, 1.08, -10.5), 0.22, 0.34, steel)
	_solid(Vector3(7.3, 1.0, -1.4), Vector3(0.9, 2.0, 0.9), steel)
	for i in 3:
		B.box(self, Vector3(1.3, 1.9, -8.6 + i * 0.9), Vector3(0.3, 0.05, 0.5), steel, false)
		B.box(self, Vector3(1.3, 1.7, -8.6 + i * 0.9), Vector3(0.03, 0.35, 0.08), steel, false)
	_spot("kitchen", Vector3(1.9, 1.05, -10.4), Vector3(0.9, 0.35, 0.8))
	_spot("kitchen", Vector3(6.6, 1.05, -10.4), Vector3(0.9, 0.35, 0.8))
	_spot("kitchen", Vector3(7.0, 1.2, -1.8), Vector3(0.6, 1.0, 0.5))
	# Das Frühstück
	B.cyl(self, Vector3(4.2, 0.915, -5.2), 0.24, 0.025, B.mat(Color(0.85, 0.85, 0.82), 0.3))
	for x in [-0.07, 0.07]:
		B.ball(self, Vector3(4.2 + x, 0.945, -5.2), 0.06, B.mat(Color(0.95, 0.93, 0.85), 0.4)).scale = Vector3(1.0, 0.25, 1.0)
		B.ball(self, Vector3(4.2 + x, 0.96, -5.2), 0.025, B.mat(Color(1.0, 0.7, 0.05), 0.3)).scale = Vector3(1.0, 0.6, 1.0)
	_secret_spot("k4_fruehstueck", 3, Vector3(4.2, 1.05, -5.0), Vector3(0.6, 0.35, 0.7), ["E: Frühstück essen", "E: Eat breakfast"], ["Schmeckt erstaunlich gut.", "Surprisingly good."])
	# Verbandskasten
	B.box(self, Vector3(1.14, 1.5, -2.6), Vector3(0.1, 0.4, 0.55), B.mat(Color(0.8, 0.8, 0.78), 0.5), false)
	B.box(self, Vector3(1.2, 1.5, -2.6), Vector3(0.02, 0.24, 0.07), B.mat(Color(0.75, 0.03, 0.03), 0.5), false)
	B.box(self, Vector3(1.2, 1.5, -2.6), Vector3(0.02, 0.07, 0.24), B.mat(Color(0.75, 0.03, 0.03), 0.5), false)
	Interact.make(self, Vector3(1.3, 1.5, -2.6), Vector3(0.3, 0.55, 0.7),
		func(_p: Node) -> String: return "" if G.state.get("hot", {}).get("med", false) else G.t("E: Verband nehmen", "E: Take a medkit"),
		func(_p: Node) -> void: game.act("med"))
	_stain(Vector3(5.6, 0, -7.6), 0.35)

func _dining() -> void:
	_tube(Vector3(11.0, H - 0.02, -5.5), 0.7, 8.0, false, Color(1.0, 0.8, 0.55))
	var white := B.mat(Color(0.7, 0.68, 0.62), 1.0, 0.0, 0.5)
	for p in [Vector3(10.0, 0, -3.0), Vector3(12.2, 0, -7.0), Vector3(10.0, 0, -9.2)]:
		B.cyl(self, p + Vector3(0, 0.76, 0), 0.62, 0.05, white)
		B.cyl(self, p + Vector3(0, 0.38, 0), 0.07, 0.72, dark)
		B.body(self, p + Vector3(0, 0.4, 0), Vector3(1.1, 0.8, 1.1))
		obstacles.append(Rect2(p.x - 0.55, p.z - 0.55, 1.1, 1.1))
		B.cyl(self, p + Vector3(0, 0.92, 0), 0.02, 0.26, B.mat(Color(0.9, 0.85, 0.7), 0.8))
		B.ball(self, p + Vector3(0, 1.08, 0), 0.025, B.mat(Color(1.0, 0.6, 0.2), 0.5, 4.0))
		_chair(p + Vector3(0.9, 0, 0), -PI * 0.5, rng.randf() < 0.4)
		_chair(p + Vector3(-0.9, 0, 0), PI * 0.5)
	_spot("dining", Vector3(10.0, 0.9, -3.0), Vector3(1.0, 0.35, 1.0))
	_spot("dining", Vector3(12.2, 0.9, -7.0), Vector3(1.0, 0.35, 1.0))
	_spot("dining", Vector3(10.0, 0.9, -9.2), Vector3(1.0, 0.35, 1.0))
	for i in 3:
		_picture(Vector3(13.98, 1.8, -2.5 - i * 2.8), -PI * 0.5)
	_web(Vector3(13.9, 3.0, -10.9), 0.0)

func _cash_spots() -> void:
	var list := [["front", Vector3(-12.6, 0.02, 5.4)], ["front", Vector3(-8.0, 0.02, 8.2)], ["front", Vector3(-4.9, 0.02, 8.0)], ["front", Vector3(-1.4, 0.02, 8.2)],
		["front", Vector3(2.0, 0.02, 7.6)], ["front", Vector3(5.6, 0.02, 8.2)], ["front", Vector3(-12.8, 0.02, 1.0)], ["front", Vector3(6.0, 0.93, 0.6)],
		["front", Vector3(11.6, 0.02, 3.3)], ["front", Vector3(-9.9, 0.02, -4.2)], ["front", Vector3(-12.4, 0.02, -10.2)], ["front", Vector3(8.0, 0.02, 3.4)],
		["back", Vector3(-4.6, 1.18, -6.3)], ["back", Vector3(-7.0, 0.02, -8.6)], ["back", Vector3(-1.9, 0.83, -2.6)], ["back", Vector3(0.2, 0.02, -9.8)],
		["back", Vector3(3.6, 0.93, -5.0)], ["back", Vector3(6.8, 0.02, -8.8)], ["back", Vector3(9.0, 0.02, -1.2)], ["back", Vector3(12.9, 0.02, -10.2)]]
	var paper := B.mat(Color(0.82, 0.76, 0.58), 0.8, 0.15)
	for i in list.size():
		var pos: Vector3 = list[i][1]
		var n := Node3D.new()
		n.position = pos
		add_child(n)
		B.box(n, Vector3(0, 0.012, 0), Vector3(0.24, 0.016, 0.16), paper, false).rotation.y = i * 1.3
		B.box(n, Vector3(0, 0.022, 0), Vector3(0.05, 0.006, 0.05), B.mat(Color(0.55, 0.03, 0.03), 0.4), false)
		var area := Interact.make(n, Vector3(0, 0.12, 0), Vector3(0.45, 0.35, 0.45),
			func(_p: Node) -> String: return G.t("E: Geldumschlag nehmen", "E: Take the envelope of cash"),
			func(_p: Node) -> void: game.act("cash", i))
		cash.append({"area": list[i][0], "node": n, "hit": area})

# ------------------------------------------------------------ Ablauf

func _hot() -> Dictionary:
	return G.state.get("hot", {})

func _found(item: String) -> bool:
	return item in _hot().get("got", [])

func _searched(idx: int) -> bool:
	return idx in _hot().get("done", [])

## Verteilt die Sachen neu (nur der Host, der Gast bekommt den Stand geschickt).
func on_night() -> void:
	if Net.is_client():
		return
	var by_room := {}
	for i in spots.size():
		by_room.get_or_add(spots[i]["room"], []).append(i)
	var items := {}
	var pick := func(room_list: Array, item: String) -> void:
		var free: Array = []
		for r: String in room_list:
			free.append_array(by_room[r].filter(func(i: int) -> bool: return not items.has(i)))
		items[free[randi() % free.size()]] = item
	match G.night:
		1:
			pick.call(["r7"], "key")
			pick.call(["linen"], "fuse")
			pick.call(["r8", "r9"], "card")
		2:
			pick.call(["dining"], "note1")
			pick.call(["kitchen"], "note2")
			pick.call(["r8", "r9", "linen"], "note3")
		_:
			pick.call(["kitchen", "dining"], "bar")
	G.state["hot"] = {"items": items, "got": [], "done": [], "code": [randi_range(1, 9), randi_range(0, 9), randi_range(0, 9)], "pried": 0, "med": false, "fuse": false,
		"cash": [], "night": G.night}
	G.state["mask"] = false
	on_state()
	if G.night == 2 and G.mode == "story":
		game.speak.call_deferred("k4_nacht2")
	elif G.night >= 3 and G.mode == "story":
		game.speak.call_deferred("k4_nacht3")

func on_state() -> void:
	super()
	var hot := _hot()
	var taken: Array = hot.get("cash", [])
	for i in cash.size():
		var free: bool = (cash[i]["area"] == "front" or G.night > 1) and not i in taken
		cash[i]["node"].visible = free
		cash[i]["hit"].collision_layer = 2 if free else 0
	for n in get_children():
		if n.has_meta("pin"):
			n.visible = not G.state.get("pin", false)
	for i in boards.size():
		boards[i].visible = i >= int(hot.get("pried", 0))
	for id in ["d7", "dlobby", "d13"]:
		var flag: String = "open_" + id
		if G.state.get(flag, false) and hot.get("night", 0) == G.night:
			open_door(id)
	if _safe_door and _found("carkey"):
		_safe_door.visible = false
	if game.hud and game.is_night:
		game.hud.objective.text = night_objective()

func _say(de: String, en: String, sec := 3.0) -> void:
	game.hud.say(G.t(de, en), sec)

func act(what: String, arg: int, p: Node3D) -> void:
	var hot := _hot()
	if hot.is_empty():
		return
	match what:
		"search":
			if arg < 0 or arg >= spots.size() or arg in hot["done"]:
				return
			hot["done"].append(arg)
			var item: String = hot["items"].get(arg, "")
			Audio.play_at("flip", game, spots[arg]["pos"], 0.0, 0.7)
			if item == "":
				_say("Nichts.", "Nothing.", 1.5)
				p.noise = 0.8
			else:
				hot["got"].append(item)
				Audio.play("click", 2.0)
				if item.begins_with("note"):
					var i := int(item.right(1)) - 1
					game.hud.note(G.t("Zettel vom Personal", "Note from the staff"), G.t("Safe-Code, %d. Ziffer: %d\nBitte nicht dem Chef zeigen." , "Safe code, digit %d: %d\nDo not show the boss.") % [i + 1, hot["code"][i]])
				else:
					game.hud.say(G.t("Gefunden: %s", "Found: %s") % G.t(NAMES[item][0], NAMES[item][1]), 3.0)
		"door7":
			if _found("key"):
				G.state["open_d7"] = true
				open_door("d7")
		"door13":
			if G.state.get("pin", false):
				G.state["open_d13"] = true
				open_door("d13")
				game.speak("sec_k4_gast", false)
				game.secret_step("k4_gast")
		"lobby":
			if doors["dlobby"]["open"]:
				return
			if _found("fuse") and not hot["fuse"]:
				hot["fuse"] = true
				Audio.play("click", 6.0, 0.6)
				_say("Sicherung eingesetzt. Der Kartenleser leuchtet.", "Fuse inserted. The card reader lights up.")
			elif hot["fuse"] and _found("card"):
				G.state["open_dlobby"] = true
				open_door("dlobby")
				_finish()
			else:
				Audio.play("deny", -6.0)
				_say("Ohne Strom und Schlüsselkarte geht hier nichts.", "Nothing happens without power and a key card.")
		"safe":
			if G.night != 2 or _found("carkey"):
				return
			var have := ["note1", "note2", "note3"].filter(_found).size()
			if have < 3:
				Audio.play("deny", -6.0)
				_say("Dir fehlen noch Ziffern.", "You are still missing digits.")
				return
			hot["got"].append("carkey")
			Audio.play("click", 6.0, 0.5)
			Audio.play("creak", 2.0)
			_say("Der Safe geht auf. Dein Autoschlüssel!", "The safe opens. Your car key!")
			_finish()
		"front":
			if G.state.get("mask", false):
				game.secret_step("k4_maske")
				return
			if G.night < 3 or _done:
				return
			if not _found("bar"):
				Audio.play("deny", -6.0)
				_say("Vernagelt. Du brauchst ein Brecheisen.", "Boarded up. You need a crowbar.")
				return
			hot["pried"] += 1
			p.noise = 2.0
			Audio.play_at("wood", game, Vector3(-4, 1.2, -10.8), 8.0)
			if hot["pried"] >= 3:
				_finish()
		"pin":
			G.state["pin"] = true
			Audio.play("click")
			_say("Eine Haarnadel.", "A hairpin.")
		"mask":
			G.state["mask"] = true
			Audio.play("flip", 0.0, 0.5)
			_say("Mit der Maske siehst du aus wie einer von ihnen. Probier die Vordertür.", "With the mask you look like one of them. Try the front door.")
		"med":
			if not hot["med"]:
				hot["med"] = true
				G.state["medkits"] += 1
				Audio.play("flip")
		"cash":
			if arg >= 0 and arg < cash.size() and not arg in hot["cash"]:
				hot["cash"].append(arg)
				var value := roundi((420 if G.difficulty == "veryeasy" else 45) * game.best("money"))
				G.earn(value)
				Audio.play("cash")
				game.hud.say("+%d €" % value, 1.5)
		_:
			super(what, arg, p)
			return
	G.state["hot"] = hot
	on_state()

## Ziel der Nacht erreicht.
func _finish() -> void:
	if _done:
		return
	_done = true
	on_state()
	game.get_tree().create_timer(1.6, false).timeout.connect(func() -> void:
		if not game.dead:
			game.win_night())

func _safe_prompt(_p: Node) -> String:
	if G.night != 2 or _found("carkey"):
		return ""
	var shown := ""
	for i in 3:
		shown += str(_hot()["code"][i]) if _found("note%d" % (i + 1)) else "?"
	return G.t("E: Safe öffnen (Code %s)", "E: Open the safe (code %s)") % shown

func _lobby_prompt(_p: Node) -> String:
	if doors["dlobby"]["open"]:
		return ""
	if _found("fuse") and not _hot().get("fuse", false):
		return G.t("E: Sicherung in den Kartenleser setzen", "E: Put the fuse into the card reader")
	if _hot().get("fuse", false) and _found("card"):
		return G.t("E: Schlüsselkarte durchziehen", "E: Swipe the key card")
	return G.t("Elektrisches Schloss: Sicherung und Schlüsselkarte fehlen.", "Electric lock: fuse and key card missing.")

func _front_prompt(_p: Node) -> String:
	if G.state.get("mask", false):
		return G.t("E: Mit Maske einfach hinausgehen", "E: Simply walk out wearing the mask")
	if G.night < 3:
		return G.t("Zugekettet. Ohne Autoschlüssel kämst du ohnehin nicht weit.", "Chained shut. Without the car key you would not get far anyway.")
	return G.t("E: Brett aufhebeln (%d/3)", "E: Pry off a board (%d/3)") % int(_hot().get("pried", 0)) if _found("bar") else G.t("Vernagelt. Du brauchst ein Brecheisen.", "Boarded up. You need a crowbar.")

func night_objective() -> String:
	var tick_ := func(item: String) -> String: return "✔" if _found(item) else "✘"
	match G.night:
		1:
			if not doors.get("d7", {}).get("open", false):
				return G.t("Raus aus Zimmer 7. Durchsuche das Zimmer (E).", "Get out of room 7. Search the room (E).")
			return G.t("Zur Rezeption: Sicherung %s (Wäschekammer) · Schlüsselkarte %s (Zimmer 8 oder 9)", "To reception: fuse %s (linen room) · key card %s (room 8 or 9)") % [tick_.call("fuse"), tick_.call("card")]
		2:
			var n := ["note1", "note2", "note3"].filter(_found).size()
			return G.t("Öffne den Safe an der Rezeption. Zettel %d/3", "Open the safe at reception. Notes %d/3") % n
		_:
			return G.t("Brecheisen %s (Küche/Speisesaal). Heble die Bretter vor der Vordertür ab.", "Crowbar %s (kitchen/dining room). Pry the boards off the front door.") % tick_.call("bar")

func night_music() -> String:
	return "hotel"

func clock_label(frac: float) -> String:
	var left := ceili((1.0 - frac) * game.night_length())
	return G.t("Zeit bis zur Kontrolle %d:%02d", "Time until the check %d:%02d") % [left / 60, left % 60]

func time_up() -> void:
	game.speak("k4_gefangen")
	game.die()

func win_title() -> String:
	return G.t("WEITER", "ONWARD")

func win_text() -> String:
	return G.t("Du bist ein Stück weiter. %s: +%d €.", "You are one step further. %s: +%d €.")

func death_text() -> String:
	return G.t("Morgen hängt dein Namensschild an Zimmer 7. Für immer.", "Tomorrow your name plate hangs on room 7. For good.")

func yard_intro() -> bool:
	return false

## Ist eine Tür im Weg, lauern sie davor, statt stehen zu bleiben.
func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var out := super(from, to)
	if out.is_empty():
		out = graph.get_point_path(_closest(from), _closest(to), true)
	return out

func spawn_point() -> Vector3:
	var list := [Vector3(13.0, 0, 2.0), Vector3(-11.5, 0, -8.0)]
	if G.night >= 2:
		list = [Vector3(11.0, 0, -5.0), Vector3(13.0, 0, 2.0), Vector3(4.5, 0, -8.5), Vector3(-11.5, 0, -8.0), Vector3(3.5, 0, 6.0)]
	var best_p: Vector3 = list[0]
	var best_d := -1.0
	for s: Vector3 in list:
		var d: float = s.distance_to(game.nearest_player(s).position) + randf() * 4.0
		if d > best_d:
			best_d = d
			best_p = s
	return best_p

func intro_shots() -> Array:
	return [
		{"from": Vector3(-8.2, 2.9, 4.8), "to": Vector3(-9.0, 2.2, 5.6), "look": Vector3(-12.5, 0.6, 9.4), "voice": "k4_intro1", "title": G.t("Zimmer 7", "Room 7")},
		{"from": Vector3(-6.0, 1.7, 2.0), "to": Vector3(-9.4, 1.6, 2.0), "look": Vector3(-10.5, 1.4, 4.0), "voice": "k4_intro2", "sound": "knock", "shake": 0.02},
		{"from": Vector3(-12.8, 1.0, 10.0), "look": Vector3(-10.5, 1.2, 4.0), "voice": "k4_intro3", "fov": 66.0, "fov_to": 48.0},
	]

func ending_shots(voice: String) -> Array:
	return [
		{"from": Vector3(-4.0, 1.7, -5.0), "to": Vector3(-4.0, 1.6, -9.5), "look": Vector3(-4.0, 1.4, -13.0), "sound": "creak", "dur": 4.0},
		{"from": Vector3(-4.0, 1.8, -12.0), "look": Vector3(-4.0, 1.5, -8.0), "to": Vector3(-4.0, 2.0, -13.6), "voice": voice},
	]
