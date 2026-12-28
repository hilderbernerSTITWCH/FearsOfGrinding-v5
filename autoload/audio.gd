extends Node
## Alle Klänge und die Musik werden hier synthetisiert.
## Eigene Dateien in assets/audio/<name>.ogg haben Vorrang.

const RATE := 22050
var lib: Dictionary = {}
var music: AudioStreamPlayer
var music2: AudioStreamPlayer
var _current := ""
var voice: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 1922
	for bus in ["Music", "SFX", "Voice"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	var rev := AudioEffectReverb.new()
	rev.room_size = 0.6
	rev.wet = 0.18
	AudioServer.add_bus_effect(AudioServer.get_bus_index("SFX"), rev)
	apply_volume()
	music = AudioStreamPlayer.new()
	music.bus = "Music"
	add_child(music)
	music2 = AudioStreamPlayer.new()
	music2.bus = "Music"
	add_child(music2)
	voice = AudioStreamPlayer.new()
	voice.bus = "Voice"
	voice.volume_db = 3.0
	add_child(voice)
	_build()

func apply_volume() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(G.music_vol, 0.001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(maxf(G.sfx_vol, 0.001)))

## Sprachausgabe. Gibt die Länge in Sekunden zurück.
func say(key: String) -> float:
	var path := "res://assets/voice/%s.ogg" % key
	if not ResourceLoader.exists(path):
		return 2.0
	voice.stream = load(path)
	voice.play()
	return voice.stream.get_length()

func _noise() -> float:
	return _rng.randf_range(-1.0, 1.0)

func _wav(s: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(s.size() * 2)
	for i in s.size():
		data.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = s.size()
	return w

func _buf(dur: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(RATE * dur))
	return b

## Ton mit Abklingen, wird in einen Puffer gemischt (läuft am Ende um = nahtlose Schleifen).
func _add(b: PackedFloat32Array, at: float, freq: float, dur: float, vol: float, decay := 3.0, harm := 0.3) -> void:
	var start := int(at * RATE)
	var n := int(dur * RATE)
	for i in n:
		var t := float(i) / RATE
		var env := exp(-decay * t) * minf(1.0, i / 60.0) * minf(1.0, (n - i) / 200.0)
		var v := sin(TAU * freq * t) + harm * sin(TAU * freq * 2.01 * t) + harm * 0.5 * sin(TAU * freq * 3.0 * t)
		var k := (start + i) % b.size()
		b[k] += v * env * vol

func _noise_burst(dur: float, vol: float, decay: float, smooth: float) -> PackedFloat32Array:
	var b := _buf(dur)
	var last := 0.0
	for i in b.size():
		var t := float(i) / RATE
		last = lerpf(_noise(), last, smooth)
		b[i] = last * vol * exp(-decay * t)
	return b

func _thump(b: PackedFloat32Array, at: float, f0: float, vol: float, decay: float) -> void:
	var start := int(at * RATE)
	var phase := 0.0
	for i in int(0.5 * RATE):
		if start + i >= b.size():
			return
		var t := float(i) / RATE
		phase += TAU * f0 * exp(-t * 3.0) / RATE
		b[start + i] += sin(phase) * vol * exp(-decay * t) + _noise() * vol * 0.4 * exp(-60.0 * t)

func _build() -> void:
	var b: PackedFloat32Array
	b = _buf(0.5); _thump(b, 0.0, 110.0, 0.9, 9.0); lib["thud"] = _wav(b)
	b = _buf(0.9); _thump(b, 0.0, 70.0, 0.9, 8.0); _thump(b, 0.28, 60.0, 0.6, 9.0); lib["heart"] = _wav(b)
	b = _buf(1.1); _thump(b, 0.0, 120.0, 0.9, 8.0); _thump(b, 0.3, 130.0, 0.8, 8.0); _thump(b, 0.6, 115.0, 1.0, 7.0); lib["knock"] = _wav(b)
	lib["step"] = _wav(_noise_burst(0.12, 0.5, 40.0, 0.85))
	lib["snow"] = _wav(_noise_burst(0.18, 0.35, 18.0, 0.4))
	lib["swing"] = _wav(_noise_burst(0.25, 0.5, 12.0, 0.75))
	lib["glass"] = _wav(_noise_burst(0.9, 0.7, 5.0, 0.05))
	lib["flip"] = _wav(_noise_burst(0.09, 0.45, 35.0, 0.3))
	b = _noise_burst(0.7, 0.9, 6.0, 0.55); _thump(b, 0.0, 160.0, 0.8, 10.0); lib["wood"] = _wav(b)
	b = _noise_burst(1.4, 1.0, 4.5, 0.35); _thump(b, 0.0, 90.0, 1.0, 5.0); lib["shot"] = _wav(b)
	b = _noise_burst(0.3, 0.5, 25.0, 0.2); _thump(b, 0.0, 200.0, 0.7, 20.0); lib["hit"] = _wav(b)
	b = _buf(0.9); _add(b, 0.0, 1318.0, 0.8, 0.3, 5.0); _add(b, 0.12, 1760.0, 0.7, 0.3, 5.0); lib["cash"] = _wav(b)
	b = _buf(1.4); _add(b, 0.0, 987.0, 1.3, 0.35, 3.0); _add(b, 0.0, 1244.0, 1.3, 0.2, 3.0); lib["bell"] = _wav(b)
	b = _buf(1.6)
	for i in 6:
		_add(b, i * 0.09, [523.0, 659.0, 784.0, 1046.0, 1318.0, 1568.0][i], 0.9, 0.22, 4.0)
	lib["rare"] = _wav(b)
	b = _buf(0.15); _add(b, 0.0, 660.0, 0.1, 0.3, 20.0); lib["click"] = _wav(b)
	b = _buf(0.5); _add(b, 0.0, 130.0, 0.4, 0.5, 4.0, 0.8); lib["deny"] = _wav(b)
	# Türknarren
	b = _buf(1.3)
	var ph := 0.0
	for i in b.size():
		var p := float(i) / b.size()
		ph += TAU * (220.0 + 260.0 * p + 60.0 * sin(p * 37.0)) / RATE
		b[i] = signf(sin(ph)) * 0.18 * sin(PI * p) * (0.6 + 0.4 * sin(p * 130.0))
	lib["creak"] = _wav(b)
	# Schrei
	b = _buf(1.3)
	ph = 0.0
	for i in b.size():
		var p := float(i) / b.size()
		ph += TAU * (lerpf(520.0, 1500.0, minf(p * 3.0, 1.0)) + sin(p * 90.0) * 140.0) / RATE
		var v := sin(ph) * 0.6 + signf(sin(ph * 1.51)) * 0.3 + _noise() * 0.5
		b[i] = clampf(v * 1.8, -1.0, 1.0) * (1.0 - p * p)
	lib["scream"] = _wav(b)
	# Flüstern
	b = _buf(2.2)
	var low := 0.0
	for i in b.size():
		var t := float(i) / RATE
		low = lerpf(_noise(), low, 0.5)
		b[i] = low * 0.35 * maxf(0.0, sin(t * 9.0) * sin(t * 3.3)) * sin(PI * t / 2.2)
	lib["whisper"] = _wav(b)
	# Knurren
	b = _buf(1.2)
	ph = 0.0
	for i in b.size():
		var p := float(i) / b.size()
		ph += TAU * (62.0 + 9.0 * sin(p * 50.0)) / RATE
		b[i] = clampf((sin(ph) + signf(sin(ph * 2.02)) * 0.4 + _noise() * 0.25), -1.0, 1.0) * 0.6 * sin(PI * p)
	lib["growl"] = _wav(b)
	# Hund
	b = _buf(0.55)
	ph = 0.0
	for i in b.size():
		var t := float(i) / RATE
		var p := fmod(t, 0.28) / 0.28
		ph += TAU * lerpf(520.0, 260.0, p) / RATE
		b[i] = clampf((sin(ph) + 0.5 * sin(ph * 2.0) + _noise() * 0.5) * 1.4, -1.0, 1.0) * maxf(0.0, sin(PI * p * 1.4)) * 0.6
	lib["bark"] = _wav(b)
	b = _buf(0.7)
	_add(b, 0.0, 480.0, 0.3, 0.3, 4.0, 0.4)
	_add(b, 0.25, 620.0, 0.4, 0.25, 4.0, 0.4)
	lib["whine"] = _wav(b)
	# Telefon
	b = _buf(2.4)
	for i in 20:
		_add(b, i * 0.05 + (0.3 if i >= 10 else 0.0), 1400.0 if i % 2 == 0 else 1750.0, 0.05, 0.3, 2.0, 0.6)
	lib["phone"] = _wav(b)
	# Auto
	b = _buf(3.0)
	ph = 0.0
	for i in b.size():
		var t := float(i) / RATE
		ph += TAU * (48.0 + 3.0 * sin(t * 5.0)) / RATE
		b[i] = (signf(sin(ph)) * 0.12 + sin(ph * 2.0) * 0.18 + _noise() * 0.05)
	lib["car"] = _wav(b, true)
	# Teufelsfeuer und Himmelschor
	b = _noise_burst(1.3, 0.9, 2.5, 0.8)
	_thump(b, 0.0, 60.0, 0.9, 3.0)
	lib["fire"] = _wav(b)
	b = _buf(2.5)
	for f: float in [392.0, 494.0, 587.0, 784.0]:
		_add(b, 0.0, f, 2.4, 0.14, 0.8, 0.2)
	lib["holy"] = _wav(b)
	# Fernseher-Rauschen
	lib["static"] = _wav(_noise_burst(1.5, 0.3, 0.3, 0.0))
	_build_music()

func _build_music() -> void:
	# Nacht: tiefer Drone mit Wind und vereinzelten verstimmten Tönen.
	var b := _buf(16.0)
	var low := 0.0
	for i in b.size():
		var t := float(i) / RATE
		low = lerpf(_noise(), low, 0.985)
		var wind := low * (0.7 + 0.6 * sin(TAU * t / 8.0))
		b[i] = (sin(TAU * 55.0 * t) * 0.20 + sin(TAU * 55.5 * t) * 0.15 + sin(TAU * 82.5 * t) * 0.06) * (0.7 + 0.3 * sin(TAU * 0.125 * t)) + wind
	_add(b, 2.0, 466.0, 4.0, 0.06, 1.0, 0.1)
	_add(b, 6.5, 440.0, 4.0, 0.06, 1.0, 0.1)
	_add(b, 11.0, 311.0, 4.0, 0.07, 0.9, 0.1)
	lib["night"] = _wav(b, true)
	# Tag: ruhige, leicht schiefe Spieluhr.
	b = _buf(12.8)
	var mel := [440.0, 523.0, 659.0, 523.0, 587.0, 698.0, 659.0, 494.0, 440.0, 523.0, 659.0, 880.0, 831.0, 659.0, 587.0, 494.0]
	for i in mel.size():
		_add(b, i * 0.8, mel[i] * (1.004 if i % 5 == 0 else 1.0), 1.6, 0.13, 2.6, 0.15)
		if i % 4 == 0:
			_add(b, i * 0.8, [110.0, 146.8, 110.0, 164.8][i / 4], 3.2, 0.16, 0.8, 0.2)
	lib["day"] = _wav(b, true)
	# Jagd: pulsierender Bass und schrille Streicher.
	b = _buf(6.4)
	for i in 16:
		_thump(b, i * 0.4, 75.0, 0.55, 8.0)
		_add(b, i * 0.4 + 0.2, 58.0 if i % 8 < 6 else 61.7, 0.2, 0.3, 5.0, 0.8)
	for i in b.size():
		var t := float(i) / RATE
		b[i] += (sin(TAU * 622.5 * t) + sin(TAU * 660.0 * t)) * 0.035 * (0.5 + 0.5 * sin(TAU * 7.5 * t))
	lib["chase"] = _wav(b, true)
	# Supermarkt: blecherne Kaufhausmusik
	b = _buf(9.6)
	var jingle := [523.0, 659.0, 784.0, 659.0, 587.0, 740.0, 880.0, 740.0, 494.0, 587.0, 784.0, 587.0]
	for i in jingle.size():
		_add(b, i * 0.8, jingle[i], 0.9, 0.11, 3.5, 0.5)
		_add(b, i * 0.8 + 0.4, jingle[i] * 0.5, 0.4, 0.09, 6.0, 0.2)
	lib["market"] = _wav(b, true)
	# Schule: Glockenspiel
	b = _buf(9.6)
	for i in 12:
		_add(b, i * 0.8, [784.0, 659.0, 698.0, 523.0, 784.0, 880.0, 698.0, 659.0, 587.0, 523.0, 587.0, 494.0][i], 1.8, 0.13, 2.0, 0.08)
	lib["school"] = _wav(b, true)
	# Menü
	b = _buf(16.0)
	for i in b.size():
		var t := float(i) / RATE
		b[i] = (sin(TAU * 65.5 * t) * 0.16 + sin(TAU * 98.0 * t) * 0.08 + sin(TAU * 66.0 * t) * 0.1) * (0.6 + 0.4 * sin(TAU * t / 16.0))
	for i in 8:
		_add(b, i * 2.0, [523.0, 622.0, 784.0, 740.0, 523.0, 622.0, 415.0, 392.0][i], 3.0, 0.08, 1.4, 0.1)
	lib["menu"] = _wav(b, true)

func stream(n: String) -> AudioStream:
	var path := "res://assets/audio/%s.ogg" % n
	if not ResourceLoader.exists(path):
		path = "res://assets/voice/%s.ogg" % n
	if ResourceLoader.exists(path):
		return load(path)
	return lib.get(n)

func play_music(n: String) -> void:
	if n == _current:
		return
	_current = n
	music.stream = _music_stream(n)
	music.volume_db = -30.0
	music.play()
	create_tween().tween_property(music, "volume_db", -5.0, 1.5)

## Musik aus assets/audio/music_<name>.ogg, als Schleife.
func _music_stream(n: String) -> AudioStream:
	var path := "res://assets/audio/music_%s.ogg" % n
	if not ResourceLoader.exists(path):
		return lib.get(n, lib.get("night"))
	var st: AudioStreamOggVorbis = load(path)
	st.loop = true
	return st

## Zweite Musikspur für Verfolgungen (0..1).
func chase(amount: float) -> void:
	if not music2.playing:
		music2.stream = _music_stream("chase")
		music2.volume_db = -60.0
		music2.play()
	music2.volume_db = move_toward(music2.volume_db, lerpf(-60.0, -6.0, amount), 1.2)

func stop_chase() -> void:
	music2.stop()

## Online-Host: Geräusche der Spielwelt auch beim Mitspieler abspielen.
var mirror: Callable

func play(n: String, db := 0.0, pitch := 1.0) -> void:
	if mirror.is_valid():
		mirror.call(["audio", n, db, pitch])
	play_local(n, db, pitch)

## Nur auf diesem Gerät (eigene Schritte, Menüklicks, Herzschlag).
func play_local(n: String, db := 0.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream(n)
	p.bus = "SFX"
	p.volume_db = db
	p.pitch_scale = pitch
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

func play_at(n: String, parent: Node, pos: Vector3, db := 0.0, pitch := 1.0) -> void:
	if mirror.is_valid():
		mirror.call(["audio3", n, pos, db, pitch])
	play_at_local(n, parent, pos, db, pitch)

func play_at_local(n: String, parent: Node, pos: Vector3, db := 0.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream(n)
	p.bus = "SFX"
	p.volume_db = db
	p.pitch_scale = pitch
	p.unit_size = 5.0
	p.position = pos
	parent.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
