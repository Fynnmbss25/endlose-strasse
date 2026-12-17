class_name Inventory
extends RefCounted
# Rucksack, Kofferraum oder Behälter

var capacity := 12
var items: Array = []


func _init(cap: int = 12) -> void:
	capacity = cap


var full: bool:
	get:
		return items.size() >= capacity


func add(it: Dictionary) -> bool:
	if full:
		return false
	items.append(it)
	return true


func remove(it: Dictionary) -> bool:
	for i in items.size():
		if is_same(items[i], it):
			items.remove_at(i)
			return true
	return false


func find(type: String):
	for it in items:
		if it.type == type:
			return it
	return null


func has(type: String) -> bool:
	return find(type) != null
