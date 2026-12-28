extends Node3D
## Kunde: kommt rein, schaut ins Regal, stellt sich an die Kasse, geht.

var game: Node3D
var want := 0
var phase := 0
var wait := 0.0
var patience := 30.0
var route := PackedVector3Array()
var creepy := false
var burning := false
var label: Label3D
var figure: Node3D   # Figure oder Creature (Ratte)
var bade := false     # die Frau im Bikini
var female := false
var _said := 0

var qty := 1
var walk_speed := 1.7
var look: Dictionary = {}
var size_factor := 1.0
var bag_hue := -1.0
var puppet := false   # Gast: Stellung kommt vom Host
var net_pos := Vector3.ZERO
var net_yaw := 0.0

func setup(g: Node3D, is_creepy: bool, is_bade := false) -> void:
	game = g
	creepy = is_creepy
	bade = is_bade
	var products: Array = Ch.data()["products"]
	if G.chapter == 1:
		var r := randf()
		want = 0 if r < 0.6 else (1 if r < 0.88 else 2)
	else:
		want = randi() % products.size()
		qty = randi_range(1, Ch.data()["max_qty"])
	look = {"jacket": randi() % 7, "pants": randi() % 4, "skin": randi() % 4, "hair": randi() % 5, "hat": randi() % 4, "glasses": randf() < 0.3, "body": 1 if randf() < 0.45 else 0}
	if look["body"] == 1:
		look["hat"] = 3 if randf() < 0.2 else 0
	if G.chapter == 3:
		look["variant"] = ["km", "kf"][look["body"]]
		look["hat"] = 0
	elif randf() < 0.22:
		look["variant"] = ["om", "of"][look["body"]]
	if creepy:
		look = {"jacket": 4, "pants": 1, "skin": 0, "hair": 0, "hat": 2, "glasses": false, "body": 0}
	size_factor = 1.08 if creepy else randf_range(0.93, 1.03)
	if G.chapter == 5 and not creepy and not bade:
		var furs := [Color(0.3, 0.22, 0.14), Color(0.16, 0.14, 0.13), Color(0.55, 0.52, 0.48), Color(0.45, 0.26, 0.1), Color(0.75, 0.72, 0.68)]
		var scarf := Color.from_hsv(randf(), 0.7, 0.6) if randf() < 0.7 else Color.TRANSPARENT
		look = {"rat": furs[randi() % furs.size()], "scarf": scarf, "body": look["body"]}
		size_factor = randf_range(0.85, 1.15)
		walk_speed = 2.2
	elif G.chapter == 6 and not creepy and not bade:
		look["spirit"] = randf()
	if bade:
		look = {"bade": true, "body": 1}
		size_factor = 1.0
		walk_speed = 1.1
		patience = 40.0
		qty = 1
		want = randi() % products.size()
	if G.chapter == 3 and not creepy:
		# Schüler: schneller unterwegs, mit Schulranzen.
		size_factor = randf_range(0.93, 1.05)
		bag_hue = randf()
		walk_speed = 2.6
		patience = 45.0
	_build_figure()
	_make_label()
	var out: PackedVector3Array = game.level.pt["out"]
	position = game.level.customer_spawn()
	route = game.level.pt["in"].duplicate()
	route.append(game.level.pt["spots"][want] + Vector3(randf_range(-0.3, 0.3), 0, randf_range(0.0, 0.3)))

func _make_label() -> void:
	var height := 2.15
	if G.chapter == 3:
		height = 1.7
	elif look.has("rat"):
		height = 1.15
	label = B.text3d(self, Vector3(0, height, 0), "", 40, Color(1, 0.95, 0.7))
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED

func _build_figure() -> void:
	female = int(look.get("body", 0)) == 1
	if look.has("bade"):
		bade = true
		figure = Monsters.swimmer(false)
	elif look.has("rat"):
		figure = Creature.rat(look["rat"], 1.0, false, look["scarf"])
	elif look.has("spirit"):
		figure = Monsters.spirit(look, look["spirit"])
	else:
		figure = Figure.make(look)
	figure.scale = Vector3.ONE * size_factor
	if bag_hue >= 0.0:
		var bag: Node3D = figure.attach("chest")
		var col := Color.from_hsv(bag_hue, 0.7, 0.45)
		B.box(bag, Vector3(0, 0.02, -0.17), Vector3(0.25, 0.3, 0.12), Figure.cloth_mat(col, 3.0), false)
		B.box(bag, Vector3(0, -0.06, -0.235), Vector3(0.18, 0.13, 0.03), Figure.cloth_mat(col.darkened(0.3), 2.0), false)
	add_child(figure)

## Gast: Kunde nach den Angaben des Hosts aufbauen.
func setup_puppet(g: Node3D, look_: Dictionary, size_: float, creepy_: bool, bag_: float) -> void:
	game = g
	look = look_
	size_factor = size_
	creepy = creepy_
	bag_hue = bag_
	puppet = true
	_build_figure()
	_make_label()

## Vorsilbe der Stimme: Kind, Ratte, Geist oder erwachsen, jeweils Frau (f) oder Mann (m).
func _voice_tag() -> String:
	var g := "f" if female else "m"
	if look.has("rat"):
		return "r" + g
	if look.has("spirit"):
		return "a" + g
	if G.chapter == 3 and not bade:
		return "k" + g
	return g

## Spricht hörbar vom Platz des Kunden aus und zeigt den Satz über dem Kopf.
func say_line(key: String, show := true) -> void:
	if show:
		label.text = Lines.T[key][0 if G.lang == "de" else 1]
	Audio.play_at(key, game, position + Vector3(0, 1.4, 0), 8.0)

func _greet() -> void:
	if creepy or bade or randf() > 0.3 or G.chapter == 3:
		return
	var g := "f" if female else "m"
	if look.has("rat"):
		say_line(["ratte_hallo_", "ratte_mehr_"][randi() % 2] + g, false)
	elif look.has("spirit"):
		say_line("astral_hallo_" + g, false)
	else:
		say_line(["hallo1_", "hallo2_", "kalt_"][randi() % 3] + g, false)

func _physics_process(delta: float) -> void:
	if game.busy() or burning:
		return
	if puppet:
		var moved := position.distance_to(net_pos)
		position = net_pos if moved > 2.5 else position.lerp(net_pos, minf(1.0, delta * 12.0))
		rotation.y = lerp_angle(rotation.y, net_yaw, minf(1.0, delta * 12.0))
		figure.walk(walk_speed if moved > 0.05 and moved < 2.5 else 0.0, delta)
		return
	if not route.is_empty():
		var d := route[0] - position
		if d.length() > 0.05:
			rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 0.2)
		position = position.move_toward(route[0], walk_speed * delta)
		figure.walk(walk_speed, delta)
		if position.distance_to(route[0]) < 0.05:
			route.remove_at(0)
		return
	figure.walk(0.0, delta)
	match phase:
		0:
			if wait == 0.0:
				_greet()
			wait += delta
			_face_shelf()
			if bade:
				_bade_talk()
			elif creepy:
				# Er dreht langsam den Kopf zu dir.
				var p: Vector3 = game.nearest_player(position).global_position - position
				rotation.y = atan2(p.x, p.z)
				label.text = "..."
				if wait > 6.0 and label.text != "":
					label.text = Lines.T["kunde_oben"][0 if G.lang == "de" else 1]
					if wait > 6.0 and wait - delta <= 6.0:
						game.speak("kunde_oben")
					if wait > 11.0:
						game.scare_whisper()
						_leave()
			elif wait > (0.6 if G.chapter == 3 else 2.0):
				_decide()
		1:
			_face_shelf()
			if G.difficulty != "veryeasy" or bade:
				patience -= delta
			if patience <= 0.0:
				label.text = G.t("Dann eben nicht!", "Forget it!")
				game.lost_customer(self)
				_leave()
		2:
			queue_free()

func _face_shelf() -> void:
	var yaw := PI
	if G.chapter == 3 and phase == 1:
		yaw = PI
	rotation.y = lerp_angle(rotation.y, yaw, 0.3)

## Die Badende redet erst und stellt sich dann an.
func _bade_talk() -> void:
	var p: Vector3 = game.nearest_player(position).global_position - position
	rotation.y = lerp_angle(rotation.y, atan2(p.x, p.z), 0.2)
	for i in 3:
		if _said == i and wait > [0.6, 6.0, 12.0][i]:
			_said += 1
			say_line("bade_%d" % (i + 1))
	if wait > 17.0:
		if G.state["shelf"][want] <= 0:
			_leave()
			return
		G.state["shelf"][want] -= 1
		game.refresh_shelves()
		phase = 1
		var pr: Array = Ch.data()["products"][want]
		label.text = "1× %s · %d €" % [G.t(pr[0], pr[1]), G.state["price"][want] * 2]
		var spot: Vector3 = game.queue_spot(self)
		route = PackedVector3Array([Vector3(position.x, 0, game.level.pt["lane"]), spot])

## Wie bereit ist dieser Kunde, den Preis zu zahlen?
func _decide() -> void:
	var pr: Array = Ch.data()["products"][want]
	var name_: String = G.t(pr[0], pr[1])
	var market: int = pr[2]
	var price: int = G.state["price"][want]
	var luck: float = game.best("luck")
	var chance := clampf(1.9 - float(price) / (market * luck), 0.04, 1.0)
	if G.difficulty == "veryeasy":
		chance = 1.0
	if G.state["shelf"][want] <= 0:
		label.text = G.t("Keine %s?", "No %s?") % name_
		game.sad_customer()
		_leave()
	elif randf() > chance:
		say_line("teuer_" + ("f" if female else "m"))
		_leave()
	else:
		qty = mini(qty, G.state["shelf"][want])
		G.state["shelf"][want] -= qty
		game.refresh_shelves()
		phase = 1
		label.text = "%d× %s · %d €" % [qty, name_, price * qty]
		if G.difficulty == "veryeasy" and price > market * 2 and randf() < 0.5:
			say_line("egal_" + ("f" if female else "m"), false)
		var spot: Vector3 = game.queue_spot(self)
		route = PackedVector3Array([Vector3(position.x, 0, game.level.pt["lane"]), spot])

func _leave() -> void:
	phase = 2
	route = game.level.pt["out"].duplicate()
	route.append(route[route.size() - 1] + Vector3(randf_range(-2, 2), 0, 4.7))

func served() -> void:
	var tag := _voice_tag()
	say_line("danke_%s%d" % [tag, randi_range(1, 6 if tag.length() == 1 else 3)])
	_leave()

## Vom Teufelsstab getroffen: zerfällt zu Asche.
func burn() -> void:
	burning = true
	phase = 2
	label.text = G.t("NEIN!", "NO!")
	game.fire_at(position)
	var tw := create_tween()
	tw.tween_property(figure, "scale", Vector3(1.1, 0.02, 1.1), 1.0)
	tw.tween_callback(queue_free)
