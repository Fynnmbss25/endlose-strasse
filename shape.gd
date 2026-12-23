class_name Shape
# Form der Welt als reine Funktionen: Straße, Gelände und Orte am Straßenrand.
# Alles hängt nur von den Koordinaten und dem Weltseed ab: jedes neue Spiel würfelt einen neuen Seed.
# Fahrtrichtung ist -z. Ortskoordinaten: lx zeigt von der Straße weg, lz entlang der Straße.

const DEFAULT_SEED := 20261215
const ROAD_HALF := 4.0
const SLOT := 150.0 # Länge eines Straßenabschnitts mit höchstens einem Ort
const DEALER_SHARE := 0.2
const GAS_EVERY := 11 # etwa alle 11 Abschnitte (1,65 km) eine Tankstelle, höchstens rund 2 km Abstand

static var seed_value := DEFAULT_SEED
static var _n := {}
static var _site_cache := {}
static var _raw_cache := {}
static var _bseg: Array[int] = [] # Biom je Strecken-Abschnitt (wird beim Bedarf verlängert)
# Schwierigkeit: mit der Strecke stehen immer weniger Gebäude an der Straße
const DANGER_KM := 100.0 # ab hier volle Härte (im Hardcore schon nach 60 %)
static var hardcore := false


static func set_hardcore(on: bool) -> void:
	if hardcore == on:
		return
	hardcore = on
	_site_cache.clear()
	_raw_cache.clear()


# Wie viele Gebäude es in Abschnitt i noch gibt: 1 am Start, bis 0,15 weit draußen (Hardcore: 0,7 bis 0,1)
static func site_factor(i: int) -> float:
	var d := clampf(i * SLOT / 1000.0 / (DANGER_KM * (0.6 if hardcore else 1.0)), 0.0, 1.0)
	return (1.0 - 0.85 * sqrt(d)) * (0.7 if hardcore else 1.0)

const SIZES := {
	"gas": [17, 24], "house": [12, 12], "farm": [16, 15], "wreck": [7, 9], "rest": [8, 10],
	"tower": [9, 9], "billboard": [4, 7], "diner": [11, 10], "motel": [10, 14], "garage": [10, 10],
	"trailer": [7, 12], "ruin": [7, 7], "church": [12, 14], "store": [8, 7], "shack": [6, 6],
	"radio": [8, 8], "camp": [9, 9], "junkyard": [13, 13], "mine": [10, 8], "silos": [8, 10],
	"pumpjack": [8, 6], "drivein": [15, 12], "saloon": [8, 7], "busstop": [8, 7], "dealer": [15, 18],
	"cabin": [9, 9], "sawmill": [14, 14], "ranger": [11, 12], "lodge": [12, 11], "lookout": [10, 9],
	"geo": [17, 17], "observatory": [11, 11], "springs": [12, 11],
	"station": [15, 14], "iglu": [13, 12], "skihuette": [16, 14], "eisfischer": [12, 11],
	"stelzen": [11, 10], "bootsverleih": [12, 11], "tempel": [14, 13], "anleger": [10, 9],
	"leuchtturm": [13, 12], "strandbar": [13, 12], "pier": [11, 10], "schiffswrack": [11, 16], "strandhaus": [11, 10],
}
const SEASIDE := ["pier", "schiffswrack", "strandbar", "leuchtturm"] # stehen immer auf der Meerseite

# [Wahrscheinlichkeit für einen Ort im Abschnitt, Gewichte der Gebäudearten]
const REGIONS := {
	"town": [0.72, [["house", 28], ["gas", 9], ["diner", 10], ["motel", 7], ["garage", 9], ["trailer", 8], ["ruin", 6], ["wreck", 5], ["billboard", 3], ["tower", 3], ["store", 10], ["church", 5], ["junkyard", 3], ["shack", 4], ["saloon", 6], ["busstop", 5], ["drivein", 3], ["dealer", 6]]],
	"land": [0.32, [["house", 16], ["farm", 10], ["wreck", 14], ["rest", 7], ["tower", 4], ["billboard", 7], ["gas", 12], ["trailer", 8], ["ruin", 7], ["diner", 4], ["garage", 4], ["shack", 8], ["church", 3], ["store", 3], ["radio", 4], ["camp", 5], ["junkyard", 4], ["mine", 5], ["silos", 6], ["pumpjack", 6], ["drivein", 3], ["saloon", 3], ["busstop", 4], ["dealer", 3]]],
	"empty": [0.09, [["wreck", 35], ["billboard", 15], ["ruin", 20], ["rest", 8], ["trailer", 6], ["shack", 8], ["camp", 10], ["radio", 8], ["mine", 8], ["pumpjack", 8], ["busstop", 5]]],
}


# Orte in Wald, Gebirge und Vulkanland: [Faktor für die Häufigkeit, Gewichte der Gebäudearten]
const BIOME_SITES := {
	B_FOREST: [0.85, [["cabin", 22], ["sawmill", 12], ["ranger", 10], ["gas", 12], ["house", 8], ["camp", 9], ["wreck", 7], ["rest", 7], ["diner", 4], ["motel", 4], ["garage", 4], ["store", 4], ["dealer", 2]]],
	B_MOUNT: [0.7, [["lodge", 20], ["lookout", 14], ["mine", 14], ["gas", 12], ["shack", 7], ["wreck", 7], ["radio", 6], ["camp", 5], ["motel", 4], ["diner", 3], ["store", 3]]],
	B_SNOW: [0.72, [["station", 14], ["iglu", 16], ["skihuette", 14], ["eisfischer", 13], ["gas", 12], ["cabin", 9], ["radio", 5], ["wreck", 7], ["shack", 5], ["motel", 3], ["garage", 3], ["dealer", 3]]],
	B_SWAMP: [0.72, [["stelzen", 20], ["bootsverleih", 13], ["tempel", 13], ["anleger", 12], ["gas", 12], ["shack", 8], ["wreck", 8], ["ruin", 6], ["trailer", 5], ["store", 3], ["dealer", 3]]],
	B_COAST: [0.8, [["leuchtturm", 11], ["strandbar", 16], ["pier", 14], ["schiffswrack", 11], ["strandhaus", 15], ["gas", 12], ["motel", 6], ["camp", 5], ["diner", 4], ["wreck", 5], ["store", 4], ["dealer", 4]]],
	B_VOLC: [0.65, [["geo", 14], ["observatory", 12], ["springs", 14], ["gas", 12], ["wreck", 12], ["ruin", 10], ["radio", 6], ["shack", 5], ["camp", 4]]],
}


static func set_seed(s: int) -> void:
	seed_value = s
	_site_cache.clear()
	_raw_cache.clear()
	_bseg.clear()
	old_segs = -1
	_road_z = INF
	_n.clear()


static func _noise(key: String, freq: float, octaves: int) -> FastNoiseLite:
	var n: FastNoiseLite = _n.get(key)
	if n == null:
		n = FastNoiseLite.new()
		n.seed = seed_value + key.hash() % 100000
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = freq
		if octaves > 1:
			n.fractal_type = FastNoiseLite.FRACTAL_FBM
			n.fractal_octaves = octaves
		else:
			n.fractal_type = FastNoiseLite.FRACTAL_NONE
		_n[key] = n
	return n


static func rng(a: int, b: int = 0, c: int = 0) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([a, b, c, seed_value])
	return r


static func smooth(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func road_x(z: float) -> float:
	return 110.0 * _noise("rx1", 1.0 / 1100.0, 1).get_noise_1d(z) + 30.0 * _noise("rx2", 1.0 / 320.0, 1).get_noise_1d(z)


# Die Höhe der Straße wird je Gelände-Zeile hundertfach gebraucht: letzten Wert merken
static var _road_z := INF
static var _road_h := 0.0


static func road_y(z: float) -> float:
	if z != _road_z:
		_road_h = _road_y(z)
		_road_z = z
	return _road_h


static func _road_y(z: float) -> float:
	var y := 6.5 * _noise("ry1", 1.0 / 600.0, 1).get_noise_1d(z) + 1.6 * _noise("ry2", 1.0 / 150.0, 1).get_noise_1d(z)
	# im Gebirge steigt die Straße zu einem Pass an
	var bw := biome_weights(road_x(z), z)
	var wm: float = bw[B_MOUNT]
	if wm > 0.0:
		y += wm * (24.0 + 14.0 * _noise("rym", 1.0 / 900.0, 1).get_noise_1d(z))
	# Sumpf und Küste: flacher Damm knapp über dem Wasser
	var ww: float = bw[B_SWAMP] + bw[B_COAST]
	if ww > 0.0:
		var low := bw[B_SWAMP] * 1.5 + bw[B_COAST] * 2.7
		y = y * (1.0 - ww) + low + 0.5 * ww * _noise("ry2", 1.0 / 150.0, 1).get_noise_1d(z)
		y = maxf(y, 1.1 * smooth(0.1, 0.28, ww))
	return y


static func road_slope(z: float) -> float:
	return (road_x(z + 0.5) - road_x(z - 0.5))


static func base_height(x: float, z: float) -> float:
	var bw := biome_weights(x, z)
	var n1 := _noise("h1", 1.0 / 400.0, 3).get_noise_2d(x, z)
	var h := 0.0
	if bw[B_DESERT] > 0.0:
		h += bw[B_DESERT] * _desert_height(x, z, n1)
	if bw[B_FOREST] > 0.0:
		# Wald: sanft gewellte Hügel
		h += bw[B_FOREST] * (14.0 * n1 + 2.5 * _noise("fdet", 1.0 / 70.0, 2).get_noise_2d(x, z))
	if bw[B_MOUNT] > 0.0:
		# Gebirge: die Straße läuft durch ein Tal, daneben steigen hohe, zerklüftete Berge an
		var d := dist_to_road(x, z)
		var ridge := 1.0 - absf(_noise("mt", 1.0 / 650.0, 4).get_noise_2d(x, z))
		var amp := 18.0 + 175.0 * smooth(30.0, 300.0, d)
		var lift := 24.0 + 14.0 * _noise("rym", 1.0 / 900.0, 1).get_noise_1d(z) # wie der Pass der Straße
		h += bw[B_MOUNT] * (lift + 6.0 * n1 + ridge * ridge * amp + 3.0 * _noise("mtd", 1.0 / 40.0, 2).get_noise_2d(x, z))
	if bw[B_VOLC] > 0.0:
		h += bw[B_VOLC] * _volcano_height(x, z, n1)
	if bw[B_SNOW] > 0.0:
		# Winterland: weite, weich verwehte Schneehügel
		h += bw[B_SNOW] * (11.0 * n1 + 1.1 * _noise("snow", 1.0 / 60.0, 2).get_noise_2d(x, z))
	if bw[B_SWAMP] > 0.0:
		# Sumpf: fast eben, etwa die Hälfte liegt knapp unter Wasser
		h += bw[B_SWAMP] * (0.05 + 1.9 * _noise("pool", 1.0 / 60.0, 2).get_noise_2d(x, z))
	if bw[B_COAST] > 0.0:
		h += bw[B_COAST] * _coast_height(x, z, n1)
	return h


# Küste: links der Straße (−x) Strand und Meer, rechts Dünen und grünes Hinterland
static func _coast_height(x: float, z: float, n1: float) -> float:
	var u := road_x(z) - x
	var fine := _noise("snow", 1.0 / 60.0, 2).get_noise_2d(x, z)
	if u > 0.0:
		var s := u - (60.0 + 13.0 * _noise("shore", 1.0 / 260.0, 2).get_noise_1d(z))
		return clampf(-s * 0.06, -9.0, 2.5) + fine * 0.35
	return 2.5 + smooth(30.0, 220.0, -u) * (9.0 + 14.0 * n1) + fine * (0.35 + smooth(12.0, 50.0, -u) * 1.6)


# ---------------------------------------------------------------------------
# Wasser: im Sumpf und an der Küste überall gleich hoch
# ---------------------------------------------------------------------------
const WATER_Y := 0.0
const WATER_W := 0.55 # erst ab diesem Biom-Anteil gibt es Wasser


static func wet(x: float, z: float) -> float:
	var w := biome_weights(x, z)
	return w[B_SWAMP] + w[B_COAST]


# Boden oder, wo er tiefer liegt, die Wasseroberfläche
static func surface_height(x: float, z: float) -> float:
	var h := ground_height(x, z)
	return WATER_Y if h < WATER_Y and wet(x, z) >= WATER_W else h


# Wassertiefe an dieser Stelle (0 = trocken)
static func water_depth(x: float, z: float) -> float:
	if wet(x, z) < WATER_W:
		return 0.0
	return maxf(0.0, WATER_Y - ground_height(x, z))


static func _desert_height(x: float, z: float, n1: float) -> float:
	# hügelige Wüste (etwas sanfter als ganz am Anfang); je Zone etwas anders, Salzpfanne eben
	var h := 18.0 * n1 + 1.4 * _noise("h2", 1.0 / 45.0, 2).get_noise_2d(x, z)
	var w := _zone_raw(x, z)
	if w[Z_SALT] > 0.0:
		h *= 1.0 - 0.9 * w[Z_SALT] # Salzpfanne: topfeben
	if w[Z_DUNE] > 0.0:
		# lange, weiche Dünenkämme quer zur Fahrtrichtung
		var d := 1.0 - absf(_noise("dune", 1.0 / 90.0, 2).get_noise_2d(x * 0.45, z))
		h += w[Z_DUNE] * d * d * 4.5
	if w[Z_ROCK] > 0.0:
		h += w[Z_ROCK] * 1.4 * _noise("rockb", 1.0 / 30.0, 2).get_noise_2d(x, z)
	return h


# Vulkanland: zerrissene Lavafelder und einzelne Vulkankegel mit Krater abseits der Straße
static func _volcano_height(x: float, z: float, n1: float) -> float:
	var h := 6.0 * n1 + 1.8 * _noise("lava", 1.0 / 22.0, 2).get_noise_2d(x, z)
	var cell := 720.0
	var cx := floori(x / cell)
	var cz := floori(z / cell)
	for gx in range(cx - 1, cx + 2):
		for gz in range(cz - 1, cz + 2):
			var r := rng(gx, gz, 4242)
			var px := (gx + 0.2 + r.randf() * 0.6) * cell
			var pz := (gz + 0.2 + r.randf() * 0.6) * cell
			if dist_to_road(px, pz) < 170.0:
				continue
			var R := 170.0 + r.randf() * 110.0
			var H := 70.0 + r.randf() * 70.0
			var dd := Vector2(x - px, z - pz).length()
			if dd >= R:
				continue
			var k := 1.0 - dd / R
			var cone := H * pow(k, 1.4)
			# Krater oben
			var cr := R * 0.13
			if dd < cr:
				cone -= (1.0 - dd / cr) * H * 0.22
			h += cone
	return h


# ---------------------------------------------------------------------------
# Biome: große Abschnitte entlang der Straße (je etwa 4 km), mit weichen Übergängen
# ---------------------------------------------------------------------------
const B_DESERT := 0
const B_FOREST := 1
const B_MOUNT := 2
const B_VOLC := 3
const B_SNOW := 4
const B_SWAMP := 5
const B_COAST := 6
const BIOMES := 7
const BIOME_NAMES := ["Wüste", "Nadelwald", "Gebirge", "Vulkanland", "Winterland", "Sumpf", "Küste"]
# Spielstände von vor Winterland, Sumpf und Küste: bis zu diesem Abschnitt bleibt die Strecke, wie sie war
static var old_segs := -1
const BIOME_LEN := 4200.0
const BIOME_BLEND := 500.0


# Biom des Abschnitts s (die ersten gut 4 km sind immer Wüste, nie zweimal dasselbe hintereinander)
static func biome_of_seg(s: int) -> int:
	if s <= 0:
		return B_DESERT
	while _bseg.size() <= s:
		var k := _bseg.size()
		if k == 0:
			_bseg.append(B_DESERT)
			continue
		var r := rng(k, 555)
		if k <= old_segs:
			_bseg.append((_bseg[k - 1] + 1 + r.randi() % 3) % 4)
			continue
		var b := (_bseg[k - 1] + 1 + r.randi() % (BIOMES - 1)) % BIOMES
		# nichts, was gerade erst dran war: so bekommt man bald alle Landschaften zu sehen
		for t in 6:
			if not b in _bseg.slice(maxi(0, k - 3)):
				break
			b = r.randi() % BIOMES
		_bseg.append(b)
	return _bseg[s]


static func biome_weights(x: float, z: float) -> PackedFloat32Array:
	# Grenzen leicht gewellt, damit sie nicht als gerade Linie quer übers Land laufen
	var zz := -z + 220.0 * _noise("bwarp", 1.0 / 900.0, 1).get_noise_2d(x * 0.5, z)
	var s := floori(zz / BIOME_LEN)
	var f := zz - s * BIOME_LEN
	var w := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0])
	var t := smooth(BIOME_LEN - BIOME_BLEND, BIOME_LEN, f)
	w[biome_of_seg(s)] += 1.0 - t
	w[biome_of_seg(s + 1)] += t
	return w


static func biome_at(x: float, z: float) -> int:
	var w := biome_weights(x, z)
	var best := 0
	for k in BIOMES:
		if w[k] > w[best]:
			best = k
	return best


# ---------------------------------------------------------------------------
# Landschaftszonen der Wüste: wechseln sich entlang der Straße ab (je etwa 1 bis 2 km)
# ---------------------------------------------------------------------------
const Z_SALT := 0
const Z_DUNE := 1
const Z_STEPPE := 2
const Z_ROCK := 3
const Z_RED := 4
const ZONE_NAMES := ["Salzpfanne", "Dünen", "Buschsteppe", "Steinwüste", "Rote Erde", "Nadelwald", "Gebirge", "Vulkanland", "Winterland", "Sumpf", "Küste"]
const ZONE_BOUNDS := [-0.38, -0.18, 0.05, 0.28]


# Anteile der fünf Wüstenzonen an einer Stelle (Summe = Anteil der Wüste, weiche Übergänge)
static func zone_weights(x: float, z: float) -> PackedFloat32Array:
	var w := _zone_raw(x, z)
	var wd: float = biome_weights(x, z)[B_DESERT]
	for k in 5:
		w[k] *= wd
	return w


static func _zone_raw(x: float, z: float) -> PackedFloat32Array:
	var n := _noise("zone", 1.0 / 4000.0, 2).get_noise_2d(x * 0.35, z)
	# Grenzen so gewählt, dass etwa 10 % Salz, 20 % Dünen, 25 % Steppe, 25 % Stein, 20 % rote Erde
	var t := PackedFloat32Array()
	for b in ZONE_BOUNDS:
		t.append(smooth(b - 0.035, b + 0.035, n))
	var w := PackedFloat32Array([0, 0, 0, 0, 0])
	for k in 5:
		w[k] = (1.0 if k == 0 else t[k - 1]) * (1.0 if k == 4 else 1.0 - t[k])
	return w


# Zone für Anzeige: 0 bis 4 Wüstenzonen, 5 Nadelwald, 6 Gebirge, 7 Vulkanland, 8 Winterland, 9 Sumpf, 10 Küste
static func zone_at(x: float, z: float) -> int:
	var b := biome_at(x, z)
	if b != B_DESERT:
		return 4 + b
	var w := zone_weights(x, z)
	var best := 0
	for k in 5:
		if w[k] > w[best]:
			best = k
	return best


static func dist_to_road(x: float, z: float) -> float:
	return absf(x - road_x(z))


static func slot_of(z: float) -> int:
	return floori(-z / SLOT)


# ---------------------------------------------------------------------------
# Orte am Straßenrand
# ---------------------------------------------------------------------------
# Gegend: Ortschaften (dicht bebaut), Land (vereinzelt) und leere Wüste
static func region(i: int) -> String:
	var z := i * SLOT
	var n := 1.6 * _noise("reg1", 1.0 / 2600.0, 1).get_noise_1d(z) + 0.55 * _noise("reg2", 1.0 / 700.0, 1).get_noise_1d(z)
	return "town" if n > 0.42 else ("empty" if n < -0.3 else "land")


static func _raw_type(i: int) -> String:
	if _raw_cache.has(i):
		return _raw_cache[i]
	var r := rng(i, 78)
	var reg: Array = REGIONS[region(i)]
	var chance: float = reg[0]
	var table: Array = reg[1]
	var zi := -(i + 0.5) * SLOT
	var b := biome_at(road_x(zi), zi)
	if b != B_DESERT:
		chance *= BIOME_SITES[b][0]
		table = BIOME_SITES[b][1]
	var t := ""
	if r.randf() < chance * site_factor(i):
		var total := 0.0
		for e in table:
			total += e[1]
		var x := r.randf() * total
		for e in table:
			x -= e[1]
			if x <= 0.0:
				t = e[0]
				break
	_raw_cache[i] = t
	return t


static func _last_raw_gas(i: int) -> int:
	for j in range(i - 1, maxi(0, i - 400), -1):
		if _raw_type(j) == "gas":
			return j
	return 0


static func _forced_gas(i: int) -> bool:
	return i > 1 and _raw_type(i) != "gas" and (i - _last_raw_gas(i)) % GAS_EVERY == 0


static func _pick_type(i: int) -> String:
	if i == 0:
		return "gas"
	if i == 1:
		return "house"
	if _forced_gas(i):
		return "gas"
	var t := _raw_type(i)
	if t == "gas" and (_forced_gas(i - 1) or _forced_gas(i - 2) or _forced_gas(i - 3)):
		return ""
	# Autohändler: manche einfachen Häuser am Straßenrand sind welche
	if i > 4 and t in ["house", "trailer", "ruin", "shack", "farm", "cabin", "lodge", "geo", "strandhaus", "skihuette"] and rng(i, 79).randf() < DEALER_SHARE:
		return "dealer"
	return t


static func site_def(i: int):
	if i < 0:
		return null
	if not _site_cache.has(i):
		_site_cache[i] = _make_site(i)
	return _site_cache[i]


static func _make_site(i: int):
	var r := rng(i, 77)
	var type := _pick_type(i)
	if type == "":
		return null
	var hw: float = SIZES[type][0]
	var hl: float = SIZES[type][1]
	var zc := -(i + 0.3 + r.randf() * 0.4) * SLOT
	var side := 1 if i < 2 else (-1 if r.randf() < 0.5 else 1)
	if type in SEASIDE:
		side = -1
	var slope := road_slope(zc)
	var ln := sqrt(slope * slope + 1.0)
	var yaw := atan2(slope / ln, 1.0 / ln) + (PI if side < 0 else 0.0)
	var c := cos(yaw)
	var s := sin(yaw)
	# Rechts der Straße stehen die Strommasten: dort mehr Abstand lassen
	var gap := 6.0 if type == "billboard" else (7.0 if side > 0 else 3.0)
	var rx0 := road_x(zc)
	var off := ROAD_HALF + gap + hw
	var cx := 0.0
	var cz := 0.0
	for it in 10:
		cx = rx0 + c * off
		cz = zc - s * off
		var need := 0.0
		var lz := -hl
		while lz <= hl:
			var wx := cx - hw * c + lz * s
			var wz := cz + hw * s + lz * c
			var lateral := (wx - road_x(wz)) * side
			need = maxf(need, ROAD_HALF + gap - lateral)
			lz += 3.0
		if need <= 0.0:
			break
		off += need + 0.5
	var lr := r.randf()
	var open_roll := r.randf()
	return {
		"i": i, "type": type, "zc": zc, "side": side, "yaw": yaw, "c": c, "s": s, "cx": cx, "cz": cz,
		"hw": hw, "hl": hl, "h0": road_y(zc), "flat": type != "billboard", "margin": 12.0,
		"r": sqrt(hw * hw + hl * hl) + 12.0 + (45.0 if type == "pier" else 0.0), # der Steg reicht weit hinaus
		"open": (i == 0 or open_roll < 0.72) if type == "gas" else true,
		# Beute-Zustand: schon geplündert (wenig), normal oder unberührt (viel)
		"loot": 1.0 if i < 2 else (0.45 if lr < 0.3 else (1.0 if lr < 0.82 else 1.7)),
		"seed": hash([i, 991, seed_value]),
	}


static func site_to_world(d: Dictionary, lx: float, lz: float) -> Vector2:
	return Vector2(d.cx + lx * d.c + lz * d.s, d.cz - lx * d.s + lz * d.c)


static var _infl_h := 0.0
static var _infl_sink := false
# Bauten auf Pfählen: darunter wird der Boden so tief ausgehoben, dass Wasser steht
const SUNK := {"stelzen": 2.3, "anleger": 2.6, "bootsverleih": 2.6}


static func site_influence(x: float, z: float) -> float:
	var i0 := slot_of(z)
	var m := 0.0
	for i in range(i0 - 1, i0 + 2):
		var st = site_def(i)
		if st == null or not st.flat:
			continue
		var dx: float = x - st.cx
		var dz: float = z - st.cz
		if dx * dx + dz * dz > st.r * st.r:
			continue
		var lx: float = dx * st.c - dz * st.s
		var lz: float = dx * st.s + dz * st.c
		var ex := maxf(0.0, absf(lx) - st.hw)
		var ez := maxf(0.0, absf(lz) - st.hl)
		var v := 1.0 - smooth(0.0, st.margin, sqrt(ex * ex + ez * ez))
		if v > m:
			m = v
			_infl_h = st.h0 - SUNK.get(st.type, 0.0)
			_infl_sink = SUNK.has(st.type)
	return m


static func ground_height(x: float, z: float) -> float:
	var d := dist_to_road(x, z)
	var ry := road_y(z)
	var ww := wet(x, z)
	var t := smooth(ROAD_HALF + 2.0, ROAD_HALF + 40.0 - 18.0 * ww, d)
	var h := ry + (base_height(x, z) - ry) * t
	if ww > 0.0 and h < 0.8:
		# am Rand des Bioms liegt das Land über dem Wasser, damit nirgends eine Wasserkante in der Luft hängt
		h += (0.8 - h) * smooth(0.1, 0.28, ww) * (1.0 - smooth(WATER_W, 0.9, ww))
	var m := site_influence(x, z)
	if m > 0.0:
		m *= smooth(ROAD_HALF + 2.0, ROAD_HALF + 9.0, d) if _infl_sink else smooth(ROAD_HALF + 1.2, ROAD_HALF + 3.4, d)
		h += (_infl_h - h) * m
	return h
