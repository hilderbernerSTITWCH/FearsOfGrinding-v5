class_name Tex
extends RefCounted
## PBR-Oberflächen (Farbe, Relief, Rauheit) aus assets/textures/.

static var _cache: Dictionary = {}

static func mat(kind: String, tint: Color, scale := 0.5, rough := 1.0, normal := 1.0, metal := 0.0) -> StandardMaterial3D:
	var key := "%s%s%s%s%s%s" % [kind, tint, scale, rough, normal, metal]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.albedo_texture = load("res://assets/textures/%s_c.jpg" % kind)
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/%s_n.jpg" % kind)
	m.normal_scale = normal
	m.roughness = rough
	m.roughness_texture = load("res://assets/textures/%s_r.jpg" % kind)
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.metallic = metal
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = m
	return m

## Motiv aus assets/art/ (Plakate, Fotos, Karten), auf eine Bildfläche gelegt.
static func art(name_: String, rough := 0.6) -> StandardMaterial3D:
	var key := "art_%s%s" % [name_, rough]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/art/%s.jpg" % name_)
	m.roughness = rough
	m.emission_enabled = true
	m.emission_texture = m.albedo_texture
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission = Color.WHITE
	m.emission_energy_multiplier = 0.28 if name_.begins_with("karte") else 0.04
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = m
	return m

## Wie mat(), aber auf dem Objekt selbst verankert (für Figuren, die sich bewegen).
static func skinned(kind: String, tint: Color, scale := 3.0, rough := 1.0, normal := 0.6) -> StandardMaterial3D:
	var key := "skin_%s%s%s%s%s" % [kind, tint, scale, rough, normal]
	if _cache.has(key):
		return _cache[key]
	var m: StandardMaterial3D = mat(kind, tint, scale, rough, normal).duplicate()
	m.uv1_world_triplanar = false
	m.rim_enabled = true
	m.rim = 0.12
	_cache[key] = m
	return m
