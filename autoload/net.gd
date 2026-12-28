extends Node
## Online-Koop für zwei Spieler. Der Host rechnet das Spiel, der Gast spiegelt es.
## Zwei Wege:
##  - "relay":  über einen öffentlichen MQTT-Server, Verbindung per Raum-Code. Geht ohne
##              Portfreigabe, auch hinter DS-Lite/CGNAT. Nachrichten sind signiert.
##  - "direct": ENet direkt zur IP-Adresse (WLAN, VPN wie Tailscale oder Portfreigabe).

const PORT := 24872
const PROTOCOL := 4
const BROKERS := [["broker.hivemq.com", 1883], ["broker.emqx.io", 1883], ["test.mosquitto.org", 1883]]
const ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

signal status_changed(text: String)

var role := ""          # "", "host", "client"
var transport := ""     # "relay", "direct"
var code := ""
var active := false     # Partner ist da
var ready_to_share := false  # Code bzw. Server steht
var error := ""
var inbox: Array[Dictionary] = []
var ping_ms := 0
## Für Tests: eigener MQTT-Server statt der öffentlichen.
var broker_override: Array = []

var _enet: ENetMultiplayerPeer
var _enet_peer := 0
var _tcp: StreamPeerTCP
var _buf := PackedByteArray()
var _step := ""
var _broker := 0
var _timeout := 0.0
var _ping := 0.0
var _silence := 0.0
var _hb := 0.0
var _key := PackedByteArray()
var _sub := ""
var _pub := ""
var _seq := 0
var _last_seq := 0
var _last_seq_u := 0
var gen := 0            # zählt Neustarts der Szene, damit alte Pakete ignoriert werden
var _session := 0
var _peer_session := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func online() -> bool:
	return role != ""

func is_host() -> bool:
	return role == "host"

func is_client() -> bool:
	return role == "client"

func close() -> void:
	if active:
		send({"t": "bye"})
		if _enet:
			_enet.poll()
	if _enet:
		_enet.close()
		_enet = null
	if _tcp:
		_tcp.disconnect_from_host()
		_tcp = null
	role = ""
	transport = ""
	code = ""
	active = false
	ready_to_share = false
	error = ""
	inbox.clear()
	_buf.clear()
	_step = ""

func _begin(r: String, t: String) -> void:
	close()
	role = r
	transport = t
	_seq = 0
	_last_seq = 0
	_last_seq_u = 0
	_peer_session = 0
	gen = 0
	_session = randi() | 1
	_silence = 0.0

# ------------------------------------------------------------------ Starten

func host_direct() -> bool:
	_begin("host", "direct")
	_enet = ENetMultiplayerPeer.new()
	if _enet.create_server(PORT, 1) != OK:
		return _fail(G.t("Port %d ist belegt." % PORT, "Port %d is in use." % PORT))
	_hook_enet()
	_key = _derive("direct")
	ready_to_share = true
	_say(G.t("Warte auf deinen Freund …", "Waiting for your friend …"))
	return true

func join_direct(address: String) -> bool:
	_begin("client", "direct")
	_enet = ENetMultiplayerPeer.new()
	if _enet.create_client(address.strip_edges(), PORT) != OK:
		return _fail(G.t("Ungültige Adresse.", "Invalid address."))
	_hook_enet()
	_key = _derive("direct")
	_timeout = 10.0
	_say(G.t("Verbinde mit %s …", "Connecting to %s …") % address)
	return true

func host_relay() -> void:
	_begin("host", "relay")
	_broker = 0
	var c := ""
	var rnd := Crypto.new().generate_random_bytes(6)
	for i in 6:
		c += ALPHABET[rnd[i] % ALPHABET.length()]
	code = c
	_connect_broker()

func join_relay(text: String) -> bool:
	var clean := text.strip_edges().to_upper().replace(" ", "").replace("-", "")
	if clean.length() != 7 or not clean[0].is_valid_int():
		return _fail(G.t("Der Code sieht so aus: 1-ABC234", "A code looks like: 1-ABC234"))
	_begin("client", "relay")
	_broker = clampi(clean[0].to_int() - 1, 0, BROKERS.size() - 1)
	code = clean.substr(1)
	_connect_broker()
	return true

func shown_code() -> String:
	return "%d-%s" % [_broker + 1, code]

func local_addresses() -> String:
	var out: Array[String] = []
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			out.append(a)
	return ", ".join(out) if not out.is_empty() else "?"

func _hook_enet() -> void:
	_enet.peer_connected.connect(func(id: int) -> void:
		_enet_peer = id
		_silence = 0.0
		active = true
		_say(G.t("Verbunden!", "Connected!")))
	_enet.peer_disconnected.connect(func(_id: int) -> void: _drop(G.t("Die Verbindung wurde getrennt.", "The connection was closed.")))

func _derive(secret: String) -> PackedByteArray:
	return ("fears-of-grinding-%d-%s" % [PROTOCOL, secret]).sha256_buffer()

func _connect_broker() -> void:
	var b: Array = broker_override if not broker_override.is_empty() else BROKERS[_broker]
	_key = _derive(code)
	_tcp = StreamPeerTCP.new()
	_buf.clear()
	_step = "tcp"
	_timeout = 6.0
	_say(G.t("Verbinde mit dem Vermittlungsserver …", "Connecting to the relay server …"))
	if _tcp.connect_to_host(b[0], b[1]) != OK:
		_broker_failed()

func _broker_failed() -> void:
	if _tcp:
		_tcp.disconnect_from_host()
	_tcp = null
	if role == "host" and _broker + 1 < BROKERS.size() and broker_override.is_empty():
		_broker += 1
		_connect_broker()
		return
	_fail(G.t("Kein Vermittlungsserver erreichbar. Prüfe dein Internet oder nutze die Direktverbindung.",
		"No relay server reachable. Check your internet or use the direct connection."))

func _fail(text: String) -> bool:
	error = text
	_say(text)
	var keep := text
	close()
	error = keep
	return false

func _drop(text: String) -> void:
	if role == "":
		return
	if role == "host":
		# Der Host bleibt offen und spielt weiter.
		active = false
		_peer_session = 0
		_last_seq = 0
		_last_seq_u = 0
		inbox.append({"t": "gone", "reason": text})
		_say(text)
	else:
		inbox.append({"t": "gone", "reason": text})
		active = false
		_say(text)

func _say(text: String) -> void:
	status_changed.emit(text)

# ------------------------------------------------------------------ Senden / Empfangen

func send(d: Dictionary, reliable := true) -> void:
	if role == "":
		return
	_seq += 1
	d["_q"] = _seq
	d["_s"] = _session
	d["_r"] = reliable
	var raw := var_to_bytes(d)
	var packed := raw.compress(FileAccess.COMPRESSION_DEFLATE)
	var sig := Crypto.new().hmac_digest(HashingContext.HASH_SHA256, _key, packed).slice(0, 12)
	var data := sig
	data.append_array(packed)
	if transport == "direct":
		if _enet == null or not active:
			return
		_enet.set_target_peer(_enet_peer)
		_enet.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
		_enet.put_packet(data)
	elif _step == "ready":
		var body := _str(_pub)
		body.append_array(data)
		_packet(0x30, body)

func _receive(data: PackedByteArray) -> void:
	if data.size() < 14 or data.size() > 400000:
		return
	var packed := data.slice(12)
	var sig := Crypto.new().hmac_digest(HashingContext.HASH_SHA256, _key, packed).slice(0, 12)
	if sig != data.slice(0, 12):
		return
	var raw := packed.decompress_dynamic(2000000, FileAccess.COMPRESSION_DEFLATE)
	if raw.is_empty():
		return
	var d: Variant = bytes_to_var(raw)
	if not d is Dictionary or not d.has("t") or not d.has("_s"):
		return
	# Ein neuer Gast (andere Sitzung) darf sich melden, wenn er mit "hello" beginnt.
	if d["_s"] != _peer_session:
		if d["t"] != "hello" and d["t"] != "welcome" and _peer_session != 0:
			return
		_peer_session = d["_s"]
		_last_seq = 0
		_last_seq_u = 0
	# Doppelte oder veraltete Pakete verwerfen; beide Arten haben ihren eigenen Zähler.
	if d.get("_r", true):
		if d["_q"] <= _last_seq:
			return
		_last_seq = d["_q"]
	else:
		if d["_q"] <= _last_seq_u:
			return
		_last_seq_u = d["_q"]
	_silence = 0.0
	if d["t"] == "hb":
		if d.has("echo"):
			ping_ms = Time.get_ticks_msec() - int(d["echo"])
		elif d.has("time"):
			send({"t": "hb", "echo": d["time"]})
		if not active:
			active = true
		return
	if d["t"] == "bye":
		_drop(G.t("Dein Mitspieler hat das Spiel verlassen.", "Your partner left the game."))
		return
	if not active:
		active = true
		_say(G.t("Verbunden!", "Connected!"))
	inbox.append(d)

func _process(delta: float) -> void:
	if role == "":
		return
	if transport == "direct" and _enet:
		_enet.poll()
		while _enet and _enet.get_available_packet_count() > 0:
			_receive(_enet.get_packet())
		if role == "client" and not active:
			_timeout -= delta
			if _timeout <= 0.0:
				_fail(G.t("Keine Antwort vom Host.", "No answer from the host."))
				inbox.append({"t": "gone", "reason": error})
				return
	elif transport == "relay" and _tcp:
		_poll_mqtt(delta)
	if active:
		_silence += delta
		_hb -= delta
		if _hb <= 0.0:
			_hb = 1.0
			send({"t": "hb", "time": Time.get_ticks_msec()})
		if _silence > 15.0:
			_drop(G.t("Verbindung verloren (keine Antwort).", "Connection lost (no answer)."))

# ------------------------------------------------------------------ Kleiner MQTT-Client

func _str(s: String) -> PackedByteArray:
	var b := s.to_utf8_buffer()
	var out := PackedByteArray([b.size() >> 8, b.size() & 255])
	out.append_array(b)
	return out

func _packet(head: int, body: PackedByteArray) -> void:
	var out := PackedByteArray([head])
	var n := body.size()
	while true:
		var digit := n % 128
		n = n / 128
		out.append(digit | (128 if n > 0 else 0))
		if n == 0:
			break
	out.append_array(body)
	_tcp.put_data(out)

func _poll_mqtt(delta: float) -> void:
	_tcp.poll()
	var st := _tcp.get_status()
	if st == StreamPeerTCP.STATUS_ERROR or (st == StreamPeerTCP.STATUS_NONE and _step != ""):
		if _step == "ready":
			_tcp = null
			_step = ""
			_drop(G.t("Der Vermittlungsserver hat die Verbindung beendet.", "The relay server closed the connection."))
		else:
			_broker_failed()
		return
	if _step != "ready":
		_timeout -= delta
		if _timeout <= 0.0:
			_broker_failed()
			return
	if st != StreamPeerTCP.STATUS_CONNECTED:
		return
	if _step == "tcp":
		_tcp.set_no_delay(true)
		var body := _str("MQTT")
		body.append_array(PackedByteArray([4, 2, 0, 30]))
		body.append_array(_str("fog%08x%08x" % [randi(), randi()]))
		_packet(0x10, body)
		_step = "connack"
	var n := _tcp.get_available_bytes()
	if n > 0:
		var got: Array = _tcp.get_data(n)
		if got[0] == OK:
			_buf.append_array(got[1])
	_parse()
	if _step == "ready":
		_ping -= delta
		if _ping <= 0.0:
			_ping = 15.0
			_packet(0xC0, PackedByteArray())
		# Der Gast meldet sich, bis der Host antwortet.
		if role == "client" and not active:
			_timeout -= delta
			if _timeout <= 0.0:
				_fail(G.t("Unter diesem Code antwortet niemand.", "Nobody answers under this code."))
				inbox.append({"t": "gone", "reason": error})

func _parse() -> void:
	while _buf.size() >= 2:
		var length := 0
		var mult := 1
		var i := 1
		while true:
			if i >= _buf.size():
				return
			var digit := _buf[i]
			length += (digit & 127) * mult
			mult *= 128
			i += 1
			if digit & 128 == 0:
				break
			if i > 4:
				_broker_failed()
				return
		if _buf.size() < i + length:
			return
		var type := _buf[0] >> 4
		var body := _buf.slice(i, i + length)
		_buf = _buf.slice(i + length)
		match type:
			2:
				if body.size() >= 2 and body[1] == 0:
					var base := "fearsofgrinding/v%d/%s/" % [PROTOCOL, code.sha256_text().left(20)]
					_sub = base + ("c2h" if role == "host" else "h2c")
					_pub = base + ("h2c" if role == "host" else "c2h")
					var sub := PackedByteArray([0, 1])
					sub.append_array(_str(_sub))
					sub.append(0)
					_packet(0x82, sub)
					_step = "suback"
				else:
					_broker_failed()
					return
			9:
				_step = "ready"
				_timeout = 12.0
				ready_to_share = true
				_say(G.t("Warte auf deinen Freund …", "Waiting for your friend …") if role == "host" else G.t("Suche den Host …", "Looking for the host …"))
			3:
				if body.size() > 2:
					var tl := (body[0] << 8) | body[1]
					_receive(body.slice(2 + tl))
		if _tcp == null:
			return
