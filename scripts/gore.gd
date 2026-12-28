class_name Gore
extends RefCounted
## Erzeugt Blutlachen-Texturen im Code (unregelmäßiger Rand, Spritzer, Schleifspuren).

const VARIANTS := 4
const SIZE := 256

static var _albedo: Array = []
static var _orm: ImageTexture

static func albedo(i: int) -> ImageTexture:
	if _albedo.is_empty():
		for v in VARIANTS:
			_albedo.append(_make(v))
	return _albedo[i % VARIANTS]

## Nass glänzend: Rauheit niedrig, nicht metallisch.
static func orm() -> ImageTexture:
	if _orm == null:
		var img := Image.create(4, 4, false, Image.FORMAT_RGB8)
		img.fill(Color(1.0, 0.16, 0.0))
		_orm = ImageTexture.create_from_image(img)
	return _orm

static func _make(v: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 911 + v * 77
	var noise := FastNoiseLite.new()
	noise.seed = 40 + v
	noise.frequency = 0.028
	noise.fractal_octaves = 4
	# Tropfen: [Mitte, Radius]
	var drops: Array = []
	var c := Vector2(SIZE, SIZE) * 0.5
	for i in 46:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.26, 0.47) * SIZE
		drops.append([c + Vector2(cos(a), sin(a)) * d, rng.randf_range(1.2, 6.5) * (1.3 - d / (SIZE * 0.5))])
	# Schleifspur
	var smear_dir := Vector2.from_angle(rng.randf() * TAU)
	for i in 14:
		var k := i / 13.0
		drops.append([c + smear_dir * (SIZE * (0.12 + k * 0.3)), lerpf(15.0, 2.0, k)])
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var p := Vector2(x, y)
			var n := noise.get_noise_2d(x, y)
			var edge := SIZE * 0.23 + n * SIZE * 0.17
			var dist := p.distance_to(c)
			var cover := clampf((edge - dist) / 3.0, 0.0, 1.0)
			for d: Array in drops:
				cover = maxf(cover, clampf((float(d[1]) - p.distance_to(d[0]) + n * 3.0) / 1.5, 0.0, 1.0))
			if cover <= 0.0:
				img.set_pixel(x, y, Color(0.09, 0.0, 0.0, 0.0))
				continue
			# Ränder trocknen dunkler, die Mitte ist tief rot.
			var core := clampf((edge - dist) / (SIZE * 0.12), 0.0, 1.0)
			var shade := 0.11 + 0.07 * core + noise.get_noise_2d(x * 3.0, y * 3.0) * 0.05
			img.set_pixel(x, y, Color(shade, 0.004, 0.003, cover * (0.88 + 0.12 * core)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
