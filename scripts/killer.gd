extends Node3D
## Mörder: bricht ein, patrouilliert, hört, jagt, sucht.

enum S { APPROACH, BREAK, PATROL, ALERT, HUNT, DOWN }

var game: Node3D
var kind := "stalker"
var state := S.APPROACH
var hp := 3.0
var speed := 2.0
var opening: Dictionary = {}
var route := PackedVector3Array()
var stun := 0.0
var strike := 0.0
var lost := 0.0
var seen := false
var last_seen := Vector3.ZERO
var fig: Node3D   # Figure oder Creature, beide können walk() und swing()
var model: Node3D
var _anim := 0.0
var _voice := 3.0
var puppet := false   # Gast: Stellung kommt vom Host
var net_pos := Vector3.ZERO
var net_yaw := 0.0
var swings := 0

# Art: [Leben, Tempo, Schaden an Fenstern, Schadensfaktor gegen Spieler, Stimme]
const STATS := {
	"stalker": [3.0, 2.3, 14.0, 1.0, ""], "breaker": [6.0, 1.7, 26.0, 1.0, ""], "boss": [14.0, 2.5, 40.0, 1.5, ""],
	"crawler": [2.0, 3.3, 12.0, 0.6, "mon_krabbler"], "lady": [8.0, 4.2, 20.0, 1.2, "mon_lang"], "butcher": [11.0, 1.6, 36.0, 1.5, "mon_metzger"],
	"janitor": [9.0, 2.1, 30.0, 1.0, "mon_haus"], "bade": [6.0, 2.6, 18.0, 1.0, "mon_bade"], "scarecrow": [5.0, 2.0, 22.0, 1.0, "mon_scheuche"],
	"bellboy": [4.0, 2.4, 16.0, 0.9, "mon_page"], "chef": [10.0, 1.7, 32.0, 1.4, "mon_koch"], "maid": [4.0, 2.9, 14.0, 0.8, "mon_maid"],
	"diver": [10.0, 1.5, 34.0, 1.3, "mon_taucher"], "ratking": [13.0, 2.2, 34.0, 1.3, "mon_ratte"], "sewerrat": [2.0, 3.6, 10.0, 0.45, ""],
	"devourer": [6.0, 2.5, 22.0, 1.1, "mon_fresser"], "echo": [5.0, 3.0, 18.0, 1.0, "mon_echo"]}

func setup(g: Node3D, k: String, o: Dictionary) -> void:
	game = g
	kind = k
	opening = o
	var stats: Array = STATS[kind]
	hp = stats[0] * G.d()["hp"] * game.scale_factor()
	speed = stats[1] * G.d()["speed"] * minf(1.35, game.scale_factor()) * (0.85 if "gott" in game.active_classes() else 1.0)
	_model()

func _model() -> void:
	model = Node3D.new()
	add_child(model)
	fig = Monsters.build(kind)
	model.add_child(fig)

func start_inside(pos: Vector3) -> void:
	position = pos
	state = S.PATROL

func start_outside() -> void:
	var out: Vector3 = opening["out"]
	position = opening["pos"] + out * 8.0 + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
	position.y = 0.0
	route = PackedVector3Array([opening["pos"] + out * 0.7])

func _physics_process(delta: float) -> void:
	if puppet:
		_follow_host(delta)
		return
	if game.dead or game.busy() or state == S.DOWN:
		return
	strike -= delta
	_voice -= delta
	if kind == "lady" and state != S.APPROACH and state != S.BREAK and stun <= 0.0 and game.watched(self):
		return
	if stun > 0.0:
		stun -= delta
		model.rotation.x = -0.25 * minf(1.0, stun * 2.0)
		return
	if _voice <= 0.0:
		_voice = randf_range(5.0, 11.0)
		var line: String = STATS[kind][4]
		if line != "" and randf() < 0.45:
			Audio.play_at(line, game, position + Vector3(0, 1.5, 0), 8.0)
		else:
			var noises: Array = ["growl", "whisper", "breath", "knock"]
			if kind in ["sewerrat", "ratking"]:
				noises = ["squeak", "squeak", "growl"]
			elif kind in ["bade", "diver"]:
				noises = ["drip", "breath", "drip"]
			Audio.play_at(noises[randi() % noises.size()], game, position + Vector3(0, 1.5, 0), 0.0, 0.7 if kind in ["boss", "ratking"] else 1.0)
	match state:
		S.APPROACH:
			if _follow(delta, speed * 0.8):
				state = S.BREAK
				strike = 1.0
		S.BREAK:
			_break_in()
		_:
			_think(delta)

func _follow_host(delta: float) -> void:
	var moved := position.distance_to(net_pos)
	position = net_pos if moved > 3.0 else position.lerp(net_pos, minf(1.0, delta * 12.0))
	rotation.y = lerp_angle(rotation.y, net_yaw, minf(1.0, delta * 12.0))
	if moved > 0.04 and state != S.DOWN:
		fig.walk(speed, delta)
		var before := _anim
		_anim += minf(moved, speed * delta) * 3.2
		if int(_anim / PI) != int(before / PI):
			Audio.play_at_local("step", game, position, 4.0, 0.6)

func _swing() -> void:
	swings += 1
	fig.swing()

func _break_in() -> void:
	var out: Vector3 = opening["out"]
	_face(opening["pos"] - out)
	if opening["broken"]:
		position = opening["pos"] - out * 0.8
		state = S.PATROL
		route = PackedVector3Array()
		if randf() < 0.5:
			last_seen = game.nearest_player(position).global_position
			state = S.ALERT
		return
	if strike <= 0.0:
		strike = 2.6 if kind in ["stalker", "crawler", "sewerrat", "maid"] else 2.0
		_swing()
		game.damage_opening(opening, STATS[kind][2])

func can_see(player: CharacterBody3D) -> bool:
	if player.hidden or player.gone or player.away:
		return false
	var eye := global_position + Vector3(0, 1.6, 0)
	var target: Vector3 = player.cam.global_position
	var to := target - eye
	var dist := to.length()
	var range_: float = G.d()["sight"] * (1.35 if player.torch.visible else 1.0)
	if player.crouching and not player.torch.visible:
		range_ *= 0.55
	if dist > range_:
		return false
	if state != S.HUNT and dist > 2.0:
		var fwd := global_basis.z
		if fwd.dot(to.normalized()) < 0.2:
			return false
	var q := PhysicsRayQueryParameters3D.create(eye, target, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _clear_walk(to: Vector3) -> bool:
	# Direkter Weg nur auf gleicher Höhe und ohne Hindernis in Kniehöhe.
	if absf(to.y - position.y) > 0.35:
		return false
	var q := PhysicsRayQueryParameters3D.create(position + Vector3(0, 0.45, 0), to + Vector3(0, 0.45, 0), 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _think(delta: float) -> void:
	var player: CharacterBody3D = game.nearest_player(position)
	for p in game.players:
		if not p.downed and can_see(p):
			player = p
			break
	var pp := player.global_position
	var visible_now: bool = not player.downed and can_see(player)
	if visible_now:
		if state != S.HUNT:
			Audio.play_at("growl", game, position + Vector3(0, 1.6, 0), 8.0, 1.3)
			game.spotted(self)
		state = S.HUNT
		last_seen = pp
		lost = 0.0
		seen = true
	elif state != S.HUNT and not player.downed and player.noise > 0.0 and position.distance_to(pp) < 6.0 + player.noise * 6.0:
		# Route nur neu planen, wenn sich das Geräusch deutlich bewegt hat.
		if state != S.ALERT or last_seen.distance_to(pp) > 2.0:
			route = PackedVector3Array()
			last_seen = pp
		state = S.ALERT
	match state:
		S.HUNT:
			if not visible_now:
				lost += delta
				if lost > 1.0:
					state = S.ALERT
					route = PackedVector3Array()
					return
			var d := position.distance_to(pp)
			if d < 1.35 and visible_now:
				_face(pp)
				if strike <= 0.0:
					strike = 1.4
					_swing()
					game.hurt_player(player, G.d()["damage"] * float(STATS[kind][3]))
			elif _clear_walk(last_seen):
				route = PackedVector3Array()
				_step_to(last_seen, speed * 1.25, delta)
			else:
				if route.is_empty() or randf() < delta:
					route = game.level.path(position, last_seen)
				_follow(delta, speed * 1.2)
		S.ALERT:
			if route.is_empty():
				route = game.level.path(position, last_seen)
			if _follow(delta, speed):
				state = S.PATROL
				route = PackedVector3Array()
		S.PATROL:
			if route.is_empty():
				var g: AStar3D = game.level.graph
				var target := g.get_point_position(randi() % g.get_point_count())
				if target.y > 4.0 and not game.attic_open:
					target.y = 0.0
				# Zieht es immer wieder in deine Nähe.
				if randf() < 0.45:
					target = pp
				route = game.level.path(position, target)
			_follow(delta, speed * 0.7)

func _follow(delta: float, v: float) -> bool:
	if route.is_empty():
		return true
	if _step_to(route[0], v, delta):
		route.remove_at(0)
	return route.is_empty()

func _step_to(target: Vector3, v: float, delta: float) -> bool:
	var before := position
	position = position.move_toward(target, v * delta)
	_face(target)
	_anim += before.distance_to(position) * 3.2
	fig.walk(v, delta)
	model.rotation.x = 0.12 if state == S.HUNT else 0.04
	if int(_anim / PI) != int((_anim - before.distance_to(position) * 3.2) / PI):
		Audio.play_at("step", game, position, 4.0, 0.6)
	return position.distance_to(target) < 0.06

func _face(target: Vector3) -> void:
	var d := target - position
	if Vector2(d.x, d.z).length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 0.2)

func take_hit(dmg: float) -> void:
	if state == S.DOWN:
		return
	hp -= dmg
	stun = 0.45 if kind in ["boss", "ratking"] else 0.9
	Audio.play_at("hit", game, position + Vector3(0, 1.4, 0), 6.0)
	if hp <= 0.0:
		state = S.DOWN
		Audio.play_at("growl", game, position, 4.0, 0.6)
		var tw := create_tween()
		tw.tween_property(model, "rotation:x", -PI * 0.5, 0.6)
		tw.parallel().tween_property(model, "position:y", 0.3, 0.6)
		tw.tween_interval(5.0)
		tw.tween_property(model, "scale", Vector3.ZERO, 1.0)
		tw.tween_callback(queue_free)
		game.killer_down(self)
	elif state != S.BREAK and state != S.APPROACH:
		state = S.HUNT
		last_seen = game.nearest_player(position).global_position
		lost = 0.0
