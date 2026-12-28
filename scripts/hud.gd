extends CanvasLayer
## Anzeige je Spieler, Karte, Laden-PC, Sammlung, Pause, Tod und Abspann.

var game: Node3D
var views: Array[Dictionary] = []
var clock: Label
var msg: Label
var objective: Label
var sub: Label
var panel: PanelContainer
var box: VBoxContainer
var root: Control
var mode := ""
var msg_time := 0.0
var sub_time := 0.0
var shop_player: Node3D
var _just_opened := false

class Map extends Control:
	var game: Node3D
	var idx := 0   # welche Figur im Mittelpunkt steht
	func _process(_d: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var p: Node3D = game.players[idx]
		var y := floorf((p.position.y + 0.7) / 3.0) * 3.0
		var ext: Vector2 = game.level.map_extent()
		var s: float = minf(size.x / (ext.x * 2.0 + 2.0), size.y / (ext.y * 2.0 + 2.0))
		var c: Vector2 = size * 0.5 - game.level.map_center(p.position) * s
		var font := get_theme_default_font()
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))
		for r: Array in game.level.rooms:
			if r[0] != y:
				continue
			var rect: Rect2 = r[1]
			var box_ := Rect2(c + rect.position * s, rect.size * s)
			draw_rect(box_, Color(0.45, 0.36, 0.2, 0.35))
			draw_rect(box_, Color(0.9, 0.8, 0.55, 0.8), false, 1.0)
			draw_string(font, box_.get_center() + Vector2(-box_.size.x * 0.5, 4), G.t(r[2], r[3]), HORIZONTAL_ALIGNMENT_CENTER, box_.size.x, 10)
		for i in game.players.size():
			var q: Node3D = game.players[i]
			if not q.gone and absf(q.position.y - p.position.y) < 1.6:
				var at := c + Vector2(q.position.x, q.position.z) * s
				var f := -q.global_basis.z
				draw_circle(at, 4.0, Color(0.3, 1.0, 0.4) if i == 0 else Color(0.3, 0.7, 1.0))
				draw_line(at, at + Vector2(f.x, f.z).normalized() * 10.0, Color.WHITE, 2.0)
		if game.dog and absf(game.dog.position.y - p.position.y) < 1.6:
			draw_circle(c + Vector2(game.dog.position.x, game.dog.position.z) * s, 3.0, Color(1.0, 0.6, 0.2))

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var mine: Array = game.local_players()
	var n: int = mine.size()
	for i in n:
		var v := Control.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.anchor_left = float(i) / n
		v.anchor_right = float(i + 1) / n
		v.anchor_bottom = 1.0
		root.add_child(v)
		var d := {}
		d["info"] = _label_at(v, Vector4(0, 0, 1, 0.2), 18, HORIZONTAL_ALIGNMENT_LEFT)
		d["bars"] = _label_at(v, Vector4(0, 0.82, 1, 1), 18, HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_BOTTOM)
		d["prompt"] = _label_at(v, Vector4(0.02, 0.56, 0.98, 0.66), 19, HORIZONTAL_ALIGNMENT_CENTER)
		d["cross"] = _label_at(v, Vector4(0, 0.45, 1, 0.55), 20, HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER)
		d["cross"].text = "·"
		var map := Map.new()
		map.game = game
		map.idx = mine[i].idx
		map.anchor_left = 1.0
		map.anchor_right = 1.0
		map.anchor_top = 1.0
		map.anchor_bottom = 1.0
		map.offset_left = -196.0
		map.offset_right = -16.0
		map.offset_top = -160.0
		map.offset_bottom = -16.0
		map.clip_contents = true
		map.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(map)
		views.append(d)
	if n == 2:
		var line := ColorRect.new()
		line.color = Color.BLACK
		line.anchor_left = 0.5
		line.anchor_right = 0.5
		line.anchor_bottom = 1.0
		line.offset_left = -3
		line.offset_right = 3
		root.add_child(line)
	clock = _label_at(root, Vector4(0.7, 0.0, 0.99, 0.07), 24, HORIZONTAL_ALIGNMENT_RIGHT)
	objective = _label_at(root, Vector4(0.2, 0.23, 0.8, 0.33) if n == 2 else Vector4(0.2, 0.08, 0.8, 0.16), 19, HORIZONTAL_ALIGNMENT_CENTER)
	objective.add_theme_color_override("font_color", Color(1.0, 0.82, 0.55))
	msg = _label_at(root, Vector4(0.1, 0.67, 0.9, 0.73), 21, HORIZONTAL_ALIGNMENT_CENTER)
	sub = _label_at(root, Vector4(0.15, 0.74, 0.85, 0.82), 23, HORIZONTAL_ALIGNMENT_CENTER)
	sub.add_theme_color_override("font_color", Color(1.0, 0.95, 0.6))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	panel = PanelContainer.new()
	panel.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.025, 0.035, 0.96)
	sb.border_color = Color(0.45, 0.08, 0.06)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	box = VBoxContainer.new()
	box.custom_minimum_size = Vector2(720, 0)
	box.add_theme_constant_override("separation", 3)
	panel.add_child(box)

func _label_at(parent: Control, a: Vector4, size: int, h: int, v := VERTICAL_ALIGNMENT_TOP) -> Label:
	var l := Label.new()
	l.anchor_left = a.x
	l.anchor_top = a.y
	l.anchor_right = a.z
	l.anchor_bottom = a.w
	l.offset_left = 12
	l.offset_top = 8
	l.offset_right = -12
	l.offset_bottom = -8
	l.horizontal_alignment = h
	l.vertical_alignment = v
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	return l

func say(text: String, sec := 4.0) -> void:
	if game.ng and game.ng.on_say(text, sec):
		return
	msg.text = text
	msg_time = sec

func subtitle(text: String, sec: float) -> void:
	sub.text = text
	sub_time = sec

func _process(delta: float) -> void:
	msg_time -= delta
	sub_time -= delta
	if msg_time <= 0.0:
		msg.text = ""
	if sub_time <= 0.0:
		sub.text = ""
	root.visible = game.cutscene == null
	var s: Dictionary = G.state
	var mine: Array = game.local_players()
	for i in views.size():
		var p: CharacterBody3D = mine[i]
		var v: Dictionary = views[i]
		var title: String = G.t("Endlos ", "Endless ") if G.mode == "endless" else ""
		var goal := ""
		if G.chapter == 3:
			goal = "\n" + G.t("Für den Schulleiter: %d / %d €", "For the principal: %d / %d €") % [s["money"], Ch.GOAL]
		var aim := Season.target(G.difficulty, G.chapter)
		goal += "\n" + G.t("Season-Ziel A+: %d / %d €  ·  Kill %s", "Season goal A+: %d / %d €  ·  kill %s") % [Season.counted(s["pending"], s["devil"], aim), aim, "✔" if s["kills"] > 0 else "✘"]
		v["info"].text = "%s%s %d · %s\n%s · %s\n%d €   %s %d\n%s %s%s" % [title, G.t("Nacht", "Night") if game.is_night else G.t("Tag", "Day"), G.night, G.d()[G.lang],
			G.CLASSES[p.class_id][G.lang], game.level.room_name(p.position), s["money"], G.t("Bretter", "Planks"), s["planks"], G.t("Regal", "Shelf"), "/".join(s["shelf"].map(func(x: int) -> String: return str(x))), goal]
		var w: String = p.weapon_name()
		v["bars"].text = "%s %d/%d\n%s %d%%   %s %d%%\n%s\n%s %d   %s %d" % [G.t("Leben", "Health"), ceili(p.hp), int(p.max_hp),
			G.t("Ausdauer", "Stamina"), int(p.stamina * 100), G.t("Lampe", "Light"), int(p.battery * 100), w, G.t("Fallen", "Traps"), s["traps"], G.t("Verbände", "Medkits"), s["medkits"]]
		v["prompt"].text = "" if panel.visible or game.dead else p.looking_at_prompt()
		v["cross"].visible = not panel.visible
	clock.text = "● REC  " + game.clock_text()
	clock.modulate = Color(1.0, 0.35, 0.25) if not game.is_night and game.time_left() < 20.0 else Color.WHITE
	if game.cutscene != null:
		return
	if Input.is_action_just_pressed("p1_pause") or Input.is_action_just_pressed("p2_pause") or (panel.visible and Input.is_action_just_pressed("ui_cancel")):
		if mode in ["pc", "pack", "note", "cards", "pause"]:
			close()
		elif mode == "":
			pause()
	elif G.chapter == 1 and (Input.is_action_just_pressed("p1_cards") or Input.is_action_just_pressed("p2_cards")):
		if mode == "cards":
			close()
		elif mode == "":
			collection()
	elif mode == "note" and not _just_opened and (Input.is_action_just_pressed("p1_use") or Input.is_action_just_pressed("p2_use")):
		close()
	_just_opened = false

func _open(m: String, title: String) -> void:
	mode = m
	_just_opened = true
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# Online läuft die Welt weiter, auch wenn ein Fenster offen ist.
	get_tree().paused = not Net.online()
	_label(title, 30, Color(0.9, 0.25, 0.18))
	_focus.call_deferred()

## Erster Knopf bekommt den Fokus, damit der Controller das Menü bedienen kann.
func _focus() -> void:
	for b in box.find_children("*", "Button", true, false):
		if not b.disabled:
			b.grab_focus()
			return

## Nach einer Änderung des Spielstands offene Listen neu zeichnen.
func refresh() -> void:
	if mode == "pc":
		pc()
	elif mode == "cards":
		collection()

func close() -> void:
	mode = ""
	panel.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _label(text: String, size := 19, col := Color(0.88, 0.86, 0.82)) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	box.add_child(l)
	return l

func _button(text: String, cb: Callable, enabled := true, parent: Node = null) -> void:
	var b := Button.new()
	b.text = text
	b.disabled = not enabled
	b.custom_minimum_size = Vector2(0, 40 if Touch.wanted() else 32)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(cb)
	(parent if parent else box).add_child(b)

func _row(items: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	box.add_child(h)
	for it: Array in items:
		_button(it[0], it[1], it[2], h)
	return h

func pc() -> void:
	var s: Dictionary = G.state
	_open("pc", G.t("BESTELLEN & AUSRÜSTUNG", "ORDERS & GEAR"))
	_label("%s: %d €" % [G.t("Kasse", "Cash"), s["money"]], 22, Color(0.6, 1.0, 0.6))
	var products: Array = Ch.data()["products"]
	for i in products.size():
		var idx := i
		var pr: Array = products[i]
		var total: int = pr[3] * pr[4]
		var row := [[G.t("%d bestellen (%d €)", "Order %d (%d €)") % [pr[4], total], func() -> void: game.buy("stock", Ch.data()["products"][idx][4], total, idx), s["money"] >= total],
			["-", func() -> void: game.price(idx, -1), true], ["+", func() -> void: game.price(idx, 1), true],
			["+10", func() -> void: game.price(idx, 10), true]]
		if G.difficulty == "veryeasy":
			row.append(["+100", func() -> void: game.price(idx, 100), true])
		var h := _row(row)
		var l := Label.new()
		l.text = "%s  L%d R%d  %d €" % [G.t(pr[0], pr[1]), s["stock"][i], s["shelf"][i], s["price"][i]]
		l.custom_minimum_size = Vector2(300, 0)
		l.add_theme_font_size_override("font_size", 16)
		h.add_child(l)
		h.move_child(l, 0)
	_label(G.t("L = Lager, R = Regal. Ausrüstung für die Nacht:", "L = stock, R = shelf. Gear for the night:"), 17, Color(1.0, 0.8, 0.5))
	_row([[G.t("5 Bretter (15 €)", "5 planks (15 €)"), func() -> void: game.buy("planks", 5, 15), s["money"] >= 15],
		[G.t("Bärenfalle (25 €)", "Bear trap (25 €)"), func() -> void: game.buy("traps", 1, 25), s["money"] >= 25],
		[G.t("Verband (20 €)", "Medkit (20 €)"), func() -> void: game.buy("medkits", 1, 20), s["money"] >= 20]])
	_row([[G.t("Schrotflinte (90 €)", "Shotgun (90 €)"), func() -> void: game.buy("shotgun", 1, 90), s["money"] >= 90 and not s["shotgun"]],
		[G.t("4 Patronen (20 €)", "4 shells (20 €)"), func() -> void: game.buy("shells", 4, 20), s["money"] >= 20 and s["shotgun"]],
		[G.t("Alarmglocke (30 €)", "Alarm bell (30 €)"), func() -> void: game.buy("bell", 1, 30), s["money"] >= 30 and not s["bell"]]])
	if G.chapter == 1:
		_row([[G.t("Booster öffnen (Lager %d)", "Open a booster (stock %d)") % s["stock"][0], func() -> void: game.open_pack(), s["stock"][0] > 0],
			[G.t("Sammlung", "Collection"), collection, true]])
	_button(G.t("Schließen (Esc / B)", "Close (Esc / B)"), close)

func pack(cards: Array) -> void:
	_open("pack", G.t("BOOSTER GEÖFFNET", "BOOSTER OPENED"))
	for c: Array in cards:
		_label("%s  [%s]  %d €" % [c[0], c[1], c[2]], 22, c[3])
	_button(G.t("In die Sammlung", "Add to collection"), pc)

func collection() -> void:
	_open("cards", G.t("DEINE SAMMLUNG", "YOUR COLLECTION"))
	var cards: Dictionary = G.state["cards"]
	if cards.is_empty():
		_label(G.t("Noch leer. Öffne Booster am Laden-PC.", "Still empty. Open boosters at the shop PC."))
	var keys := cards.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return cards[a][1] > cards[b][1])
	for k: String in keys.slice(0, 9):
		var name_: String = k
		_button(G.t("%dx %s · %d € · verkaufen", "%dx %s · %d € · sell one") % [cards[k][0], k, cards[k][1]], func() -> void: game.sell_card(name_))
	_button(G.t("Schließen", "Close"), close)

func note(title: String, text: String) -> void:
	if game.ng:
		game.ng.mirror(["note", title, text])
		if game.ng.remote_exec:
			return
	_open("note", title)
	_label(text, 21)
	_button(G.t("Weiter (E / A)", "Continue (E / A)"), close)

## Kurzer farbiger Lichtblitz (Portal).
func flash(col: Color, sec := 0.6) -> void:
	var r := ColorRect.new()
	r.color = col
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	var tw := create_tween()
	tw.tween_property(r, "modulate:a", 0.0, sec)
	tw.tween_callback(r.queue_free)

func pause() -> void:
	_open("pause", G.t("PAUSE", "PAUSED"))
	if Net.online():
		_label(G.t("Online läuft das Spiel weiter.", "Online the game keeps running."), 16, Color(1.0, 0.7, 0.4))
		if Net.is_host():
			_label(G.t("Raum-Code: %s", "Room code: %s") % Net.shown_code() if Net.transport == "relay" else G.t("Deine Adresse: %s", "Your address: %s") % Net.local_addresses(), 22, Color(0.6, 1.0, 0.6))
	_button(G.t("Fortsetzen", "Resume"), close)
	_button(G.t("Vollbild (F11)", "Fullscreen (F11)"), func() -> void: G.toggle_fullscreen())
	_button("Jumpscares: %d%%" % int(G.scare_level * 100), func() -> void:
		G.scare_level = 0.5 if G.scare_level == 1.0 else (0.0 if G.scare_level == 0.5 else 1.0)
		G.save_settings()
		pause())
	if not Net.is_client():
		_button(G.t("Nacht neu starten", "Restart night"), func() -> void: game.restart())
	_button(G.t("Hauptmenü", "Main menu"), func() -> void: game.to_menu())

func end(title: String, text: String, buttons: Array, grade := "") -> void:
	_open("end", title)
	_label(text, 20)
	if grade != "":
		# Die Note groß, der Rest darunter.
		var lines := grade.split("\n")
		_label(lines[0], 34, Color(1.0, 0.8, 0.25))
		_label("\n".join(lines.slice(1)), 17, Color(0.75, 0.9, 1.0))
	for b: Array in buttons:
		_button(b[0], b[1])
