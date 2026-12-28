extends CanvasLayer
## Nachbearbeitung (Körnung, Vignette) und Jumpscares mit Abklingzeit.

var cooldown := 0.0
var fx: ColorRect
var flash: ColorRect
var face: Face
var hurt := 0.0

class Face extends Control:
	var jitter := 0.0
	func _process(_d: float) -> void:
		if visible:
			queue_redraw()
	func _draw() -> void:
		var c := size * 0.5 + Vector2(randf_range(-jitter, jitter), randf_range(-jitter, jitter))
		var s := size.y / 720.0
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.92))
		_oval(c, Vector2(230, 320) * s, Color(0.72, 0.68, 0.6))
		for side in [-1.0, 1.0]:
			_oval(c + Vector2(95 * side, -70) * s, Vector2(70, 52) * s, Color(0.03, 0.0, 0.0))
			draw_circle(c + Vector2(95 * side, -66) * s, 9 * s, Color(1, 0.9, 0.8))
			draw_line(c + Vector2(95 * side, -20) * s, c + Vector2(110 * side, 130) * s, Color(0.1, 0.02, 0.02), 7 * s)
		_oval(c + Vector2(0, 165) * s, Vector2(105, 90) * s, Color(0.02, 0.0, 0.0))
		for i in 9:
			var x := (i - 4) * 22.0 * s
			draw_line(c + Vector2(x, 85 * s), c + Vector2(x + 4 * s, 120 * s), Color(0.7, 0.65, 0.5), 8 * s)
		draw_line(c + Vector2(-60, -290) * s, c + Vector2(20, -150) * s, Color(0.15, 0.1, 0.08), 4 * s)
	func _oval(center: Vector2, r: Vector2, col: Color) -> void:
		var pts := PackedVector2Array()
		for i in 40:
			var a := TAU * i / 40.0
			pts.append(center + Vector2(cos(a) * r.x, sin(a) * r.y))
		draw_colored_polygon(pts, col)

func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float hurt = 0.0;
uniform float vhs = 1.0;
float rand(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - 0.5;
	// leichte Wölbung wie bei einer alten Kamera
	uv = 0.5 + d * (1.0 + dot(d, d) * 0.045 * vhs) * (1.0 - 0.012 * vhs);
	// Bandfehler
	float line = step(0.997, rand(vec2(floor(uv.y * 90.0), floor(TIME * 9.0))));
	uv.x += line * 0.006 * vhs;
	float ab = 0.0012 + 0.0016 * vhs + hurt * 0.006;
	vec3 c = vec3(texture(screen, uv + d * ab * 2.0).r, texture(screen, uv).g, texture(screen, uv - d * ab * 2.0).b);
	// Farbabstimmung: kalte Schatten, warme Lichter
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(l), 0.18 * vhs);
	c += vec3(-0.008, 0.006, 0.018) * (1.0 - l) * vhs;
	c *= mix(vec3(1.0), vec3(1.07, 1.0, 0.9), l * vhs);
	c += (rand(uv * (1.0 + fract(TIME))) - 0.5) * (0.035 + 0.045 * vhs);
	c -= (0.5 - 0.5 * cos(uv.y * 720.0 * 1.5)) * 0.025 * vhs;
	float v = smoothstep(0.88, 0.3, length(d));
	c *= mix(0.3, 1.0, v);
	c = mix(c, vec3(0.35, 0.0, 0.0), hurt * smoothstep(0.2, 0.75, length(d)));
	COLOR = vec4(c, 1.0);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	fx = _rect(Color.WHITE)
	fx.material = mat
	face = Face.new()
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.visible = false
	add_child(face)
	flash = _rect(Color(0, 0, 0, 0))

func _rect(col: Color) -> ColorRect:
	var r := ColorRect.new()
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.color = col
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r

func _process(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	hurt = maxf(0.0, hurt - delta * 0.5)
	(fx.material as ShaderMaterial).set_shader_parameter("hurt", hurt)
	(fx.material as ShaderMaterial).set_shader_parameter("vhs", 1.0 if G.vhs else 0.15)

func ready_to_scare() -> bool:
	return cooldown <= 0.0 and G.scare_level > 0.0

## Lauter Schreck mit Fratze.
func scream(force := false) -> void:
	if G.scare_level <= 0.0 or (not force and cooldown > 0.0):
		return
	cooldown = G.d()["scare_cd"]
	Audio.play_local("scream", -2.0 if G.scare_level < 1.0 else 4.0)
	face.jitter = 22.0 * G.scare_level
	face.visible = true
	if G.scare_level >= 1.0:
		flash.color = Color(0.9, 0.85, 0.8, 0.8)
		create_tween().tween_property(flash, "color:a", 0.0, 0.2)
	get_tree().create_timer(0.55).timeout.connect(func() -> void: face.visible = false)

func fade_in(sec := 1.5) -> void:
	flash.color = Color(0, 0, 0, 1)
	create_tween().tween_property(flash, "color:a", 0.0, sec)

func clear() -> void:
	face.visible = false
	flash.color = Color(0, 0, 0, 0)
	hurt = 0.0
	cooldown = 0.0
