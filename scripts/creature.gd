class_name Creature
extends Node3D
## Wesen ohne Menschenskelett: Ratten und der Sternenfresser.
## Gleiche Schnittstelle wie Figure (walk, swing), damit Gegner und Kunden beides tragen können.

var body: Node3D
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var tail: Array[Node3D] = []
var tentacles: Array = []     # je Fühler eine Kette aus Gliedern
var hover := 0.0              # schwebt auf dieser Höhe
var _phase := 0.0
var _speed := 0.0
var _speed_t := 0.0
var _swing := 1.0
var _offs := randf() * 10.0

func walk(speed: float, delta: float) -> void:
	_speed = speed
	_speed_t = 0.15
	if speed > 0.1:
		_phase += delta * speed * 9.0

func swing() -> void:
	_swing = 0.0

func _process(delta: float) -> void:
	_speed_t -= delta
	if _speed_t <= 0.0:
		_speed = 0.0
	_swing = minf(1.0, _swing + delta * 2.4)
	var t := Time.get_ticks_msec() * 0.001 + _offs
	var lunge := sin(_swing * PI)
	var moving := 1.0 if _speed > 0.1 else 0.0
	body.position.y = hover + absf(sin(_phase)) * 0.04 * moving + sin(t * 2.3) * (0.09 if hover > 0.0 else 0.006)
	body.position.z = lunge * 0.35
	body.rotation.x = lunge * 0.4 + 0.1 * moving
	for i in legs.size():
		legs[i].rotation.x = sin(_phase + PI * i) * 0.7 * moving
	for i in arms.size():
		arms[i].rotation.x = -0.9 - lunge * 1.2 + sin(t * 7.0 + i * 2.0) * 0.18
	for i in tail.size():
		tail[i].rotation.y = sin(t * 2.6 - i * 0.7) * 0.22
	for i in tentacles.size():
		var chain: Array = tentacles[i]
		for k in chain.size():
			(chain[k] as Node3D).rotation.x = sin(t * 3.0 + i * 1.3 - k * 0.8) * 0.28 + lunge * 0.3
			(chain[k] as Node3D).rotation.z = cos(t * 2.2 + i + k * 0.5) * 0.2

static func _joint(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n

## Ratte auf den Hinterbeinen. size 1.0 = etwa 80 cm.
static func rat(fur_col: Color, size := 1.0, angry := false, scarf := Color.TRANSPARENT) -> Creature:
	var c := Creature.new()
	c.body = _joint(c, Vector3.ZERO)
	var root := Node3D.new()
	root.scale = Vector3.ONE * size
	c.body.add_child(root)
	var fur := Tex.mat("fabric", fur_col, 9.0, 1.0)
	var belly := Tex.mat("fabric", fur_col.lightened(0.35), 9.0, 1.0)
	var pink := B.mat(Color(0.72, 0.42, 0.42), 0.55)
	var black := B.mat(Color(0.008, 0.006, 0.006), 0.06)
	var trunk := B.ball(root, Vector3(0, 0.3, -0.02), 0.17, fur)
	trunk.scale = Vector3(1.0, 1.45, 0.95)
	trunk.rotation.x = 0.18
	B.ball(root, Vector3(0, 0.28, 0.07), 0.12, belly).scale = Vector3(0.95, 1.5, 0.8)
	var head := _joint(root, Vector3(0, 0.6, 0.08))
	B.ball(head, Vector3.ZERO, 0.115, fur).scale = Vector3(0.95, 0.95, 1.05)
	B.cyl(head, Vector3(0, -0.02, 0.12), 0.075, 0.16, fur, 0.022).rotation.x = PI * 0.5
	B.ball(head, Vector3(0, -0.02, 0.205), 0.026, pink)
	for side in [-1.0, 1.0]:
		var ear := B.ball(head, Vector3(side * 0.09, 0.1, -0.02), 0.062, fur)
		ear.scale = Vector3(1.0, 1.0, 0.3)
		B.ball(head, Vector3(side * 0.09, 0.1, -0.003), 0.045, pink).scale = Vector3(1.0, 1.0, 0.2)
		var eye_m := B.mat(Color(1.0, 0.12, 0.05), 0.2, 4.0) if angry else black
		B.ball(head, Vector3(side * 0.06, 0.025, 0.088), 0.022, eye_m)
		B.ball(head, Vector3(side * 0.055, 0.035, 0.107), 0.006, B.mat(Color(0.9, 0.95, 1.0), 0.2, 2.0))
		for k in 3:
			var w := B.cyl(head, Vector3(side * 0.09, -0.035 + k * 0.012, 0.155), 0.0016, 0.13, B.mat(Color(0.75, 0.75, 0.72), 0.5))
			w.rotation = Vector3(0, side * 0.5, PI * 0.5 + side * (k - 1) * 0.22)
		# Vorderpfoten
		var arm := _joint(root, Vector3(side * 0.13, 0.43, 0.06))
		B.capsule(arm, Vector3(0, -0.08, 0), 0.035, 0.19, fur)
		B.ball(arm, Vector3(0, -0.18, 0.005), 0.035, pink)
		c.arms.append(arm)
		# Hinterbeine
		var leg := _joint(root, Vector3(side * 0.11, 0.18, -0.02))
		B.ball(leg, Vector3(0, -0.02, 0), 0.085, fur)
		B.capsule(leg, Vector3(0, -0.11, 0.02), 0.035, 0.14, fur)
		B.box(leg, Vector3(0, -0.165, 0.07), Vector3(0.06, 0.03, 0.16), pink, false)
		c.legs.append(leg)
	for x in [-0.012, 0.012]:
		B.box(head, Vector3(x, -0.072, 0.155), Vector3(0.018, 0.045, 0.012), B.mat(Color(0.85, 0.75, 0.45), 0.4), false)
	if scarf.a > 0.5:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.075
		ring.outer_radius = 0.115
		B.mesh(root, ring, Vector3(0, 0.51, 0.06), Tex.mat("fabric", scarf, 6.0))
		B.box(root, Vector3(0.06, 0.42, 0.175), Vector3(0.06, 0.16, 0.02), Tex.mat("fabric", scarf, 6.0), false)
	var at := _joint(root, Vector3(0, 0.12, -0.14))
	for i in 9:
		var seg := at if i == 0 else _joint(c.tail[i - 1], Vector3(0, -0.006, -0.075))
		B.cyl(seg, Vector3(0, 0, -0.038), 0.026 - i * 0.0024, 0.085, pink).rotation.x = PI * 0.5
		c.tail.append(seg)
	return c

## Rattenkönig: riesig, mit Krone aus alten Gabeln.
static func ratking() -> Creature:
	var c := rat(Color(0.14, 0.11, 0.1), 2.5, true, Color(0.45, 0.02, 0.05))
	var root: Node3D = c.body.get_child(0)
	var gold := B.mat(Color(0.85, 0.62, 0.15), 0.25, 0.15, 0.3, 0.95)
	B.cyl(root, Vector3(0, 0.73, 0.07), 0.075, 0.035, gold)
	for i in 8:
		var a := TAU * i / 8.0
		B.cyl(root, Vector3(cos(a) * 0.068, 0.775, 0.07 + sin(a) * 0.068), 0.012, 0.075, gold, 0.001)
	for i in 14:
		var a := i * 2.4
		B.cyl(root, Vector3(sin(a) * 0.15, 0.25 + (i % 5) * 0.07, cos(a) * 0.13 - 0.03), 0.012, 0.1, B.mat(Color(0.1, 0.08, 0.07), 0.8), 0.0).rotation = Vector3(cos(a) * 1.1, 0, -sin(a) * 1.1)
	return c

## Sternenfresser: eine schwebende Kugel aus Nacht mit Zähnen und Fühlern.
static func devourer() -> Creature:
	var c := Creature.new()
	c.hover = 0.45
	c.body = _joint(c, Vector3(0, 0.45, 0))
	var void_ := B.mat(Color(0.012, 0.006, 0.03), 0.12, 0.0, 0.0, 0.6)
	var glow := B.mat(Color(0.7, 0.25, 1.0), 0.3, 4.0)
	var bone := B.mat(Color(0.8, 0.78, 0.9), 0.35, 0.3)
	B.ball(c.body, Vector3(0, 0.95, 0), 0.5, void_)
	B.ball(c.body, Vector3(0, 0.93, 0.34), 0.21, B.mat(Color(0.0, 0.0, 0.0), 1.0)).scale = Vector3(1.3, 0.9, 0.55)
	for i in 16:
		var a := TAU * i / 16.0
		var p := Vector3(cos(a) * 0.25, 0.93 + sin(a) * 0.17, 0.46)
		var tooth := B.cyl(c.body, p, 0.022, 0.13, bone, 0.001)
		tooth.quaternion = Quaternion(Vector3.UP, Vector3(-cos(a), -sin(a), 0.25).normalized())
	for i in 7:
		var a := i * 0.9
		B.ball(c.body, Vector3(cos(a) * 0.3, 1.22 + sin(a * 1.7) * 0.1, 0.34 - absf(cos(a)) * 0.1), 0.028 + (i % 3) * 0.012, glow)
	for i in 6:
		var a := TAU * i / 6.0
		var chain: Array = []
		var prev := _joint(c.body, Vector3(cos(a) * 0.32, 0.65, sin(a) * 0.32))
		for k in 6:
			B.capsule(prev, Vector3(0, -0.08, 0), 0.055 - k * 0.007, 0.2, void_)
			if k == 5:
				B.ball(prev, Vector3(0, -0.17, 0), 0.025, glow)
			chain.append(prev)
			prev = _joint(prev, Vector3(0, -0.15, 0))
		c.tentacles.append(chain)
	B.light(c.body, Vector3(0, 0.95, 0.6), Color(0.6, 0.25, 1.0), 0.8, 3.5)
	return c
