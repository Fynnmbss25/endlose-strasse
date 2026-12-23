class_name Net
extends Node
# Mehrspieler ohne Server: Ein Spieler eröffnet die Fahrt, die anderen verbinden sich direkt
# mit seinem PC (ENet, UDP). Der Gastgeber entscheidet bei allem, was es nur einmal gibt
# (Beute, Fahrersitz, Kofferraum). Fahrzeuge berechnet immer der PC des Fahrers.

const VERSION := 8 # bei Änderungen am Netzwerk-Ablauf erhöhen
const PORT := 27515
const FIND_PORT := 27516
const MAX_PLAYERS := 4
const RATE := 1.0 / 30.0
const ABC := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"

signal changed # Menü neu zeichnen

static var last_msg := "" # Meldung, die nach dem Verlassen im Menü steht

var g # das Spiel (main.gd)
var active := false # verbunden (als Gastgeber oder Gast)
var is_host := false
var joining := false # Verbindung wird gerade aufgebaut
var status := "" # Text für das Menü
var my_name := ""
var uid := ""
var port := PORT
var pin := 0
var code := ""
var lan_ip := ""
var names := {} # Spielernummer -> Name (alle, auch man selbst)
var looks := {} # Spielernummer -> Aussehen
var remotes := {} # Spielernummer -> RemotePlayer
var seats := {} # Spielernummer -> [Fahrzeug, fährt]
var locks := {} # geöffneter Behälter -> Spielernummer
var uids := {} # nur Gastgeber: Spielernummer -> Kennung
var records := {} # nur Gastgeber: Kennung -> {money, survival, backpack}
var found := {} # im Heimnetz gefundene Fahrten: IP -> {name, port, pin, players}
var sleepers := {}
var sleep_go := false
var open_key := "" # Behälter, den man selbst gerade offen hat
var _open_t = null # angefragtes Ziel
var _open_time := 0.0
var _seat_wait := 0.0
var _taking := {}
var _mv_t := 0.0
var _slow_t := 0.0
var _rec_t := 0.0
var _join_t := 0.0
var _find: PacketPeerUDP
var _find_t := 0.0
var answer := "" # Gast: Antwort-Code für den Gastgeber
var _target := {} # Gast: Ziel, das wiederholt angerufen wird
var _local := 0 # Gast: eigener Anschluss
var _retry := 0.0
var _stun_ip := "" # Vermittlungsserver, der die eigene öffentliche Adresse nennt
var _stun_t := 0.0
var _punch := [] # Gastgeber: [Adresse, Anschluss, Restzeit] der Gäste, denen er entgegenkommt
var _punch_t := 0.0
var _public := {} # eigene öffentliche Adresse {ip, port, sym}
var relay_failed := false # Gast: automatischer Austausch klappt nicht, Antwort-Code nötig
var _ws: WebSocketPeer # Gastgeber: wartet hier auf Anklopfen
var _ws_retry := 0.0
var _ws_ready := false
var _http: HTTPRequest
var _knock_t := 0.0
var _dial_time := 0.0
var _upnp: UPNP
var _thread: Thread


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer)
	multiplayer.peer_disconnected.connect(_on_peer_gone)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func(): if answer == "": _abort(_fail_text()), CONNECT_DEFERRED)
	multiplayer.server_disconnected.connect(func(): leave_to_menu("Die Verbindung zum Gastgeber ist beendet."), CONNECT_DEFERRED)
	var cfg := ConfigFile.new()
	cfg.load(Synth.SETTINGS_PATH)
	my_name = str(cfg.get_value("mehrspieler", "name", ""))
	uid = str(cfg.get_value("mehrspieler", "kennung", ""))
	if my_name == "" or uid == "":
		my_name = "Fahrer %d" % (randi() % 900 + 100) if my_name == "" else my_name
		uid = "%08x%08x" % [randi(), randi()]
		_save_cfg()
	status = last_msg
	last_msg = ""


func _save_cfg() -> void:
	var cfg := ConfigFile.new()
	cfg.load(Synth.SETTINGS_PATH)
	cfg.set_value("mehrspieler", "name", my_name)
	cfg.set_value("mehrspieler", "kennung", uid)
	cfg.save(Synth.SETTINGS_PATH)


func set_player_name(n: String) -> void:
	n = clean_name(n)
	if n != "" and n != my_name:
		my_name = n
		_save_cfg()


static func clean_name(n: String) -> String:
	return n.replace("\n", " ").strip_edges().left(16)


func me() -> int:
	return multiplayer.get_unique_id() if active else 1


func _set_status(t: String) -> void:
	status = t
	changed.emit()


# ---------------------------------------------------------------------------
# Einladungscode: Adresse, Anschluss und eine Zufallszahl in 12 Zeichen
# ---------------------------------------------------------------------------
static func make_code(ip: String, prt: int, pn: int) -> String:
	var v := 0
	for p in ip.split("."):
		v = (v << 8) | int(p)
	v = (((v << 16) | prt) << 12) | pn
	var s := ""
	for i in 12:
		s = ABC[v & 31] + s
		v >>= 5
	return s.substr(0, 4) + "-" + s.substr(4, 4) + "-" + s.substr(8, 4)


# Gibt {ip, port, pin} zurück oder {} bei einem ungültigen Code
static func read_code(txt: String) -> Dictionary:
	var s := txt.strip_edges().to_upper().replace("-", "").replace(" ", "")
	s = s.replace("O", "0").replace("I", "1").replace("L", "1")
	if s.length() != 12:
		return {}
	var v := 0
	for ch in s:
		var i := ABC.find(ch)
		if i < 0:
			return {}
		v = (v << 5) | i
	var ip := (v >> 28) & 0xffffffff
	return {"pin": v & 0xfff, "port": (v >> 12) & 0xffff,
		"ip": "%d.%d.%d.%d" % [(ip >> 24) & 255, (ip >> 16) & 255, (ip >> 8) & 255, ip & 255]}


# Adresse aus dem Heimnetz oder aus einem VPN (auch Tailscale, Radmin VPN, Hamachi)?
static func is_private(ip: String) -> bool:
	var p := ip.trim_prefix("::ffff:").split(".")
	if p.size() != 4:
		return ip == "::1" or ip == "0:0:0:0:0:0:0:1"
	var a := int(p[0])
	var b := int(p[1])
	return a in [10, 25, 26, 127] or (a == 192 and b == 168) or (a == 172 and b >= 16 and b < 32) or (a == 100 and b >= 64 and b < 128) or (a == 169 and b == 254)


static func local_ip() -> String:
	var best := "127.0.0.1"
	var rank := 9
	for ip in IP.get_local_addresses():
		var p := ip.split(".")
		if p.size() != 4 or not is_private(ip) or ip.begins_with("127.") or ip.begins_with("169."):
			continue
		var k := 0 if ip.begins_with("192.168.") else (1 if ip.begins_with("10.") else 2)
		if k < rank:
			rank = k
			best = ip
	return best


# ---------------------------------------------------------------------------
# Direkter Weg durch zwei Router: Beide PCs erfragen bei einem öffentlichen STUN-Server,
# unter welcher Adresse sie von außen zu sehen sind, tauschen sie als Code aus und rufen
# sich gegenseitig an. Spieldaten laufen nie über diesen Server.
# ---------------------------------------------------------------------------
const STUN := [["stun.cloudflare.com", 3478], ["stun.l.google.com", 19302]]


static func _stun_request() -> PackedByteArray:
	var b := PackedByteArray([0, 1, 0, 0, 0x21, 0x12, 0xA4, 0x42])
	for i in 12:
		b.append(randi() % 256)
	return b


# Antwort lesen: {ip, port} oder {}
static func read_stun(b: PackedByteArray) -> Dictionary:
	if b.size() < 20 or b[0] != 1 or b[1] != 1:
		return {}
	var i := 20
	while i + 4 <= b.size():
		var type := (b[i] << 8) | b[i + 1]
		var ln := (b[i + 2] << 8) | b[i + 3]
		if type == 0x0020 and ln >= 8 and i + 12 <= b.size() and b[i + 5] == 1:
			return {"port": ((b[i + 6] << 8) | b[i + 7]) ^ 0x2112,
				"ip": "%d.%d.%d.%d" % [b[i + 8] ^ 0x21, b[i + 9] ^ 0x12, b[i + 10] ^ 0xA4, b[i + 11] ^ 0x42]}
		i += 4 + ln + (4 - ln % 4) % 4
	return {}


# Öffentliche Adresse des lokalen Anschlusses erfragen (dauert höchstens etwa eine Sekunde)
func _ask_public(local: int) -> Dictionary:
	if not g.test.is_empty() and not g.test.has("stun"):
		return {}
	var u := PacketPeerUDP.new()
	if u.bind(local, "0.0.0.0") != OK:
		return {}
	var res := {}
	for srv in STUN:
		var ip := IP.resolve_hostname(srv[0], IP.TYPE_IPV4)
		if ip == "":
			continue
		var got := _stun_once(u, ip, srv[1])
		if got.is_empty():
			continue
		if res.is_empty():
			res = got
			res["srv"] = srv[1]
			res["sym"] = false
			_stun_ip = ip
			_stun_t = 15.0
		else:
			# vergibt der Router je Ziel einen anderen Anschluss, ist die Adresse nicht vorhersagbar
			res.sym = got.port != res.port or got.ip != res.ip
	u.close()
	return res


func _stun_once(u: PacketPeerUDP, ip: String, prt: int) -> Dictionary:
	u.set_dest_address(ip, prt)
	var end := Time.get_ticks_msec() + 700
	var next := 0
	while Time.get_ticks_msec() < end:
		if Time.get_ticks_msec() > next:
			next = Time.get_ticks_msec() + 250
			u.put_packet(_stun_request())
		while u.get_available_packet_count() > 0:
			var got := read_stun(u.get_packet())
			if not got.is_empty() and u.get_packet_ip() == ip:
				return got
		OS.delay_msec(5)
	return {}


# ---------------------------------------------------------------------------
# Anklopfen: Der Gast schickt seine Adresse verschlüsselt über den öffentlichen Nachrichtendienst
# ntfy.sh an den Gastgeber, damit der ihm entgegenkommt. Kanal und Schlüssel ergeben sich aus dem
# Einladungscode. Nur dieser Handschlag läuft darüber, das Spiel selbst nie.
# ---------------------------------------------------------------------------
const RELAY := "ntfy.sh"


static func _norm(c: String) -> String:
	var t := read_code(c)
	return make_code(t.ip, t.port, t.pin) if not t.is_empty() else ""


static func channel(c: String) -> String:
	return "endlose" + ("kanal:" + _norm(c)).sha256_text().left(40)


static func seal(c: String, d: Dictionary) -> String:
	var b := JSON.stringify(d).to_utf8_buffer()
	while b.size() % 16 != 0:
		b.append(32)
	var iv := Crypto.new().generate_random_bytes(16)
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_ENCRYPT, ("schluessel:" + _norm(c)).sha256_buffer(), iv)
	return Marshalls.raw_to_base64(iv + aes.update(b))


static func unseal(c: String, txt: String) -> Dictionary:
	var b := Marshalls.base64_to_raw(txt)
	if b.size() < 32 or b.size() > 1024 or b.size() % 16 != 0:
		return {}
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_DECRYPT, ("schluessel:" + _norm(c)).sha256_buffer(), b.slice(0, 16))
	var j := JSON.new()
	if j.parse(aes.update(b.slice(16)).get_string_from_utf8().strip_edges()) != OK or typeof(j.data) != TYPE_DICTIONARY:
		return {}
	return j.data


func _listen() -> void:
	_ws = null
	_ws_ready = false
	if _public.is_empty():
		return
	_ws = WebSocketPeer.new()
	if _ws.connect_to_url("wss://%s/%s/ws" % [RELAY, channel(code)]) != OK:
		_ws = null
	_ws_retry = 10.0


func _poll_relay(delta: float) -> void:
	if not is_host or _public.is_empty() or _thread:
		return
	_ws_retry -= delta
	if _ws == null:
		if _ws_retry <= 0.0:
			_listen()
		return
	_ws.poll()
	var st := _ws.get_ready_state()
	if st == WebSocketPeer.STATE_CLOSED:
		_ws = null
		_ws_ready = false
		_ws_retry = 10.0
		return
	if st != WebSocketPeer.STATE_OPEN:
		return
	_ws_ready = true
	while _ws.get_available_packet_count() > 0:
		var j = JSON.parse_string(_ws.get_packet().get_string_from_utf8())
		if typeof(j) == TYPE_DICTIONARY and str(j.get("event", "")) == "message":
			_knocked(unseal(code, str(j.get("message", ""))))


func _knocked(d: Dictionary) -> void:
	if d.is_empty() or int(d.get("pin", -1)) != pin or not str(d.get("ip", "")).is_valid_ip_address():
		return
	_come_closer(str(d.ip), int(d.get("port", 0)), bool(d.get("sym", false)), clean_name(str(d.get("name", ""))))


func _come_closer(ip: String, prt: int, sym: bool, who: String) -> void:
	if prt < 1 or prt > 65535 or (is_private(ip) and not g.test.has("stun")):
		return
	for p in _punch:
		if p[0] == ip and p[1] == prt:
			p[2] = 60.0
			return
	if _punch.size() >= 8:
		return
	_punch.append([ip, prt, 60.0, sym])
	if who != "":
		g.ui.show_hint("%s klopft an, die Verbindung wird aufgebaut …" % who, 5)
	_set_status("%s klopft an, die Verbindung wird aufgebaut …" % (who if who != "" else "Ein Freund"))


# Gast: dem Gastgeber die eigene Adresse schicken
func _knock() -> void:
	if _http == null:
		_http = HTTPRequest.new()
		_http.timeout = 8.0
		add_child(_http)
		_http.request_completed.connect(func(_r, status_code, _h, _b): _relay_result(status_code == 200))
	if _http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	var body := seal(_target.code, {"ip": _public.ip, "port": _public.port, "sym": _public.sym, "pin": pin, "name": my_name})
	if _http.request("https://%s/%s" % [RELAY, channel(_target.code)], ["Cache: no", "Firebase: no"], HTTPClient.METHOD_POST, body) != OK:
		_relay_result(false)


func _relay_result(ok: bool) -> void:
	if joining and answer != "" and relay_failed == ok:
		relay_failed = not ok
		_set_status("Der automatische Austausch klappt gerade nicht. Schick deinem Freund diesen Antwort-Code, er trägt ihn bei sich unter Mehrspieler ein." if relay_failed else "Verbinde …")


# Gastgeber: Antwort-Code eines Freundes, der nicht durchkommt
func call_back(txt: String) -> void:
	var t := read_code(txt)
	if t.is_empty() or t.pin != pin:
		_set_status("Der Antwort-Code stimmt nicht. Er muss von einem Freund kommen, der gerade deinen Code eingegeben hat.")
		return
	_come_closer(t.ip, t.port, false, "")


func _poll_punch(delta: float) -> void:
	if not is_host:
		return
	var con := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).host
	# den eigenen Weg nach draußen offen halten
	_stun_t -= delta
	if _stun_ip != "" and _stun_t <= 0.0:
		_stun_t = 15.0
		con.socket_send(_stun_ip, int(_public.get("srv", 3478)), _stun_request())
	_punch_t -= delta
	if _punch_t <= 0.0:
		_punch_t = 0.25
		for p in _punch.duplicate():
			p[2] -= 0.25
			con.socket_send(p[0], p[1], PackedByteArray([0, 0]))
			if p[3]: # Anschluss des Gastes nicht genau bekannt: auch die nächsten probieren
				for k in range(1, 25):
					con.socket_send(p[0], mini(65535, p[1] + k), PackedByteArray([0, 0]))
			if p[2] <= 0.0:
				_punch.erase(p)
				if names.size() < 2:
					_set_status(_nat_text())
					g.ui.show_hint("Die direkte Verbindung kam nicht zustande. Mehr dazu im Menü Mehrspieler.", 6)


# Warum es nicht klappt, in verständlichen Worten
func _nat_text() -> String:
	if _public.is_empty():
		return "Keine Verbindung: Deine Internetadresse ließ sich nicht ermitteln. Vielleicht blockiert eine Firewall oder ein VPN das Spiel."
	if _public.get("sym", false):
		return "Dein Router lässt keine direkte Verbindung zu. Lass deinen Freund die Fahrt eröffnen, oder nutzt beide ein VPN wie Radmin VPN."
	return "Es klappt noch nicht. Dein Anschluss ist in Ordnung, vermutlich blockiert der Router oder die Firewall deines Freundes."


# Gast: immer wieder anrufen, bis der Gastgeber entgegenkommt
func _dial() -> void:
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(_target.ip, _target.port, 0, 0, 0, _local) != OK:
		multiplayer.multiplayer_peer = null
		return
	multiplayer.multiplayer_peer = peer


func _fail_text() -> String:
	if not is_private(str(_target.get("ip", ""))) and (_public.is_empty() or _public.get("sym", false)):
		return _nat_text()
	return "Keine Antwort vom Gastgeber. Ist seine Fahrt offen, der Code aktuell, und habt ihr beide dieselbe Version?"


func cancel_join() -> void:
	if joining:
		_abort("Abgebrochen.")


# ---------------------------------------------------------------------------
# Eröffnen, Beitreten, Verlassen
# ---------------------------------------------------------------------------
func host() -> bool:
	if active or joining:
		return false
	var peer := ENetMultiplayerPeer.new()
	port = PORT
	var err := ERR_CANT_CREATE
	for k in 5: # Anschluss belegt? Den nächsten versuchen
		port = PORT + k * 10
		_public = _ask_public(port)
		err = peer.create_server(port, MAX_PLAYERS - 1)
		if err == OK:
			break
	if err != OK:
		_set_status("Die Fahrt konnte nicht geöffnet werden (Netzwerkanschluss belegt).")
		return false
	multiplayer.multiplayer_peer = peer
	stop_search()
	active = true
	is_host = true
	pin = randi() % 4095 + 1
	names = {1: my_name}
	seats = {}
	locks = {}
	uids = {1: uid}
	if g.mode == "car":
		seats[1] = [g.car.vid, true]
	lan_ip = local_ip()
	code = make_code(lan_ip, port, pin)
	if not _public.is_empty() and not is_private(_public.ip):
		code = make_code(_public.ip, _public.port, pin)
	_find = PacketPeerUDP.new()
	if _find.bind(FIND_PORT) != OK:
		_find = null
	if g.test.is_empty():
		_set_status("Internet-Zugang wird im Router freigeschaltet …")
		_thread = Thread.new()
		_thread.start(_open_router.bind(port))
	else:
		_set_status("Test")
	return true


# Läuft nebenher: bittet den Router (UPnP), den Anschluss für Mitspieler zu öffnen
func _open_router(prt: int) -> void:
	var u := UPNP.new()
	var ip := ""
	if u.discover(2500, 2, "InternetGatewayDevice") == UPNP.UPNP_RESULT_SUCCESS and u.get_gateway() and u.get_gateway().is_valid_gateway():
		if u.add_port_mapping(prt, prt, "Endlose Strasse", "UDP", 0) == UPNP.UPNP_RESULT_SUCCESS:
			ip = u.query_external_address()
			_upnp = u
	_router_done.call_deferred(ip)


func _router_done(ip: String) -> void:
	if _thread:
		_thread.wait_to_finish()
		_thread = null
	if not is_host:
		return
	if ip != "" and not is_private(ip) and ip.split(".").size() == 4:
		code = make_code(ip, port, pin)
		_set_status("Offen für Freunde im Internet und im Heimnetz.")
	elif not _public.is_empty():
		_set_status("Offen für Freunde im Internet und im Heimnetz." if not _public.sym else _nat_text())
	else:
		_set_status("Offen, aber nur im selben Heimnetz: Es gibt gerade keine Verbindung ins Internet.")
	_listen()
	DisplayServer.clipboard_set(code)
	g.ui.show_hint("Fahrt geöffnet. Code für Freunde: %s (liegt in der Zwischenablage)" % code, 10)


# txt: Einladungscode oder IP-Adresse (Heimnetz, VPN)
func join(txt: String) -> void:
	if active or joining:
		return
	txt = txt.strip_edges()
	var t := read_code(txt)
	if t.is_empty():
		var parts := txt.split(":")
		if parts[0].is_valid_ip_address():
			t = {"ip": parts[0], "port": int(parts[1]) if parts.size() > 1 else PORT, "pin": 0}
	if t.is_empty():
		_set_status("Der Code stimmt nicht. Er hat 12 Zeichen, zum Beispiel ABCD-EFGH-1234.")
		return
	# steht die Fahrt im eigenen Heimnetz? Dann direkt dorthin statt über das Internet
	for ip in found:
		if found[ip].pin == t.pin and found[ip].port == t.port:
			t.ip = ip
	connect_to(t.ip, t.port, t.pin, txt)


func connect_to(ip: String, prt: int, pn: int, cd: String = "") -> void:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(ip, prt) != OK:
		_set_status("Die Verbindung konnte nicht gestartet werden.")
		return
	peer.close()
	stop_search()
	pin = pn
	joining = true
	answer = ""
	_target = {"ip": ip, "port": prt, "code": cd}
	relay_failed = false
	_dial_time = 0.0
	_knock_t = 0.0
	var use_local := false
	_join_t = 12.0
	_retry = 999.0
	var txt := "Verbinde …"
	if not is_private(ip) or g.test.has("stun"):
		if _local == 0: # bei jedem Versuch derselbe Anschluss, damit die Adresse gleich bleibt
			_local = 30000 + randi() % 20000
		_public = _ask_public(_local)
		if not _public.is_empty():
			answer = make_code(_public.ip, _public.port, pin)
			use_local = true
			txt = "Verbinde … Das kann bis zu einer halben Minute dauern."
			_join_t = 180.0
			_retry = 6.0
	if not use_local:
		_local = 0
	_dial()
	_set_status(txt)


func _abort(msg: String) -> void:
	joining = false
	answer = ""
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	_set_status(msg)
	start_search()


func _on_connected() -> void:
	answer = ""
	_retry = 999.0
	_set_status("Verbunden. Die Welt wird übertragen …")
	_join_t = 20.0
	hello.rpc_id(1, VERSION, my_name, uid, pin, g.ui.editor.look)


# Eigene Verbindung schließen (Gastgeber: Fahrt läuft allein weiter)
func stop_host() -> void:
	if not is_host:
		return
	_close()
	for id in remotes:
		remotes[id].queue_free()
	remotes.clear()
	for vid in g.vehicles:
		g.vehicles[vid].remote = false
	if g.mode == "car" and g.riding:
		g.riding = false
		g.car.engine_on = true
	_set_status("Mehrspieler beendet. Du fährst allein weiter.")


func _close() -> void:
	active = false
	is_host = false
	joining = false
	sleep_go = false
	open_key = ""
	_open_t = null
	_taking.clear()
	names.clear()
	seats.clear()
	locks.clear()
	sleepers.clear()
	stop_search()
	_punch.clear()
	if _ws:
		_ws.close()
	_ws = null
	_ws_ready = false
	_stun_ip = ""
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	_close_router()


func _close_router() -> void:
	if _thread:
		_thread.wait_to_finish()
		_thread = null
	if _upnp:
		_upnp.delete_port_mapping(port, "UDP")
		_upnp = null


# Gast: zurück ins Hauptmenü, der eigene Spielstand ist unberührt
func leave_to_menu(msg: String) -> void:
	if not active and not joining:
		return
	last_msg = msg
	await say_goodbye()
	_close()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().reload_current_scene()


# letzte Daten abschicken, bevor die Verbindung zugeht
func say_goodbye() -> void:
	if active and not is_host and multiplayer.multiplayer_peer and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		release_open()
		if g.mode == "car" and not g.riding:
			send_vehicle(g.car, false, true)
		_send_record()
		await get_tree().create_timer(0.25).timeout


func _exit_tree() -> void:
	if active or joining or _thread or _upnp:
		_close()


# ---------------------------------------------------------------------------
# Fahrten im Heimnetz finden
# ---------------------------------------------------------------------------
func start_search() -> void:
	if active or joining or _find:
		return
	found.clear()
	_find = PacketPeerUDP.new()
	_find.set_broadcast_enabled(true)
	if _find.bind(0) != OK:
		_find = null
	_find_t = 0.0


func stop_search() -> void:
	if _find:
		_find.close()
	_find = null


func _poll_find(delta: float) -> void:
	if _find == null:
		return
	while _find.get_available_packet_count() > 0:
		var txt := _find.get_packet().get_string_from_utf8()
		var ip := _find.get_packet_ip()
		var prt := _find.get_packet_port()
		if is_host:
			if txt == "ENDLOSE?" and is_private(ip):
				_find.set_dest_address(ip, prt)
				_find.put_packet(("ENDLOSE!%d|%d|%d|%d|%s" % [VERSION, port, pin, names.size(), my_name]).to_utf8_buffer())
		elif txt.begins_with("ENDLOSE!"):
			var p := txt.trim_prefix("ENDLOSE!").split("|", true, 4)
			if p.size() == 5 and int(p[0]) == VERSION:
				# derselbe PC kann unter mehreren Adressen antworten
				for o in found.keys():
					if o != ip and found[o].pin == int(p[2]):
						found.erase(o)
				var e := {"port": int(p[1]), "pin": int(p[2]), "players": int(p[3]), "name": clean_name(p[4])}
				if found.get(ip) != e:
					found[ip] = e
					changed.emit()
	if not is_host:
		_find_t -= delta
		if _find_t <= 0.0:
			_find_t = 1.5
			for a in ["255.255.255.255", "127.0.0.1"]:
				_find.set_dest_address(a, FIND_PORT)
				_find.put_packet("ENDLOSE?".to_utf8_buffer())


# ---------------------------------------------------------------------------
# Anmeldung
# ---------------------------------------------------------------------------
func _on_peer(id: int) -> void:
	var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if peer and (multiplayer.is_server() or id == 1):
		# nicht gleich trennen, wenn ein PC beim Laden kurz hängt
		peer.get_peer(id).set_timeout(32, 10000, 20000)


@rpc("any_peer", "call_remote", "reliable")
func hello(version: int, pname: String, puid: String, ppin: int, look: Dictionary = {}) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not is_host or names.has(id):
		return
	var peer := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(id)
	var msg := ""
	if version != VERSION:
		msg = "Ihr habt verschiedene Spielversionen. Bitte beide dieselbe Version benutzen."
	elif ppin != pin and not (ppin == 0 and is_private(peer.get_remote_address())):
		msg = "Der Code ist nicht mehr gültig. Lass dir den aktuellen geben."
	elif g.state == "start" and g.loading:
		msg = "Der Gastgeber lädt noch. Versuch es gleich noch einmal."
	if msg != "":
		refused.rpc_id(id, msg)
		get_tree().create_timer(1.0).timeout.connect(func():
			if is_host and multiplayer.get_peers().has(id):
				multiplayer.multiplayer_peer.disconnect_peer(id))
		return
	puid = puid.left(32)
	if uids.values().has(puid): # zweimal dieselbe Installation
		puid += "#%d" % id
	pname = clean_name(pname)
	if pname == "":
		pname = "Mitspieler"
	uids[id] = puid
	names[id] = pname
	looks[1] = g.ui.editor.look
	looks[id] = Look.clean(look)
	_punch.clear() # Verbindung steht, weitere Gäste klopfen von selbst wieder an
	_set_status("Offen für Freunde im Internet und im Heimnetz.")
	welcome.rpc_id(id, _snapshot(puid), names, seats, looks)
	for p in names:
		if p != 1 and p != id:
			joined.rpc_id(p, id, pname, looks[id])
	joined(id, pname, looks[id])


@rpc("authority", "call_remote", "reliable")
func refused(msg: String) -> void:
	_abort.call_deferred(msg)


@rpc("authority", "call_remote", "reliable")
func joined(id: int, pname: String, look: Dictionary) -> void:
	names[id] = pname
	looks[id] = Look.clean(look)
	_add_remote(id)
	g.audio.play("click_on")
	g.ui.show_hint("%s fährt jetzt mit" % pname, 4)
	changed.emit()


@rpc("authority", "call_remote", "reliable")
func welcome(data: Dictionary, all_names: Dictionary, all_seats: Dictionary, all_looks: Dictionary) -> void:
	if not joining:
		return
	joining = false
	active = true
	is_host = false
	names = all_names
	seats = all_seats
	looks = all_looks
	for id in names:
		if id != me():
			_add_remote(id)
	g.join_world(data)
	_set_status("Verbunden mit %s" % names.get(1, "?"))


func _add_remote(id: int) -> void:
	if remotes.has(id):
		return
	var r := RemotePlayer.new()
	r.id = id
	r.pname = names[id]
	var order := names.keys()
	order.sort()
	r.color = RemotePlayer.COLORS[order.find(id) % RemotePlayer.COLORS.size()]
	r.look = Look.clean(looks.get(id, {}))
	g.add_child(r)
	remotes[id] = r


func _on_peer_gone(id: int) -> void:
	if not is_host or not names.has(id):
		return
	for k in locks.keys():
		if locks[k] == id:
			locks.erase(k)
	var s = seats.get(id)
	_remove_player(id)
	_send("locks", [locks])
	for p in names:
		if p != 1:
			left.rpc_id(p, id)
	if s != null:
		seats.erase(id)
		_share_seats()
		if s[1]:
			# sein Auto bleibt da stehen, wo es zuletzt war
			var d: Dictionary = _vehicle_dict(s[0])
			if not d.is_empty():
				_send("veh", [d, false, true])
				_do_vehicle(d, false, true)
	_check_sleep()


@rpc("authority", "call_remote", "reliable")
func left(id: int) -> void:
	_remove_player(id)


func _remove_player(id: int) -> void:
	if not names.has(id):
		return
	g.ui.show_hint("%s ist ausgestiegen" % names[id], 4)
	names.erase(id)
	uids.erase(id)
	looks.erase(id)
	sleepers.erase(id)
	if remotes.has(id):
		remotes[id].queue_free()
		remotes.erase(id)
	changed.emit()


# Weltzustand für einen neuen Gast
func _snapshot(puid: String) -> Dictionary:
	var d: Dictionary = g._save_dict().duplicate(true)
	d.erase("players")
	d["mode"] = "foot"
	var p: Vector3 = g.car.global_position if g.mode == "car" else g.player.global_position
	d["player"] = {"x": p.x + 2.2, "z": p.z + 1.0, "yaw": 0.0}
	var rec: Dictionary = records.get(puid, {})
	if rec.is_empty():
		var s := Survival.new()
		s.reset()
		rec = {"money": 10 if g.hardcore else g.START_MONEY, "survival": s.to_dict(),
			"backpack": [{"type": "water", "fill": 1.0}, {"type": "choco"}, {"type": "bat"}]}
	d.merge(rec.duplicate(true), true)
	return d


# ---------------------------------------------------------------------------
# Ereignisse: jeder meldet sie dem Gastgeber, der gibt sie an alle weiter
# ---------------------------------------------------------------------------
func _send(kind: String, a: Array, except: int = 0) -> void:
	if not active:
		return
	if is_host:
		for p in names:
			if p != 1 and p != except:
				ev.rpc_id(p, kind, a)
	else:
		ev.rpc_id(1, kind, a)


@rpc("any_peer", "call_remote", "reliable")
func ev(kind: String, a: Array) -> void:
	var from := multiplayer.get_remote_sender_id()
	if not active or (is_host and not names.has(from)) or (not is_host and from != 1):
		return
	if is_host and kind in ["veh", "vehgone", "cont", "drop", "crash", "broke", "ram", "shove", "shot", "boom", "zhit", "zdead", "zbite", "revive"]:
		_send(kind, a, from)
	match kind:
		"veh":
			_do_vehicle(a[0], a[1], a[2])
		"vehgone":
			g.net_vehicle_gone(a[0], a[1])
		"cont":
			g.containers[a[0]] = a[1]
		"drop":
			var e: Dictionary = g.item_mgr.spawn(a[0], a[1], a[2], a[4], "dropped")
			e.vel = a[3]
			e.spin = a[5]
			e.moving = true
		"crash":
			if g.mode == "car" and g.riding and g.car.vid == a[0]:
				g.car.crash = a[1]
		"shot":
			g.guns.remote_shot(str(a[1]), a[2], a[3])
		"boom":
			g.guns.boom(a[0])
		"zhit":
			g.zombies.net_hit(str(a[0]), a[1], a[2])
		"zdead":
			g.zombies.net_dead(str(a[0]), a[1])
		"revive":
			if a[0] == me():
				g.revived(str(a[1]))
		"zbite":
			if a[0] == me():
				g.zombies.bitten(a[1])
		"shove":
			g.rams.pushed(str(a[0]), a[1], a[2], a[3], a[4])
		"ram":
			g.rams.received(str(a[0]), str(a[1]), a[2], a[3])
		"broke":
			g.breaker.smash(str(a[0]), a[1])
		"look":
			var who: int = from if is_host else int(a[0])
			looks[who] = Look.clean(a[1])
			if is_host:
				_send("look", [who, looks[who]], from)
			if remotes.has(who):
				remotes[who].set_look(looks[who])
		# --- nur vom Gastgeber ---
		"gone":
			if not is_host:
				_do_gone(a[0], a[1])
		"seats":
			if not is_host:
				seats = a[0]
				_apply_seats()
		"sleepers":
			if not is_host:
				sleepers = a[0]
				if sleepers.size() > 0 and not sleepers.has(me()) and g.state == "play":
					g.ui.show_hint("%s möchte schlafen. Anhalten und {sleep} drücken." % names.get(sleepers.keys()[0], "Ein Mitspieler"), 5)
		"locks":
			if not is_host:
				locks = a[0]
		"sleep_go":
			if not is_host:
				_do_sleep_go()
		"tick":
			if not is_host:
				_do_tick(a)
		"reply":
			if not is_host:
				_reply(a[0], a[1])
		# --- Anfragen an den Gastgeber ---
		"ask":
			if is_host:
				_ask(from, a[0], a[1])


# Eigenes Aussehen nach dem Ändern an alle schicken
func send_look() -> void:
	if active:
		_send("look", [me(), g.ui.editor.look])


# Anfrage stellen (der Gastgeber fragt sich selbst)
func ask(kind: String, a: Array) -> void:
	if is_host:
		_ask(1, kind, a)
	else:
		_send("ask", [kind, a])


func _answer(to: int, kind: String, a: Array) -> void:
	if to == 1:
		_reply(kind, a)
	else:
		ev.rpc_id(to, "reply", [kind, a])


# Der Gastgeber entscheidet
func _ask(from: int, kind: String, a: Array) -> void:
	match kind:
		"take": # Gegenstand aufheben: [Kennung, abgelegt?]
			var id: String = a[0]
			var free: bool = g.item_mgr.active.has(id) if a[1] else not g.taken.has(id)
			if free:
				_do_gone(id, a[1], from)
				_send("gone", [id, a[1]], from)
			_answer(from, "take", [id, free])
		"open": # Behälter oder Kofferraum: [Schlüssel, Beschreibung]
			var key: String = a[0]
			var by: int = locks.get(key, 0)
			if by != 0 and by != from:
				_answer(from, "open", [key, false, names.get(by, "?")])
				return
			locks[key] = from
			_send("locks", [locks])
			if key.begins_with("c:"):
				var cid := key.substr(2)
				if not g.containers.has(cid):
					g.containers[cid] = g.roll_container(a[1])
					_send("cont", [cid, g.containers[cid]])
			_answer(from, "open", [key, true, ""])
		"close":
			if locks.get(a[0], 0) == from:
				locks.erase(a[0])
				_send("locks", [locks])
		"seat": # Einsteigen: [Fahrzeug]
			var vid: String = a[0]
			var drv := driver_of(vid)
			seats[from] = [vid, drv == 0 or drv == from]
			_share_seats()
			_answer(from, "seat", seats[from])
		"leave":
			if seats.erase(from):
				_share_seats()
		"sleep":
			if a[0]:
				sleepers[from] = true
			else:
				sleepers.erase(from)
			_send("sleepers", [sleepers])
			if a[0] and from != 1 and not sleepers.has(1):
				g.ui.show_hint("%s möchte schlafen. Anhalten und {sleep} drücken." % names.get(from, "?"), 5)
			_check_sleep()
		"odo":
			if is_finite(a[0]) and a[0] < g.odometer + 5000.0:
				g.odometer = maxf(g.odometer, a[0])
		"record":
			if uids.has(from):
				records[uids[from]] = a[0]


func _reply(kind: String, a: Array) -> void:
	match kind:
		"take":
			_taking.erase(a[0])
			if a[1]:
				g.net_item_taken(a[0])
			else:
				g.item_mgr.remove(a[0])
				g.ui.show_hint("Da war jemand schneller", 2)
		"open":
			var t = _open_t
			_open_t = null
			if not a[1]:
				g.ui.show_hint("%s benutzt das gerade" % a[2], 2.5)
				return
			if t == null or t.key != a[0] or g.ui.is_open or g.state != "play":
				ask("close", [a[0]])
				return
			open_key = a[0]
			g.net_open(t.t)
		"seat":
			_seat_wait = 0.0
			g.net_seated(a[0], a[1])


# ---------------------------------------------------------------------------
# Beute
# ---------------------------------------------------------------------------
func take(e: Dictionary) -> void:
	if _taking.has(e.id):
		return
	_taking[e.id] = true
	ask("take", [e.id, e.owner == "dropped"])


func _do_gone(id: String, dropped: bool, by: int = 0) -> void:
	if not dropped:
		g.taken[id] = true
	if by != 1: # hat der Gastgeber selbst zugegriffen, braucht er den Eintrag noch
		g.item_mgr.remove(id)


func sent_drop(e: Dictionary) -> void:
	_send("drop", [e.id, e.item, e.pos, e.vel, e.yaw, e.spin])


# t: Ziel aus interact() oder {"kind": "trunk", "vid": …}
func request_open(key: String, t: Dictionary) -> void:
	if _open_t != null and _open_time > 0.0:
		return
	_open_t = {"key": key, "t": t}
	_open_time = 3.0
	var info := {}
	for k in ["table", "id", "min", "max", "z"]:
		if t.has(k):
			info[k] = t[k]
	ask("open", [key, info])


# Inhalt des offenen Behälters an alle schicken (nach jedem Umpacken)
func share_open() -> void:
	if not active or open_key == "":
		return
	if open_key.begins_with("c:"):
		var id := open_key.substr(2)
		_send("cont", [id, g.containers[id]])
	else:
		var v = g.vehicles.get(open_key.substr(2))
		if v:
			send_vehicle(v, true, false)


func release_open() -> void:
	if not active or open_key == "":
		return
	share_open()
	ask("close", [open_key])
	open_key = ""


# ---------------------------------------------------------------------------
# Fahrzeuge und Sitze
# ---------------------------------------------------------------------------
func driver_of(vid: String) -> int:
	for id in seats:
		if seats[id][1] and seats[id][0] == vid:
			return id
	return 0


# Wird das Fahrzeug gerade von einem anderen PC berechnet?
func is_remote(vid: String) -> bool:
	var d := driver_of(vid) if active else 0
	return d != 0 and d != me()


func occupied(vid: String) -> bool:
	for id in seats:
		if id != me() and seats[id][0] == vid:
			return true
	return false


func request_seat(vid: String) -> void:
	if _seat_wait > 0.0:
		return
	_seat_wait = 1.5
	ask("seat", [vid])


func leave_seat() -> void:
	seats.erase(me())
	if is_host:
		_share_seats()
	else:
		ask("leave", [])


func _share_seats() -> void:
	_send("seats", [seats])
	_apply_seats()


func _apply_seats() -> void:
	for vid in g.vehicles:
		var v: Car = g.vehicles[vid]
		var d := driver_of(vid)
		var rem := d != 0 and d != me()
		if v.remote and not rem:
			v.remote = false
			if v.net_ok: # rollt mit seinem Tempo weiter; der Wechsel ist kein Aufprall
				v.linear_velocity = v.net_velocity()
				v._prev_vel = v.linear_velocity
				v._burst = 0.0
			v.net_ok = false
		elif rem and not v.remote:
			v.remote = true
			v.net_ok = false
		if d == 0:
			v.engine_on = false


func _vehicle_dict(vid: String) -> Dictionary:
	if g.vehicles.has(vid):
		var v: Car = g.vehicles[vid]
		var d := v.to_dict()
		d["overheat"] = v.overheat
		return d
	return g.vehicle_states.get(vid, {})


# Zustand eines Fahrzeugs an alle melden (nach Tanken, Reparieren, Umpacken, Aussteigen …)
func send_vehicle(v: Car, with_trunk: bool, with_pos: bool) -> void:
	if active and v and is_instance_valid(v):
		v.touched = true
		_send("veh", [_vehicle_dict(v.vid), with_trunk, with_pos])


func _do_vehicle(d: Dictionary, with_trunk: bool, with_pos: bool) -> void:
	var vid := str(d.id)
	var v: Car = g.vehicles.get(vid)
	if v == null:
		var old: Dictionary = g.vehicle_states.get(vid, {})
		var n := d.duplicate(true)
		if not old.is_empty():
			if not with_trunk:
				n["trunk"] = old.trunk
			if not with_pos:
				for k in ["x", "y", "z", "yaw"]:
					n[k] = old[k]
		g.vehicle_states[vid] = n
		return
	var items: Array = v.trunk.items
	v.from_dict(d)
	v.overheat = float(d.get("overheat", 0.0))
	if not with_trunk:
		v.trunk.items = items
	if with_pos and not v.remote and not (g.mode == "car" and v == g.car and not g.riding):
		v.place(Vector3(d.x, d.y + 0.05, d.z), Basis(Vector3.UP, float(d.yaw)))
		v.reset_physics_interpolation()


# ---------------------------------------------------------------------------
# Bewegungen (30-mal pro Sekunde, Verluste sind egal)
# ---------------------------------------------------------------------------
func _my_move() -> Array:
	var in_car: bool = g.mode == "car"
	var p: Player = g.player
	var a := [p.global_position, p.velocity if not in_car else Vector3.ZERO, p.model.rotation.y, p.speed, p.is_on_floor(),
		g.car.vid if in_car else "", g.state == "dead", in_car and bool(g._input_now.get("horn", false)) and g.state == "play", [], g.guns.held()]
	if in_car and not g.riding:
		var c: Car = g.car
		a[8] = [c.global_position, c.global_basis.get_rotation_quaternion(), c.linear_velocity, c.angular_velocity,
			c.lights, c.braking, c.engine_on, c.slip, c.fuel, c.engine, c.leak, c.overheat, PackedFloat32Array(c.tires)]
	return a


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func mv(id: int, a: Array) -> void:
	var from := multiplayer.get_remote_sender_id()
	if not active or a.size() != 10:
		return
	if is_host:
		if not names.has(from):
			return
		id = from
		for p in names:
			if p != 1 and p != from:
				mv.rpc_id(p, id, a)
	elif from != 1:
		return
	var r: RemotePlayer = remotes.get(id)
	if r == null:
		return
	r.pos = a[0]
	r.vel = a[1]
	r.yaw = a[2]
	r.speed = a[3]
	r.on_floor = a[4]
	r.vid = a[5]
	if a[6] and not r.dead and g.state == "play":
		g.ui.show_hint("%s ist bewusstlos! Bring einen Verbandskasten hin und drück {use}." % r.pname, 7)
	r.dead = a[6]
	r.horn = a[7]
	r.gun = str(a[9])
	r.have_data = true
	var c: Array = a[8]
	if c.size() != 13 or driver_of(r.vid) != id:
		return
	var v: Car = g.vehicles.get(r.vid)
	if v:
		v.net_state(c)
	elif g.vehicle_states.has(r.vid):
		# gerade nicht in der Nähe: nur mitschreiben, wo es ist
		var d: Dictionary = g.vehicle_states[r.vid]
		var q: Quaternion = c[1]
		var f := q * Vector3(0, 0, 1)
		d.merge({"x": c[0].x, "y": c[0].y, "z": c[0].z, "yaw": atan2(f.x, f.z), "lights": c[4], "fuel": c[8],
			"engine": c[9], "leak": c[10], "overheat": c[11], "tires": Array(c[12])}, true)


# Bewegte Zombies, die dieser PC berechnet (10-mal pro Sekunde)
func send_zombies(a: Array) -> void:
	if is_host:
		for p in names:
			if p != 1:
				zs.rpc_id(p, a)
	else:
		zs.rpc_id(1, a)


@rpc("any_peer", "call_remote", "unreliable_ordered", 2)
func zs(a: Array) -> void:
	var from := multiplayer.get_remote_sender_id()
	if not active or (is_host and not names.has(from)) or (not is_host and from != 1):
		return
	if is_host:
		for p in names:
			if p != 1 and p != from:
				zs.rpc_id(p, a)
	if not g.loading:
		g.zombies.net_states(a)


# Hupt ein Mitspieler in Hörweite?
func horn_near(p: Vector3) -> bool:
	for id in remotes:
		if remotes[id].horn and remotes[id].global_position.distance_to(p) < 120.0:
			return true
	return false


# ---------------------------------------------------------------------------
# Schlafen: die Zeit springt erst, wenn alle schlafen
# ---------------------------------------------------------------------------
func set_sleep(on: bool) -> void:
	if not on:
		sleep_go = false
	if active:
		ask("sleep", [on])


# Wer schläft noch nicht?
func awake_names() -> String:
	var out := []
	for id in names:
		if id != me() and not sleepers.has(id) and not (remotes.has(id) and remotes[id].dead):
			out.append(names[id])
	return ", ".join(out)


func _check_sleep() -> void:
	if not is_host or sleepers.is_empty():
		return
	for id in names:
		var dead: bool = remotes[id].dead if remotes.has(id) else g.state == "dead"
		if not sleepers.has(id) and not dead:
			return
	sleepers.clear()
	_send("sleep_go", [])
	_do_sleep_go()


func _do_sleep_go() -> void:
	if g.sleeping >= 0.0:
		sleep_go = true
		g.sleep_real = 0.0
		g.ui.fade_l.text = "Ihr schlaft …\nZ = aufwachen"


# ---------------------------------------------------------------------------
# Laufend
# ---------------------------------------------------------------------------
func _process(delta: float) -> void:
	_poll_find(delta)
	_poll_punch(delta)
	_poll_relay(delta)
	if joining:
		_retry -= delta
		if _retry <= 0.0:
			_retry = 6.0
			_dial()
		if answer != "" and _target.code != "":
			_dial_time += delta
			_knock_t -= delta
			if _knock_t <= 0.0:
				_knock_t = 15.0
				_knock()
			if _dial_time > 45.0 and _dial_time - delta <= 45.0 and not relay_failed:
				_set_status("%s Es wird noch weiter versucht." % _fail_text())
		_join_t -= delta
		if _join_t <= 0.0:
			_abort(_fail_text())
		return
	if not active:
		return
	_open_time -= delta
	_seat_wait -= delta
	if _open_time <= 0.0:
		_open_t = null
	# Entfernung ab der eigenen Figur, nicht ab der Kamera (wie in der Mitspieler-Liste)
	var eye: Vector3 = g.player.global_position if g.mode == "foot" else g.car.global_position
	for id in remotes:
		var r: RemotePlayer = remotes[id]
		var c: Car = g.vehicles.get(r.vid) if r.vid != "" else null
		r.show_state(delta, c, c != null and g.mode == "car" and c == g.car, eye)
	if g.loading:
		return
	_mv_t -= delta
	if _mv_t <= 0.0:
		_mv_t = maxf(_mv_t + RATE, 0.0)
		var a := _my_move()
		if is_host:
			for p in names:
				if p != 1:
					mv.rpc_id(p, 1, a)
		else:
			mv.rpc_id(1, 0, a)
	_slow_t -= delta
	if _slow_t <= 0.0:
		_slow_t = 1.0
		if is_host:
			_send("tick", [g.hours, g.day_count, g.odometer])
			_check_sleep()
		else:
			ask("odo", [g.odometer])
	if not is_host:
		_rec_t -= delta
		if _rec_t <= 0.0:
			_rec_t = 10.0
			_send_record()


func _do_tick(a: Array) -> void:
	if absf(g.hours - a[0]) > 0.02 or g.day_count != a[1]:
		if g.sleeping < 0.0 or not sleep_go:
			g.hours = a[0]
			g.day_count = a[1]
	g.odometer = maxf(g.odometer, a[2])


func _send_record() -> void:
	if g.state != "dead" and not g.loading:
		ask("record", [{"money": g.money, "survival": g.survival.to_dict(), "backpack": g.backpack.items}])


