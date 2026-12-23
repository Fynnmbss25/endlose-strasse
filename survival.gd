class_name Survival
extends RefCounted
# Körperwerte der Spielfigur. Alle Werte laufen von 0 bis 100.

var health := 100.0
var food := 85.0
var water := 80.0
var energy := 90.0
var drain_mul := 1.0 # Schwierigkeit: wie schnell Hunger, Durst und Müdigkeit wachsen
var hardcore := false # Hardcore: Wunden heilen nur im Schlaf (und langsamer)


func reset() -> void:
	health = 100.0
	food = 85.0
	water = 80.0
	energy = 90.0


# hours = vergangene Spielstunden; activity: drive | walk | run | sleep
func update(hours: float, activity: String) -> void:
	if health <= 0.0:
		return # tödlich verletzt: nicht im selben Moment wieder heilen
	var sleep := activity == "sleep"
	var run := activity == "run"
	food = clampf(food - hours * (100.0 / 40.0) * (0.5 if sleep else (1.4 if run else 1.0)) * drain_mul, 0, 100)
	water = clampf(water - hours * (100.0 / 28.0) * (0.5 if sleep else (1.8 if run else 1.0)) * drain_mul, 0, 100)
	if sleep:
		energy = clampf(energy + hours * (100.0 / 7.0), 0, 100)
	else:
		energy = clampf(energy - hours * (100.0 / 30.0) * (1.5 if run else 1.0) * sqrt(drain_mul), 0, 100)
	var dmg := 0.0
	if food <= 0:
		dmg += 10
	if water <= 0:
		dmg += 16
	if energy <= 0:
		dmg += 3
	if dmg > 0:
		health = clampf(health - dmg * hours, 0, 100)
	elif food > 40 and water > 40:
		var heal := 6.0 if sleep else 2.0
		if hardcore:
			heal = 3.0 if sleep else 0.0
		health = clampf(health + hours * heal, 0, 100)


func damage(amount: float) -> void:
	health = clampf(health - amount, 0, 100)


# Wendet ein Lebensmittel an, gibt Text für die Anzeige zurück
func consume(it: Dictionary) -> String:
	var d: Dictionary = Items.ITEMS[it.type]
	if it.type == "water":
		var amount := minf(it.get("fill", 0.0), 0.5)
		if amount <= 0:
			return ""
		it["fill"] = roundf((it.get("fill", 0.0) - amount) * 100.0) / 100.0
		water = clampf(water + amount * 70.0, 0, 100)
		return "Getrunken"
	if not (d.has("food") or d.has("water") or d.has("energy") or d.has("health")):
		return ""
	food = clampf(food + d.get("food", 0), 0, 100)
	water = clampf(water + d.get("water", 0), 0, 100)
	energy = clampf(energy + d.get("energy", 0), 0, 100)
	health = clampf(health + d.get("health", 0), 0, 100)
	return "Verarztet" if d.has("health") else ("Gegessen" if d.has("food") else "Getrunken")


var dead: bool:
	get:
		return health <= 0


func to_dict() -> Dictionary:
	return {"health": health, "food": food, "water": water, "energy": energy}


func from_dict(d: Dictionary) -> void:
	health = d.get("health", 100.0)
	food = d.get("food", 85.0)
	water = d.get("water", 80.0)
	energy = d.get("energy", 90.0)
