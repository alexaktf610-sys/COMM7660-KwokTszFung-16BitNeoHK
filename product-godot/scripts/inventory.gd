extends RefCounted
const Shop = preload("res://scripts/items.gd")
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
	"description": "Half a litre in a scratched steel bottle. The cap is chained to the neck so it cannot be lost.\n\nRestore 100% thirst",
	"use": "drink",
}

const FOOD := {
	"id": "food",
	"name": "Canned food",
	"tag": "Consumable",
	"icon": "res://assets/icon_food.png",
	"description": "A dented tin with the label worn off. The ring pull is still intact.\n\nRestore 50% health",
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
## walk-past. Stacking: a second one of the same id raises its count instead of filling another
## slot, which is what the merchants need — they buy wood by the stick, not by the slot.
func add(item: Dictionary) -> bool:
	var n := int(item.get("qty", 1))
	var had := has(item["id"])
	if had:
		get_item(item["id"])["qty"] = int(get_item(item["id"]).get("qty", 1)) + n
		return false
	var copy := item.duplicate(true)
	copy["qty"] = n
	_items.append(copy)
	return true

## Add n of a catalogue item. Returns the new count.
func add_n(id: String, n: int = 1) -> int:
	var d: Dictionary = Shop.CATALOG.get(id, {})
	if d.is_empty():
		return 0
	if has(id):
		get_item(id)["qty"] = count_of(id) + n
	else:
		_items.append(_fresh(d, n))
	return count_of(id)


func _fresh(d: Dictionary, n: int) -> Dictionary:
	var c := d.duplicate(true)
	c["qty"] = n
	return c


func count_of(id: String) -> int:
	for it in _items:
		if it["id"] == id:
			return int(it.get("qty", 1))
	return 0


## Hand n of an item to the shop. Returns how many actually left the bag, so a caller
## cannot charge for goods she does not have.
func take(id: String, n: int = 1) -> int:
	for i in range(_items.size()):
		if _items[i]["id"] == id:
			var have := int(_items[i].get("qty", 1))
			var gone: int = min(n, have)
			have -= gone
			if have <= 0:
				_active.erase(id)
				_items.remove_at(i)
			else:
				_items[i]["qty"] = have
			return gone
	return 0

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

## Taking one consumable out of the bag. Returns true if it was there.
func remove(id: String) -> bool:
	return take(id, 1) > 0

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
