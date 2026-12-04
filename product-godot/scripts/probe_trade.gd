extends SceneTree
## Does the counter actually trade? Buys, sells, stock, money and the automatic re-draw are all
## read back here rather than assumed from the code.
var m: Node
var frames := 0


func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)


func _process(_d: float) -> bool:
	frames += 1
	if frames == 60:
		m.call("_ensure_garden")     # the town, and its shopkeepers, arrive with the world
		return false
	if frames < 200:
		return false
	if not m.has_method("_build_inventory"):
		print("PROBE no _build_inventory")
		quit(1)
		return true

	var ts = m.get("trade_screen")
	var inv = m.get("inventory")
	if ts == null or inv == null:
		print("PROBE trade_screen/inventory missing: ", ts, " ", inv)
		quit(1)
		return true

	inv.add_n("wood", 2)
	inv.add_n("scrap", 1)

	var shop = (load("res://scripts/items.gd") as GDScript).shop_north()
	ts.open(shop)
	print("PROBE opened=", ts.is_open)
	print("PROBE mine at open: ", ts.get("_sell_ids"))
	print("PROBE theirs at open: ", ts.get("_buy_ids"))

	# swap a stick for an apple: both sides move, no money anywhere
	ts.set("_sel_mine", "wood")
	ts.set("_sel_theirs", "apple")
	ts.call("_swap")
	print("PROBE after swap wood=", inv.count_of("wood"), " apples=", inv.count_of("apple"),
		" stock=", shop["stock"], " status=", (ts.get("_status") as Label).text)
	print("PROBE mine after: ", ts.get("_sell_ids"), " theirs after: ", ts.get("_buy_ids"))

	# try to take what they no longer have
	ts.set("_sel_mine", "scrap")
	ts.set("_sel_theirs", "apple")
	ts.call("_swap")
	print("PROBE empty shelf scrap=", inv.count_of("scrap"), " status=", (ts.get("_status") as Label).text)

	# proximity: the bubble over his head, E opening the counter, walking away clearing it
	var player = m.get("player")
	if player != null:
		ts.close()
		player.global_position = Vector3(58.1, 0.9, -63.0)
		m.call("_tick_trade")
		var bub = m.get("_bubble")
		print("PROBE near=", m.get("_near_merchant"), " bubble=", bub.visible,
			" text=", (m.get("_bubble_label") as Label).text,
			" at=", bub.position, " size=", bub.size)
		print("PROBE E opens: ", m.call("_try_trade"), " open=", ts.is_open)
		ts.close()
		player.global_position = Vector3(20.0, 0.9, 0.0)
		m.call("_tick_trade")
		print("PROBE away: near=", m.get("_near_merchant"), " bubble=", bub.visible)

	# the shopkeepers themselves, and whether the counter sits on them
	var all := m.find_children("*", "", true, false)
	var named := all.filter(func(n): return String(n.name).begins_with("Merchant"))
	print("PROBE merchant-named nodes: ", named.size())
	for n in all:
		if n.get_script() != null and String(n.get_script().resource_path).ends_with("town_npcs.gd"):
			print("PROBE townsfolk node: ", n.get_path(), " children=", n.get_child_count())
	for n in named:
		var np: Vector3 = (n as Node3D).global_position
		print("PROBE npc ", n.name, " at ", np)
	var trig: Array = m.get("_merchants")
	for t in trig:
		var tp: Vector3 = t["pos"]
		print("PROBE trigger at ", tp, " shop=", t["shop"].get("name", "?"))
	quit(0)
	return true
