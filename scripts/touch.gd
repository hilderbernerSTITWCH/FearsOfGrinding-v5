extends CanvasLayer
class_name Touch
## Steuerung für iPad und Touch-Bildschirme: Stick links, Umschauen rechts, Knöpfe.

var game: Node3D
var root: Control
var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _stick := Vector2.ZERO
var _look_id := -1
var _buttons: Array = []   # {action, pos(Vector2 0..1 von rechts unten), r, label, id, toggle}
var _crouch_on := false
var _run_on := false

class Pad extends Control:
	var owner_: CanvasLayer
	func _draw() -> void:
		owner_.draw_pad(self)

static func wanted() -> bool:
	if G.touch == 1:
		return true
	if G.touch == 2:
		return false
	return DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")

func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Pad.new()
	root.owner_ = self
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# Position in Pixeln vom rechten unteren Rand
	for b: Array in [["attack", Vector2(120, 250), 62.0, "✊"], ["use", Vector2(268, 215), 50.0, "E"], ["crouch", Vector2(95, 400), 40.0, "▼"],
			["run", Vector2(205, 372), 40.0, "»"], ["flash", Vector2(382, 150), 34.0, "☀"], ["weapon", Vector2(382, 245), 34.0, "1/2"],
			["trap", Vector2(330, 330), 32.0, "Falle"], ["heal", Vector2(285, 410), 32.0, "+"], ["cards", Vector2(200, 468), 30.0, "Karten"]]:
		_buttons.append({"action": b[0], "pos": b[1], "r": b[2], "label": b[3], "id": -1})
	_buttons.append({"action": "pause", "pos": Vector2.ZERO, "r": 30.0, "label": "II", "id": -1})

func _center(b: Dictionary) -> Vector2:
	var size := root.size
	if b["action"] == "pause":
		return Vector2(size.x * 0.5, 40.0)
	# Die Karte sitzt unten rechts, die Knöpfe liegen darüber und links daneben.
	return Vector2(size.x - b["pos"].x, size.y - b["pos"].y)

func _active() -> bool:
	return game != null and not game.dead and game.cutscene == null and game.hud.mode == ""

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var at: Vector2 = event.position
		if event.pressed:
			if game.cutscene != null:
				_tap("p1_use")
				return
			if not _active():
				return
			for b: Dictionary in _buttons:
				if at.distance_to(_center(b)) <= b["r"] * 1.15:
					b["id"] = event.index
					_press(b)
					get_viewport().set_input_as_handled()
					return
			if at.x < root.size.x * 0.42 and _stick_id < 0:
				_stick_id = event.index
				_stick_origin = at
				_stick = Vector2.ZERO
			elif _look_id < 0:
				_look_id = event.index
		else:
			if event.index == _stick_id:
				_stick_id = -1
				_stick = Vector2.ZERO
				_apply_stick()
			if event.index == _look_id:
				_look_id = -1
			for b: Dictionary in _buttons:
				if b["id"] == event.index:
					b["id"] = -1
					if b["action"] in ["attack", "use"]:
						Input.action_release("p1_" + b["action"])
	elif event is InputEventScreenDrag and _active():
		if event.index == _stick_id:
			_stick = ((event.position - _stick_origin) / 90.0).limit_length(1.0)
			_apply_stick()
		elif event.index == _look_id:
			var p: Node = game.local_player()
			if p and not p.downed:
				p.turn(event.relative.x * 0.0055, event.relative.y * 0.0055)

func _press(b: Dictionary) -> void:
	match b["action"]:
		"crouch":
			_crouch_on = not _crouch_on
			_hold("p1_crouch", _crouch_on)
		"run":
			_run_on = not _run_on
			_hold("p1_run", _run_on)
		"weapon":
			var p: Node = game.local_player()
			_tap("p1_weapon2" if p and p.weapon == 1 else "p1_weapon1")
		"attack", "use":
			Input.action_press("p1_" + b["action"])
		_:
			_tap("p1_" + b["action"])

func _hold(action: String, on: bool) -> void:
	if on:
		Input.action_press(action)
	else:
		Input.action_release(action)

func _tap(action: String) -> void:
	Input.action_press(action)
	get_tree().create_timer(0.08, true).timeout.connect(func() -> void: Input.action_release(action))

func _apply_stick() -> void:
	for pair: Array in [["p1_left", -_stick.x], ["p1_right", _stick.x], ["p1_fwd", -_stick.y], ["p1_back", _stick.y]]:
		if pair[1] > 0.12:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])

func _process(_delta: float) -> void:
	root.visible = _active()
	if not root.visible and _stick_id >= 0:
		_stick_id = -1
		_look_id = -1
		_stick = Vector2.ZERO
		_apply_stick()
	root.queue_redraw()

func _exit_tree() -> void:
	for a in ["left", "right", "fwd", "back", "crouch", "run", "attack", "use"]:
		Input.action_release("p1_" + a)

func draw_pad(c: Control) -> void:
	var font := c.get_theme_default_font()
	var base := _stick_origin if _stick_id >= 0 else Vector2(170, c.size.y - 230)
	c.draw_circle(base, 90, Color(1, 1, 1, 0.07))
	c.draw_arc(base, 90, 0, TAU, 48, Color(1, 1, 1, 0.3), 2.0)
	c.draw_circle(base + _stick * 70.0, 36, Color(1, 1, 1, 0.28))
	var p: Node = game.local_player()
	for b: Dictionary in _buttons:
		var a: String = b["action"]
		if a == "trap" and G.state.get("traps", 0) <= 0:
			continue
		if a == "weapon" and not G.state.get("shotgun", false):
			continue
		if a == "cards" and G.chapter != 1:
			continue
		var at := _center(b)
		var on: bool = b["id"] >= 0 or (a == "crouch" and _crouch_on) or (a == "run" and _run_on) or (a == "flash" and p and p.torch.visible)
		c.draw_circle(at, b["r"], Color(0.8, 0.15, 0.1, 0.5) if on else Color(0, 0, 0, 0.35))
		c.draw_arc(at, b["r"], 0, TAU, 40, Color(1, 1, 1, 0.5), 2.0)
		var size := int(b["r"] * (0.55 if b["label"].length() > 2 else 0.8))
		c.draw_string(font, at + Vector2(-b["r"], size * 0.36), b["label"], HORIZONTAL_ALIGNMENT_CENTER, b["r"] * 2.0, size, Color(1, 1, 1, 0.9))
