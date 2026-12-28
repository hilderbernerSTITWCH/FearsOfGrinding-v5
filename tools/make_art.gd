extends Node
## Werkzeug: rendert Porträts und Plakatmotive aus den eigenen 3D-Figuren.
## Aufruf: godot --path . res://tools/make_art.tscn   (danach tools/compose_art.py)

const OUT := "/tmp/art"

var vp: SubViewport
var cam: Camera3D
var env: Environment
var key: DirectionalLight3D
var rim: DirectionalLight3D
var fill: DirectionalLight3D

func _ready() -> void:
	G.lang = "de"
	DirAccess.make_dir_recursive_absolute(OUT)
	vp = SubViewport.new()
	vp.size = Vector2i(768, 1014)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ssao_enabled = true
	env.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	key = _sun(Vector3(-0.55, 0.7, 0), true)
	rim = _sun(Vector3(-0.25, 2.5, 0), false)
	fill = _sun(Vector3(-0.1, -0.9, 0), false)
	cam = Camera3D.new()
	vp.add_child(cam)
	cam.current = true
	# Familienfotos (werden später sepia)
	var people := [["om", 4, 0, 4], ["of", 1, 0, 3], ["f2", 5, 1, 2], ["m3", 0, 0, 1], ["kf", 2, 0, 0], ["km", 3, 1, 4]]
	for i in people.size():
		var p: Array = people[i]
		var f := Figure.make({"jacket": p[1], "pants": 1, "skin": p[2], "hair": p[3], "hat": 0, "glasses": i == 1, "body": 0, "variant": p[0]})
		f.idle_look = false
		_light(Color(0.34, 0.32, 0.3), Color(1.0, 0.92, 0.82), Color(0.7, 0.75, 0.9), 1.3, 0.6)
		# Kamera auf die echte Augenhöhe der Figur richten.
		vp.add_child(f)
		for k in 4:
			await get_tree().process_frame
		var eye: Vector3 = f.head.to_global(f.on_head("eye"))
		vp.remove_child(f)
		await _render("foto%d" % i, f, eye + Vector3(0.1, 0.02, 1.2), eye + Vector3(0, -0.13, 0), 34.0)
	# Plakatmotive
	_light(Color(0.09, 0.01, 0.0), Color(1.0, 0.55, 0.2), Color(1.0, 0.15, 0.05), 1.4, 2.6)
	var devil := Figure.make({"jacket": 2, "pants": 1, "skin": 0, "hair": 0, "hat": 0, "glasses": false, "body": 0}, "teufel")
	devil.holding = "staff_devil"
	devil.rotation.y = -0.25
	await _render("m_daemon", devil, Vector3(0.0, 0.95, 2.6), Vector3(0, 1.32, 0), 40.0)
	_light(Color(0.01, 0.035, 0.1), Color(0.7, 0.85, 1.0), Color(0.2, 0.6, 1.0), 1.4, 2.4)
	var ice := Figure.custom("f1", {"skin": Color(0.62, 0.8, 1.0), "shirt": Color(0.16, 0.34, 0.6), "pants": Color(0.12, 0.25, 0.5), "hair": Color(0.85, 0.92, 1.0), "eyes": Color(0.6, 0.95, 1.0)}, ["skin", "eyes", "brows", "shirt", "robe", "hair_long", "hair_curtain"])
	await _render("m_koenigin", ice, Vector3(0.18, 1.52, 1.55), Vector3(0, 1.46, 0), 34.0)
	_light(Color(0.012, 0.02, 0.018), Color(0.75, 0.9, 0.85), Color(0.35, 0.8, 0.6), 0.9, 2.2)
	await _render("m_frau", Monsters.build("lady"), Vector3(0.0, 1.0, 3.2), Vector3(0, 1.55, 0), 40.0)
	_light(Color(0.05, 0.03, 0.0), Color(1.0, 0.85, 0.5), Color(1.0, 0.5, 0.1), 1.0, 2.4)
	await _render("m_krabbler", Monsters.build("crawler"), Vector3(0.55, 0.55, 1.5), Vector3(0, 0.45, 0.2), 45.0)
	_light(Color(0.3, 0.3, 0.3), Color(1.0, 0.95, 0.9), Color(0.7, 0.7, 0.8), 1.4, 0.5)
	var child := Figure.make({"jacket": 3, "pants": 0, "skin": 0, "hair": 2, "hat": 0, "glasses": false, "body": 0, "variant": "kf"})
	child.idle_look = false
	await _render("m_kind", child, Vector3(0.05, 1.22, 1.2), Vector3(0, 1.1, 0), 34.0)
	get_tree().quit()

func _sun(rot: Vector3, shadow: bool) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.rotation = rot
	l.shadow_enabled = shadow
	vp.add_child(l)
	return l

func _light(bg: Color, key_col: Color, rim_col: Color, key_e: float, rim_e: float) -> void:
	env.background_color = bg
	env.ambient_light_color = key_col.lerp(Color.WHITE, 0.4)
	env.ambient_light_energy = 0.22
	key.light_color = key_col
	key.light_energy = key_e
	rim.light_color = rim_col
	rim.light_energy = rim_e
	fill.light_color = rim_col
	fill.light_energy = rim_e * 0.25

func _render(name_: String, f: Figure, from: Vector3, to: Vector3, fov: float) -> void:
	vp.add_child(f)
	cam.fov = fov
	cam.position = from
	cam.look_at(to)
	for i in 16:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("%s/%s.png" % [OUT, name_])
	f.queue_free()
	await get_tree().process_frame
