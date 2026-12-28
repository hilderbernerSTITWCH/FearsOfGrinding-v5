extends Node
## Zwischensequenz: Kamerafahrten, Stimmen, Untertitel. Überspringbar.
## Mit Handkamera, Blenden, Zoom, Beben, Blitzen, Titelkarten und Filmkorn.

signal finished

const GRAIN := """
shader_type canvas_item;
void fragment() {
	vec2 d = (UV - 0.5) * vec2(1.0, 1.15);
	float v = smoothstep(0.28, 0.78, length(d));
	float n = fract(sin(dot(UV * vec2(431.7, 217.3) + fract(TIME) * 7.0, vec2(12.9898, 78.233))) * 43758.5453);
	COLOR = vec4(vec3(n * 0.12), clamp(v * 0.85 + n * 0.055, 0.0, 1.0));
}
"""

var game: Node3D
var cam: Camera3D
var shots: Array = []
var i := -1
var t := 0.0
var dur := 1.0
var layer: CanvasLayer
var sub: Label
var black: ColorRect
var white: ColorRect
var title: Label
var bars: Array[ColorRect] = []
var _age := 0.0
var _scare := 2.5

## shot: {"from", "to", "look", "look_to"?, "voice"?, "dur"?, "sound"?, "call"?: Callable, "tick"?: Callable,
##        "fov"?, "fov_to"?, "shake"?, "flash"?, "title"?}
func play(g: Node3D, list: Array) -> void:
	game = g
	shots = list
	process_mode = Node.PROCESS_MODE_PAUSABLE
	cam = Camera3D.new()
	cam.fov = 60.0
	add_child(cam)
	cam.make_current()
	# Schwaches Fülllicht an der Kamera, damit dunkle Orte erkennbar bleiben.
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.62, 0.7, 0.9)
	fill.light_energy = 0.45
	fill.omni_range = 11.0
	fill.omni_attenuation = 0.8
	cam.add_child(fill)
	layer = CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	var grain := _full(Color.WHITE)
	var shader := Shader.new()
	shader.code = GRAIN
	var sm := ShaderMaterial.new()
	sm.shader = shader
	grain.material = sm
	black = _full(Color.BLACK)
	white = _full(Color(0.85, 0.9, 1.0))
	white.modulate.a = 0.0
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 1.0
		bar.anchor_bottom = 0.0 if top else 1.0
		layer.add_child(bar)
		bars.append(bar)
	var tw := create_tween().set_parallel()
	tw.tween_property(bars[0], "anchor_bottom", 0.12, 0.7)
	tw.tween_property(bars[1], "anchor_top", 0.88, 0.7)
	sub = _text(0.08, 0.92, 0.77, 0.87, 26)
	title = _text(0.05, 0.95, 0.4, 0.56, 62)
	title.add_theme_color_override("font_color", Color(0.85, 0.08, 0.06))
	title.modulate.a = 0.0
	var skip := Label.new()
	skip.text = G.t("E / A: überspringen", "E / A: skip")
	skip.anchor_left = 0.8
	skip.anchor_top = 0.93
	skip.modulate.a = 0.5
	layer.add_child(skip)
	_next()

func _full(col: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = col
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(r)
	return r

func _text(left: float, right: float, top: float, bottom: float, size: int) -> Label:
	var l := Label.new()
	l.anchor_left = left
	l.anchor_right = right
	l.anchor_top = top
	l.anchor_bottom = bottom
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	layer.add_child(l)
	return l

func _next() -> void:
	i += 1
	if i >= shots.size():
		end()
		return
	var s: Dictionary = shots[i]
	t = 0.0
	dur = s.get("dur", 3.0)
	sub.text = ""
	if s.has("voice"):
		var key: String = s["voice"]
		dur = maxf(dur, Audio.say(key) + 0.6)
		sub.text = Lines.T[key][0 if G.lang == "de" else 1]
	if s.has("sound"):
		Audio.play(s["sound"], 2.0)
	if s.has("call"):
		(s["call"] as Callable).call()
	black.modulate.a = 1.0
	create_tween().tween_property(black, "modulate:a", 0.0, 0.55)
	if s.get("flash", false) and G.scare_level > 0.0:
		white.modulate.a = 0.8 * G.scare_level
		create_tween().tween_property(white, "modulate:a", 0.0, 0.5)
		Audio.play("sting", -4.0)
	if s.has("title"):
		title.text = s["title"]
		var tw := create_tween()
		tw.tween_property(title, "modulate:a", 1.0, 0.9)
		tw.tween_interval(1.4)
		tw.tween_property(title, "modulate:a", 0.0, 0.8)
		Audio.play("heart", 2.0)
	_move(0.0)

func _move(k: float) -> void:
	var s: Dictionary = shots[i]
	var from: Vector3 = s["from"]
	var look: Vector3 = s["look"]
	var e := smoothstep(0.0, 1.0, k)
	cam.global_position = from.lerp(s.get("to", from), e)
	cam.look_at(look.lerp(s.get("look_to", look), e))
	var fov: float = s.get("fov", 60.0)
	cam.fov = lerpf(fov, s.get("fov_to", fov - 6.0), e)
	# Handkamera: ruhiges Atmen, bei "shake" ein Beben.
	cam.rotate_object_local(Vector3.RIGHT, sin(_age * 1.7) * 0.0045 + sin(_age * 4.3) * 0.0015)
	cam.rotate_object_local(Vector3.UP, sin(_age * 1.1) * 0.0055)
	cam.rotate_object_local(Vector3.BACK, sin(_age * 0.7) * 0.006)
	var shake: float = s.get("shake", 0.0) * G.scare_level
	if shake > 0.0:
		cam.h_offset = randf_range(-shake, shake)
		cam.v_offset = randf_range(-shake, shake)
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0
	if s.has("tick"):
		(s["tick"] as Callable).call(e)

func _process(delta: float) -> void:
	if i < 0 or i >= shots.size():
		return
	_age += delta
	t += delta
	_scare -= delta
	if _scare <= 0.0:
		_scare = randf_range(3.5, 6.5)
		Audio.play(["whisper", "creak", "breath", "scrape"][randi() % 4], -12.0)
	_move(minf(1.0, t / dur))
	if _age > 0.6 and (Input.is_action_just_pressed("p1_use") or Input.is_action_just_pressed("p2_use") or Input.is_action_just_pressed("p1_pause")):
		# Effekte der übrigen Einstellungen noch ausführen.
		for k in range(i + 1, shots.size()):
			if shots[k].has("call"):
				(shots[k]["call"] as Callable).call()
		Audio.voice.stop()
		end()
	elif t >= dur:
		_next()

func end() -> void:
	i = shots.size()
	finished.emit()
	queue_free()
