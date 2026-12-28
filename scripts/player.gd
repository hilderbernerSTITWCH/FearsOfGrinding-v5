extends CharacterBody3D
## Ein Spieler: an diesem Gerät gesteuert (Tastatur, Controller, Touch)
## oder das Abbild des Mitspielers aus dem Netz.

var game: Node3D
var idx := 0
var local := true
var pre := "p1_"
var class_id := "waage"
var look: Dictionary = {}
var cam: Camera3D
var view: Camera3D
var torch: SpotLight3D
var ray: RayCast3D
var shape: CollisionShape3D
var body: Figure
var hands: Node3D
var tag: Label3D
var hp := 100.0
var max_hp := 100.0
var stamina := 1.0
var battery := 1.0
var weapon := 1
var cooldown := 0.0
var hidden := false
var downed := false
var revive := 0.0
var exit_pos := Vector3.ZERO
var noise := 0.0
var crouching := false
var away := false        # Mitspieler schaut gerade eine Zwischensequenz
var gone := false        # Mitspieler ist nicht (mehr) verbunden
var attack_no := 0
var speed_now := 0.0

var _rigs: Dictionary = {}   # Waffenart -> {node, weapon, base}
var _shown_kind := "?"
var _step := 0.0
var _bob := 0.0
var _net: Array = []
var _net_attack := -1

func _ready() -> void:
	pre = "p1_" if (Net.online() and local) else "p%d_" % (idx + 1)
	class_id = G.classes[idx]
	look = G.looks[idx]
	max_hp = G.CLASSES[class_id]["hp"]
	hp = max_hp
	floor_max_angle = deg_to_rad(46.0)
	floor_snap_length = 0.5
	collision_mask = 1
	collision_layer = 4
	shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.75
	shape.shape = cap
	shape.position.y = 0.875
	add_child(shape)
	body = Figure.make(look, class_id)
	body.rotation.y = PI
	body.idle_look = false
	add_child(body)
	body.set_layer(2 << idx)
	# Hinweis über dem Kopf; wie der Körper nur für den Mitspieler sichtbar.
	tag = Label3D.new()
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.shaded = false
	tag.font_size = 30
	tag.pixel_size = 0.0035
	tag.outline_size = 8
	tag.layers = 2 << idx
	tag.visible = false
	add_child(tag)
	cam = Camera3D.new()
	cam.position.y = 1.6
	cam.fov = 75.0
	cam.near = 0.04
	cam.cull_mask = 0xFFFFF & ~(2 << idx)
	add_child(cam)
	torch = SpotLight3D.new()
	torch.spot_range = 18.0
	torch.spot_angle = 33.0
	torch.spot_angle_attenuation = 1.6
	torch.light_energy = 5.0
	torch.light_color = Season.TORCH_COLORS[clampi(int(look.get("torch", 0)), 0, Season.TORCH_COLORS.size() - 1)]
	torch.shadow_enabled = true
	torch.position = Vector3(0.2, -0.15, 0)
	torch.visible = false
	cam.add_child(torch)
	ray = RayCast3D.new()
	ray.target_position = Vector3(0, 0, -2.6)
	ray.collision_mask = 3
	ray.enabled = local
	cam.add_child(ray)
	if local:
		hands = Node3D.new()
		cam.add_child(hands)
		if not Net.online():
			cam.cull_mask = cam.cull_mask & ~(8 << (1 - idx))
	_update_figure(0.0)

## Was hält der Spieler gerade in der Hand? Genau das sieht auch der Mitspieler.
func held_kind() -> String:
	if hidden or downed:
		return ""
	if weapon == 2:
		return "shotgun"
	if class_id == "teufel":
		return "staff_devil"
	if class_id == "gott":
		return "staff_god"
	return "bat"

func weapon_name() -> String:
	match held_kind():
		"shotgun":
			return G.t("Flinte: %d Patronen", "Shotgun: %d shells") % G.state["shells"]
		"staff_devil":
			return G.t("Teufelsstab", "Devil's staff")
		"staff_god":
			return G.t("Gottesstab", "God's staff")
	return G.t("Schläger", "Bat")

# ------------------------------------------------------------- Waffe in der Ego-Sicht

## Hände und Waffe, wie die eigene Kamera sie sieht.
func _rig(kind: String) -> Dictionary:
	if _rigs.has(kind):
		return _rigs[kind]
	var n := Node3D.new()
	hands.add_child(n)
	var holder := Node3D.new()
	n.add_child(holder)
	var w := Weapons.build(kind, int(look.get("bat", 0)))
	holder.add_child(w)
	for l in w.find_children("*", "Light3D", true, false):
		(l as Light3D).light_energy *= 0.22
	var right := Figure.fp_arm(look, class_id, "r")
	n.add_child(right)
	match kind:
		"shotgun":
			n.position = Vector3(0.24, -0.28, -0.42)
			holder.rotation.y = PI
			right.rotation = Vector3(0.28, 0.35, -0.15)
			var left := Figure.fp_arm(look, class_id, "l")
			n.add_child(left)
			# Die linke Hand stützt den Vorderschaft von unten.
			var up := Vector3(0.0, 0.25, -1.0).normalized()
			var back := Vector3(-0.6, -0.75, 0.15)
			back = (back - up * back.dot(up)).normalized()
			left.transform = Transform3D(Basis(up.cross(back), up, back), Vector3(-0.01, -0.025, -0.29))
		"staff_devil", "staff_god":
			n.position = Vector3(0.42, -0.37, -0.62)
			holder.rotation = Vector3(-0.2, 0, 0.06)
			holder.scale = Vector3.ONE * 0.62
			right.rotation = Vector3(0.12, 0.42, 0.05)
		_:
			n.position = Vector3(0.36, -0.36, -0.56)
			holder.rotation = Vector3(-0.75, 0, -0.22)
			right.rotation = Vector3(-0.1, 0.5, -0.2)
	# Die eigenen Hände sieht nur die eigene Kamera, sie werfen keinen Schatten.
	for part in n.find_children("*", "GeometryInstance3D", true, false):
		part.layers = 8 << idx
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rigs[kind] = {"node": n, "weapon": holder, "base": n.position, "rot": holder.rotation}
	return _rigs[kind]

func _show_weapon() -> void:
	var kind := held_kind()
	if kind == _shown_kind:
		return
	_shown_kind = kind
	for k: String in _rigs:
		_rigs[k]["node"].visible = k == kind
	if kind != "":
		_rig(kind)["node"].visible = true

func _update_figure(delta: float) -> void:
	body.crouching = crouching and not downed
	body.holding = held_kind()
	body.torch_on = torch.visible
	body.aim_pitch = clampf(cam.rotation.x, -0.9, 0.9)
	body.visible = not hidden and not gone
	tag.visible = body.visible and (downed or crouching)
	if tag.visible:
		tag.text = G.t("BRAUCHT HILFE", "NEEDS HELP") if downed else G.t("schleicht …", "sneaking …")
		tag.modulate = Color(1.0, 0.35, 0.3) if downed else Color(0.65, 0.85, 1.0)
		tag.position.y = 0.9 if downed else 1.62
	body.rotation.x = 1.45 if downed else 0.0
	body.position.y = 0.25 if downed else 0.0
	if speed_now > 0.3 and not downed:
		body.walk(speed_now, delta)
	if local:
		_show_weapon()

# ------------------------------------------------------------- Eingaben

func act(a: String) -> bool:
	return Input.is_action_just_pressed(pre + a)

## Bei offenem Menü läuft das Netzwerkspiel weiter, die Figur bleibt aber stehen.
func frozen() -> bool:
	return Net.online() and game.hud != null and game.hud.mode != ""

func _unhandled_input(event: InputEvent) -> void:
	if not local or pre != "p1_" or Touch.wanted():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not game.dead and not downed and not game.busy() and not frozen():
		turn(event.relative.x * 0.0023, event.relative.y * 0.0023)

func turn(x: float, y: float) -> void:
	rotate_y(-x * G.sensitivity)
	cam.rotation.x = clampf(cam.rotation.x - y * G.sensitivity, -1.45, 1.45)

func _process(_delta: float) -> void:
	if view:
		view.global_transform = cam.global_transform

func _physics_process(delta: float) -> void:
	if not local:
		_puppet(delta)
		return
	cooldown -= delta
	noise = maxf(0.0, noise - delta)
	if game.dead or game.busy():
		return
	if downed:
		velocity = Vector3.ZERO
		speed_now = 0.0
		cam.position.y = move_toward(cam.position.y, 0.35, delta * 3.0)
		cam.rotation.z = 0.5
		_update_figure(delta)
		return
	cam.rotation.z = 0.0
	if frozen():
		velocity = Vector3.ZERO
		speed_now = 0.0
		_update_figure(delta)
		return
	var stick := Input.get_vector(pre + "look_left", pre + "look_right", pre + "look_up", pre + "look_down")
	if stick != Vector2.ZERO:
		turn(stick.x * stick.length() * delta * 3.2, stick.y * stick.length() * delta * 2.4)
	if act("flash"):
		torch.visible = not torch.visible and battery > 0.0
		Audio.play_local("click", -6.0)
	if torch.visible:
		battery = maxf(0.0, battery - delta / (G.d()["battery"] * 60.0))
		torch.light_energy = 5.0 if battery > 0.2 or randf() > 0.15 else 0.3
		if battery <= 0.0:
			torch.visible = false
	else:
		battery = minf(1.0, battery + delta / 240.0)
	if act("use"):
		use()
	if hidden:
		velocity = Vector3.ZERO
		speed_now = 0.0
		crouching = false
		_update_figure(delta)
		return
	if act("weapon1"):
		weapon = 1
	if act("weapon2") and G.state["shotgun"]:
		weapon = 2
	if act("attack") and (game.is_night or class_id == "teufel"):
		attack()
	if act("trap"):
		game.place_trap(self)
	if act("heal"):
		game.heal(self)
	crouching = Input.is_action_pressed(pre + "crouch")
	_set_height()
	var iv := Input.get_vector(pre + "left", pre + "right", pre + "fwd", pre + "back")
	var dir := (global_basis * Vector3(iv.x, 0, iv.y)).normalized()
	var running := Input.is_action_pressed(pre + "run") and stamina > 0.05 and not crouching and iv != Vector2.ZERO
	var speed: float = (1.7 if crouching else (5.2 if running else 3.1)) * G.CLASSES[class_id]["speed"]
	if running:
		stamina = maxf(0.0, stamina - delta * 0.22 / G.d()["stamina"])
		noise = 0.6
	else:
		stamina = minf(1.0, stamina + delta * 0.14)
	velocity.x = move_toward(velocity.x, dir.x * speed, delta * 25.0)
	velocity.z = move_toward(velocity.z, dir.z * speed, delta * 25.0)
	if not is_on_floor():
		velocity.y -= 14.0 * delta
	move_and_slide()
	speed_now = Vector2(velocity.x, velocity.z).length()
	_update_figure(delta)
	if speed_now > 0.5 and is_on_floor():
		_step += delta * speed_now
		_bob += delta * speed_now * 2.6
		if _step > 1.7:
			_step = 0.0
			var outside: bool = game.level.is_outside(position)
			Audio.play_local("snow" if outside else "step", -14.0 if crouching else -7.0, randf_range(0.85, 1.15))
	cam.position.y = move_toward(cam.position.y, (1.05 if crouching else 1.6) + sin(_bob) * 0.035, delta * 3.0)
	var view_size := cam.get_viewport().get_visible_rect().size
	hands.scale.x = clampf(view_size.x / maxf(view_size.y, 1.0) / 1.78, 0.62, 1.0)
	hands.position = Vector3(sin(_bob * 0.5) * 0.012, absf(sin(_bob * 0.5)) * 0.012, 0)
	if position.y < -8.0:
		position = game.level.pt["player"][idx] + Vector3(0, 0.1, 0)

func _set_height() -> void:
	var cap := shape.shape as CapsuleShape3D
	cap.height = 1.2 if crouching else 1.75
	shape.position.y = cap.height * 0.5

# ------------------------------------------------------------- Netz

## Alles, was der andere Rechner über diesen Spieler wissen muss.
func pack_net() -> Array:
	return [position, rotation.y, cam.rotation.x, crouching, weapon, torch.visible, hidden, speed_now, attack_no,
		noise, battery, game.cutscene != null]

func apply_net(a: Array) -> void:
	_net = a
	crouching = a[3]
	weapon = a[4]
	torch.visible = a[5]
	hidden = a[6]
	speed_now = a[7]
	noise = a[9]
	battery = a[10]
	away = a[11]
	if _net_attack >= 0 and a[8] != _net_attack:
		attack_no = a[8]
		attack_fx(true)
	_net_attack = a[8]

func _puppet(delta: float) -> void:
	cooldown -= delta
	if _net.is_empty():
		_update_figure(delta)
		return
	var target: Vector3 = _net[0]
	if position.distance_to(target) > 2.5:
		position = target
	else:
		position = position.lerp(target, minf(1.0, delta * 14.0))
	rotation.y = lerp_angle(rotation.y, _net[1], minf(1.0, delta * 14.0))
	cam.rotation.x = lerpf(cam.rotation.x, _net[2], minf(1.0, delta * 14.0))
	cam.position.y = move_toward(cam.position.y, 0.35 if downed else (1.05 if crouching else 1.6), delta * 3.0)
	_set_height()
	_update_figure(delta)
	if speed_now > 0.5 and not hidden and not downed:
		_step += delta * speed_now
		if _step > 1.7:
			_step = 0.0
			Audio.play_at_local("step", game, position, -8.0 if crouching else 0.0, randf_range(0.85, 1.15))

# ------------------------------------------------------------- Aktionen

func looking_at_prompt() -> String:
	if downed:
		return G.t("Du liegst am Boden. Dein Partner muss dir aufhelfen.", "You're down. Your partner has to revive you.")
	var key := "E" if pre == "p1_" else "A"
	if hidden:
		return G.t("%s: Schrank verlassen", "%s: Leave the wardrobe") % key
	var other: Node3D = game.downed_near(self)
	if other:
		return G.t("%s: Aufhelfen (%d/3)", "%s: Revive (%d/3)") % [key, int(other.revive)]
	if ray.is_colliding() and ray.get_collider() is Interact:
		var text: String = (ray.get_collider() as Interact).prompt.call(self)
		return text if key == "E" else text.replace("E:", "A:")
	return ""

func use() -> void:
	if hidden:
		hidden = false
		global_position = exit_pos
		Audio.play("creak", -8.0)
		return
	if game.try_revive(self):
		return
	ray.force_raycast_update()
	if ray.is_colliding() and ray.get_collider() is Interact:
		(ray.get_collider() as Interact).action.call(self)

func attack() -> void:
	if cooldown > 0.0:
		return
	var kind := held_kind()
	if kind == "shotgun" and G.state["shells"] <= 0:
		Audio.play_local("click")
		cooldown = 0.4
		return
	cooldown = {"shotgun": 1.1, "staff_devil": 0.9, "staff_god": 0.85}.get(kind, 0.45 if class_id == "schlaeger" else 0.65)
	noise = 2.5 if kind == "shotgun" else 0.8
	attack_no += 1
	attack_fx(false)
	game.attack_effect(self, cam.global_position, -cam.global_basis.z, weapon)

## Nur Bild und Ton eines Angriffs. Die Wirkung berechnet game.attack_effect().
func attack_fx(remote: bool) -> void:
	var kind := held_kind()
	var sound: String = {"shotgun": "shot", "staff_devil": "fire", "staff_god": "holy"}.get(kind, "swing")
	var db: float = {"shotgun": 3.0, "staff_god": -5.0}.get(kind, -2.0)
	if remote:
		Audio.play_at_local(sound, game, position + Vector3(0, 1.3, 0), db + 6.0)
		body.swing()
	else:
		Audio.play_local(sound, db)
		body.swing()
	var muzzle := cam.global_position - cam.global_basis.z * 0.9 + cam.global_basis.x * 0.2 - cam.global_basis.y * 0.12
	if kind == "shotgun":
		_flash(muzzle, Color(1, 0.75, 0.4), 6.0, 9.0, 0.07)
	elif kind == "staff_god":
		_beam(muzzle, -cam.global_basis.z)
	if remote or not _rigs.has(kind):
		return
	var rig: Dictionary = _rigs[kind]
	var n: Node3D = rig["node"]
	var tw := create_tween()
	if kind == "shotgun":
		n.position = rig["base"] + Vector3(0, 0.02, 0.13)
		tw.tween_property(n, "position", rig["base"], 0.35)
	elif kind == "staff_god" or kind == "staff_devil":
		tw.tween_property(n, "position", rig["base"] + Vector3(-0.1, 0.08, -0.2), 0.14)
		tw.tween_property(n, "position", rig["base"], 0.35)
	else:
		tw.tween_property(n, "rotation", Vector3(-0.55, 0.5, 0.4), 0.11)
		tw.tween_property(n, "rotation", Vector3.ZERO, 0.32)

func _flash(at: Vector3, col: Color, energy: float, rng_m: float, sec: float) -> void:
	var f := B.light(game, at, col, energy, rng_m)
	get_tree().create_timer(sec).timeout.connect(f.queue_free)

## Der Lichtstrahl des Gottesstabs.
func _beam(from: Vector3, dir: Vector3) -> void:
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 7.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var to: Vector3 = from + dir * 7.0 if hit.is_empty() else hit["position"]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1.0, 0.86, 0.45, 0.65)
	var beam := B.cyl(game, (from + to) * 0.5, 0.035, from.distance_to(to), m, 0.09)
	beam.quaternion = Quaternion(Vector3.UP, (to - from).normalized())
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tw := create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, 0.35)
	tw.tween_callback(beam.queue_free)
	_flash(to - dir * 0.3, Color(1.0, 0.85, 0.5), 3.0, 5.0, 0.18)
