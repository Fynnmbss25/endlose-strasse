class_name Gfx
extends RefCounted
# Grafikeinstellungen: Stufen (Niedrig bis Ultra) und einzelne Schalter.
# Werden in einstellungen.cfg unter [grafik] gespeichert.

const PRESETS := ["Niedrig", "Mittel", "Hoch", "Ultra"]
const SHADOW_NAMES := ["Aus", "Niedrig", "Mittel", "Hoch"]
const AA_NAMES := ["Aus", "FXAA (schnell)", "SMAA (scharf)", "MSAA 2x + SMAA", "MSAA 4x + SMAA", "TAA (am glattesten)"]
# je Stufe: [MSAA, Bildschirm-Glättung, TAA]
const AA_MODES := [
	[Viewport.MSAA_DISABLED, Viewport.SCREEN_SPACE_AA_DISABLED, false],
	[Viewport.MSAA_DISABLED, Viewport.SCREEN_SPACE_AA_FXAA, false],
	[Viewport.MSAA_DISABLED, Viewport.SCREEN_SPACE_AA_SMAA, false],
	[Viewport.MSAA_2X, Viewport.SCREEN_SPACE_AA_SMAA, false],
	[Viewport.MSAA_4X, Viewport.SCREEN_SPACE_AA_SMAA, false],
	[Viewport.MSAA_DISABLED, Viewport.SCREEN_SPACE_AA_DISABLED, true],
]
const SCALE_VALUES := [0.6, 0.75, 0.85, 1.0]
const SCALE_NAMES := ["60 %", "75 %", "85 %", "100 %"]

static var preset := 2
static var shadows := 3
static var aa := 3
static var scale_i := 3
static var ssao := true
static var gi := false # indirektes Licht (SSIL)
static var clouds := true
static var heat := true
static var dust := true
static var glow := true
static var mirror := true # Rückspiegel in der Ego-Perspektive (auf „Niedrig“ immer aus)


# Werte einer Stufe
static func preset_values(p: int) -> Dictionary:
	match p:
		0:
			return {"shadows": 1, "aa": 1, "scale_i": 1, "ssao": false, "gi": false, "clouds": false, "heat": false, "dust": false, "glow": false}
		1:
			return {"shadows": 2, "aa": 2, "scale_i": 3, "ssao": true, "gi": false, "clouds": true, "heat": true, "dust": true, "glow": true}
		3:
			return {"shadows": 3, "aa": 4, "scale_i": 3, "ssao": true, "gi": true, "clouds": true, "heat": true, "dust": true, "glow": true}
		_:
			return {"shadows": 3, "aa": 3, "scale_i": 3, "ssao": true, "gi": false, "clouds": true, "heat": true, "dust": true, "glow": true}


static func set_preset(p: int) -> void:
	preset = p
	var v := preset_values(p)
	shadows = v.shadows
	aa = v.aa
	scale_i = v.scale_i
	ssao = v.ssao
	gi = v.gi
	clouds = v.clouds
	heat = v.heat
	dust = v.dust
	glow = v.glow


# Stimmt die aktuelle Auswahl mit einer Stufe überein? Sonst -1 („Eigene“)
static func matching_preset() -> int:
	for p in PRESETS.size():
		var v := preset_values(p)
		if v.shadows == shadows and v.aa == aa and v.scale_i == scale_i and v.ssao == ssao and v.gi == gi \
				and v.clouds == clouds and v.heat == heat and v.dust == dust and v.glow == glow:
			return p
	return -1


static func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(Synth.SETTINGS_PATH) != OK or not cfg.has_section("grafik"):
		set_preset(2)
		return
	set_preset(clampi(int(cfg.get_value("grafik", "stufe", 2)), 0, 3))
	shadows = clampi(int(cfg.get_value("grafik", "schatten", shadows)), 0, 3)
	if cfg.has_section_key("grafik", "glaettung"):
		aa = clampi(int(cfg.get_value("grafik", "glaettung", aa)), 0, AA_NAMES.size() - 1)
	elif cfg.has_section_key("grafik", "kantenglaettung"):
		# alte Einstellung (Aus, FXAA, MSAA 2x, MSAA 4x) auf die neue Liste übertragen
		aa = [0, 1, 3, 4][clampi(int(cfg.get_value("grafik", "kantenglaettung", 2)), 0, 3)]
	scale_i = clampi(int(cfg.get_value("grafik", "aufloesung", scale_i)), 0, 3)
	ssao = bool(cfg.get_value("grafik", "ssao", ssao))
	gi = bool(cfg.get_value("grafik", "indirekt", gi))
	clouds = bool(cfg.get_value("grafik", "wolken", clouds))
	heat = bool(cfg.get_value("grafik", "flimmern", heat))
	dust = bool(cfg.get_value("grafik", "staub", dust))
	glow = bool(cfg.get_value("grafik", "leuchten", glow))


static func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(Synth.SETTINGS_PATH)
	cfg.set_value("grafik", "stufe", preset)
	cfg.set_value("grafik", "schatten", shadows)
	cfg.set_value("grafik", "glaettung", aa)
	cfg.set_value("grafik", "aufloesung", scale_i)
	cfg.set_value("grafik", "ssao", ssao)
	cfg.set_value("grafik", "indirekt", gi)
	cfg.set_value("grafik", "wolken", clouds)
	cfg.set_value("grafik", "flimmern", heat)
	cfg.set_value("grafik", "staub", dust)
	cfg.set_value("grafik", "leuchten", glow)
	cfg.save(Synth.SETTINGS_PATH)


# Überträgt alles auf Fenster, Himmel und Licht
static func apply(vp: Viewport, sky: SkyCtl) -> void:
	# Kantenglättung
	var mode: Array = AA_MODES[clampi(aa, 0, AA_MODES.size() - 1)]
	vp.msaa_3d = mode[0]
	vp.screen_space_aa = mode[1]
	vp.use_taa = mode[2]
	# Auflösung: unter 100 % mit FSR hochgerechnet, damit es scharf bleibt
	var sc: float = SCALE_VALUES[scale_i]
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if sc >= 1.0 else Viewport.SCALING_3D_MODE_FSR
	vp.scaling_3d_scale = sc
	# Schatten
	var sizes := [1024, 2048, 4096, 8192]
	RenderingServer.directional_shadow_atlas_set_size(sizes[shadows], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([
		RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW,
		RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][shadows])
	RenderingServer.positional_soft_shadow_filter_set_quality([
		RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW,
		RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][shadows])
	if sky:
		sky.shadows_on = shadows > 0
		sky.sun.directional_shadow_max_distance = [60.0, 100.0, 140.0, 180.0][shadows]
		sky.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if shadows == 0 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		sky.env.ssao_enabled = ssao
		sky.env.ssil_enabled = gi
		sky.env.ssil_radius = 6.0
		sky.env.ssil_intensity = 1.1
		sky.env.glow_enabled = glow
		sky.sky_mat.set_shader_parameter("cloud_on", 1.0 if clouds else 0.0)
		sky.force_update()
	Car.dust_enabled = dust
