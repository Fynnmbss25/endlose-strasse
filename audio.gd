class_name Synth
extends Node
# Geräusche werden live erzeugt. Das Autoradio spielt echte Lieder aus res://music
# (Kevin MacLeod, incompetech.com, CC BY 4.0, siehe CREDITS.txt).

const RATE := 22050.0

# ---------------------------------------------------------------------------
# Autoradio: fünf Sender mit je vier Liedern
# ---------------------------------------------------------------------------
const ARTIST := "Kevin MacLeod"
const STATIONS := [
	{"freq": "88.4", "name": "Prärie-Country",
		"songs": ["Hillbilly Swing", "Guts and Bourbon", "Cattails", "Crossing the Divide"]},
	{"freq": "92.3", "name": "Highway Rock",
		"songs": ["Twisted", "Slow Burn", "Malt Shop Bop", "Motivator"]},
	{"freq": "97.8", "name": "Nachtjazz",
		"songs": ["Deuces", "Night in Venice", "Local Forecast - Slower", "Sidewalk Shade - slower"]},
	{"freq": "101.5", "name": "Retro-Welle",
		"songs": ["Newer Wave", "Nowhere Land", "Neon Laser Horizon", "Voxel Revolution"]},
	{"freq": "106.2", "name": "Wüstenwind",
		"songs": ["Fireflies and Stardust", "Anamalie", "Neo Western", "Evening"]},
]
const VOLUMES := [0.25, 0.5, 0.75, 1.0]
const MUSIC_GAIN := 0.45 # Lieder sind laut gemastert, im Verhältnis zu den Geräuschen absenken
const SONG_GAP := 1.5 # Sekunden Pause zwischen zwei Liedern

var player: AudioStreamPlayer
var playback: AudioStreamGeneratorPlayback
var fx_players: Array[AudioStreamPlayer] = []
var fx := {}
var muted := false
var radio_on := false
var station := 0
var volume_i := 2
var paused := false
# Audio-Einstellungen (0..2), gespeichert in user://einstellungen.cfg
# Bei automatischen Tests (Umgebungsvariable ENDLOSE_TEST) eigene Dateien benutzen,
# damit echte Spielstände und Einstellungen nie überschrieben werden.
static func user_file(name: String) -> String:
	return ("user://test_" if OS.get_environment("ENDLOSE_TEST") != "" else "user://") + name


static var SETTINGS_PATH := user_file("einstellungen.cfg")
var vol_master := 1.0
var vol_radio := 1.0
var vol_sfx := 1.0

# Zielwerte (werden sanft angenähert)
var t_road := 0.0
var t_road_f := 400.0
var t_skid := 0.0
var t_horn := 0.0
var t_wind := 0.0
var t_radio := 0.0

var road_g := 0.0
var road_f := 400.0
var skid_g := 0.0
var horn_g := 0.0
var wind_g := 0.0
var radio_g := 0.0

var r_lp := 0.0
var r_bp := 0.0
var s_lp := 0.0
var s_bp := 0.0
var w_lp := 0.0
var h_ph1 := 0.0
var h_ph2 := 0.0
var h_lp := 0.0

# Radio
var music: AudioStreamPlayer
var song_title := ""
var song_wait := 0.0 # Pause bis zum nächsten Lied
var last_song := ""
var song_started := false # für den Hinweis „Jetzt läuft …“
var tune_t := 0.0 # Rauschen beim Senderwechsel
var st_lp := 0.0
var st_bp := 0.0
var clock := 0.0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = RATE
	gen.buffer_length = 0.12
	player.stream = gen
	player.volume_db = -3.0
	add_child(player)
	player.play()
	playback = player.get_stream_playback()
	for i in 20:
		var p := AudioStreamPlayer.new()
		p.volume_db = -3.0
		add_child(p)
		fx_players.append(p)
	_make_radio_bus()
	music = AudioStreamPlayer.new()
	music.bus = "Radio"
	music.volume_db = -80.0
	add_child(music)
	music.finished.connect(func(): song_wait = SONG_GAP)
	_make_fx()
	load_settings()


# Eigener Bus für das Radio: klingt wie aus kleinen Autolautsprechern
func _make_radio_bus() -> void:
	if AudioServer.get_bus_index("Radio") >= 0:
		return
	AudioServer.add_bus()
	var b := AudioServer.bus_count - 1
	AudioServer.set_bus_name(b, "Radio")
	AudioServer.set_bus_send(b, "Master")
	var hp := AudioEffectHighPassFilter.new()
	hp.cutoff_hz = 110.0
	AudioServer.add_bus_effect(b, hp)
	var lp := AudioEffectLowPassFilter.new()
	lp.cutoff_hz = 7500.0
	AudioServer.add_bus_effect(b, lp)
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -1.0
	AudioServer.add_bus_effect(b, lim)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		vol_master = clampf(float(cfg.get_value("audio", "gesamt", 1.0)), 0.0, 2.0)
		vol_radio = clampf(float(cfg.get_value("audio", "radio", 1.0)), 0.0, 2.0)
		vol_sfx = clampf(float(cfg.get_value("audio", "geraeusche", 1.0)), 0.0, 2.0)
		muted = bool(cfg.get_value("audio", "stumm", false))
	_apply_fx_volume()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("audio", "gesamt", vol_master)
	cfg.set_value("audio", "radio", vol_radio)
	cfg.set_value("audio", "geraeusche", vol_sfx)
	cfg.set_value("audio", "stumm", muted)
	cfg.save(SETTINGS_PATH)


func set_volumes(master: float, radio: float, sfx: float) -> void:
	vol_master = master
	vol_radio = radio
	vol_sfx = sfx
	_apply_fx_volume()


func _fx_db() -> float:
	var v := vol_master * vol_sfx
	return -80.0 if muted or v < 0.001 else -3.0 + linear_to_db(v)


func _apply_fx_volume() -> void:
	for p in fx_players:
		p.volume_db = _fx_db()


# ---------------------------------------------------------------------------
# Laufende Geräusche
# ---------------------------------------------------------------------------
func update(spd: float, on_road: bool, slip: float, horn: bool) -> void:
	var s := minf(1.0, absf(spd) / 38.0)
	t_road = s * (0.1 if on_road else 0.32)
	t_road_f = (380.0 + s * 400.0) if on_road else 180.0
	t_skid = slip * 0.18 if on_road and absf(spd) > 4.0 else 0.0
	t_horn = 0.06 if horn else 0.0


func set_wind(level: float) -> void:
	t_wind = level * (0.05 + 0.03 * sin(clock * 0.3))


func set_radio_audible(a: bool) -> void:
	t_radio = VOLUMES[volume_i] if radio_on and a else 0.0


func set_radio(on: bool) -> void:
	if on and not radio_on:
		tune_t = 0.35
		if not music.playing:
			_start_song(true)
	radio_on = on
	if not on:
		music.stop()
		song_title = ""


func next_station() -> void:
	station = (station + 1) % STATIONS.size()
	tune_t = 0.6
	_start_song(true)


# Ein Lied des aktuellen Senders starten; beim Umschalten mitten im Lied
func _start_song(mid: bool) -> void:
	var songs: Array = STATIONS[station].songs
	var pick: String = songs[rng.randi() % songs.size()]
	if pick == last_song and songs.size() > 1:
		pick = songs[(songs.find(pick) + 1 + rng.randi() % (songs.size() - 1)) % songs.size()]
	var stream = load("res://music/%s.mp3" % pick)
	if stream == null:
		push_warning("Lied fehlt: " + pick)
		song_title = ""
		song_wait = 5.0
		return
	last_song = pick
	song_title = pick
	song_started = true
	song_wait = 0.0
	music.stream = stream
	var from := 0.0
	if mid:
		from = rng.randf() * stream.get_length() * 0.6
	music.play(from)


func next_volume() -> void:
	volume_i = (volume_i + 1) % VOLUMES.size()


func station_text() -> String:
	var s: Dictionary = STATIONS[station]
	return "%s MHz · %s" % [s.freq, s.name]


func song_text() -> String:
	return "%s – %s" % [song_title, ARTIST] if song_title != "" else ""


func volume_text() -> String:
	return "%d %%" % roundi(VOLUMES[volume_i] * 100.0)


func _process(delta: float) -> void:
	clock += delta
	if paused:
		return
	# Radio-Lautstärke und nächstes Lied
	if radio_on and not music.playing:
		if song_wait > 0.0:
			song_wait -= delta
			if song_wait <= 0.0:
				_start_song(false)
		else:
			_start_song(true) # z. B. nach dem Laden eines Spielstands
	var tune_fade := 0.0 if tune_t > 0.15 else (1.0 - maxf(tune_t, 0.0) / 0.15)
	var mlin := radio_g * vol_radio * vol_master * MUSIC_GAIN * tune_fade * (0.0 if muted else 1.0)
	music.volume_db = linear_to_db(mlin) if mlin > 0.0005 else -80.0
	var frames := playback.get_frames_available()
	if frames <= 0:
		return
	var buf := PackedVector2Array()
	buf.resize(frames)
	var k := 1.0 - exp(-1.0 / (RATE * 0.04))
	var master := 0.0 if muted else 0.8 * vol_master
	var sfx := vol_sfx
	var rvol := vol_radio
	for i in frames:
		road_g += (t_road - road_g) * k * 0.5
		road_f += (t_road_f - road_f) * k * 0.5
		skid_g += (t_skid - skid_g) * k
		horn_g += (t_horn - horn_g) * k * 4.0
		wind_g += (t_wind - wind_g) * k * 0.2
		radio_g += (t_radio - radio_g) * k * 0.3
		var out := 0.0
		var noise := rng.randf() * 2.0 - 1.0
		# Reifen auf Asphalt oder Sand
		if road_g > 0.0005:
			var fr := 2.0 * sin(PI * road_f / RATE)
			r_lp += fr * r_bp
			var hp := noise - r_lp - 1.6 * r_bp
			r_bp += fr * hp
			out += r_bp * road_g * 1.8
		if skid_g > 0.0005:
			var fs := 2.0 * sin(PI * 1800.0 / RATE)
			s_lp += fs * s_bp
			var hp2 := noise - s_lp - 0.25 * s_bp
			s_bp += fs * hp2
			out += s_bp * skid_g * 0.6
		if wind_g > 0.0005:
			w_lp += (noise - w_lp) * 0.06
			out += w_lp * wind_g * 5.0
		if horn_g > 0.0005:
			h_ph1 = fmod(h_ph1 + 392.0 / RATE, 1.0)
			h_ph2 = fmod(h_ph2 + 494.0 / RATE, 1.0)
			var hr := (1.0 if h_ph1 < 0.5 else -1.0) + (1.0 if h_ph2 < 0.5 else -1.0)
			h_lp += (hr - h_lp) * 0.33
			out += h_lp * horn_g * 2.0
		out *= sfx
		if radio_g > 0.0005:
			out += _static_sample(noise) * radio_g * rvol
		out *= master
		# weicher Begrenzer: bei über 100 % wird es lauter, ohne zu krachen
		var ao := absf(out)
		if ao > 0.7:
			out = signf(out) * (0.7 + 0.3 * tanh((ao - 0.7) / 0.3))
		buf[i] = Vector2(out, out)
	playback.push_buffer(buf)


# Rauschen beim Sendersuchen, sonst ganz leicht schwankender Empfang
func _static_sample(noise: float) -> float:
	var stat := 0.0
	if tune_t > 0.0:
		tune_t -= 1.0 / RATE
		stat = 0.25
	stat += 0.002 + 0.002 * sin(clock * 0.21 + station)
	var f := 2.0 * sin(PI * 2500.0 / RATE)
	st_lp += f * st_bp
	st_bp += f * (noise - st_lp - 0.7 * st_bp)
	return st_bp * stat


func set_muted(m: bool) -> void:
	muted = m
	_apply_fx_volume()
	save_settings()


func set_paused(p: bool) -> void:
	paused = p
	player.stream_paused = p
	music.stream_paused = p


# ---------------------------------------------------------------------------
# Kurze Geräusche (einmal beim Start erzeugt)
# ---------------------------------------------------------------------------
func _buf(dur: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(int(dur * RATE))
	return a


func _blip(a: PackedFloat32Array, freq: float, dur: float, wave: String, vol: float, slide: float = 0.0, delay: float = 0.0) -> void:
	var s0 := int(delay * RATE)
	var n := int(dur * RATE)
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := freq if slide == 0.0 else freq * pow(slide / freq, t / dur)
		ph = fmod(ph + f / RATE, 1.0)
		var w := 0.0
		match wave:
			"sine": w = sin(ph * TAU)
			"square": w = 1.0 if ph < 0.5 else -1.0
			_: w = 1.0 - 4.0 * absf(ph - 0.5)
		var env := minf(1.0, t / 0.01) * pow(0.0001 / vol, t / dur) * vol
		var j := s0 + i
		if j < a.size():
			a[j] += w * env
	return


func _burst(a: PackedFloat32Array, freq: float, dur: float, vol: float, delay: float = 0.0, kind: String = "band", q: float = 1.0) -> void:
	var s0 := int(delay * RATE)
	var n := int(dur * RATE)
	var lp := 0.0
	var bp := 0.0
	var f := 2.0 * sin(PI * minf(freq, RATE / 6.5) / RATE)
	for i in n:
		var t := float(i) / RATE
		var x := rng.randf() * 2.0 - 1.0
		lp += f * bp
		var hp := x - lp - bp / q
		bp += f * hp
		var y := bp if kind == "band" else (lp if kind == "low" else hp)
		var env := vol * pow(0.001 / vol, t / dur)
		var j := s0 + i
		if j < a.size():
			a[j] += y * env
	return


func _wav(a: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(a.size() * 2)
	for i in a.size():
		bytes.encode_s16(i * 2, int(clampf(a[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = int(RATE)
	w.stereo = false
	w.data = bytes
	return w


func _make_fx() -> void:
	var a := _buf(0.12)
	_blip(a, 520, 0.08, "tri", 0.1, 780)
	fx["pickup"] = _wav(a)
	a = _buf(0.08)
	_blip(a, 900, 0.05, "tri", 0.05)
	fx["ui"] = _wav(a)
	a = _buf(0.22)
	_blip(a, 180, 0.18, "square", 0.05, 140)
	fx["error"] = _wav(a)
	a = _buf(0.7)
	for i in 4:
		_burst(a, 2200 + rng.randf() * 1500, 0.07, 0.15, i * 0.16, "band", 2.0)
	fx["eat"] = _wav(a)
	a = _buf(0.7)
	for i in 3:
		_blip(a, 260 + rng.randf() * 40, 0.12, "sine", 0.12, 160, i * 0.22)
	fx["drink"] = _wav(a)
	a = _buf(1.3)
	_burst(a, 900, 1.2, 0.12, 0.0, "band", 3.0)
	for i in 6:
		_blip(a, 300 + rng.randf() * 200, 0.08, "sine", 0.04, 200, i * 0.18)
	fx["pour"] = _wav(a)
	a = _buf(0.4)
	_blip(a, 1320, 0.12, "tri", 0.08)
	_blip(a, 1760, 0.25, "tri", 0.08, 0.0, 0.09)
	fx["cash"] = _wav(a)
	a = _buf(0.7)
	for i in 5:
		_burst(a, 3000 + rng.randf() * 2000, 0.05, 0.2, i * 0.13, "high")
	fx["tool"] = _wav(a)
	for lvl in [["thud_s", 0.3], ["thud_m", 0.6], ["thud_l", 1.0]]:
		a = _buf(0.4)
		_burst(a, 220, 0.35, lvl[1] * 2.5, 0.0, "low")
		fx[lvl[0]] = _wav(a)
	a = _buf(0.7)
	_burst(a, 260, 0.4, 1.6, 0.0, "low")
	for i in 7:
		_burst(a, 900 + rng.randf() * 1600, 0.06, 0.5, i * 0.045 + rng.randf() * 0.03, "band", 1.5)
	fx["crash_wood"] = _wav(a)
	a = _buf(0.9)
	_burst(a, 300, 0.3, 1.2, 0.0, "low")
	for i in 5:
		_blip(a, 420 + rng.randf() * 1500, 0.35, "tri", 0.09, 300, i * 0.05)
	_burst(a, 3200, 0.3, 0.35, 0.0, "high")
	fx["crash_metal"] = _wav(a)
	for i in 3:
		a = _buf(0.13)
		_burst(a, 700 + rng.randf() * 300, 0.11, 0.18 * 3.0, 0.0, "band", 1.2)
		fx["step_sand%d" % i] = _wav(a)
	a = _buf(0.08)
	_burst(a, 1400, 0.06, 0.12 * 3.0, 0.0, "band", 1.2)
	fx["step_road"] = _wav(a)
	# Waffen: harter Knall, tiefer Druck, Nachhall
	a = _buf(0.45)
	_burst(a, 2600, 0.05, 0.9, 0.0, "high")
	_burst(a, 900, 0.10, 2.2, 0.0, "band", 0.8)
	_burst(a, 220, 0.16, 2.6, 0.0, "low")
	_burst(a, 700, 0.42, 0.25, 0.02, "band", 0.6)
	fx["shot_pistol"] = _wav(a)
	a = _buf(0.8)
	_burst(a, 3200, 0.05, 1.0, 0.0, "high")
	_burst(a, 1100, 0.13, 2.6, 0.0, "band", 0.8)
	_burst(a, 170, 0.26, 3.4, 0.0, "low")
	_burst(a, 500, 0.75, 0.35, 0.03, "band", 0.6)
	fx["shot_rifle"] = _wav(a)
	a = _buf(1.0)
	_burst(a, 2000, 0.06, 1.0, 0.0, "high")
	_burst(a, 600, 0.20, 3.0, 0.0, "band", 0.7)
	_burst(a, 120, 0.42, 4.2, 0.0, "low")
	_burst(a, 380, 0.95, 0.4, 0.04, "band", 0.6)
	fx["shot_shotgun"] = _wav(a)
	a = _buf(1.2)
	_burst(a, 260, 0.35, 3.0, 0.0, "low")
	_burst(a, 1500, 1.1, 0.7, 0.0, "band", 0.7)
	fx["shot_rocket"] = _wav(a)
	a = _buf(2.6)
	_burst(a, 1200, 0.12, 2.0, 0.0, "band", 0.6)
	_burst(a, 90, 1.1, 6.0, 0.0, "low")
	_burst(a, 260, 1.6, 2.2, 0.03, "low")
	_burst(a, 420, 2.4, 0.45, 0.1, "band", 0.6)
	fx["boom"] = _wav(a)
	a = _buf(0.9)
	_burst(a, 2600, 0.04, 0.35, 0.05, "band", 3.0)
	_burst(a, 1700, 0.05, 0.35, 0.12, "band", 3.0)
	_burst(a, 2100, 0.05, 0.4, 0.55, "band", 3.0)
	_burst(a, 3000, 0.04, 0.45, 0.72, "band", 3.0)
	fx["reload"] = _wav(a)
	a = _buf(0.06)
	_burst(a, 3200, 0.03, 0.3, 0.0, "band", 3.0)
	fx["dry"] = _wav(a)
	a = _buf(0.3)
	_burst(a, 700, 0.26, 0.5, 0.0, "band", 1.6)
	fx["swing"] = _wav(a)
	# Zombies: heiseres Stöhnen, Treffer, Umfallen
	for i in 2:
		a = _buf(1.3)
		_blip(a, 105.0 - i * 18.0, 1.1, "tri", 0.5, 62.0 - i * 8.0)
		_blip(a, 158.0 - i * 24.0, 1.0, "tri", 0.22, 80.0, 0.04)
		_burst(a, 420.0, 1.1, 0.35, 0.02, "band", 3.0)
		for j in a.size():
			var t := float(j) / RATE
			a[j] *= minf(1.0, t / 0.18) * (0.65 + 0.35 * sin(t * (52.0 + i * 11.0)))
		fx["z_groan%d" % i] = _wav(a)
	a = _buf(0.25)
	_burst(a, 420, 0.12, 1.2, 0.0, "low")
	_burst(a, 900, 0.09, 0.5, 0.01, "band", 1.2)
	fx["z_hit"] = _wav(a)
	a = _buf(1.0)
	_blip(a, 130, 0.8, "tri", 0.5, 45)
	_burst(a, 380, 0.7, 0.4, 0.0, "band", 2.5)
	_burst(a, 200, 0.25, 1.6, 0.55, "low")
	fx["z_die"] = _wav(a)
	a = _buf(0.06)
	_blip(a, 1200, 0.04, "square", 0.04)
	fx["click_on"] = _wav(a)
	a = _buf(0.06)
	_blip(a, 800, 0.04, "square", 0.04)
	fx["click_off"] = _wav(a)


func play(name: String, volume_db: float = 0.0) -> void:
	if not fx.has(name) or muted:
		return
	for p in fx_players:
		if not p.playing:
			p.stream = fx[name]
			p.volume_db = _fx_db() + volume_db
			p.play()
			return


func thud(strength: float) -> void:
	if strength < 1.5:
		return
	play("thud_s" if strength < 4.0 else ("thud_m" if strength < 8.0 else "thud_l"))


func step(on_road: bool) -> void:
	play("step_road" if on_road else "step_sand%d" % (rng.randi() % 3), -4.0)
