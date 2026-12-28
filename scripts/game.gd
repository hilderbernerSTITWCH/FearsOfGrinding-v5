extends Node3D
## Spielablauf: Tag (Kartenladen), Nacht (Verteidigung), Geschichte.

const Player := preload("res://scripts/player.gd")
const Killer := preload("res://scripts/killer.gd")
const Customer := preload("res://scripts/customer.gd")
const Hud := preload("res://scripts/hud.gd")
const Dog := preload("res://scripts/dog.gd")
const Cutscene := preload("res://scripts/cutscene.gd")
const NetGame := preload("res://scripts/netgame.gd")

var level: Node3D
var player: Player
var players: Array = []
var dog: Dog
var cutscene: Cutscene
var split: CanvasLayer
var ng: NetGame          # nur im Online-Spiel
var local_idx := 0       # welche Figur an diesem Gerät gespielt wird
var last_grade := ""
var skip_cutscenes := false
var hud: Hud
var is_night := false
var dead := false
var attic_open := false
var clock := 0.0
var customers: Array = []
var killers: Array = []
var spawns: Array = []  # [zeit, art]
var events: Array = []  # [zeit, Callable]
var traps: Array = []
var next_customer := 4.0
var took_planks := false
var start_state: Dictionary = {}
var hidden_from := 0.0
var _heart := 0.0
var _scare_timer := 25.0
var _flicker := 0.0
var bell_rang := false

func _ready() -> void:
	if G.state.is_empty():
		G.state = G.new_state()
	start_state = G.state.duplicate(true)
	get_tree().paused = false
	if Net.online():
		G.coop = true
		local_idx = 1 if Net.is_client() else 0
	G.build_input()
	Scare.clear()
	Audio.stop_chase()
	level = load(Ch.data()["level"]).new()
	add_child(level)
	level.build(self)
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	for i in (2 if G.coop else 1):
		add_child(_make_player(i))
	player = players[local_idx]
	dog = Dog.new()
	dog.position = level.pt["dog"]
	add_child(dog)
	dog.setup(self)
	dog.puppet = Net.is_client()
	hud = Hud.new()
	hud.game = self
	add_child(hud)
	if Net.online():
		ng = NetGame.new()
		add_child(ng)
		ng.setup(self)
		if Net.is_host() and not Net.active:
			players[1].gone = true
			players[1].body.visible = false
		elif Net.is_host():
			players[1].gone = true  # bis sein erstes Lebenszeichen nach dem Laden kommt
	elif G.coop:
		_split_screen()
	if Touch.wanted() and (not G.coop or Net.online()):
		var t := Touch.new()
		t.game = self
		add_child(t)
	player.cam.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if ng:
		ng.quiet = true
	start_day()
	if ng:
		ng.quiet = false

func _make_player(i: int) -> Player:
	var p := Player.new()
	p.game = self
	p.idx = i
	p.local = not Net.online() or i == local_idx
	p.position = level.pt["player"][i]
	p.rotation.y = level.pt["yaw"]
	if i < players.size():
		players[i] = p
	else:
		players.append(p)
	return p

## Online: der Mitspieler kommt (wieder) mit seiner Klasse und seinem Aussehen.
func rebuild_partner() -> void:
	var old: CharacterBody3D = players[1]
	var p := _make_player(1)
	p.gone = true
	p.hp = minf(p.max_hp, old.hp) if old.hp > 0.0 else p.max_hp
	p.downed = old.downed
	remove_child(old)
	old.queue_free()
	add_child(p)
	p.body.visible = false

func local_player() -> CharacterBody3D:
	return players[local_idx]

func local_players() -> Array:
	return [players[local_idx]] if Net.online() else players

## Alle, die wirklich mitspielen.
func present() -> Array:
	return players.filter(func(p: Node) -> bool: return not p.gone)

## Zwei Ansichten nebeneinander, beide zeigen dieselbe Welt.
func _split_screen() -> void:
	split = CanvasLayer.new()
	split.layer = 1
	add_child(split)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	split.add_child(row)
	for i in 2:
		var c := SubViewportContainer.new()
		c.stretch = true
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(c)
		var vp := SubViewport.new()
		vp.world_3d = get_viewport().find_world_3d()
		vp.audio_listener_enable_3d = i == 0
		vp.msaa_3d = Viewport.MSAA_2X
		c.add_child(vp)
		var cam := Camera3D.new()
		cam.fov = 72.0
		cam.cull_mask = players[i].cam.cull_mask
		vp.add_child(cam)
		cam.make_current()
		players[i].view = cam
	get_viewport().disable_3d = true

func _exit_tree() -> void:
	get_viewport().disable_3d = false

func busy() -> bool:
	return get_tree().paused or cutscene != null

func best(stat: String) -> float:
	var v := 0.0
	for p in present():
		v = maxf(v, G.CLASSES[p.class_id][stat])
	return v

func active_classes() -> Array:
	return present().map(func(p: Node) -> String: return p.class_id)

## Schwierigkeit wächst im Endlosmodus, im Koop etwas mehr Leben.
func scale_factor() -> float:
	var f := 1.0
	if G.mode == "endless":
		f += (G.night - 1) * 0.08
	return f * (1.25 if G.coop else 1.0)

func nearest_player(pos: Vector3) -> CharacterBody3D:
	var out: CharacterBody3D = players[0]
	var d := 1e9
	for p in present():
		var dd: float = p.position.distance_to(pos) + (1000.0 if p.downed else 0.0)
		if dd < d:
			d = dd
			out = p
	return out

func speak(key: String, with_subtitle := true) -> void:
	if ng:
		ng.mirror(["speak", key, with_subtitle])
	var sec := Audio.say(key)
	if with_subtitle:
		hud.subtitle(Lines.T[key][0 if G.lang == "de" else 1], sec + 0.5)

func play_cutscene(shots: Array, after: Callable = Callable()) -> void:
	if skip_cutscenes:
		for s: Dictionary in shots:
			if s.has("call"):
				(s["call"] as Callable).call()
		if after.is_valid():
			after.call()
		return
	hud.sub.text = ""
	if split:
		split.visible = false
		get_viewport().disable_3d = false
	cutscene = Cutscene.new()
	add_child(cutscene)
	cutscene.finished.connect(func() -> void:
		cutscene = null
		if split:
			split.visible = true
			get_viewport().disable_3d = true
		else:
			local_player().cam.make_current()
		Scare.fade_in(1.0)
		if after.is_valid():
			after.call())
	cutscene.play(self, shots)

# ---------------------------------------------------------------- Tag

func start_day() -> void:
	is_night = false
	clock = 0.0
	level.set_time(false)
	refresh_shelves()
	var day: float = Ch.data()["day"]
	if day <= 0.0:
		# Fluchtkapitel: kein Laden, sofort Nacht.
		Scare.fade_in()
		if G.night == 1 and G.mode == "story" and not skip_cutscenes:
			_intro.call_deferred()
		_close_now_quiet.call_deferred()
		return
	Audio.play_music(Ch.data()["music"])
	Scare.fade_in()
	var t := int(day)
	var time := "%d:%02d" % [t / 60, t % 60]
	var goal: Array = Ch.data()["goal"]
	hud.objective.text = G.t(goal[0], goal[1]) % time
	next_customer = 3.0
	events = []
	if not level.pt["windows"].is_empty():
		events.append([day * 0.55, func() -> void: _face_at_window()])
	events.append([day * 0.75, func() -> void: _event_knock()])
	events.append([day * 0.9, func() -> void: _spawn_customer(true)])
	match G.chapter:
		1:
			events.append([14.0, func() -> void: _phone_call()])
			events.append([day * 0.66, func() -> void:
				Audio.play_at("thud", self, Vector3(0, 6.2, 0), 10.0)
				get_tree().create_timer(0.8).timeout.connect(func() -> void: Audio.play_at("thud", self, Vector3(2, 6.2, -1), 10.0))
				hud.say(G.t("Was war das oben?", "What was that upstairs?"))])
		2:
			events.append([20.0, func() -> void: speak("k2_sec1")])
			events.append([day - 15.0, func() -> void: speak("k2_ansage")])
		3:
			events.append([4.0, func() -> void: speak("k3_schueler2")])
			for bell in [15.0, 50.0, 60.0]:
				events.append([bell, func() -> void:
					Audio.play("bell", 2.0)
					hud.say(G.t("Unterricht. Füll die Theke auf!", "Lessons. Restock the counter!") if in_lesson() else G.t("PAUSE! Die Schüler kommen.", "BREAK! Here come the students."))])
		5:
			events.append([10.0, func() -> void: speak("k5_intro2")])
		6:
			events.append([8.0, func() -> void: speak("k6_portal")])
	# Die Badende schaut vorbei (nie in der Schule).
	if G.chapter != 3:
		events.append([day * 0.4, func() -> void: _spawn_customer(false, true)])
	for p in local_players():
		if p.class_id == "gott":
			speak.call_deferred("gott_hallo")
		elif p.class_id == "teufel":
			speak.call_deferred("teufel_hallo")
	if G.night == 1 and G.mode == "story":
		_intro.call_deferred()

func _close_now_quiet() -> void:
	if ng:
		ng.quiet = true
	close_shop_now()
	if ng:
		ng.quiet = false

func in_lesson() -> bool:
	return G.chapter == 3 and (clock < 15.0 or (clock >= 50.0 and clock < 60.0))

func time_left() -> float:
	return maxf(0.0, Ch.data()["day"] - clock)

## Plaudern mit Kollegen und Schülern.
func talk(who: String, lines: Array, voice: String) -> void:
	if Net.is_client():
		ng.call_host("talk", [who, lines, voice])
		return
	hud.say("%s: %s" % [who, lines[randi() % lines.size()]], 3.5)
	if voice != "" and not Audio.voice.playing:
		speak(voice)
	for p in players:
		p.hp = minf(p.max_hp, p.hp + 3.0)

## Schaut gerade jemand hin? (Für die lange Frau.)
func watched(k: Node3D) -> bool:
	for p in present():
		if p.downed or p.hidden or p.away:
			continue
		var from: Vector3 = p.cam.global_position
		var to: Vector3 = k.global_position + Vector3(0, 1.8, 0) - from
		if to.length() < 22.0 and (-p.cam.global_basis.z).dot(to.normalized()) > 0.72:
			var q := PhysicsRayQueryParameters3D.create(from, from + to, 1)
			if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				return true
	return false

## Ankunft: Fahrt durch den Schnee zum Laden.
func _intro() -> void:
	if G.chapter != 1:
		var shots: Array = level.intro_shots()
		if not shots.is_empty():
			play_cutscene(shots)
		return
	var car: Node3D = level.car
	var parked := car.position
	level.set_time(true)
	Audio.play_music("night")
	var hum := AudioStreamPlayer.new()
	hum.stream = Audio.stream("car")
	hum.bus = "SFX"
	add_child(hum)
	hum.play()
	var drive := func(k: float) -> void: car.position = Vector3(lerpf(-22.0, parked.x, k), 0, parked.z)
	play_cutscene([
		{"from": Vector3(-6, 5.5, 22), "to": Vector3(-3, 3.0, 18), "look": Vector3(-16, 0.5, 11), "look_to": Vector3(-6, 1, 10), "voice": "intro1", "tick": drive},
		{"from": Vector3(7, 2.2, 17), "to": Vector3(3, 2.0, 14.5), "look": Vector3(0, 2.6, 7), "voice": "intro2", "call": func() -> void:
			car.position = parked
			hum.queue_free()},
		{"from": Vector3(-6, 2.8, 14), "to": Vector3(-4, 1.6, 12), "look": Vector3(-8, 0, 16), "look_to": Vector3(-0.2, 0, 7.8), "voice": "intro3", "sound": "creak"},
		{"from": Vector3(6.9, 0.9, 3.0), "to": Vector3(6.5, 0.75, 2.6), "look": Vector3(5.6, 0.5, 1.6), "voice": "intro4", "sound": "whine"},
	], func() -> void:
		level.set_time(false)
		Audio.play_music("day"))

func _phone_call() -> void:
	if G.mode != "story":
		return
	for i in 2:
		get_tree().create_timer(i * 2.6).timeout.connect(func() -> void:
			if not is_night:
				Audio.play_at("phone", self, level.pt["phone"], 6.0))
	get_tree().create_timer(5.4).timeout.connect(func() -> void:
		if not is_night:
			speak("call%d" % mini(G.night, 5)))

## Eine Maske schaut kurz durchs Schaufenster.
func _face_at_window() -> void:
	var windows: Array = level.pt["windows"]
	if windows.is_empty():
		return
	var at: Vector3 = windows[randi() % windows.size()]
	if ng:
		ng.mirror(["face", at])
	face_at(at)

func face_at(at: Vector3) -> void:
	if G.scare_level <= 0.0:
		return
	var f := Node3D.new()
	f.position = at
	f.rotation.y = PI
	add_child(f)
	var m := Monsters.build("stalker")
	m.position.y = -0.1
	m.rotation.y = 0.0
	f.add_child(m)
	Audio.play_at_local("knock", self, f.position, 4.0, 1.6)
	get_tree().create_timer(2.2).timeout.connect(f.queue_free)

func _event_knock() -> void:
	for o: Dictionary in level.openings:
		if o["name"] == "back":
			Audio.play_at("knock", self, o["pos"] + Vector3(0, 1.2, 0), 8.0)
	hud.say(G.t("Jemand klopft an der Hintertür. Draußen ist niemand.", "Someone knocks at the back door. Nobody is there."))

func _spawn_customer(creepy := false, bade := false) -> void:
	var c := Customer.new()
	add_child(c)
	c.setup(self, creepy, bade)
	customers.append(c)
	Audio.play("bell", -10.0)

func queue_spot(who: Node3D) -> Vector3:
	var n := 0
	for c in customers:
		if is_instance_valid(c) and c != who and c.phase == 1:
			n += 1
	return level.pt["queue"] + level.pt["qstep"] * n

func register_prompt() -> String:
	for c in customers:
		if is_instance_valid(c) and c.phase == 1 and c.route.is_empty():
			return G.t("E: Kunden abkassieren", "E: Ring up the customer")
	return G.t("Kasse: %d verkauft", "Register: %d sold") % G.state["sold"]

func serve() -> void:
	if Net.is_client():
		ng.call_host("serve")
		return
	for c in customers:
		if is_instance_valid(c) and c.phase == 1 and c.route.is_empty():
			G.earn(roundi(G.state["price"][c.want] * c.qty * best("money") * (2.0 if c.bade else 1.0)))
			G.state["sold"] += c.qty
			Audio.play("cash")
			c.served()
			_check_sale_secrets()
			var k := 0
			for other in customers:
				if is_instance_valid(other) and other.phase == 1:
					other.route = PackedVector3Array([level.pt["queue"] + level.pt["qstep"] * k])
					k += 1
			return

func sad_customer() -> void:
	hud.say(G.t("Ein Regal ist leer. Bestelle nach und fülle es auf (E am Regal).", "A shelf is empty. Order more and restock (E at the shelf)."))

func lost_customer(_c: Node3D) -> void:
	Audio.play("deny", -8.0)

func shelf_prompt(i: int) -> String:
	var pr: Array = Ch.data()["products"][i]
	return G.t("E: %s auffüllen (Lager %d, Regal %d/%d)", "E: Restock %s (stock %d, shelf %d/%d)") % [G.t(pr[0], pr[1]), G.state["stock"][i], G.state["shelf"][i], Ch.data()["cap"]]

func restock(i: int) -> void:
	if Net.is_client():
		ng.call_host("restock", [i])
		return
	var n: int = mini(G.state["stock"][i], Ch.data()["cap"] - G.state["shelf"][i])
	if n <= 0:
		Audio.play("deny", -8.0)
		return
	G.state["stock"][i] -= n
	G.state["shelf"][i] += n
	Audio.play("flip")
	refresh_shelves()

func refresh_shelves() -> void:
	for i in level.shelf_visuals.size():
		var v: Node3D = level.shelf_visuals[i]
		for c in v.get_children():
			c.queue_free()
		level.draw_stock(v, i, G.state["shelf"][i])

func buy(what: String, amount: int, cost: int, idx := -1) -> void:
	if Net.is_client():
		ng.call_host("buy", [what, amount, cost, idx])
		return
	if "gott" in active_classes():
		cost = roundi(cost * 0.85)
	if G.state["money"] < cost:
		return
	G.state["money"] -= cost
	if what == "stock":
		G.state["stock"][idx] += amount
	elif what == "shotgun" or what == "bell":
		G.state[what] = true
		if what == "shotgun":
			G.state["shells"] += 4
	else:
		G.state[what] += amount
	Audio.play("cash", -6.0)
	_refresh_pc()

## Das eigene PC-Fenster neu zeichnen (nicht, wenn der Mitspieler gehandelt hat).
func _refresh_pc() -> void:
	if not (ng and ng.remote_exec):
		hud.pc()

func price(i: int, delta: int) -> void:
	if Net.is_client():
		ng.call_host("price", [i, delta])
		return
	var pr: Array = Ch.data()["products"][i]
	var top: int = pr[6] * (500 if G.difficulty == "veryeasy" else 2)
	# Auf Sehr leicht in großen Schritten, damit man nicht endlos klicken muss.
	var step: int = pr[5] * (10 if G.difficulty == "veryeasy" else 1)
	G.state["price"][i] = clampi(G.state["price"][i] + delta * step, 1, top)
	Audio.play_local("click", -6.0)
	_refresh_pc()

func open_pc(p: Node3D = null) -> void:
	hud.shop_player = p
	hud.pc()

const PACKS_PER_DAY := 5

func open_pack() -> void:
	if Net.is_client():
		ng.call_host("pack")
		return
	if G.state["stock"][0] <= 0:
		return
	if G.state["packs"] >= PACKS_PER_DAY:
		hud.say(G.t("Heute hast du genug Booster geöffnet (%d pro Tag).", "That's enough boosters for today (%d per day).") % PACKS_PER_DAY, 3.0)
		return
	G.state["packs"] += 1
	G.state["stock"][0] -= 1
	var pool := {
		"common": [["Waldgeist", "Forest Spirit"], ["Schneewolf", "Snow Wolf"], ["Hofkatze", "Farm Cat"], ["Laternenträger", "Lantern Bearer"], ["Moorkröte", "Bog Toad"], ["Rabenschwarm", "Raven Flock"]],
		"rare": [["Eisdrache", "Ice Drake"], ["Nachtwächterin", "Night Warden"], ["Kreuzweg-Hexe", "Crossroads Witch"]],
		"legend": [["Der Kartenkönig", "The Card King"], ["Sonnenphönix", "Sun Phoenix"]]}
	var out: Array = []
	var got_legend := false
	var cursed := false
	for i in 5:
		var r := randf()
		var luck := best("luck")
		var rarity := "legend" if r < 0.025 * luck else ("rare" if r < (0.6 if i == 4 else 0.12) * luck else "common")
		var names: Array = pool[rarity][randi() % pool[rarity].size()]
		var value := randi_range(20, 45) if rarity == "legend" else (randi_range(3, 8) if rarity == "rare" else 1)
		var label: String = {"common": G.t("Gewöhnlich", "Common"), "rare": G.t("Selten", "Rare"), "legend": G.t("LEGENDÄR", "LEGENDARY")}[rarity]
		var col: Color = {"common": Color(0.75, 0.75, 0.75), "rare": Color(0.45, 0.7, 1.0), "legend": Color(1.0, 0.8, 0.25)}[rarity]
		var n := G.t(names[0], names[1])
		if i == 2 and randf() < 0.03:
			n = G.t("Der siebte Bewohner", "The Seventh Resident")
			label = "???"
			value = 66
			col = Color(0.9, 0.1, 0.1)
			cursed = true
		got_legend = got_legend or rarity == "legend"
		out.append([n, label, value, col])
		var have: Array = G.state["cards"].get(n, [0, value])
		G.state["cards"][n] = [have[0] + 1, maxi(have[1], value)]
	Audio.play("rare" if got_legend else "flip")
	if ng and ng.remote_exec:
		ng.mirror(["pack", out])
		if cursed:
			ng.mirror(["scare", false])
	else:
		hud.pack(out)
		if cursed:
			Audio.play("whisper", 4.0)
			Scare.scream()

func sell_card(n: String) -> void:
	if Net.is_client():
		ng.call_host("sell", [n])
		return
	var c: Array = G.state["cards"][n]
	G.earn(roundi(c[1] * best("money")))
	c[0] -= 1
	if c[0] <= 0:
		G.state["cards"].erase(n)
	Audio.play("cash", -6.0)
	if not (ng and ng.remote_exec):
		hud.collection()

func scare_whisper() -> void:
	Audio.play("whisper", 8.0)
	_flicker = 2.0

# ---------------------------------------------------------------- Nacht

func close_shop() -> void:
	if is_night:
		return
	if Net.is_client():
		ng.call_host("close")
		return
	if ng:
		ng.quiet = true
	close_shop_now()
	if ng:
		ng.quiet = false

## Wird bei Host und Gast ausgeführt.
func close_shop_now() -> void:
	is_night = true
	clock = 0.0
	for c in customers:
		if is_instance_valid(c):
			c.queue_free()
	customers.clear()
	took_planks = false
	hud.close()
	level.set_time(true)
	for p in local_players():
		p.torch.visible = true
	Audio.play_music(level.night_music())
	Audio.play("creak", 2.0)
	Scare.fade_in(2.5)
	Scare.cooldown = 8.0
	hud.objective.text = level.night_objective()
	hud.say(G.t("Sie kommen. F = Taschenlampe, Linksklick = zuschlagen.", "They're coming. F = flashlight, left click = swing.") if not Touch.wanted()
		else G.t("Sie kommen. Ducken, leuchten, zuschlagen.", "They're coming. Crouch, light, strike."), 6.0)
	level.on_night()
	spawns = _spawn_plan()
	_night_intro()
	events = [[30.0 if G.night > 1 else 55.0, func() -> void: _footsteps_above()]]
	events.append([70.0, func() -> void: _face_at_window()])
	if G.chapter == 1:
		# Das Telefon: wer dreimal abhebt, erfährt etwas.
		for at in [45.0, 95.0, 135.0]:
			events.append([at, func() -> void: _night_phone()])
	else:
		events.append([95.0, func() -> void: _night_phone()])
	if G.chapter == 2:
		events.append([40.0, func() -> void: speak("k2_sec2")])
	if G.chapter == 6:
		events = [[45.0, func() -> void: speak("k6_portal")]]
	for i in 4:
		events.append([25.0 + i * 47.0, func() -> void: speak("er%d" % (randi() % 5 + 1))])
	for i in 8:
		events.append([18.0 + i * 31.0, func() -> void: _creepy_noise()])
	if G.night >= 2 and G.chapter != 6:
		events.append([55.0, func() -> void: cut_power()])
	if G.night >= 4 and G.chapter != 6 and G.chapter != 4:
		events.append([120.0, func() -> void:
			_spawn_killer("stalker", true)
			var line: Array = Ch.data()["boss"]
			hud.say(G.t(line[0], line[1]))
			Audio.play("sting", -2.0)
			Audio.play("scream", -8.0, 0.6)])

var ringing_until := 0.0

func _night_phone() -> void:
	ringing_until = clock + 10.0
	Audio.play_at("phone", self, level.pt["phone"], 8.0)
	get_tree().create_timer(3.0).timeout.connect(func() -> void:
		if is_night and ringing_until > 0.0:
			Audio.play_at("phone", self, level.pt["phone"], 8.0))

func answer_phone() -> void:
	if Net.is_client():
		ng.call_host("phone")
		return
	if clock > ringing_until:
		return
	ringing_until = 0.0
	speak("phone_dead")
	secret_step("k1_hedwig", 3, G.t("Du hebst ab.", "You pick up."))

## Ein Geräusch irgendwo im Dunkeln.
func _creepy_noise() -> void:
	var who := nearest_player(Vector3.ZERO)
	var a := randf() * TAU
	var at: Vector3 = who.position + Vector3(cos(a) * 7.0, 1.0, sin(a) * 7.0)
	Audio.play_at(["chains", "scrape", "drip", "breath", "whisper", "creak"][randi() % 6], self, at, 6.0, randf_range(0.85, 1.05))

# ---------------------------------------------------------------- Geheime Enden

## Zählt einen Schritt zu einem geheimen Ende. Beim letzten Schritt wird es ausgelöst.
func secret_step(id: String, need: int = 1, text := "") -> void:
	if Net.is_client():
		ng.call_host("secret", [id, need, text])
		return
	var seen: Dictionary = G.state.get("sec", {})
	var n: int = seen.get(id, 0) + 1
	seen[id] = n
	G.state["sec"] = seen
	if n == need:
		if ng:
			ng.mirror(["secret", id])
		show_secret(id)
	elif n < need and text != "" and (need <= 10 or n % 5 == 0):
		Audio.play("click", -6.0, 0.6)
		hud.say("%s  (%d/%d)" % [text, n, need], 2.5)

func secret_count(id: String) -> int:
	return G.state.get("sec", {}).get(id, 0)

## Zeigt das Ende auf diesem Gerät und merkt es sich.
func show_secret(id: String) -> void:
	var data := SecretData.entry(id)
	if data.is_empty() or dead:
		return
	if not id in G.secrets:
		G.secrets.append(id)
		G.save_game()
	var n := SecretData.found_in(data["chapter"])
	Audio.play_local("portal", -4.0)
	var sec := Audio.say("sec_" + id)
	hud.subtitle(Lines.T["sec_" + id][0 if G.lang == "de" else 1], sec + 1.0)
	hud.end(G.t("GEHEIMES ENDE %d/5", "SECRET ENDING %d/5") % n, "« %s »\n\n%s" % [G.t(data["title"][0], data["title"][1]), G.t(data["text"][0], data["text"][1])],
		[[G.t("Weiterspielen", "Keep playing"), hud.close], [G.t("Hauptmenü", "Main menu"), to_menu]])

func _check_sale_secrets() -> void:
	match G.chapter:
		2:
			if G.state["pending"] >= (2500 if G.difficulty == "veryeasy" else 320):
				secret_step("k2_mitarbeiter")
		3:
			if G.night < 3 and G.state["money"] >= Ch.GOAL:
				secret_step("k3_reich")
		5:
			if G.state["sold"] >= 40:
				secret_step("k5_koenig")

## Handlung, die zu einer bestimmten Karte gehört (beim Gast rechnet der Host).
func act(what: String, arg: int = 0, p: Node3D = null) -> void:
	if Net.is_client():
		ng.call_host("act", [what, arg])
		return
	level.act(what, arg, p if p else player)

func _spawn_plan() -> Array:
	if G.mode == "endless":
		var out: Array = []
		var count := mini(2 + G.night / 2, 9) + (1 if G.coop else 0)
		for i in count:
			var kind := "stalker" if i % 3 != 1 else "breaker"
			if G.night % 5 == 0 and i == 0:
				kind = "boss"
			out.append([10.0 + i * 120.0 / count, kind])
		return out
	var plan: Array = Ch.data()["plans"][G.night - 1].duplicate()
	if G.coop:
		plan.append([60.0, "stalker"])
	return plan

func night_length() -> float:
	var nights: Array = Ch.data()["nights"]
	return 180.0 if G.mode == "endless" else nights[mini(G.night, nights.size()) - 1]

## Kurze Szene: Er kommt aus dem Wald.
func _night_intro() -> void:
	if G.mode != "story" or level.openings.is_empty():
		return
	var m := Killer.new()
	add_child(m)
	var plan: Array = Ch.data()["plans"][G.night - 1]
	m.setup(self, plan[plan.size() - 1 if G.night >= 5 else 0][1], level.openings[0])
	if not level.yard_intro():
		_window_intro(m)
		return
	var hz: float = level.half.y - 7.0
	m.process_mode = Node.PROCESS_MODE_DISABLED
	m.position = Vector3(-4, 0, 20 + hz)
	m.rotation.y = PI * 0.9
	var walk := func(k: float) -> void:
		m.position = Vector3(-4, 0, 22 + hz).lerp(Vector3(-1.0, 0, 11 + hz), k)
		m.rotation.y = 2.85
		m.fig.walk(2.2, get_process_delta_time())
	play_cutscene([
		{"from": Vector3(0.5, 1.7, 3.5 + hz), "to": Vector3(0.2, 1.7, 4.6 + hz), "look": Vector3(-1, 1.4, 8 + hz), "voice": Ch.data()["voices"][G.night - 1]},
		{"from": Vector3(0.8, 1.4, 8.6 + hz), "to": Vector3(0.2, 1.7, 9.0 + hz), "look": Vector3(-3, 1.4, 18 + hz), "look_to": Vector3(-1.2, 1.9, 11 + hz), "dur": 4.5, "tick": walk, "sound": "growl"},
		{"from": Vector3(-0.7, 1.9, 12.2 + hz), "look": Vector3(-1.0, 1.7, 11 + hz), "dur": 1.2, "sound": "scream"},
	], func() -> void:
		m.queue_free()
		for p in local_players():
			p.torch.visible = true)

## Szene für Karten ohne Hof: Er steht draußen vor einer Öffnung und kommt näher.
func _window_intro(m: Node3D) -> void:
	var o: Dictionary = level.openings[0]
	var out: Vector3 = o["out"]
	var at: Vector3 = o["pos"]
	var side := Vector3(out.z, 0, -out.x)
	m.process_mode = Node.PROCESS_MODE_DISABLED
	m.position = at + out * 7.0
	m.rotation.y = atan2(-out.x, -out.z)
	var walk := func(k: float) -> void:
		m.position = (at + out * 7.0).lerp(at + out * 1.0, k)
		m.fig.walk(1.8, get_process_delta_time())
	play_cutscene([
		{"from": at - out * 5.0 + side * 2.5 + Vector3(0, 2.2, 0), "to": at - out * 4.0 + side * 1.5 + Vector3(0, 1.9, 0), "look": at + Vector3(0, 1.3, 0), "voice": Ch.data()["voices"][G.night - 1]},
		{"from": at - out * 2.6 + Vector3(0, 1.65, 0), "look": at + out * 6.0 + Vector3(0, 1.2, 0), "look_to": at + out * 1.0 + Vector3(0, 1.6, 0), "dur": 4.0, "tick": walk, "sound": "growl", "shake": 0.02},
		{"from": at - out * 1.2 + Vector3(0, 1.6, 0), "look": at + out * 1.0 + Vector3(0, 1.65, 0), "dur": 1.2, "sound": "sting", "shake": 0.1, "fov": 52.0, "fov_to": 34.0},
	], func() -> void:
		m.queue_free()
		for p in local_players():
			p.torch.visible = true)

func take_planks(_p: Node3D = null) -> void:
	if Net.is_client():
		ng.call_host("planks")
		return
	if not is_night or took_planks:
		hud.say(G.t("Gerade nicht.", "Not right now."), 2.0)
		return
	took_planks = true
	G.state["planks"] += 4 if "gott" in active_classes() else 3
	Audio.play("thud", -6.0)

func board_prompt(o: Dictionary) -> String:
	if o["broken"] and not is_night:
		return ""
	var what: String = G.t("Tür", "door") if o["door"] else G.t("Fenster", "window")
	return G.t("E: %s vernageln (%d/4) · %d Bretter", "E: Board up %s (%d/4) · %d planks") % [what, o["boards"], G.state["planks"]]

func board(o: Dictionary, p: Node3D = null) -> void:
	if Net.is_client():
		ng.call_host("board", [level.openings.find(o)])
		return
	if G.state["planks"] <= 0 or o["boards"] >= 4:
		Audio.play("deny", -8.0)
		return
	G.state["planks"] -= 1
	o["boards"] += 1
	o["hp"] += 30.0
	o["broken"] = false
	level.add_plank(o)
	if p:
		p.noise = 1.0
	Audio.play_at("wood", self, o["pos"] + Vector3(0, 1.4, 0), 0.0, 1.4)

## Gast: Bretter und Türen an den Stand des Hosts angleichen.
func sync_opening(o: Dictionary, boards: int, broken: bool) -> void:
	while o["boards"] < boards:
		o["boards"] += 1
		level.add_plank(o)
	while o["boards"] > boards:
		o["boards"] -= 1
		var p: Node3D = o["planks"].pop_back()
		p.queue_free()
	if broken != o["broken"]:
		o["broken"] = broken
		o["panel"].visible = not broken

func damage_opening(o: Dictionary, dmg: float) -> void:
	if "gott" in active_classes():
		dmg *= 0.85
	o["hp"] -= dmg
	var pos: Vector3 = o["pos"] + Vector3(0, 1.3, 0)
	Audio.play_at("knock" if o["door"] else "thud", self, pos, 8.0, 0.8)
	if G.state["bell"] and not bell_rang:
		bell_rang = true
		Audio.play("bell", 0.0)
		hud.say(G.t("Alarm: %s!", "Alarm: %s!") % _opening_name(o["name"]))
		get_tree().create_timer(12.0).timeout.connect(func() -> void: bell_rang = false)
	var boards := clampi(ceili((o["hp"] - 60.0) / 30.0), 0, 4)
	while o["boards"] > boards:
		o["boards"] -= 1
		var p: Node3D = o["planks"].pop_back()
		p.queue_free()
		Audio.play_at("wood", self, pos, 6.0)
	if o["hp"] <= 0.0 and not o["broken"]:
		o["broken"] = true
		o["hp"] = 0.0
		o["panel"].visible = false
		Audio.play_at("wood" if o["door"] else "glass", self, pos, 12.0)
		hud.say(G.t("Jemand ist drin! (%s)", "Someone got in! (%s)") % _opening_name(o["name"]))

func _opening_name(n: String) -> String:
	var m: Array = level.opening_names[n]
	return G.t(m[0], m[1])

func _spawn_killer(kind: String, inside := false) -> Node3D:
	var k := Killer.new()
	var free: Array = level.openings.duplicate()
	free.shuffle()
	add_child(k)
	if free.is_empty():
		k.setup(self, kind, {})
		k.start_inside(level.spawn_point())
		killers.append(k)
		Audio.play_at("sting", self, k.position + Vector3(0, 1.5, 0), 2.0)
		return k
	k.setup(self, kind, free[0])
	if inside:
		k.start_inside(level.pt["inside"])
	else:
		k.start_outside()
	killers.append(k)
	return k

func cut_power() -> void:
	level.set_power(false)
	Audio.play("thud", 6.0, 0.5)
	var line: Array = Ch.data()["dark"]
	hud.say(G.t(line[0], line[1]), 7.0)

func restore_power() -> void:
	if level.power:
		return
	if Net.is_client():
		ng.call_host("power")
		return
	level.set_power(true)
	Audio.play("click", 6.0, 0.6)
	if Scare.ready_to_scare():
		# Er stand direkt hinter dir.
		get_tree().create_timer(0.8).timeout.connect(func() -> void:
			scare_all()
			hud.say(G.t("Nur der Kopf. Nur in deinem Kopf.", "Just your head. Just in your head.")))

func _footsteps_above() -> void:
	for i in 6:
		get_tree().create_timer(i * 0.7).timeout.connect(func() -> void:
			Audio.play_at("thud", self, Vector3(-4.0 + i * 1.5, level.pt["above"], 0), 9.0, 0.8))

func take_key() -> void:
	if Net.is_client():
		ng.call_host("key")
		return
	G.state["attic_key"] = true
	Audio.play("click")
	hud.say(G.t("Rostiger Schlüssel. Für das Gitter zum Dachboden.", "A rusty key. For the gate to the attic."))

func open_attic() -> void:
	if Net.is_client():
		ng.call_host("attic")
		return
	if not G.state["attic_key"]:
		Audio.play("deny")
		return
	if attic_open:
		return
	open_attic_visuals()
	Audio.play("creak", 4.0)
	_flicker = 2.5
	if G.night == 5 and is_night:
		var boss: Node3D = null
		for k in killers:
			if is_instance_valid(k) and k.kind == "boss" and k.state != k.S.DOWN:
				boss = k
		if boss == null:
			spawns = spawns.filter(func(s: Array) -> bool: return s[1] != "boss")
			boss = _spawn_killer("boss", true)
		boss.start_inside(Vector3(-4.5, 6, 0))
		boss.route = PackedVector3Array()
		play_cutscene([
			{"from": Vector3(7.5, 7.6, 4.0), "to": Vector3(3.0, 7.4, 1.5), "look": Vector3(-4, 7, 0), "voice": "er6", "sound": "creak"},
			{"from": Vector3(-3.0, 7.9, 0.4), "to": Vector3(-3.8, 7.9, 0.2), "look": Vector3(-4.5, 7.8, 0), "dur": 1.4, "sound": "scream"}])
		return
	get_tree().create_timer(3.0).timeout.connect(func() -> void:
		hud.note(G.t("Zettel am Gitter", "Note on the gate"), G.t("Er schläft, wo er zusieht. Er hat jedes Foto selbst gemacht.\nDer Hof wurde 1923 abgerissen. Er sagt, er sei nur umgezogen.",
			"He sleeps where he can watch. He took every photo himself.\nThe farm was torn down in 1923. He says he only moved.")))

func open_attic_visuals() -> void:
	attic_open = true
	level.unlock_attic()
	level.attic_door.visible = false
	level.attic_door.process_mode = Node.PROCESS_MODE_DISABLED
	for c in level.attic_door.get_children():
		if c is StaticBody3D:
			c.collision_layer = 0

func place_trap(p: Node3D = null) -> void:
	if p == null:
		p = player
	if Net.is_client():
		ng.call_host("trap")
		return
	if G.state["traps"] <= 0:
		return
	G.state["traps"] -= 1
	var n := Node3D.new()
	n.position = p.position - p.global_basis.z * 0.7
	n.position.y = p.position.y
	add_child(n)
	_trap_model(n)
	traps.append(n)
	Audio.play("click", 2.0, 0.5)

## Gast: Fallen an den Stand des Hosts angleichen.
func sync_traps(list: Array) -> void:
	while traps.size() > list.size():
		traps.pop_back().queue_free()
	while traps.size() < list.size():
		var n := Node3D.new()
		add_child(n)
		_trap_model(n)
		traps.append(n)
	for i in list.size():
		traps[i].position = list[i]

func _trap_model(n: Node3D) -> void:
	var steel := B.mat(Color(0.35, 0.33, 0.3), 0.4, 0.15, 0.4, 0.8)
	B.cyl(n, Vector3(0, 0.03, 0), 0.34, 0.05, steel)
	for i in 10:
		var a := TAU * i / 10.0
		B.cyl(n, Vector3(cos(a) * 0.32, 0.12, sin(a) * 0.32), 0.035, 0.14, steel, 0.001)

func heal(p: Node3D = null) -> void:
	if p == null:
		p = player
	if Net.is_client():
		ng.call_host("heal")
		return
	if G.state["medkits"] > 0 and p.hp < p.max_hp:
		G.state["medkits"] -= 1
		p.hp = minf(p.max_hp, p.hp + 60.0 * G.CLASSES[p.class_id]["money"])
		Audio.play("flip", 0.0, 0.5)

func hide_in(p: CharacterBody3D, inside: Vector3, outside: Vector3) -> void:
	p.exit_pos = outside + Vector3(0, 0.05, 0)
	p.global_position = inside + Vector3(0, 0.02, 0)
	var d := outside - inside
	p.rotation.y = atan2(-d.x, -d.z)
	p.cam.rotation.x = 0.0
	p.hidden = true
	p.torch.visible = false
	Audio.play("creak", -6.0)
	if Net.is_client():
		ng.call_host("hide", [inside])
		return
	check_hide(p, inside)

## Wer dich beim Hineinsteigen sah, weiß, wo du bist.
func check_hide(p: CharacterBody3D, inside: Vector3) -> void:
	for k in killers:
		if is_instance_valid(k) and k.state == k.S.HUNT and k.lost < 0.2 and k.position.distance_to(inside) < 4.0:
			p.hidden = false
			if p.local:
				p.global_position = p.exit_pos
			elif ng:
				ng.mirror(["unhide"])
			hurt_player(p, G.d()["damage"])
			hud.say(G.t("Er hat dich hineinsteigen sehen!", "He saw you climb in!"))
			return

func spotted(_k: Node3D) -> void:
	if Scare.ready_to_scare() and randf() < 0.35:
		Audio.play("scream", -10.0, 1.4)

func hit_killers(_who: Node3D, from: Vector3, dir: Vector3, reach: float, cone: float, dmg: float) -> bool:
	var best_k: Node3D = null
	var best_d := reach
	for k in killers:
		if not is_instance_valid(k) or k.state == k.S.DOWN:
			continue
		var chest: Vector3 = k.global_position + Vector3(0, 1.3, 0)
		var to := chest - from
		var d := to.length()
		var need := cone if d > 1.3 else 0.3
		if d < best_d and to.normalized().dot(dir) > need:
			var q := PhysicsRayQueryParameters3D.create(from, chest, 1)
			var hit := get_world_3d().direct_space_state.intersect_ray(q)
			# Durch Bretter und Scheiben darf man schießen, nicht durch Wände.
			if hit.is_empty() or (reach > 10.0 and level.openings.any(func(o: Dictionary) -> bool: return o["blocker"] == hit["collider"])):
				best_k = k
				best_d = d
	if best_k:
		best_k.take_hit(dmg)
	return best_k != null

## Wirkung eines Angriffs (rechnet immer der Host).
func attack_effect(p: CharacterBody3D, from: Vector3, dir: Vector3, weapon: int) -> void:
	if Net.is_client():
		ng.call_host("attack", [from, dir, weapon])
		return
	var cls: Dictionary = G.CLASSES[p.class_id]
	if weapon == 2:
		if not G.state["shotgun"] or G.state["shells"] <= 0:
			return
		G.state["shells"] -= 1
		p.noise = 2.5
		hit_killers(p, from, dir, 14.0, 0.93, 4.0 * cls["luck"])
	elif p.class_id == "teufel":
		devil_strike(p, from, dir)
	elif p.class_id == "gott":
		# Lichtstrahl: trifft nur Schuldige.
		if hit_killers(p, from, dir, 7.0, 0.9, 2.2 * cls["melee"]):
			speak("gott_hit", false)
	else:
		hit_killers(p, from, dir, 2.4, 0.6, cls["melee"])

## Der Teufelsstab trifft alles: Mörder und unschuldige Kunden.
func devil_strike(who: Node3D, from: Vector3, dir: Vector3) -> void:
	for k in killers:
		if is_instance_valid(k) and k.state != k.S.DOWN and from.distance_to(k.global_position + Vector3(0, 1.3, 0)) < 7.0:
			var before: float = k.hp
			if hit_killers(who, from, dir, 7.0, 0.85, 8.0) and k.hp < before:
				fire_at(k.position)
				_devil_pay()
				return
	for c in customers:
		if not is_instance_valid(c) or c.burning or c.bade or c.look.has("rat") or c.look.has("spirit"):
			continue
		# In der Schule sind die Kunden Kinder: der Stab rührt sie nicht an.
		if G.chapter == 3 and not c.creepy:
			continue
		var to: Vector3 = c.global_position + Vector3(0, 1.2, 0) - from
		if to.length() < 7.0 and to.normalized().dot(dir) > 0.85:
			var q := PhysicsRayQueryParameters3D.create(from, from + to, 1)
			if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				c.burn()
				_devil_pay()
				return

func _devil_pay() -> void:
	G.earn(666)
	G.state["devil"] += 666
	speak("teufel_kill", false)
	hud.say("+666 €", 2.0)

func fire_at(pos: Vector3) -> void:
	if ng:
		ng.mirror(["fire", pos])
	var p := CPUParticles3D.new()
	p.position = pos + Vector3(0, 0.2, 0)
	p.amount = 90
	p.lifetime = 0.8
	p.one_shot = true
	p.explosiveness = 0.3
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.35
	p.direction = Vector3.UP
	p.gravity = Vector3(0, 2.5, 0)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 2.0
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(1.0, 0.35, 0.02)
	q.material = m
	p.mesh = q
	add_child(p)
	var l := B.light(self, pos + Vector3(0, 1.0, 0), Color(1.0, 0.3, 0.05), 3.0, 5.0)
	get_tree().create_timer(1.6).timeout.connect(p.queue_free)
	get_tree().create_timer(0.8).timeout.connect(l.queue_free)

func killer_down(k: Node3D) -> void:
	G.state["kills"] += 1
	var reward := roundi((15 if k.kind != "boss" else 100) * best("money"))
	G.earn(reward)
	hud.say(G.t("Er liegt. In seiner Tasche: %d €.", "He's down. In his pocket: %d €.") % reward)
	if k.kind == "echo" and G.chapter == 6:
		secret_step("k6_ebenbild", 3, G.t("Ein Ebenbild zerfällt.", "A double falls apart."))
	if k.kind == "boss" and G.mode == "story" and G.chapter == 1:
		get_tree().create_timer(3.0).timeout.connect(func() -> void:
			if not dead:
				win_night())

func hurt_player(p: CharacterBody3D, dmg: float) -> void:
	if dead or p.downed or p.gone or p.away:
		return
	p.hp -= dmg * G.CLASSES[p.class_id]["harm"]
	if p.local:
		hurt_fx(p)
	else:
		ng.mirror(["hurt"])
		Audio.play_at_local("hit", self, p.position + Vector3(0, 1.3, 0), 4.0, 0.7)
	if p.hp <= 0.0:
		p.hp = 0.0
		p.downed = true
		p.revive = 0.0
		G.state["downs"][p.idx] += 1
		p.torch.visible = false
		if present().all(func(q: Node) -> bool: return q.downed):
			die()
		else:
			scare_all()
			hud.say(G.t("Spieler %d liegt am Boden! Hilf ihm auf.", "Player %d is down! Revive them.") % (p.idx + 1), 6.0)

func hurt_fx(p: CharacterBody3D) -> void:
	Scare.hurt = 1.0
	Audio.play_local("hit", 4.0, 0.7)
	p.cam.h_offset = 0.12
	create_tween().tween_property(p.cam, "h_offset", 0.0, 0.25)

## Schreck für alle Beteiligten.
func scare_all(force := false) -> void:
	if ng:
		ng.mirror(["scare", force])
	Scare.scream(force)

func downed_near(p: Node3D) -> Node3D:
	for q in players:
		if q != p and q.downed and not q.gone and q.position.distance_to(p.position) < 2.0:
			return q
	return null

func try_revive(p: Node3D) -> bool:
	var q := downed_near(p)
	if q == null:
		return false
	if Net.is_client():
		ng.call_host("revive")
		return true
	q.revive += 1.0
	Audio.play("flip", 0.0, 0.6)
	if q.revive >= 3.0:
		q.downed = false
		q.hp = q.max_hp * 0.4
		hud.say(G.t("Wieder auf den Beinen!", "Back on your feet!"), 2.5)
	return true

func die() -> void:
	if dead:
		return
	if ng:
		ng.mirror(["end", "death", {}])
	finish("death", {})

func win_night() -> void:
	if dead or Net.is_client():
		return
	var w: Array = Ch.data()["wages"]
	var wages: int = roundi((w[0] + w[1] * G.night) * best("money"))
	var stats := {"wages": wages, "earned": G.state["pending"], "kills": G.state["kills"], "devil": G.state["devil"], "downs": G.state["downs"].duplicate(),
		"money": G.state["money"] + wages}
	if ng:
		ng.mirror(["end", "night", stats])
	finish("night", stats)

## Abschluss auf diesem Gerät (beim Host selbst, beim Gast auf Meldung des Hosts).
func finish(kind: String, stats: Dictionary) -> void:
	if dead:
		return
	dead = true
	Audio.stop_chase()
	if kind == "death":
		_show_death()
		return
	Audio.play_music("menu")
	Audio.play_local("bell", 2.0)
	var me := local_player()
	var wages: int = stats["wages"]
	var result := Season.grade({"money": stats["earned"], "devil": stats["devil"], "kills": stats["kills"], "downs": stats["downs"][local_idx],
		"hp": me.hp / me.max_hp, "died": false}, G.difficulty, G.chapter)
	var rewards := Season.add(result)
	last_grade = _grade_text(result, rewards)
	G.bank += stats["earned"] + wages
	if "gott" in active_classes():
		Audio.say("gott_win")
	if not Net.is_client():
		G.state["money"] += wages
		for k in ["pending", "kills", "devil", "packs"]:
			G.state[k] = 0
		G.state["downs"] = [0, 0]
		start_state = G.state.duplicate(true)
	else:
		G.state["money"] = stats["money"]
	if G.mode == "endless":
		G.best_endless = maxi(G.best_endless, G.night)
	var last: int = Ch.data()["nights"].size()
	if G.night < last or G.mode == "endless":
		if not Net.is_client():
			G.night += 1
			G.unlocks[G.chapter - 1] = maxi(G.unlocks[G.chapter - 1], mini(G.night, last))
		G.save_game()
		var pay: String = G.t(Ch.data()["pay"][0], Ch.data()["pay"][1])
		var buttons: Array = [[G.t("Nächster Tag", "Next day"), restart]] if not Net.is_client() else []
		buttons.append([G.t("Hauptmenü", "Main menu"), to_menu])
		var wait := G.t("\nDer Host startet den nächsten Tag.", "\nThe host starts the next day.") if Net.is_client() else ""
		hud.end(level.win_title(), level.win_text() % [pay, wages] + wait, buttons, last_grade)
	else:
		_ending()

func _grade_text(r: Dictionary, rewards: Array) -> String:
	var t := G.t("NOTE %s   ·   +%d XP\nUmsatz %d € von %d € für A+   ·   Kills %d", "GRADE %s   ·   +%d XP\nRevenue %d € of %d € for A+   ·   kills %d") % [r["grade"], r["xp"], r["money"], r["goal"], r["kills"]]
	t += G.t("\nSeason-Stufe %d / %d  (%d XP)", "\nSeason tier %d / %d  (%d XP)") % [Season.tier(), Season.TIERS, G.season["xp"]]
	for x: String in rewards:
		t += G.t("\nFreigeschaltet: ", "\nUnlocked: ") + x
	return t

func _show_death() -> void:
	Scare.scream(true)
	var record := ""
	if G.mode == "endless":
		G.best_endless = maxi(G.best_endless, G.night - 1)
		record = G.t("\nÜberlebte Nächte: %d (Rekord: %d)", "\nNights survived: %d (record: %d)") % [G.night - 1, G.best_endless]
	get_tree().create_timer(0.9).timeout.connect(func() -> void:
		var buttons: Array = [[G.t("Nochmal versuchen", "Try again"), restart]] if not Net.is_client() else []
		buttons.append([G.t("Hauptmenü", "Main menu"), to_menu])
		var wait := G.t("\nDer Host kann die Nacht neu starten.", "\nThe host can restart the night.") if Net.is_client() else ""
		hud.end(G.t("DU BIST TOT", "YOU DIED"), level.death_text() + record + wait,
			buttons, G.t("NOTE F   ·   +0 XP", "GRADE F   ·   +0 XP")))

func restart() -> void:
	G.state = start_state.duplicate(true)
	G.save_game()
	_reload()

## Szene neu laden; online zieht der Gast mit.
func _reload() -> void:
	if Net.is_host():
		Net.gen += 1
		if Net.active:
			Net.send(NetGame.start_data())
	get_tree().paused = false
	get_tree().reload_current_scene()

func to_menu() -> void:
	if not Net.is_client():
		G.state = start_state.duplicate(true)
	G.save_game()
	if Net.online():
		Net.close()
		G.coop = false
		G.load_all()
		G.build_input()
	get_tree().paused = false
	Audio.stop_chase()
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _ending() -> void:
	G.save_game()
	level.set_time(false)
	for k in killers:
		if is_instance_valid(k):
			k.visible = false
	if G.chapter == 2:
		play_cutscene(level.ending_shots("k2_ende"), _epilogue)
		return
	if G.chapter >= 4:
		play_cutscene(level.ending_shots(Ch.data()["end_voice"]), _epilogue)
		return
	if G.chapter == 3:
		var enough: bool = G.state["money"] >= Ch.GOAL
		play_cutscene(level.ending_shots("k3_gut" if enough else "k3_schlecht"), _school_end.bind(enough))
		return
	play_cutscene([
		{"from": Vector3(-6, 4.0, 19), "to": Vector3(-2, 2.5, 14), "look": Vector3(0, 2, 6), "voice": "ende1"},
		{"from": Vector3(2.5, 2.0, 3.0), "to": Vector3(3.0, 1.6, 2.2), "look": Vector3(2.45, 1.1, 0.9), "voice": "ende2"},
		{"from": Vector3(2.7, 1.5, 1.8), "look": Vector3(2.45, 1.15, 0.9), "dur": 3.0, "sound": "phone"},
		{"from": Vector3(2.6, 1.45, 1.6), "look": Vector3(2.45, 1.15, 0.9), "voice": "ende3"},
		{"from": Vector3(-4, 1.6, 12), "to": Vector3(-6, 3.0, 14), "look": Vector3(-1, 0, 9), "look_to": Vector3(-13, 0, 20), "dur": 4.0, "sound": "creak"},
	], _epilogue)

func _epilogue() -> void:
	var text := G.t(
		"Am 31. März 1922 wurden auf dem Einödhof Hinterkaifeck in Bayern sechs Menschen getötet. Vorher sollen Spuren im Schnee zum Hof geführt haben, aber keine zurück. Es gab Schritte auf dem Dachboden, eine fremde Zeitung, einen verlorenen Schlüssel.\nDer Hof wurde 1923 abgerissen. Der Fall ist bis heute ungeklärt.\nDer Laden, die Maskierten und diese Nächte sind erfunden.\nIm Gedenken an die Opfer.",
		"On 31 March 1922, six people were killed at Hinterkaifeck, an isolated farm in Bavaria. Beforehand, tracks in the snow reportedly led to the farm but none led away. There were footsteps in the attic, a strange newspaper, a missing key.\nThe farm was demolished in 1923. The case is still unsolved.\nThe shop, the masked men and these nights are fiction.\nIn memory of the victims.")
	var title := G.t("WAS WIRKLICH GESCHAH", "WHAT REALLY HAPPENED")
	if G.chapter == 2:
		title = G.t("VERTRAG UNTERSCHRIEBEN", "CONTRACT SIGNED")
		text = G.t("Sieben Nächte überlebt. Der Supermarkt und alles darin ist frei erfunden.\nWeiter geht es in Kapitel 3: Die Schule.", "Seven nights survived. The supermarket and everything in it is fiction.\nContinue with chapter 3: The school.")
	elif G.chapter >= 4:
		var e: Array = Ch.data()["end"]
		title = G.t(e[0][0], e[0][1])
		text = G.t(e[1][0], e[1][1])
	hud.end(title, text, [[G.t("Hauptmenü", "Main menu"), to_menu]], last_grade)

func _school_end(enough: bool) -> void:
	if enough:
		hud.end(G.t("GESCHAFFT", "YOU MADE IT"), G.t("Du hast Dr. Brandt %d € übergeben (Ziel: %d €) und alle Nächte überlebt. Die Schule bekommt ihr neues Dach.\nDie Schule und alle Personen darin sind frei erfunden.",
			"You handed Dr Brandt %d € (goal: %d €) and survived every night. The school gets its new roof.\nThe school and everyone in it are fiction.") % [G.state["money"], Ch.GOAL],
			[[G.t("Hauptmenü", "Main menu"), to_menu]], last_grade)
	else:
		hud.end(G.t("NICHT GENUG GELD", "NOT ENOUGH MONEY"), G.t("Du hast %d €, der Schulleiter wollte mindestens %d €.", "You have %d €, the principal wanted at least %d €.") % [G.state["money"], Ch.GOAL],
			([[G.t("Kapitel neu beginnen", "Restart chapter"), _restart_chapter]] if not Net.is_client() else []) + [[G.t("Hauptmenü", "Main menu"), to_menu]], last_grade)

func _restart_chapter() -> void:
	G.night = 1
	G.state = G.new_state()
	G.save_game()
	_reload()

func clock_text() -> String:
	if not is_night:
		var left := ceili(time_left())
		var phase := ""
		if G.chapter == 3:
			phase = (G.t("Morgen", "Morning") if clock < 15.0 else (G.t("Unterricht", "Lesson") if in_lesson() else G.t("Pause", "Break"))) + " · "
		return "%s%s %d:%02d" % [phase, G.t("noch", "left"), left / 60, left % 60]
	return level.clock_label(clamp(clock / night_length(), 0.0, 1.0))

# ---------------------------------------------------------------- Takt

func flicker_left() -> float:
	return _flicker

func set_flicker(v: float) -> void:
	_flicker = v

## Lampenflackern (auf beiden Seiten).
func _lamps(delta: float) -> void:
	_flicker -= delta
	if _flicker > 0.0 and level.power:
		var on := randf() > 0.4
		for l in level.lamps:
			l.visible = on
	elif _flicker > -0.2:
		level.set_power(level.power)

## Herzschlag und Verfolgungsmusik richten sich nach den eigenen Figuren.
func _tension(delta: float) -> void:
	var nearest := 99.0
	var hunting := false
	for k in killers:
		if not is_instance_valid(k) or k.state == k.S.DOWN:
			continue
		for p in local_players():
			nearest = minf(nearest, k.position.distance_to(p.position))
		hunting = hunting or k.state == k.S.HUNT
	Audio.chase(1.0 if hunting else 0.0)
	_heart -= delta
	if nearest < 10.0 and _heart <= 0.0:
		_heart = lerpf(0.45, 1.5, clampf((nearest - 2.0) / 8.0, 0.0, 1.0))
		Audio.play_local("heart", lerpf(2.0, -12.0, nearest / 10.0))

func _physics_process(delta: float) -> void:
	if dead or busy():
		return
	if Net.is_client():
		# Der Gast rechnet nichts selbst: Uhr weiterzählen, Stimmung erzeugen.
		clock += delta
		if level.tv_light:
			level.tv_light.light_energy = randf_range(0.25, 0.7)
		customers = customers.filter(func(c: Variant) -> bool: return is_instance_valid(c))
		killers = killers.filter(func(k: Variant) -> bool: return is_instance_valid(k))
		_lamps(delta)
		level.tick(delta)
		if is_night:
			_tension(delta)
		return
	clock += delta
	if level.tv_light:
		level.tv_light.light_energy = randf_range(0.25, 0.7)
	for e in events.duplicate():
		if clock >= e[0]:
			events.erase(e)
			e[1].call()
	customers = customers.filter(func(c: Variant) -> bool: return is_instance_valid(c))
	_lamps(delta)
	level.tick(delta)
	if dead:
		return
	if not is_night:
		next_customer -= delta
		var day: float = Ch.data()["day"]
		var most: int = Ch.data()["most"]
		if next_customer <= 0.0 and customers.size() < most and clock < day - 4.0 and not in_lesson():
			var gap: Array = Ch.data()["spawn"]
			next_customer = randf_range(gap[0], gap[1])
			_spawn_customer()
		if clock >= day:
			hud.say(G.t("Zeit abgelaufen. Die Nacht beginnt.", "Time is up. Night falls."))
			close_shop()
		elif time_left() <= 15.0 and time_left() + delta > 15.0:
			hud.say(G.t("Noch 15 Sekunden!", "15 seconds left!"))
		return
	for s in spawns.duplicate():
		if clock >= s[0]:
			spawns.erase(s)
			_spawn_killer(s[1])
	killers = killers.filter(func(k: Variant) -> bool: return is_instance_valid(k))
	for k in killers:
		if k.state == k.S.DOWN:
			continue
		var p := nearest_player(k.position)
		var d: float = k.position.distance_to(p.position)
		for t in traps.duplicate():
			if k.position.distance_to(t.position) < 0.7:
				traps.erase(t)
				t.queue_free()
				Audio.play_at("wood", self, k.position, 8.0, 1.8)
				k.take_hit(2.0)
				k.stun = 5.0
		# Plötzlich direkt vor dir.
		if d < 2.2 and not k.seen and not p.hidden and Scare.ready_to_scare() and absf(k.position.y - p.position.y) < 1.0:
			if (-p.cam.global_basis.z).dot((k.position - p.position).normalized()) > 0.6:
				k.seen = true
				if p.local:
					Scare.scream()
				else:
					ng.mirror(["scare", false])
					Scare.cooldown = G.d()["scare_cd"]
	_tension(delta)
	_scare_timer -= delta
	if _scare_timer <= 0.0:
		_scare_timer = randf_range(11.0, 22.0)
		_ambient_scare()
	# Wer eine ganze Minute im Schrank bleibt, hat gewonnen.
	if G.chapter == 2 and present().any(func(p: Node) -> bool: return p.hidden):
		hidden_from += delta
		if hidden_from >= 60.0:
			hidden_from = -INF
			secret_step("k2_schrank")
	if clock >= night_length():
		level.time_up()

var _last_scare := -1

func _ambient_scare() -> void:
	var pick := randi() % 8
	if pick == _last_scare:
		pick = (pick + 1) % 8
	_last_scare = pick
	var p: Node3D = present()[randi() % present().size()]
	var behind := p.position + p.global_basis.z * 2.5 + Vector3(0, 1.4, 0)
	match pick:
		0:
			Audio.play_at("whisper", self, behind, 8.0)
		1:
			_flicker = 1.5
			Audio.play("thud", -6.0, 0.6)
		2:
			Audio.play_at("knock", self, p.position + Vector3(3, 1, -3), 6.0)
		3:
			Audio.play_at("creak", self, behind, 6.0, 0.7)
		4:
			_apparition()
		5:
			Audio.play_at("static", self, level.pt["static"], 8.0)
			_flicker = 0.8
		6:
			_face_at_window()
		7:
			# Alles wird still, dann atmet jemand hinter dir.
			Audio.music.volume_db = -40.0
			get_tree().create_timer(2.5).timeout.connect(func() -> void:
				speak("er%d" % (randi() % 5 + 1))
				Audio.music.volume_db = -5.0)

## Eine Gestalt steht kurz vor dir und ist wieder weg.
func _apparition() -> void:
	var p: CharacterBody3D = present()[randi() % present().size()]
	if p.local:
		apparition(p)
	else:
		ng.mirror(["apparition"])

func apparition(player_: CharacterBody3D) -> void:
	if G.scare_level <= 0.0:
		return
	var fwd := -player_.global_basis.z
	var from: Vector3 = player_.cam.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from + fwd * 6.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var dist: float = 6.0 if hit.is_empty() else from.distance_to(hit["position"]) - 0.5
	if dist < 2.5:
		Audio.play_at_local("whisper", self, player_.position - fwd * 2.0, 8.0)
		return
	var g := Node3D.new()
	g.position = player_.position + fwd * dist
	g.rotation.y = player_.rotation.y
	add_child(g)
	var m := Monsters.build(["stalker", "lady"][randi() % 2])
	g.add_child(m)
	Audio.play_local("whisper", -2.0, 0.7)
	get_tree().create_timer(1.1).timeout.connect(g.queue_free)
