extends Control
## Warnseite, Titelmenü, Kapitel, Klassen, Aussehen, Einstellungen.
## Der Hintergrund ist eine echte 3D-Szene, in der deine Figur mit dem Hund steht.

const NetGame := preload("res://scripts/netgame.gd")

static var warned := false
static var join_code := ""
static var join_ip := ""
var _partner: Dictionary = {}
var _welcomed := false
var _hello := 0.0
var _status: Label
var box: VBoxContainer
var title: Label
var stage: Node3D
var actors: Node3D
var page := ""
var _t := 0.0
var _player := 0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if Net.online():
		Net.close()
		G.coop = false
	get_tree().paused = false
	get_viewport().disable_3d = false
	Scare.clear()
	Audio.stop_chase()
	Audio.play_music("menu")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_stage()
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.012, 0.02, 0.72)
	shade.anchor_bottom = 1.0
	shade.anchor_right = 0.6
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var center := CenterContainer.new()
	center.anchor_bottom = 1.0
	center.anchor_right = 0.6
	add_child(center)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.custom_minimum_size = Vector2(640, 0)
	center.add_child(box)
	var hint := Label.new()
	hint.text = "" if Touch.wanted() else "F11: " + G.t("Vollbild", "Fullscreen")
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	hint.modulate.a = 0.5
	add_child(hint)
	refresh_actors()
	if warned:
		main_page()
	else:
		warning_page()

func _build_stage() -> void:
	stage = Node3D.new()
	add_child(stage)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.008, 0.01, 0.018)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.34, 0.5)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 4.0
	env.glow_enabled = true
	env.ssao_enabled = G.quality > 0
	env.volumetric_fog_enabled = G.quality > 0 and RenderingServer.get_current_rendering_method() == "forward_plus"
	env.volumetric_fog_density = 0.03
	we.environment = env
	stage.add_child(we)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.25, 3.7)
	cam.fov = 45.0
	stage.add_child(cam)
	cam.make_current()
	B.box(stage, Vector3(0, -0.1, 0), Vector3(10, 0.2, 7), Tex.mat("planks", Color(0.6, 0.45, 0.32), 0.6, 0.5), false)
	B.box(stage, Vector3(0, 2.0, -2.0), Vector3(10, 4.0, 0.2), Tex.mat("wallpaper", Color(0.6, 0.5, 0.4), 0.6), false)
	# Fenster mit kaltem Licht und einer Gestalt davor
	B.box(stage, Vector3(2.6, 1.7, -1.88), Vector3(1.3, 1.5, 0.04), B.mat(Color(0.12, 0.18, 0.32), 0.2, 0.7), false)
	B.box(stage, Vector3(2.6, 1.7, -1.84), Vector3(0.06, 1.5, 0.04), Tex.mat("planks", Color(0.2, 0.14, 0.1), 1.0), false)
	B.box(stage, Vector3(2.6, 1.7, -1.84), Vector3(1.3, 0.06, 0.04), Tex.mat("planks", Color(0.2, 0.14, 0.1), 1.0), false)
	B.ball(stage, Vector3(2.85, 1.85, -1.86), 0.14, B.mat(Color(0.005, 0.005, 0.005))).scale.z = 0.1
	B.box(stage, Vector3(2.85, 1.35, -1.855), Vector3(0.45, 0.7, 0.02), B.mat(Color(0.005, 0.005, 0.005)), false)
	B.light(stage, Vector3(0.4, 2.5, 1.2), Color(1.0, 0.75, 0.48), 2.2, 6.0, true)
	B.light(stage, Vector3(2.8, 1.8, -1.2), Color(0.4, 0.55, 1.0), 1.8, 4.0)
	B.light(stage, Vector3(0.2, 1.2, 2.2), Color(0.85, 0.88, 1.0), 0.5, 5.0)
	actors = Node3D.new()
	stage.add_child(actors)

## Figur und Hund neu aufbauen.
func refresh_actors(player := 0) -> void:
	_player = player
	for c in actors.get_children():
		actors.remove_child(c)
		c.queue_free()
	var f := Figure.make(G.looks[player], G.classes[player])
	f.position = Vector3(1.35, 0, 0)
	actors.add_child(f)
	var dog: Node3D = preload("res://scripts/dog.gd").model(G.DOG_COLORS[G.dog["color"]])
	dog.position = Vector3(2.1, 0, 0.3)
	dog.rotation.y = -0.6
	actors.add_child(dog)

func _process(delta: float) -> void:
	_t += delta
	if Net.online():
		_lobby(delta)
	if is_instance_valid(title):
		title.modulate.a = 0.25 if randf() < 0.012 else 0.9 + 0.1 * sin(_t * 2.0)
	if actors.get_child_count() > 0:
		actors.get_child(0).rotation.y = -0.25 + sin(_t * 0.5) * 0.45
	if Input.is_action_just_pressed("ui_cancel") and page != "main" and page != "warn":
		if Net.online():
			Net.close()
			online_page()
		else:
			main_page()

func _clear(p: String) -> void:
	page = p
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	_focus.call_deferred()

## Fokus für Controller-Bedienung.
func _focus() -> void:
	for b in box.find_children("*", "Button", true, false):
		if not b.disabled and b.is_inside_tree():
			b.grab_focus()
			return

func _label(text: String, size := 18, col := Color(0.8, 0.8, 0.82)) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	box.add_child(l)
	return l

func _button(text: String, cb: Callable, enabled := true, parent: Node = null) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not enabled
	b.custom_minimum_size = Vector2(0, 36)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(func() -> void:
		Audio.play("click")
		cb.call())
	(parent if parent else box).add_child(b)
	return b

func warning_page() -> void:
	_clear("warn")
	_label(G.t("WARNUNG", "WARNING"), 40, Color(0.85, 0.15, 0.1))
	_label(G.t("Dieses Spiel enthält laute Schreckmomente, Lichtblitze und Gewalt.\nSpiel am besten mit Kopfhörern und im Dunkeln.\n\nInspiriert vom ungeklärten Fall Hinterkaifeck (Bayern, 1922).\nOrte, Figuren und Täter im Spiel sind frei erfunden.",
		"This game contains loud jumpscares, flashes and violence.\nBest played with headphones, in the dark.\n\nInspired by the unsolved Hinterkaifeck case (Bavaria, 1922).\nThe places, characters and killers are fiction."), 20)
	_button(G.t("Ich verstehe", "I understand"), func() -> void:
		warned = true
		main_page())
	_button("Deutsch / English", func() -> void:
		_swap_lang()
		warning_page())

func _swap_lang() -> void:
	G.lang = "en" if G.lang == "de" else "de"
	G.save_settings()

func main_page() -> void:
	_clear("main")
	title = _label("FEARS OF GRINDING", 54, Color(0.86, 0.1, 0.06))
	var rank := Season.title_text()
	_label(G.t("Tagsüber verkaufst du. Nachts wollen sie dich holen.", "By day you sell. By night they come for you.") + ("" if rank == "" else "\n« %s »" % rank), 17)
	if not G.state.is_empty():
		var where: String = G.t("Endlos", "Endless") if G.mode == "endless" else G.t("Kapitel %d", "Chapter %d") % G.chapter
		_button(G.t("Weiter (%s, Nacht %d)", "Continue (%s, night %d)") % [where, G.night], func() -> void: _start(G.chapter, G.night, false, G.mode))
	_button(G.t("Kapitel & Nächte", "Chapters & nights"), chapter_page)
	_button(G.t("Endlos-Modus (Rekord: %d Nächte)", "Endless mode (record: %d nights)") % G.best_endless, func() -> void: _start(1, 1, true, "endless"))
	_button(G.t("SEASON 1: START GRINDING  ·  Stufe %d", "SEASON 1: START GRINDING  ·  tier %d") % Season.tier(), season_page).add_theme_color_override("font_color", Color(1.0, 0.8, 0.3))
	_button(G.t("Geheime Enden  %d/30", "Secret endings  %d/30") % G.secrets.size(), secrets_page).add_theme_color_override("font_color", Color(0.75, 0.6, 1.0))
	_button(G.t("ONLINE-KOOP mit Freund", "ONLINE CO-OP with a friend"), online_page).add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
	if not OS.has_feature("mobile"):
		_button(G.t("Spieler: ", "Players: ") + (G.t("2 (Splitscreen mit Controller)", "2 (split screen with controller)") if G.coop else "1"), func() -> void:
			G.coop = not G.coop
			G.build_input()
			main_page())
	if G.coop and Input.get_connected_joypads().is_empty():
		_label(G.t("Noch kein Controller erkannt. Bitte Xbox-Controller anschließen.", "No controller detected yet. Plug in an Xbox controller."), 15, Color(1.0, 0.6, 0.2))
	var row := HBoxContainer.new()
	box.add_child(row)
	_button(G.t("Klasse: ", "Class: ") + String(G.cls(0)[G.lang]) + (" / " + String(G.cls(1)[G.lang]) if G.coop else ""), func() -> void: class_page(0), true, row)
	_button(G.t("Aussehen & Hund", "Appearance & dog"), func() -> void: look_page(0), true, row)
	_button(G.t("Schwierigkeit: ", "Difficulty: ") + String(G.d()[G.lang]), func() -> void:
		_next_difficulty()
		main_page())
	var row2 := HBoxContainer.new()
	box.add_child(row2)
	_button(G.t("Einstellungen", "Settings"), settings_page, true, row2)
	_button(G.t("Steuerung", "Controls"), controls_page, true, row2)
	if not OS.has_feature("mobile"):
		_button(G.t("Beenden", "Quit"), func() -> void: get_tree().quit(), true, row2)
	refresh_actors(0)

func _next_difficulty() -> void:
	var keys := G.DIFF.keys()
	G.difficulty = keys[(keys.find(G.difficulty) + 1) % keys.size()]
	G.save_settings()

# ---------------------------------------------------------------- Season

func season_page() -> void:
	_clear("season")
	_label("SEASON 1: START GRINDING", 34, Color(1.0, 0.78, 0.25))
	var tier := Season.tier()
	var xp := int(G.season["xp"])
	_label(G.t("Stufe %d von %d   ·   %d XP   ·   beste Note: %s   ·   %d Nächte gewertet", "Tier %d of %d   ·   %d XP   ·   best grade: %s   ·   %d nights graded") % [tier, Season.TIERS, xp, G.season["best"] if G.season["nights"] > 0 else "–", G.season["nights"]], 17)
	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = Season.XP_PER_TIER
	bar.value = Season.XP_PER_TIER if tier >= Season.TIERS else xp % Season.XP_PER_TIER
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	box.add_child(bar)
	var list := ""
	for i in range(maxi(0, mini(tier - 1, Season.TIERS - 8)), mini(Season.TIERS, maxi(0, mini(tier - 1, Season.TIERS - 8)) + 8)):
		list += "%s  %2d   %s\n" % ["✔" if i < tier else "·", i + 1, Season.describe(i)]
	_label(list.strip_edges(), 16, Color(0.85, 0.85, 0.9))
	_label(G.t("So wirst du benotet (pro geschaffter Nacht):", "How you are graded (per night you survive):"), 16, Color(1.0, 0.8, 0.5))
	_label(G.t("Das meiste zählt der Umsatz, dazu 1 Kill und unverletzt bleiben. A+ = Umsatzziel erreicht UND mindestens 1 Kill. Sterben = F, 0 XP. Teufelsgeld zählt nur halb.",
		"Revenue counts most, plus 1 kill and staying unhurt. A+ = revenue goal reached AND at least 1 kill. Dying = F, 0 XP. Devil money only counts half."), 15)
	var table := G.t("A+ ab … € Umsatz (Kapitel 1 / 2 / 3 / 4 / 5 / 6); in Kapitel 4 zählt das gefundene Geld\n", "A+ from … € revenue (chapter 1 / 2 / 3 / 4 / 5 / 6); chapter 4 counts the money you find\n")
	for d: String in G.DIFF:
		var t: Array = Season.TARGETS[d]
		table += "%s: %s  ·  A+ = %d XP\n" % [G.DIFF[d][G.lang], " / ".join(t.map(func(v: int) -> String: return str(v))), roundi(Season.BASE_XP["A+"] * Season.DIFF_XP[d])]
	_label(table.strip_edges(), 13, Color(0.65, 0.65, 0.72))
	_button(G.t("Zurück", "Back"), main_page)

# ---------------------------------------------------------------- Online

func online_page() -> void:
	_clear("online")
	_label(G.t("ONLINE-KOOP (2 SPIELER)", "ONLINE CO-OP (2 PLAYERS)"), 32, Color(0.55, 0.85, 1.0))
	_label(G.t("Beide brauchen dieselbe Spielversion. Du bringst deine Klasse und dein Aussehen mit:\n%s", "Both need the same game version. You bring your class and look:\n%s") % G.cls(0)[G.lang], 15)
	if Net.error != "":
		_label(Net.error, 16, Color(1.0, 0.5, 0.3))
	_label(G.t("Spiel eröffnen (du bist Host, dein Spielstand zählt):", "Host a game (your save is used):"), 16, Color(1.0, 0.8, 0.5))
	_button(G.t("Raum-Code erzeugen (übers Internet)", "Create a room code (over the internet)"), func() -> void:
		Net.host_relay()
		lobby_page())
	_button(G.t("Direkt hosten (gleiches WLAN / VPN / Portfreigabe)", "Host directly (same Wi-Fi / VPN / port forward)"), func() -> void:
		if Net.host_direct():
			lobby_page()
		else:
			online_page())
	_label(G.t("Beitreten:", "Join:"), 16, Color(1.0, 0.8, 0.5))
	var row := HBoxContainer.new()
	box.add_child(row)
	var code := _edit(row, join_code, G.t("Raum-Code, z. B. 1-ABC234", "Room code, e.g. 1-ABC234"), func(t: String) -> void: join_code = t)
	code.max_length = 10
	_button(G.t("Mit Code beitreten", "Join with code"), func() -> void:
		if Net.join_relay(join_code):
			lobby_page()
		else:
			online_page(), true, row)
	var row2 := HBoxContainer.new()
	box.add_child(row2)
	_edit(row2, join_ip, G.t("IP-Adresse des Hosts", "Host IP address"), func(t: String) -> void: join_ip = t)
	_button(G.t("Per IP beitreten", "Join by IP"), func() -> void:
		if join_ip.strip_edges() != "" and Net.join_direct(join_ip):
			lobby_page()
		else:
			online_page(), true, row2)
	_button(G.t("Zurück", "Back"), main_page)

func _edit(parent: Node, text: String, hint: String, cb: Callable) -> LineEdit:
	var e := LineEdit.new()
	e.text = text
	e.placeholder_text = hint
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.custom_minimum_size = Vector2(300, 40)
	e.add_theme_font_size_override("font_size", 18)
	e.text_changed.connect(cb)
	parent.add_child(e)
	return e

func lobby_page() -> void:
	_clear("lobby")
	if has_meta("shown"):
		remove_meta("shown")
	_partner = {}
	_welcomed = false
	_hello = 0.0
	_draw_lobby()

func _draw_lobby() -> void:
	_clear("lobby")
	_label(G.t("WARTERAUM", "LOBBY"), 32, Color(0.55, 0.85, 1.0))
	if Net.is_host():
		if Net.transport == "relay":
			_label(G.t("Schick deinem Freund diesen Code:", "Send your friend this code:"), 18)
			_label(Net.shown_code() if Net.ready_to_share else "…", 52, Color(0.6, 1.0, 0.6))
		else:
			_label(G.t("Deine Adresse(n), Port %d (UDP):", "Your address(es), port %d (UDP):") % Net.PORT, 18)
			_label(Net.local_addresses(), 28, Color(0.6, 1.0, 0.6))
	_status = _label("", 17, Color(1.0, 0.85, 0.5))
	if Net.is_host():
		if _partner.is_empty():
			_label(G.t("Noch niemand da.", "Nobody here yet."), 16)
		else:
			_label(G.t("Dein Freund ist da! Klasse: %s", "Your friend is here! Class: %s") % G.CLASSES[_partner["cls"]][G.lang], 19, Color(0.6, 1.0, 0.6))
		var c := Ch.data()
		_button(G.t("Kapitel: %s", "Chapter: %s") % c[G.lang], func() -> void:
			G.chapter = G.chapter % Ch.ALL.size() + 1
			G.night = 1
			G.mode = "story"
			G.state = {}
			_draw_lobby())
		_button(G.t("Nacht: %d", "Night: %d") % G.night, func() -> void:
			G.night = G.night % maxi(1, G.unlocks[G.chapter - 1]) + 1
			_draw_lobby())
		_button(G.t("Schwierigkeit: %s", "Difficulty: %s") % G.d()[G.lang], func() -> void:
			G.difficulty = G.DIFF.keys()[(G.DIFF.keys().find(G.difficulty) + 1) % G.DIFF.size()]
			_draw_lobby())
		_button(G.t("SPIEL STARTEN", "START GAME"), _start_online, not _partner.is_empty())
	else:
		_label(G.t("Warte, bis der Host startet.", "Waiting for the host to start.") if _welcomed else G.t("Suche den Host …", "Looking for the host …"), 19)
	_button(G.t("Abbrechen", "Cancel"), func() -> void:
		Net.close()
		G.load_all()
		online_page())

func _lobby(delta: float) -> void:
	if page != "lobby":
		return
	if is_instance_valid(_status) and Net.ready_to_share and not Net.active:
		_status.text = G.t("Warte auf deinen Freund …", "Waiting for your friend …") if Net.is_host() else G.t("Suche den Host …", "Looking for the host …")
	elif is_instance_valid(_status):
		_status.text = G.t("Verbunden", "Connected") + ("  ·  %d ms" % Net.ping_ms if Net.ping_ms > 0 else "") if Net.active else G.t("Verbinde …", "Connecting …")
	if Net.is_host() and Net.ready_to_share and not has_meta("shown"):
		set_meta("shown", true)
		_draw_lobby()
	if Net.is_client() and not _welcomed:
		_hello -= delta
		if _hello <= 0.0:
			_hello = 1.0
			Net.send({"t": "hello", "cls": G.classes[0], "look": G.looks[0]})
	while not Net.inbox.is_empty():
		var m: Dictionary = Net.inbox.pop_front()
		match m["t"]:
			"hello":
				if Net.is_host() and G.CLASSES.has(m.get("cls", "")):
					var fresh := _partner.is_empty()
					_partner = m
					Net.send({"t": "welcome"})
					if fresh:
						Audio.play("bell", -6.0)
						_draw_lobby()
			"welcome":
				if not _welcomed:
					_welcomed = true
					_draw_lobby()
			"start":
				if Net.is_client():
					NetGame.apply_start(m)
					get_tree().change_scene_to_file("res://scenes/game.tscn")
					return
			"gone":
				if Net.is_host():
					_partner = {}
					_draw_lobby()
				else:
					var why: String = m.get("reason", "")
					Net.close()
					Net.error = why
					online_page()
					return
	if not Net.online():
		online_page()

func _start_online() -> void:
	G.looks[1] = _partner["look"]
	G.classes[1] = _partner["cls"]
	G.coop = true
	if G.state.is_empty():
		G.state = G.new_state()
		if G.night >= 3:
			G.state["money"] += _cushion(G.chapter, G.night)
	G.save_game()
	Net.gen += 1
	Net.send(NetGame.start_data())
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _start(chapter: int, night: int, fresh: bool, mode: String) -> void:
	var same := G.chapter == chapter and G.mode == mode
	G.chapter = chapter
	G.night = night
	G.mode = mode
	if fresh or not same or G.state.is_empty():
		G.state = G.new_state()
		if night >= 3 and mode == "story":
			# Wer später einsteigt, bekommt ein Startpolster.
			G.state["money"] += _cushion(chapter, night)
	G.save_game()
	get_tree().change_scene_to_file("res://scenes/game.tscn")

## Startpolster für alle, die erst später einsteigen.
func _cushion(chapter: int, night: int) -> int:
	var bonus: int = Ch.data(chapter)["bonus"]
	return bonus * (night - 1) if chapter == 3 else bonus

func chapter_page() -> void:
	_clear("chapters")
	_label(G.t("KAPITEL", "CHAPTERS"), 34, Color(0.82, 0.1, 0.07))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	box.add_child(grid)
	for i in Ch.ALL.size():
		var n := i + 1
		var c := Ch.data(n)
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(cell)
		_button(c[G.lang], func() -> void: episode_page(n), true, cell)
		var info := Label.new()
		info.text = G.t(c["info"][0], c["info"][1])
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.custom_minimum_size = Vector2(260, 40)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		info.add_theme_font_size_override("font_size", 13)
		info.add_theme_color_override("font_color", Color(0.6, 0.6, 0.65))
		cell.add_child(info)
	_button(G.t("Zurück", "Back"), main_page)

# ---------------------------------------------------------------- Geheime Enden

func secrets_page(chapter := 1) -> void:
	_clear("secrets")
	_label(G.t("GEHEIME ENDEN  %d/%d", "SECRET ENDINGS  %d/%d") % [G.secrets.size(), SecretData.ALL.size()], 30, Color(0.7, 0.5, 1.0))
	var tabs := HBoxContainer.new()
	box.add_child(tabs)
	for n in range(1, Ch.ALL.size() + 1):
		var b := _button("%d (%d/5)" % [n, SecretData.found_in(n)], func() -> void: secrets_page(n), true, tabs)
		if n == chapter:
			b.add_theme_color_override("font_color", Color(1.0, 0.8, 0.3))
	_label(Ch.data(chapter)[G.lang], 18)
	for e: Dictionary in SecretData.ALL:
		if e["chapter"] != chapter:
			continue
		if e["id"] in G.secrets:
			_label("✔ %s" % G.t(e["title"][0], e["title"][1]), 17, Color(0.6, 1.0, 0.6))
			_label(G.t(e["text"][0], e["text"][1]), 13)
		else:
			_label("✘ ???", 17, Color(0.6, 0.6, 0.65))
			_label(G.t("Hinweis: ", "Hint: ") + G.t(e["hint"][0], e["hint"][1]), 13, Color(0.75, 0.65, 0.9))
	_button(G.t("Zurück", "Back"), main_page)

func episode_page(chapter := 1) -> void:
	_clear("episodes")
	var c := Ch.data(chapter)
	_label(c[G.lang], 30, Color(0.82, 0.1, 0.07))
	var titles: Array = c["titles"]
	for i in titles.size():
		var n := i + 1
		_button("%s %d: %s" % [G.t("Nacht", "Night"), n, G.t(titles[i][0], titles[i][1])],
			func() -> void: _start(chapter, n, n != G.night or chapter != G.chapter, "story"), n <= G.unlocks[chapter - 1])
	_button(G.t("Zurück", "Back"), chapter_page)

func class_page(player: int) -> void:
	_clear("class")
	_label(G.t("KLASSE · SPIELER %d", "CLASS · PLAYER %d") % (player + 1), 32, Color(0.82, 0.1, 0.07))
	_label(G.t("Konto: %d € (Verdienst aus geschafften Nächten)", "Bank: %d € (earnings from nights you survived)") % G.bank, 17, Color(0.6, 1.0, 0.6))
	for id: String in G.CLASSES:
		var c: Dictionary = G.CLASSES[id]
		var text: String = c[G.lang]
		if not id in G.owned:
			text += G.t("  ·  kaufen: %d €", "  ·  buy: %d €") % c["cost"]
		if G.classes[player] == id:
			text = "> " + text + " <"
		_button(text, func() -> void:
			if G.buy_class(id):
				G.classes[player] = id
				G.save_settings()
				if id == "gott":
					Audio.say("gott_hallo")
				elif id == "teufel":
					Audio.say("teufel_hallo")
			else:
				Audio.play("deny")
			class_page(player))
		_label(c["desc_" + G.lang], 14, Color(0.6, 0.6, 0.65))
	if G.coop:
		_button(G.t("Spieler wechseln", "Switch player"), func() -> void: class_page(1 - player))
	_button(G.t("Zurück", "Back"), main_page)
	refresh_actors(player)

func look_page(player: int) -> void:
	_clear("look")
	_label(G.t("AUSSEHEN · SPIELER %d", "APPEARANCE · PLAYER %d") % (player + 1), 30, Color(0.82, 0.1, 0.07))
	var look: Dictionary = G.looks[player]
	var redraw := func() -> void:
		G.save_settings()
		look_page(player)
	_button(G.t("Körper: ", "Body: ") + (G.t("Frau", "female") if look["body"] == 1 else G.t("Mann", "male")), func() -> void:
		look["body"] = 1 - look["body"]
		redraw.call())
	# Gesperrte Sachen aus der Season werden beim Durchschalten übersprungen.
	var jackets: Array = range(G.JACKETS.size()) + Season.EXTRA_JACKETS.keys().filter(func(v: int) -> bool: return Season.unlocked("jacket", v))
	var hats: Array = [0, 1, 2, 3] + [4, 5, 6, 7].filter(func(v: int) -> bool: return Season.unlocked("hat", v))
	var torches: Array = [0] + [1, 2, 3, 4].filter(func(v: int) -> bool: return Season.unlocked("torch", v))
	var bats: Array = [0] + [1, 2, 3].filter(func(v: int) -> bool: return Season.unlocked("skin", v))
	var opts := [["jacket", G.t("Jacke", "Jacket"), jackets], ["pants", G.t("Hose", "Pants"), range(4)], ["skin", G.t("Hautfarbe", "Skin"), range(4)],
		["hair", G.t("Haarfarbe", "Hair"), range(5)], ["hat", G.t("Kopfbedeckung", "Headwear"), hats], ["torch", G.t("Lampenfarbe", "Torch colour"), torches],
		["bat", G.t("Schläger", "Bat"), bats]]
	var grid := GridContainer.new()
	grid.columns = 2
	box.add_child(grid)
	for o: Array in opts:
		var key: String = o[0]
		var list: Array = o[2]
		var at: int = maxi(0, list.find(look[key]))
		var shown := "%d / %d" % [at + 1, list.size()]
		if key == "hat":
			shown = G.t(Season.HATS[look[key]][0], Season.HATS[look[key]][1])
		elif key == "torch":
			shown = G.t(Season.TORCHES[look[key]][0], Season.TORCHES[look[key]][1])
		elif key == "bat":
			shown = G.t(Season.SKINS[look[key]][0], Season.SKINS[look[key]][1])
		_button("%s: %s" % [o[1], shown], func() -> void:
			look[key] = list[(at + 1) % list.size()]
			redraw.call(), true, grid)
	_button(G.t("Brille: ", "Glasses: ") + (G.t("ja", "yes") if look["glasses"] else G.t("nein", "no")), func() -> void:
		look["glasses"] = not look["glasses"]
		redraw.call(), true, grid)
	var dogs: Array = [0, 1, 2, 3] + [4, 5].filter(func(v: int) -> bool: return Season.unlocked("dog", v))
	var d_at: int = maxi(0, dogs.find(G.dog["color"]))
	_button(G.t("Hundefarbe: ", "Dog colour: ") + "%d / %d" % [d_at + 1, dogs.size()], func() -> void:
		G.dog["color"] = dogs[(d_at + 1) % dogs.size()]
		redraw.call(), true, grid)
	_button(G.t("Hundename: ", "Dog name: ") + G.DOG_NAMES[G.dog["name"]], func() -> void:
		G.dog["name"] = (G.dog["name"] + 1) % G.DOG_NAMES.size()
		redraw.call(), true, grid)
	_label(G.t("Mehr Jacken, Hüte, Lampenfarben und Skins gibt es im Season-Pass.", "More jackets, hats, torch colours and skins come from the season pass."), 14, Color(0.6, 0.6, 0.65))
	if G.coop:
		_button(G.t("Spieler wechseln", "Switch player"), func() -> void: look_page(1 - player))
	_button(G.t("Zurück", "Back"), main_page)
	refresh_actors(player)

func _slider(text: String, value: float, lo: float, hi: float, cb: Callable) -> void:
	_label(text, 17)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.value = value
	s.value_changed.connect(cb)
	box.add_child(s)

func settings_page() -> void:
	_clear("settings")
	_label(G.t("EINSTELLUNGEN", "SETTINGS"), 32, Color(0.82, 0.1, 0.07))
	_button(G.t("Grafik: ", "Graphics: ") + [G.t("Niedrig", "Low"), G.t("Hoch", "High"), G.t("Ultra (starke Grafikkarte)", "Ultra (strong GPU)")][G.quality], func() -> void:
		G.quality = (G.quality + 1) % 3
		G.save_settings()
		settings_page())
	_slider(G.t("Musik", "Music"), G.music_vol, 0.0, 1.0, func(v: float) -> void:
		G.music_vol = v
		Audio.apply_volume()
		G.save_settings())
	_slider(G.t("Effekte", "Effects"), G.sfx_vol, 0.0, 1.0, func(v: float) -> void:
		G.sfx_vol = v
		Audio.apply_volume()
		G.save_settings())
	_slider(G.t("Mausempfindlichkeit", "Mouse sensitivity"), G.sensitivity, 0.3, 2.5, func(v: float) -> void:
		G.sensitivity = v
		G.save_settings())
	var names := {1.0: G.t("voll", "full"), 0.5: G.t("reduziert", "reduced"), 0.0: G.t("aus", "off")}
	_button("Jumpscares: " + String(names.get(G.scare_level, "?")), func() -> void:
		G.scare_level = 0.5 if G.scare_level == 1.0 else (0.0 if G.scare_level == 0.5 else 1.0)
		G.save_settings()
		settings_page())
	_button(G.t("Blut: ", "Blood: ") + (G.t("an", "on") if G.blood else G.t("aus", "off")), func() -> void:
		G.blood = not G.blood
		G.save_settings()
		settings_page())
	_button(G.t("VHS-Kamera-Look: ", "VHS camera look: ") + (G.t("an", "on") if G.vhs else G.t("aus", "off")), func() -> void:
		G.vhs = not G.vhs
		G.save_settings()
		settings_page())
	_button("Deutsch / English", func() -> void:
		_swap_lang()
		settings_page())
	_button(G.t("Touch-Steuerung: ", "Touch controls: ") + [G.t("automatisch", "automatic"), G.t("an", "on"), G.t("aus", "off")][G.touch], func() -> void:
		G.touch = (G.touch + 1) % 3
		G.save_settings()
		G.build_input()
		settings_page())
	if not OS.has_feature("mobile"):
		_button(G.t("Vollbild (F11)", "Fullscreen (F11)"), func() -> void: G.toggle_fullscreen())
	_button(G.t("Zurück", "Back"), main_page)

func controls_page() -> void:
	_clear("controls")
	_label(G.t("STEUERUNG", "CONTROLS"), 32, Color(0.82, 0.1, 0.07))
	if Touch.wanted():
		_label(G.t("TOUCH (iPad)\nLinke Bildschirmhälfte: Stick zum Laufen · rechte Hälfte wischen: umsehen\nE benutzen · Faust angreifen · ▼ ducken · » rennen · Sonne Lampe\n1/2 Waffe wechseln · Falle · + Verband · Karten · II Pause",
			"TOUCH (iPad)\nLeft half: virtual stick to walk · drag on the right half: look around\nE use · fist attack · ▼ crouch · » run · sun torch\n1/2 switch weapon · trap · + medkit · cards · II pause"), 18)
		_button(G.t("Zurück", "Back"), main_page)
		return
	_label(G.t("SPIELER 1 (Tastatur & Maus)\nWASD bewegen · Maus umsehen · Shift rennen · Strg ducken\nE benutzen · F Lampe · Linksklick angreifen · 1/2 Waffe\nG Falle · H Verband · Tab Sammlung · Esc Pause · F11 Vollbild\n\nSPIELER 2 (Xbox-360-Controller)\nLinker Stick bewegen · Rechter Stick umsehen · LT rennen\nA benutzen · Y Lampe · RT/RB angreifen · Steuerkreuz Waffe\nLB Falle · X Verband · Back Sammlung · Start Pause · B zurück\n\nAllein kannst du auch nur mit Controller spielen.",
		"PLAYER 1 (keyboard & mouse)\nWASD move · mouse look · Shift run · Ctrl crouch\nE use · F light · left click attack · 1/2 weapon\nG trap · H medkit · Tab cards · Esc pause · F11 fullscreen\n\nPLAYER 2 (Xbox 360 controller)\nLeft stick move · right stick look · LT run\nA use · Y light · RT/RB attack · D-pad weapon\nLB trap · X medkit · Back cards · Start pause · B back\n\nSolo you can also play with just a controller."), 18)
	_button(G.t("Zurück", "Back"), main_page)
