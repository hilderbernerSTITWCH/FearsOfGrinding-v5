extends Node3D
## Der Begleithund: folgt, warnt, beißt.

var game: Node3D
var legs: Array[Node3D] = []
var tail: Node3D
var head: Node3D
var route := PackedVector3Array()
var bite_cd := 0.0
var bark_cd := 0.0
var replan := 0.0
var petted := 0.0
var dog_name := "Bello"
var _anim := 0.0
var _idle := 0.0
var puppet := false   # Gast: Stellung kommt vom Host
var net_target: Array = []

static func model(color: Color) -> Node3D:
	var n := Node3D.new()
	var fur := B.mat(color, 1.0, 0.0, 0.55)
	var black := B.mat(Color(0.02, 0.02, 0.02), 0.3)
	var body := B.capsule(n, Vector3(0, 0.46, -0.05), 0.17, 0.72, fur)
	body.rotation.x = PI * 0.5
	B.ball(n, Vector3(0, 0.48, 0.2), 0.19, fur)
	var lg: Array = []
	for z in [0.22, -0.28]:
		for x in [-0.11, 0.11]:
			var p := Figure.joint(n, Vector3(x, 0.42, z), 0.4, 0.06, 0.035, fur)
			B.ball(p, Vector3(0, -0.4, 0.03), 0.045, fur)
			lg.append(p)
	var head_ := Node3D.new()
	head_.position = Vector3(0, 0.72, 0.38)
	n.add_child(head_)
	B.cyl(n, Vector3(0, 0.6, 0.31), 0.11, 0.3, fur, 0.08).rotation.x = 0.7
	B.ball(head_, Vector3.ZERO, 0.135, fur)
	B.cyl(head_, Vector3(0, -0.03, 0.15), 0.075, 0.18, fur, 0.05).rotation.x = PI * 0.5
	B.ball(head_, Vector3(0, -0.015, 0.25), 0.032, black)
	for x in [-0.06, 0.06]:
		B.ball(head_, Vector3(x, 0.045, 0.11), 0.022, black)
		var ear := B.cyl(head_, Vector3(x * 1.6, 0.15, -0.02), 0.05, 0.15, fur, 0.005)
		ear.rotation.z = -x * 3.5
	var collar := TorusMesh.new()
	collar.inner_radius = 0.09
	collar.outer_radius = 0.12
	B.mesh(n, collar, Vector3(0, 0.63, 0.32), B.mat(Color(0.6, 0.03, 0.03), 0.5)).rotation.x = 0.8
	var tail_ := Figure.joint(n, Vector3(0, 0.55, -0.4), 0.32, 0.045, 0.015, fur)
	tail_.rotation.x = 2.3
	n.set_meta("legs", lg)
	n.set_meta("tail", tail_)
	n.set_meta("head", head_)
	return n

func setup(g: Node3D) -> void:
	game = g
	dog_name = G.DOG_NAMES[G.dog["name"]]
	var m := model(G.DOG_COLORS[G.dog["color"]])
	add_child(m)
	legs.assign(m.get_meta("legs"))
	tail = m.get_meta("tail")
	head = m.get_meta("head")
	Interact.make(self, Vector3(0, 0.55, 0), Vector3(0.6, 0.8, 0.9),
		func(_p: Node) -> String: return G.t("E: %s streicheln", "E: Pet %s") % dog_name,
		func(_p: Node) -> void: pet())

func pet() -> void:
	if Net.is_client():
		game.ng.call_host("pet")
		return
	petted = 2.0
	Audio.play_at("whine", game, position + Vector3(0, 0.6, 0), 0.0, 1.2)
	game.hud.say(G.t("%s wedelt. Du fühlst dich etwas sicherer.", "%s wags. You feel a little safer.") % dog_name, 2.5)
	for p in game.players:
		p.hp = minf(p.max_hp, p.hp + 2.0)
	if G.chapter == 1:
		game.secret_step("k1_hund", 25, G.t("%s freut sich sehr.", "%s is very happy.") % dog_name)

func _follow_host(delta: float) -> void:
	if net_target.is_empty():
		return
	var to: Vector3 = net_target[0]
	var moved := position.distance_to(to)
	position = to if moved > 3.0 else position.lerp(to, minf(1.0, delta * 12.0))
	rotation.y = lerp_angle(rotation.y, net_target[1], minf(1.0, delta * 12.0))
	head.rotation.x = net_target[2]
	_move_parts(delta, 3.0 if moved > 0.05 else 0.0, net_target[3], head.rotation.x < -0.1)

func _move_parts(delta: float, speed: float, happy: bool, alert: bool) -> void:
	if speed > 0.0:
		_anim += delta * speed * 3.5
	for i in legs.size():
		legs[i].rotation.x = sin(_anim + (PI if i % 3 == 0 else 0.0)) * (0.6 if speed > 0.0 else 0.0)
	tail.rotation.z = sin(Time.get_ticks_msec() * (0.02 if happy else 0.006)) * (0.9 if happy else (0.1 if alert else 0.4))

func _physics_process(delta: float) -> void:
	if game.busy():
		return
	if puppet:
		_follow_host(delta)
		return
	bite_cd -= delta
	bark_cd -= delta
	replan -= delta
	petted -= delta
	var owner_: Node3D = game.players[0]
	if owner_.gone and game.players.size() > 1:
		owner_ = game.players[1]
	var threat: Node3D = null
	var near := 11.0
	for k in game.killers:
		if is_instance_valid(k) and k.state != k.S.DOWN and k.position.distance_to(position) < near:
			threat = k
			near = k.position.distance_to(position)
	var target := owner_.global_position
	var speed := 0.0
	var dist := position.distance_to(target)
	if threat:
		if bark_cd <= 0.0:
			bark_cd = randf_range(2.5, 4.5)
			Audio.play_at("bark", game, position + Vector3(0, 0.6, 0), 2.0, randf_range(0.9, 1.1))
			game.hud.say(G.t("%s bellt: Jemand ist in der Nähe!", "%s barks: someone is close!") % dog_name, 2.0)
		if near < 3.5 and bite_cd <= 0.0 and absf(threat.position.y - position.y) < 1.2:
			bite_cd = 14.0
			position = position.lerp(threat.position, 0.6)
			Audio.play_at("growl", game, position, 6.0, 1.7)
			threat.stun = 2.5
		var d := threat.position - position
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 0.15)
	if dist > (4.5 if threat else 2.0) or (not threat and absf(target.y - position.y) > 0.3):
		speed = 5.5 if dist > 6.0 else 2.8
		if dist > 18.0:
			position = target
			route = PackedVector3Array()
		if route.is_empty() or replan <= 0.0:
			replan = 0.8
			route = game.level.path(position, target)
		if not route.is_empty():
			var to: Vector3 = route[0]
			var d := to - position
			if Vector2(d.x, d.z).length() > 0.05:
				rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 0.25)
			position = position.move_toward(to, speed * delta)
			if position.distance_to(to) < 0.08:
				route.remove_at(0)
	else:
		route = PackedVector3Array()
		_idle -= delta
		if _idle <= 0.0 and game.is_night and not threat:
			_idle = randf_range(25.0, 50.0)
			# Knurrt ins Leere.
			Audio.play_at("growl", game, position, -4.0, 1.9)
			rotation.y += randf_range(1.5, 4.5)
	_move_parts(delta, speed, petted > 0.0, threat != null)
	head.rotation.x = -0.25 if threat else 0.0
