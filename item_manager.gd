class_name ItemManager
extends Node3D
# Gegenstände, die in der Welt herumliegen (aufheben, ablegen, werfen)

var active := {} # id -> Eintrag
var drop_counter := 1


# item: {type, fill?, amount?}
func spawn(id: String, item: Dictionary, pos: Vector3, yaw: float = 0.0, owner_id: String = "") -> Dictionary:
	if active.has(id):
		return active[id]
	var seed_n := id.hash() if item.type == "scrap" else 7
	var node := Items.build_model(item.type, seed_n)
	node.position = pos
	node.rotation.y = yaw
	add_child(node)
	var e := {"id": id, "item": item, "pos": pos, "yaw": yaw, "vel": Vector3.ZERO, "moving": false, "node": node, "owner": owner_id, "spin": 0.0}
	active[id] = e
	return e


# Wirft einen Gegenstand aus der Hand (gehört danach dem Spieler, wird gespeichert)
func drop(item: Dictionary, pos: Vector3, vel: Vector3) -> Dictionary:
	var id := "d%d_%d_%d" % [Time.get_ticks_msec(), drop_counter, randi() % 10000]
	drop_counter += 1
	var e := spawn(id, item, pos, randf() * TAU, "dropped")
	e.vel = vel
	e.moving = true
	e.spin = (randf() - 0.5) * 8.0
	return e


func remove(id: String) -> void:
	if not active.has(id):
		return
	active[id].node.queue_free()
	active.erase(id)


func remove_owner(owner_id: String) -> void:
	for id in active.keys():
		if active[id].owner == owner_id:
			remove(id)


func clear_all(keep_dropped: bool) -> void:
	for id in active.keys():
		if keep_dropped and active[id].owner == "dropped":
			continue
		remove(id)


func _physics_process(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	for id in active:
		var e: Dictionary = active[id]
		if not e.moving:
			continue
		e.vel.y -= 9.81 * 1.4 * delta
		var next: Vector3 = e.pos + e.vel * delta
		e.yaw += e.spin * delta
		# Boden unter dem Gegenstand (auch Böden und Tische in Häusern)
		var q := PhysicsRayQueryParameters3D.create(next + Vector3(0, 0.6, 0), next + Vector3(0, -0.05, 0))
		q.collision_mask = 1
		var hit := space.intersect_ray(q)
		var g: float = hit.position.y if hit else Shape.ground_height(next.x, next.z)
		if next.y <= g:
			next.y = g
			if absf(e.vel.y) > 1.5:
				e.vel = Vector3(e.vel.x * 0.5, -e.vel.y * 0.3, e.vel.z * 0.5)
				e.spin *= 0.5
			else:
				e.vel = Vector3.ZERO
				e.moving = false
		e.pos = next
		e.node.position = next
		e.node.rotation.y = e.yaw


func dropped_list() -> Array:
	var out := []
	for id in active:
		var e: Dictionary = active[id]
		if e.owner == "dropped":
			out.append({"id": id, "item": e.item, "x": e.pos.x, "y": e.pos.y, "z": e.pos.z, "yaw": e.yaw})
	return out
