extends Node
## Globale Einstellungen, Sprache, Eingaben, F11 und Spielstand.

const SETTINGS := "user://settings.cfg"
const SAVE := "user://save.cfg"

const CLASSES := {
	"schlaeger": {"de": "Schläger", "en": "Brawler", "cost": 0, "desc_de": "Doppelter Nahkampfschaden, +30 Leben, schnellere Schläge.", "desc_en": "Double melee damage, +30 health, faster swings.",
		"start": 80, "money": 1.0, "luck": 1.0, "melee": 2.0, "hp": 130.0, "speed": 1.0, "harm": 1.0},
	"glueck": {"de": "Glückspilz", "en": "Lucky One", "cost": 0, "desc_de": "Startet mit 200 €. Viel Glück: Kunden schlucken höhere Preise, bessere Karten.", "desc_en": "Starts with 200 €. Lucky: customers accept higher prices, better cards.",
		"start": 200, "money": 1.0, "luck": 1.5, "melee": 1.0, "hp": 100.0, "speed": 1.0, "harm": 1.0},
	"waage": {"de": "Die Waage", "en": "The Scales", "cost": 0, "desc_de": "Alle Vorteile +15 %: Geld, Glück, Schaden, Leben, Tempo.", "desc_en": "All advantages +15%: money, luck, damage, health, speed.",
		"start": 92, "money": 1.15, "luck": 1.15, "melee": 1.15, "hp": 115.0, "speed": 1.15, "harm": 1.0},
	"teufel": {"de": "Der Teufel", "en": "The Devil", "cost": 1500, "desc_de": "Teufelsstab: trifft Schuldige und Unschuldige. Jedes Opfer bringt +666 €.", "desc_en": "Devil's staff: hits the guilty and the innocent. Every victim gives +666 €.",
		"start": 80, "money": 1.0, "luck": 1.0, "melee": 1.0, "hp": 100.0, "speed": 1.05, "harm": 1.0},
	"gott": {"de": "GOTT", "en": "GOD", "cost": 3000, "desc_de": "+30 % auf alles Positive, -15 % auf alles Negative. Göttliche Stimme und Gewand.", "desc_en": "+30% on everything positive, -15% on everything negative. Divine voice and robe.",
		"start": 104, "money": 1.3, "luck": 1.3, "melee": 1.3, "hp": 130.0, "speed": 1.3, "harm": 0.85},
}

const JACKETS := [Color(0.35, 0.05, 0.05), Color(0.07, 0.14, 0.3), Color(0.08, 0.22, 0.1), Color(0.3, 0.22, 0.05), Color(0.08, 0.08, 0.09), Color(0.35, 0.12, 0.28), Color(0.6, 0.6, 0.58)]
const PANTS := [Color(0.07, 0.1, 0.18), Color(0.05, 0.05, 0.05), Color(0.2, 0.16, 0.1), Color(0.25, 0.26, 0.28)]
const SKINS := [Color(0.85, 0.65, 0.52), Color(0.72, 0.5, 0.36), Color(0.5, 0.32, 0.2), Color(0.3, 0.18, 0.11)]
const HAIRS := [Color(0.08, 0.05, 0.03), Color(0.35, 0.2, 0.08), Color(0.75, 0.55, 0.2), Color(0.5, 0.1, 0.03), Color(0.55, 0.55, 0.55)]
const DOG_COLORS := [Color(0.45, 0.27, 0.1), Color(0.06, 0.05, 0.05), Color(0.75, 0.65, 0.45), Color(0.7, 0.7, 0.68), Color(0.02, 0.02, 0.03), Color(0.85, 0.55, 0.08)]
const DOG_NAMES := ["Bello", "Rex", "Luna", "Nero", "Krümel", "Wotan"]

const DIFF := {
	"veryeasy": {"de": "Superleicht", "en": "Super easy", "speed": 0.65, "sight": 7.0, "damage": 8, "hp": 0.5, "money": 250, "battery": 40.0, "scare_cd": 30.0, "stamina": 3.0},
	"easy": {"de": "Leicht", "en": "Easy", "speed": 0.82, "sight": 9.0, "damage": 18, "hp": 0.7, "money": 120, "battery": 14.0, "scare_cd": 30.0, "stamina": 1.4},
	"normal": {"de": "Mittel", "en": "Medium", "speed": 1.0, "sight": 12.0, "damage": 30, "hp": 1.0, "money": 80, "battery": 9.0, "scare_cd": 18.0, "stamina": 1.0},
	"hard": {"de": "SCHWER", "en": "HARD", "speed": 1.1, "sight": 14.5, "damage": 40, "hp": 1.25, "money": 65, "battery": 7.0, "scare_cd": 13.0, "stamina": 0.85},
	"nightmare": {"de": "Alptraum", "en": "Nightmare", "speed": 1.2, "sight": 17.0, "damage": 50, "hp": 1.5, "money": 50, "battery": 5.0, "scare_cd": 9.0, "stamina": 0.7},
}

var lang := "en"
var difficulty := "normal"
var sensitivity := 1.0
var music_vol := 0.8
var sfx_vol := 1.0
var scare_level := 1.0
var blood := true
var fullscreen := false
var night := 1
var chapter := 1
var unlocks: Array = [1, 1, 1, 1, 1, 1]
var secrets: Array = []      # gefundene geheime Enden
var quality := 1
var state: Dictionary = {}
var mode := "story"
var coop := false
var vhs := true
var bank := 0
var owned: Array = ["schlaeger", "glueck", "waage"]
var classes: Array = ["waage", "schlaeger"]
var looks: Array = [{"jacket": 0, "pants": 0, "skin": 0, "hair": 1, "hat": 1, "glasses": false}, {"jacket": 1, "pants": 1, "skin": 1, "hair": 0, "hat": 0, "glasses": true}]
var dog := {"color": 0, "name": 0}
var best_endless := 0
var season := {"xp": 0, "nights": 0, "best": "F", "title": -1}
var touch := 0  # Touch-Steuerung: 0 automatisch, 1 an, 2 aus

## Jackenfarbe, auch die freigeschalteten aus der Season.
func jacket(i: int) -> Color:
	return JACKETS[i] if i < JACKETS.size() else Season.EXTRA_JACKETS.get(i, JACKETS[0])

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	lang = "de"
	build_input()
	Input.joy_connection_changed.connect(func(_d: int, _c: bool) -> void: build_input())
	load_all()
	build_input()
	if fullscreen:
		get_window().mode = Window.MODE_FULLSCREEN

## Spieler 1: Tastatur und Maus (allein auch Controller). Spieler 2: Controller.
func build_input() -> void:
	var pads := Input.get_connected_joypads()
	var p2_device: int = pads[0] if not pads.is_empty() else 0
	var keys := {"fwd": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D, "run": KEY_SHIFT, "crouch": KEY_CTRL, "use": KEY_E,
		"flash": KEY_F, "weapon1": KEY_1, "weapon2": KEY_2, "trap": KEY_G, "heal": KEY_H, "cards": KEY_TAB, "pause": KEY_ESCAPE}
	var buttons := {"run": JOY_BUTTON_LEFT_STICK, "crouch": JOY_BUTTON_RIGHT_STICK, "use": JOY_BUTTON_A, "flash": JOY_BUTTON_Y,
		"weapon1": JOY_BUTTON_DPAD_LEFT, "weapon2": JOY_BUTTON_DPAD_RIGHT, "trap": JOY_BUTTON_LEFT_SHOULDER, "heal": JOY_BUTTON_X,
		"attack": JOY_BUTTON_RIGHT_SHOULDER, "cards": JOY_BUTTON_BACK, "pause": JOY_BUTTON_START}
	var axes := {"fwd": [JOY_AXIS_LEFT_Y, -1.0], "back": [JOY_AXIS_LEFT_Y, 1.0], "left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0],
		"look_left": [JOY_AXIS_RIGHT_X, -1.0], "look_right": [JOY_AXIS_RIGHT_X, 1.0], "look_up": [JOY_AXIS_RIGHT_Y, -1.0], "look_down": [JOY_AXIS_RIGHT_Y, 1.0],
		"attack": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "run": [JOY_AXIS_TRIGGER_LEFT, 1.0]}
	var all := ["fwd", "back", "left", "right", "run", "crouch", "use", "flash", "weapon1", "weapon2", "trap", "heal", "cards", "pause", "attack", "look_left", "look_right", "look_up", "look_down"]
	for p in [1, 2]:
		for a: String in all:
			var action := "p%d_%s" % [p, a]
			if InputMap.has_action(action):
				InputMap.erase_action(action)
			InputMap.add_action(action, 0.25)
			if p == 1 and keys.has(a):
				var e := InputEventKey.new()
				e.physical_keycode = keys[a]
				InputMap.action_add_event(action, e)
			# Auf Touch-Geräten erzeugt jedes Antippen einen Mausklick: der darf nicht zuschlagen.
			if p == 1 and a == "attack" and not Touch.wanted():
				var m := InputEventMouseButton.new()
				m.button_index = MOUSE_BUTTON_LEFT
				InputMap.action_add_event(action, m)
			if p == 1 and coop and not Net.online():
				continue
			var device := -1 if p == 1 else p2_device
			if buttons.has(a):
				var j := InputEventJoypadButton.new()
				j.button_index = buttons[a]
				j.device = device
				InputMap.action_add_event(action, j)
			if axes.has(a):
				var x := InputEventJoypadMotion.new()
				x.axis = axes[a][0]
				x.axis_value = axes[a][1]
				x.device = device
				InputMap.action_add_event(action, x)

func cls(i := 0) -> Dictionary:
	return CLASSES[classes[i]]

## Geld verdienen: zählt in die Kasse und ins Konto für Klassen.
func earn(amount: int) -> void:
	state["money"] += amount
	# Aufs Konto kommt es erst, wenn die Nacht geschafft ist (kein Grinden durch Neustarten).
	state["pending"] += amount

func buy_class(id: String) -> bool:
	var cost: int = CLASSES[id]["cost"]
	if id in owned:
		return true
	if bank < cost:
		return false
	bank -= cost
	owned.append(id)
	save_game()
	return true

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		toggle_fullscreen()
		get_viewport().set_input_as_handled()

func toggle_fullscreen() -> void:
	var w := get_window()
	fullscreen = not (w.mode == Window.MODE_FULLSCREEN or w.mode == Window.MODE_EXCLUSIVE_FULLSCREEN)
	w.mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
	save_settings()

func t(de: String, en: String) -> String:
	return de if lang == "de" else en

func d() -> Dictionary:
	return DIFF[difficulty]

func new_state() -> Dictionary:
	var start: int = cls()["start"] + d()["money"] - 80
	var st := {"money": maxi(start, 30), "stock": [], "shelf": [], "price": [], "planks": 6, "pending": 0,
		"traps": 1, "shells": 0, "medkits": 1, "shotgun": false, "bell": false, "cards": {}, "notes": [], "attic_key": false, "sold": 0,
		"kills": 0, "devil": 0, "downs": [0, 0], "packs": 0}
	for pr: Array in Ch.data()["products"]:
		st["price"].append(pr[2])
		st["stock"].append(pr[7])
		st["shelf"].append(pr[8])
	return st

func save_settings() -> void:
	var c := ConfigFile.new()
	c.load(SETTINGS)
	for k in ["lang", "difficulty", "sensitivity", "music_vol", "sfx_vol", "scare_level", "blood", "fullscreen", "vhs", "looks", "dog", "classes", "quality", "touch"]:
		# Während eines Online-Spiels stehen hier auch Daten des Mitspielers: die nicht speichern.
		if Net.online() and k in ["looks", "classes", "dog", "difficulty"]:
			continue
		c.set_value("s", k, get(k))
	c.save(SETTINGS)

func save_game() -> void:
	var c := ConfigFile.new()
	if Net.is_client():
		# Als Gast bleibt der eigene Spielstand unberührt, nur Konto, Klassen und Season zählen.
		c.load(SAVE)
		for k in ["bank", "owned", "season", "secrets"]:
			c.set_value("g", k, get(k))
		c.save(SAVE)
		return
	c.set_value("g", "night", night)
	c.set_value("g", "state", state)
	for k in ["mode", "bank", "owned", "best_endless", "chapter", "unlocks", "season", "secrets"]:
		c.set_value("g", k, get(k))
	c.save(SAVE)

## Bis V3 hieß das Spiel anders: den alten Spielstand mitnehmen.
func _migrate() -> void:
	if FileAccess.file_exists(SAVE):
		return
	var old := OS.get_user_data_dir().get_base_dir().path_join("Die letzte Karte - The Last Card")
	for f in ["save.cfg", "settings.cfg"]:
		if FileAccess.file_exists(old.path_join(f)):
			DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
			DirAccess.copy_absolute(old.path_join(f), OS.get_user_data_dir().path_join(f))

func load_all() -> void:
	_migrate()
	var c := ConfigFile.new()
	if c.load(SETTINGS) == OK:
		for k in c.get_section_keys("s"):
			set(k, c.get_value("s", k))
	var s := ConfigFile.new()
	if s.load(SAVE) == OK:
		night = s.get_value("g", "night", 1)
		state = s.get_value("g", "state", {})
		for k in ["mode", "bank", "owned", "best_endless", "chapter", "unlocks", "season", "secrets"]:
			set(k, s.get_value("g", k, get(k)))
		# Spielstände bis V4 kannten nur drei Kapitel.
		while unlocks.size() < 6:
			unlocks.append(1)
		if not state.is_empty():
			# Ältere Spielstände um neue Felder ergänzen.
			for k in ["pending", "kills", "devil", "packs"]:
				if not state.has(k):
					state[k] = 0
			if not state.has("downs"):
				state["downs"] = [0, 0]
	for i in looks.size():
		var l: Dictionary = looks[i]
		for pair: Array in [["body", 0], ["torch", 0], ["bat", 0]]:
			if not l.has(pair[0]):
				l[pair[0]] = pair[1]
	if OS.has_feature("mobile") and not FileAccess.file_exists(SETTINGS):
		quality = 0
