extends Node
## Gleicht zwei Rechner ab. Der Host rechnet das Spiel und schickt Schnappschüsse und
## Ereignisse, der Gast schickt seine Figur und seine Aktionen.

const Killer := preload("res://scripts/killer.gd")
const Customer := preload("res://scripts/customer.gd")

var game: Node3D
var remote_exec := false   # Host führt gerade eine Aktion des Gastes aus
var quiet := false         # Beide Seiten machen das selbst: nicht spiegeln
var leaving := false
var _send_t := 0.0
var _state_t := 0.0
var _state_hash := 0
var _ids := 0
var _customers: Dictionary = {}
var _killers: Dictionary = {}
var _events: Array = []

func setup(g: Node3D) -> void:
	game = g
	process_mode = Node.PROCESS_MODE_ALWAYS
	if Net.is_host():
		Audio.mirror = mirror

func _exit_tree() -> void:
	Audio.mirror = Callable()

func _rate() -> float:
	return 1.0 / (20.0 if Net.transport == "direct" else 12.0)

# ------------------------------------------------------------------ Ereignisse Host -> Gast

func mirror(ev: Array) -> void:
	if Net.is_host() and Net.active and not quiet:
		Net.send({"t": "ev", "g": Net.gen, "e": ev})

## Meldung im HUD. Gibt true zurück, wenn sie nur für den Gast ist.
func on_say(text: String, sec: float) -> bool:
	if not Net.is_host() or quiet:
		return false
	mirror(["say", text, sec])
	return remote_exec

func call_host(f: String, a: Array = []) -> void:
	Net.send({"t": "call", "g": Net.gen, "f": f, "a": a})

## Startdaten für den Gast (Spielbeginn, Neustart der Nacht, Wiederverbinden).
static func start_data() -> Dictionary:
	return {"t": "start", "gen": Net.gen, "night": G.night, "chapter": G.chapter, "mode": G.mode,
		"difficulty": G.difficulty, "state": G.state, "looks": G.looks, "classes": G.classes, "dog": G.dog}

static func apply_start(m: Dictionary) -> void:
	Net.gen = m["gen"]
	G.night = m["night"]
	G.chapter = m["chapter"]
	G.mode = m["mode"]
	G.difficulty = m["difficulty"]
	G.state = m["state"]
	G.looks = m["looks"]
	G.classes = m["classes"]
	G.dog = m["dog"]
	G.coop = true

# ------------------------------------------------------------------ Takt

func _process(delta: float) -> void:
	while not leaving and not Net.inbox.is_empty():
		var m: Dictionary = Net.inbox.pop_front()
		if Net.is_host():
			_host_message(m)
		else:
			_client_message(m)
	if leaving or not Net.active:
		return
	_send_t -= delta
	_state_t -= delta
	if _send_t > 0.0:
		return
	_send_t = _rate()
	if Net.is_host():
		_send_snapshot()
	else:
		Net.send({"t": "me", "g": Net.gen, "p": game.local_player().pack_net()}, false)

# ------------------------------------------------------------------ Host

func _host_message(m: Dictionary) -> void:
	match m["t"]:
		"hello":
			# Der Gast ist (wieder) da: Figur passend aufbauen und Spiel starten lassen.
			G.looks[1] = m.get("look", G.looks[1])
			G.classes[1] = m.get("cls", G.classes[1])
			game.rebuild_partner()
			Net.send(start_data())
			_state_hash = 0
		"me":
			if m.get("g") == Net.gen and game.players.size() > 1:
				var p: CharacterBody3D = game.players[1]
				if p.gone:
					p.gone = false
					game.hud.say(G.t("Dein Mitspieler ist da!", "Your partner is here!"))
				p.apply_net(m["p"])
		"call":
			if m.get("g") == Net.gen and not game.dead:
				remote_exec = true
				_do_call(m["f"], m["a"])
				remote_exec = false
				game.hud.refresh()
		"gone":
			game.players[1].gone = true
			game.players[1].body.visible = false
			game.players[1].torch.visible = false
			game.hud.say(G.t("Dein Mitspieler ist weg. Er kann mit demselben Code zurückkommen.", "Your partner left. They can rejoin with the same code."), 7.0)

## Nur diese Aktionen darf der Gast auslösen.
func _do_call(f: String, a: Array) -> void:
	var p: CharacterBody3D = game.players[1]
	match f:
		"serve":
			game.serve()
		"restock":
			game.restock(clampi(a[0], 0, game.level.shelf_visuals.size() - 1))
		"buy":
			if a[0] in ["stock", "planks", "traps", "medkits", "shotgun", "shells", "bell"] and a[1] > 0 and a[2] > 0:
				game.buy(a[0], a[1], a[2], a[3])
		"price":
			game.price(clampi(a[0], 0, G.state["price"].size() - 1), a[1])
		"pack":
			game.open_pack()
		"sell":
			if G.state["cards"].has(a[0]):
				game.sell_card(a[0])
		"close":
			game.close_shop()
		"planks":
			game.take_planks(p)
		"board":
			if a[0] >= 0 and a[0] < game.level.openings.size():
				game.board(game.level.openings[a[0]], p)
		"trap":
			game.place_trap(p)
		"heal":
			game.heal(p)
		"revive":
			game.try_revive(p)
		"power":
			game.restore_power()
		"key":
			game.take_key()
		"attic":
			game.open_attic()
		"talk":
			game.talk(a[0], a[1], a[2])
		"phone":
			game.answer_phone()
		"secret":
			if not SecretData.entry(a[0]).is_empty():
				game.secret_step(a[0], a[1], a[2])
		"act":
			game.level.act(a[0], a[1], p)
		"pet":
			game.dog.pet()
		"hide":
			game.check_hide(p, a[0])
		"attack":
			game.attack_effect(p, a[0], a[1], a[2])

func _send_snapshot() -> void:
	var s := {"t": "snap", "g": Net.gen, "c": game.clock, "n": game.is_night, "pw": game.level.power, "fl": game.flicker_left(), "at": game.attic_open}
	var h := hash(G.state)
	if h != _state_hash or _state_t <= 0.0:
		_state_hash = h
		_state_t = 1.0
		s["st"] = G.state
	var pl: Array = []
	for p: CharacterBody3D in game.players:
		pl.append([p.pack_net(), p.hp, p.downed, p.revive, p.hidden])
	s["p"] = pl
	var cu: Array = []
	for c: Node3D in game.customers:
		if is_instance_valid(c):
			if not c.has_meta("net"):
				_ids += 1
				c.set_meta("net", _ids)
			cu.append([c.get_meta("net"), c.position, c.rotation.y, c.look, c.size_factor, c.label.text, c.burning, c.creepy, c.bag_hue, c.phase == 1 and c.route.is_empty()])
	s["cu"] = cu
	var kl: Array = []
	for k: Node3D in game.killers:
		if is_instance_valid(k):
			if not k.has_meta("net"):
				_ids += 1
				k.set_meta("net", _ids)
			kl.append([k.get_meta("net"), k.kind, k.position, k.rotation.y, k.model.rotation.x, k.model.position.y, k.model.scale.x, k.state, k.swings])
	s["k"] = kl
	s["d"] = [game.dog.position, game.dog.rotation.y, game.dog.head.rotation.x, game.dog.petted > 0.0]
	s["o"] = game.level.openings.map(func(o: Dictionary) -> Array: return [o["boards"], o["broken"]])
	s["tr"] = game.traps.map(func(t: Node3D) -> Vector3: return t.position)
	# Kurze Unterbrechungen dürfen Schnappschüsse kosten, nie Ereignisse.
	Net.send(s, false)

# ------------------------------------------------------------------ Gast

func _client_message(m: Dictionary) -> void:
	match m["t"]:
		"snap":
			if m.get("g") == Net.gen and not game.dead:
				_apply(m)
		"ev":
			if m.get("g") == Net.gen:
				_event(m["e"])
		"start":
			if m["gen"] != Net.gen:
				leaving = true
				apply_start(m)
				get_tree().paused = false
				get_tree().reload_current_scene.call_deferred()
		"gone":
			leaving = true
			game.dead = true
			Audio.stop_chase()
			game.hud.end(G.t("VERBINDUNG VERLOREN", "CONNECTION LOST"), m.get("reason", ""),
				[[G.t("Hauptmenü", "Main menu"), game.to_menu]])

func _apply(s: Dictionary) -> void:
	game.clock = s["c"]
	if s["n"] and not game.is_night:
		game.close_shop_now()
	if s["pw"] != game.level.power:
		game.level.set_power(s["pw"])
	game.set_flicker(s["fl"])
	if s.has("st"):
		var h := hash(s["st"])
		if h != _state_hash:
			_state_hash = h
			var old_shelf := str(G.state.get("shelf"))
			G.state = s["st"]
			if str(G.state["shelf"]) != old_shelf:
				game.refresh_shelves()
			game.hud.refresh()
			game.level.on_state()
	for i in mini(game.players.size(), s["p"].size()):
		var p: CharacterBody3D = game.players[i]
		var d: Array = s["p"][i]
		if not p.local:
			p.apply_net(d[0])
		if d[2] and not p.downed:
			p.torch.visible = false
		p.hp = d[1]
		p.downed = d[2]
		p.revive = d[3]
	_apply_customers(s["cu"])
	_apply_killers(s["k"])
	var dog: Node3D = game.dog
	dog.net_target = s["d"]
	for i in mini(s["o"].size(), game.level.openings.size()):
		game.sync_opening(game.level.openings[i], s["o"][i][0], s["o"][i][1])
	game.sync_traps(s["tr"])
	if s["at"] and not game.attic_open:
		game.open_attic_visuals()

func _apply_customers(list: Array) -> void:
	var seen := {}
	for d: Array in list:
		var id: int = d[0]
		seen[id] = true
		var c: Node3D = _customers.get(id)
		if c == null or not is_instance_valid(c):
			c = Customer.new()
			game.add_child(c)
			c.setup_puppet(game, d[3], d[4], d[7], d[8])
			c.position = d[1]
			_customers[id] = c
			game.customers.append(c)
		c.net_pos = d[1]
		c.net_yaw = d[2]
		c.label.text = d[5]
		if not c.burning:
			c.phase = 1 if d[9] else 0   # wartet an der Kasse
		if d[6] and not c.burning:
			c.burn()
	for id: int in _customers.keys():
		if not seen.has(id):
			var c: Variant = _customers[id]
			if is_instance_valid(c):
				c.queue_free()
			_customers.erase(id)

func _apply_killers(list: Array) -> void:
	var seen := {}
	for d: Array in list:
		var id: int = d[0]
		seen[id] = true
		var k: Node3D = _killers.get(id)
		if k == null or not is_instance_valid(k):
			k = Killer.new()
			game.add_child(k)
			k.setup(game, d[1], game.level.openings[0] if not game.level.openings.is_empty() else {})
			k.puppet = true
			k.position = d[2]
			k.swings = d[8]
			_killers[id] = k
			game.killers.append(k)
		k.net_pos = d[2]
		k.net_yaw = d[3]
		k.model.rotation.x = d[4]
		k.model.position.y = d[5]
		k.model.scale = Vector3.ONE * maxf(d[6], 0.001)
		k.state = d[7]
		if d[8] != k.swings:
			k.swings = d[8]
			k.fig.swing()
	for id: int in _killers.keys():
		if not seen.has(id):
			var k: Variant = _killers[id]
			if is_instance_valid(k):
				k.queue_free()
			_killers.erase(id)

func _event(e: Array) -> void:
	match e[0]:
		"say":
			game.hud.say(e[1], e[2])
		"speak":
			game.speak(e[1], e[2])
		"note":
			game.hud.note(e[1], e[2])
		"secret":
			game.show_secret(e[1])
		"audio":
			Audio.play_local(e[1], e[2], e[3])
		"audio3":
			Audio.play_at_local(e[1], game, e[2], e[3], e[4])
		"scare":
			Scare.scream(e[1])
		"fire":
			game.fire_at(e[1])
		"face":
			game.face_at(e[1])
		"apparition":
			game.apparition(game.local_player())
		"hurt":
			game.hurt_fx(game.local_player())
		"unhide":
			var p: CharacterBody3D = game.local_player()
			p.hidden = false
			p.global_position = p.exit_pos
		"pack":
			game.hud.pack(e[1])
		"end":
			game.hud.close()
			game.finish(e[1], e[2])
