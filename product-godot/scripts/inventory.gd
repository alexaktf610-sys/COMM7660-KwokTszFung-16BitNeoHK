extends RefCounted
## What she is carrying — task 4.
##
## One authority. The door asks this store whether she has the locket, the HUD strip
## reads this store, and the bag screen reads this store. v0.1's comment says why: two
## sources of truth is how a gate and a HUD end up disagreeing.

const SLOTS := 24

## The description stops at the colon on purpose. The engraved characters are an
## image (assets/engraving.png), for the same reason as in the memory overlay: a CJK
## typeface is 15-30 MB and this build is 9.6 MB gzipped.
const LOCKET := {
	"id": "locket",
	"name": "Jade locket",
	"tag": "Keepsake",
	"icon": "res://assets/locket_open.png",
	"description": "Worn gold, black at the edges where the plating has gone. The clasp still holds.\n\nInside, a print of three figures — a man and a woman standing close, both holding a child. It has faded at the creases, and one corner carries a white line where it has been folded and unfolded too many times.\n\nOn the back, scratched into the gold:",
}

## Things that are used from the bag rather than in the world. F only ever picks up; using
## is a click in the bag, for every item, so the player learns one grammar rather than two.
const WATER := {
	"id": "water",
	"name": "Water bottle",
	"tag": "Consumable",
	"icon": "res://assets/icon_water.png",
	"description": "Half a litre in a scratched steel bottle. The cap is chained to the neck so it cannot be lost.",
	"use": "drink",
}

const FOOD := {
	"id": "food",
	"name": "Canned food",
	"tag": "Consumable",
	"icon": "res://assets/icon_food.png",
	"description": "A dented tin with the label worn off. The ring pull is still intact.",
	"use": "eat",
}

const RAINCOAT := {
	"id": "raincoat",
	"name": "Raincoat",
	"tag": "Wearable",
	"icon": "res://assets/icon_coat.png",
	"description": "Rubberised canvas, patched at both elbows. Worn, it keeps the rain off; carried, it is weight.",
	"use": "wear",
}

var _items: Array[Dictionary] = []
## Ids of items currently in use rather than merely carried — today, the raincoat.
var _active: Dictionary = {}

## Returns false if it is already there, so the caller can tell a first pickup from a
## walk-past.
func add(item: Dictionary) -> bool:
	if has(item["id"]):
		return false
	_items.append(item)
	return true

func has(id: String) -> bool:
	for it in _items:
		if it["id"] == id:
			return true
	return false

func get_item(id: String) -> Dictionary:
	for it in _items:
		if it["id"] == id:
			return it
	return {}

func list() -> Array[Dictionary]:
	return _items

func count() -> int:
	return _items.size()

## Taking a consumable out of the bag. Returns true if it was there.
func remove(id: String) -> bool:
	for i in range(_items.size()):
		if _items[i]["id"] == id:
			_items.remove_at(i)
			_active.erase(id)
			return true
	return false

func is_active(id: String) -> bool:
	return _active.get(id, false)

func set_active(id: String, on: bool) -> void:
	if on:
		_active[id] = true
	else:
		_active.erase(id)

func active_state() -> Dictionary:
	return _active.duplicate()

## For the state bridge and the save point: ids only, in pickup order.
func state() -> Array:
	var out: Array = []
	for it in _items:
		out.append(it["id"])
	return out

func clear() -> void:
	_items.clear()
	_active.clear()
