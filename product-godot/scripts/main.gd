extends Node3D
## Neo16 spike — is Godot the right stack?
##
## Proves four things in one scene:
##   1. the alley can be built procedurally in GDScript (no editor needed)
##   2. a billboarded pixel sprite works in a 3D world
##   3. WorldEnvironment lighting + shadows read like the mock-up
##   4. a JS bridge can publish game state to the page, so Playwright can test it
##
## Deliberately not: the memory overlay, inventory, door gate, event log. Those are
## the port proper. This is the question "does the stack work", answered in one
## afternoon.

## Bumped whenever the exported pack changes. It is published in the state bridge and drawn
## in the corner of the screen, because a served build is a file on disk and a tab will
## happily keep running the pack it loaded an hour ago: a 13 s recording was made against a
## build from before the fix it was reporting, and only the dev server's own log showed it.
const BUILD_STAMP := "14 Nov 03:00 anim3"
const STREET_HALF := 5.5
const Z_SOUTH := 2.0
const Z_DOOR := -33.0
const BARRIER_Z := -14.0
const SPEED := 4.4
# the vault: the numbers the web build settled on
const VAULT_REACH := 1.30    # how close the wall has to be to take it
const VAULT_TIME := 0.5      # the arc, mouth to landing
const VAULT_LIFT := 0.55     # how high the body rises at the top
const VAULT_TRAVEL := 1.9    # how far past the wall the landing sits
# 0.55 m. High enough to read as a jump, deliberately lower than the 0.85 m beam: a
# jump that clears the barrier would make the vault optional and let a player leave the
# route anywhere along the wall, which is the thing the vault exists to prevent.
const JUMP_SPEED := 3.3
const PICKUP_RANGE := 2.0
const USE_RANGE := 2.2        # how close a water bottle or the fire has to be
const RUN_MULT := 1.10        # Shift: 10% faster, as specified
const SPRINT_KEYS := "shift"
## Metres of ground per full three-frame cycle, per gait.
##
## The cycle is driven by distance, not by the clock, so the feet do not skate when the
## speed changes — and the two gaits get their own cycle length, which is what makes a run
## read as a run: quicker steps, and a bigger lift on the passing frame. Both gaits use all
## eight heading columns; the run is not a different sheet, it is the same eight directions
## at a different cadence, which is what the sheet's three frames per direction can carry.
## Where each drawn cycle lives inside the player sheet. Kept in step with
## scripts/build_player_anim.py, which prints this layout when it builds.
const WALK_ROW0 := 0
const WALK_FRAMES := 9
const RUN_ROW0 := 9
const RUN_FRAMES := 8
const JUMP_ROW0 := 17
const JUMP_FRAMES := 5
const IDLE_ROW := 22

const WALK_CYCLE := 1.98
const RUN_CYCLE := 1.45
const WALK_LIFT := 0.026
const RUN_LIFT := 0.050    # next to the cabinet, measured on the floor plane

const Dress = preload("res://scripts/dress.gd")
const MemoryOverlay = preload("res://scripts/memory.gd")
const Inventory = preload("res://scripts/inventory.gd")
const BagScreen = preload("res://scripts/bag_screen.gd")
const Events = preload("res://scripts/events.gd")
const Guidance = preload("res://scripts/guidance.gd")
const Audio = preload("res://scripts/audio.gd")
const Stats = preload("res://scripts/stats.gd")
const VOX := preload("res://scripts/voxel.gd")

var player: CharacterBody3D
var sprite: Sprite3D
var camera: Camera3D
var relic: Node3D
var relic_light: OmniLight3D
var door: Node3D
var door_shape: CollisionShape3D

var relic_taken := false
var loot_nodes: Array[Node3D] = []
var loot_taken := 0
var door_open := false
var ended := false
var heading := 4
var _tick := 0
var vaulting := false
var _query := ""
var stats
var running := false
var resting := false
var raincoat := false
var exposed_now := false
## Weather, one word. "clear" for now: the acid-rain rule and the raincoat stay in the build
## and are switched by this value when a scenario wants them, rather than being deleted and
## re-derived. `raining` in the bridge tells a player or a test which way it is set.
var weather := "clear"
var _checkpoint := Vector3(0, 0.9, -5.0)
## Everything F can be pointed at, with the range that makes it "close enough". One table,
## so the prompt, the action and the bridge cannot disagree about where a thing is.
var _use: Array = []
var vault_p := 0.0
var vault_from := Vector3.ZERO
var vault_to := Vector3.ZERO
var _t := 0.0
var _stride := 0.0

var memory
var overlay_open := false
var inventory
var bag_screen
var frozen := false
var events
var guidance
var audio
var _door_tween: Tween
var _line_seen := -1
var _shut_logged := false

# ─────────────────────────────────────────────────────────────────────────────
func _ready() -> void:
	_build_environment()
	_build_street()
	Dress.new().build(self)
	_build_props()
	_build_stats()
	_build_survival()
	_build_player()
	_build_relic()
	_build_door()
	# 2x MSAA is on in project.godot so the ledges, rods and cables stop crawling as the
	# camera moves. The suite runs on a software renderer where that is a doubling of
	# shading cost, and it asserts published state rather than pixels — so `?aa=0` drops it.
	if _web_query().contains("aa=0"):
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	add_child(preload("res://scripts/pixel_pass.gd").new())
	_build_camera()
	_build_memory()
	_build_inventory()
	_build_events()
	_build_guidance()
	_build_audio()

	# does the JS bridge work at all? a separate, once-only probe
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.__neoBridge = 'ok';", true)
		print("bridge probe sent")

	# the page pushes the held keys and the discrete presses here
	_install_key_bridge()
	_install_action_bridge()
	_install_stop_bridge()
	_install_clock_bridge()

# ── environment ──────────────────────────────────────────────────────────────
func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0d1418")

	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("18273b")
	env.ambient_light_energy = 0.32

	# the cinematic part — this is what the mock-up was imitating
	# Glow, but only for things that are actually emitting.
	#
	# At threshold 0.62 and bloom 0.55 the lit green walls crossed the line themselves, so
	# bloom switched on and off across them as their shading shifted — and because glow is
	# computed on downsampled buffers, what the player sees is large rectangular patches
	# brightening and dimming on both walls whenever the camera moves. Nothing to do with
	# geometry or aliasing; it is a threshold sitting inside the wall's own brightness.
	# Signage, the fire and the lamp heads sit far above 1.0, so they keep their halo.
	env.glow_enabled = true
	env.glow_intensity = 1.05
	env.glow_bloom = 0.34
	env.glow_hdr_threshold = 0.92
	# One wide mip only: stacked levels are what give the halo its blocky stair-stepping.
	# One wide mip only: stacked levels are what give the halo its blocky stair-stepping.
	# set_glow_level(), not `glow_levels = [...]` — that property does not exist in Godot 4.7,
	# and assigning it throws inside _build_environment(), taking the sun, the fog and the
	# WorldEnvironment down with it. The game rendered with no environment and only its
	# lamps, which is why the walls went flat and the alley lost its haze.
	env.set_glow_level(3, 1.0)
	env.set_glow_level(4, 0.6)

	env.fog_enabled = true
	env.fog_light_color = Color("0b1422")
	env.fog_density = 0.019

	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.adjustment_enabled = false

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	# low warm sun raking down the alley
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("8ea9cf")
	sun.light_energy = 0.10
	# shadows off on the key: inside a roofed alley they only produced seams — a hard
	# diagonal where the shadow map ended, and black wedges cast twenty metres by the
	# barrier. The spots and lamps carry the depth instead.
	sun.shadow_enabled = false
	sun.rotation_degrees = Vector3(-72, 30, 0)
	sun.directional_shadow_max_distance = 38.0
	add_child(sun)

	# cool bounce from the west wall
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("7fb0c8")
	fill.light_energy = 0.22
	fill.shadow_enabled = false
	fill.rotation_degrees = Vector3(-20, -130, 0)
	add_child(fill)

# ── materials ────────────────────────────────────────────────────────────────
func _mat(col: String, rough := 0.92) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col)
	m.roughness = rough
	m.metallic_specular = 0.0
	return m

## Self-lit, for the one thing in the alley that is actually on fire.
func _glow_mat(col: String, energy := 1.4) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col)
	m.emission_enabled = true
	m.emission = Color(col)
	m.emission_energy_multiplier = energy
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

# ── geometry helpers ─────────────────────────────────────────────────────────
func solid_box(size: Vector3, pos: Vector3, col: String, collide := true, rough := 0.92,
		parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(col, rough)
	mi.position = pos
	if parent == null:
		add_child(mi)
	else:
		parent.add_child(mi)
	if collide:
		_collider(size, pos)
	return mi

func _collider(size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = pos
	add_child(body)

# ── the street ───────────────────────────────────────────────────────────────
func _build_street() -> void:
	# ground
	var ground := solid_box(
		Vector3(STREET_HALF * 2.0, 0.4, abs(Z_DOOR - Z_SOUTH) + 6.0),
		Vector3(0, -0.2, (Z_SOUTH + Z_DOOR) * 0.5),
		"2a3238", true, 0.28)
	ground.name = "Ground"

	# side walls
	for side in [-1.0, 1.0]:
		var wall := solid_box(
			Vector3(1.0, 9.0, abs(Z_DOOR - Z_SOUTH) + 6.0),
			Vector3(side * (STREET_HALF + 0.5), 4.5, (Z_SOUTH + Z_DOOR) * 0.5),
			"2f4f4a", true, 0.95)
		wall.name = "Wall%d" % int(side)

	# north end only — the south end was behind the camera and blocked the view
	solid_box(Vector3(STREET_HALF * 2.0 + 2.0, 9.0, 1.0), Vector3(0, 4.5, Z_DOOR - 4.5), "1d2e2c")


	# the broken waist-high beam — the vault.
	#
	# Only the collider lives here. Collision stays on the single clean box: ragged
	# colliders catch the capsule on the way over and turn a vault into a snag. The
	# beam's shape, its broken end and the rebar are dressing, in dress.gd.
	var barrier := solid_box(
		Vector3(STREET_HALF * 2.0, 0.85, 0.35),
		Vector3(0, 0.42, BARRIER_Z), "2f4f4a")
	barrier.name = "Barrier"


# ── props ────────────────────────────────────────────────────────────────────
func _build_props() -> void:
	_spawn_loot()
	# A display cabinet, not a crate: light oak, glazed doors, shelves, a drawer — and
	# finished, because nothing in this street is whole. One door hangs open, one shelf
	# has come down and taken its crockery with it, and a leg is gone so that corner
	# rests on the floor.
	var cab := Node3D.new()
	cab.position = Vector3(4.95, 0.72, -24.4)
	cab.rotation_degrees = Vector3(0, -6.0, -9.0)
	cab.name = "Cabinet"
	add_child(cab)

	var oak := "9c7f58"
	var oak_d := "7d6444"
	var glass := "1a2528"

	# legs: three left, the fourth corner sits on the ground
	for lx in [-0.42, 0.42]:
		for lz in [-0.16, 0.16]:
			if not (lx > 0.0 and lz > 0.0):
				_cab_part(cab, Vector3(0.09, 0.14, 0.09), Vector3(lx, -0.73, lz), oak_d)

	# carcass in 12.5 cm members
	_cab_part(cab, Vector3(1.00, 0.12, 0.46), Vector3(0, -0.64, 0), oak)      # bottom
	_cab_part(cab, Vector3(1.00, 0.12, 0.46), Vector3(0, 0.64, 0), oak)       # top
	_cab_part(cab, Vector3(0.12, 1.28, 0.46), Vector3(-0.44, 0, 0), oak)      # left post
	_cab_part(cab, Vector3(0.12, 1.28, 0.46), Vector3(0.44, 0, 0), oak)       # right post
	_cab_part(cab, Vector3(0.88, 1.28, 0.06), Vector3(0, 0, -0.20), oak_d)    # back

	# shelves: one missing, its contents on the floor of the cabinet
	for i in range(4):
		var sy := -0.40 + float(i) * 0.30
		if i == 2:
			continue
		for k in range(4):
			_cab_part(cab, Vector3(0.20, 0.04, 0.36),
				Vector3(-0.33 + float(k) * 0.22, sy, 0), oak_d)
	# fallen shelf and crockery
	_cab_part(cab, Vector3(0.62, 0.05, 0.34), Vector3(0.10, -0.40, 0.04), oak_d)
	for k in range(3):
		_cab_part(cab, Vector3(0.10, 0.10, 0.10),
			Vector3(-0.20 + float(k) * 0.18, -0.33, 0.02), "cfc6b4")

	# the left door, shut: a frame of 12.5 cm sticks around a dark pane
	_cab_part(cab, Vector3(0.42, 1.10, 0.03), Vector3(-0.24, 0.02, 0.21), glass)
	for seg in [[0.42, 0.055, -0.24, 0.57], [0.42, 0.055, -0.24, -0.53], [0.055, 1.10, -0.45, 0.02],
			[0.055, 1.10, -0.03, 0.02]]:
		_cab_part(cab, Vector3(seg[0], seg[1] if seg[0] > 0.2 else 0.055, 0.05),
			Vector3(seg[2], seg[3], 0.22), oak)

	# the right door, off its top hinge and hanging open
	var hinge := Node3D.new()
	hinge.position = Vector3(0.44, 0.02, 0.21)
	hinge.rotation_degrees = Vector3(0, -58.0, 0)
	cab.add_child(hinge)
	_cab_part(hinge, Vector3(0.42, 1.10, 0.03), Vector3(-0.21, 0, 0), glass)
	for seg in [[0.42, 0.055, -0.21, 0.55], [0.42, 0.055, -0.21, -0.53], [0.055, 1.10, -0.42, 0],
			[0.055, 1.10, 0.0, 0]]:
		_cab_part(hinge, Vector3(seg[0], 0.055 if seg[0] > 0.2 else 0.055, 0.05),
			Vector3(seg[2], seg[3], 0.01), oak)

	# the drawer under the shelves, pulled out a little
	_cab_part(cab, Vector3(0.90, 0.22, 0.05), Vector3(0, -0.50, 0.24), oak)
	_cab_part(cab, Vector3(0.30, 0.02, 0.02), Vector3(0, -0.50, 0.27), "6b6a62")

	# the two poles that used to stand either side of the beam are gone: they read as
	# fence posts in a street that has no fence

# ── player ───────────────────────────────────────────────────────────────────
func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 0.9, -5.0)

	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.44
	cap.height = 1.7
	shape.shape = cap
	player.add_child(shape)

	sprite = Sprite3D.new()
	sprite.texture = load("res://assets/player.png")
	sprite.pixel_size = 0.028
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.hframes = 8          # eight headings
	sprite.vframes = 23         # walk 0-8, run 9-16, jump 17-21, idle 22
	sprite.frame = 12 + 1       # heading 4 (away from camera), middle frame
	sprite.position = Vector3(0, 0.15, 0)
	player.add_child(sprite)

	add_child(player)

# ── relic ────────────────────────────────────────────────────────────────────
## Six things worth carrying out of this street. Placed at random each run, so no pilot
## learns where they are; the meshes are deliberately crude so they read at a glance.
func _spawn_loot() -> void:
	var r := RandomNumberGenerator.new()
	r.randomize()
	var kinds := [
		["stick", "Wooden stick", "7a5c3a", Vector3(0.05, 0.05, 0.66)],
		["scrap", "Metal scrap", "6e757a", Vector3(0.30, 0.02, 0.22)],
		["water", "Bottled water", "9fb6c2", Vector3(0.07, 0.24, 0.07)],
		["water", "Bottled water", "9fb6c2", Vector3(0.07, 0.24, 0.07)],
		["can", "Canned food", "b9a06a", Vector3(0.09, 0.12, 0.09)],
		["can", "Canned food", "b9a06a", Vector3(0.09, 0.12, 0.09)],
	]
	var taken: Array[Vector2] = []
	for k in kinds:
		var spot := Vector2.ZERO
		for attempt in range(40):
			spot = Vector2(r.randf_range(-4.2, 4.2), r.randf_range(-30.0, -4.0))
			var clear := true
			for t in taken:
				if spot.distance_to(t) < 1.6:
					clear = false
					break
			if clear:
				break
		taken.append(spot)
		var node := Node3D.new()
		node.position = Vector3(spot.x, 0.14, spot.y)
		node.rotation_degrees = Vector3(0, r.randf_range(0, 360), r.randf_range(-6, 6))
		node.set_meta("item_id", k[0])
		node.set_meta("item_name", k[1])
		add_child(node)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = k[3]
		mi.mesh = bm
		mi.material_override = _mat(k[2], 0.9)
		node.add_child(mi)
		loot_nodes.append(node)

func _cab_part(parent: Node3D, size: Vector3, pos: Vector3, col: String) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(col, 0.92)
	mi.position = pos
	parent.add_child(mi)

func _build_relic() -> void:
	# On the cabinet, not in it. The prop is 1.6 m tall and the locket used to hang at
	# 1.05 — half a metre inside the wood, which is why it looked missing.
	#
	# Two crossed quads rather than a billboard sprite: a billboard always faces the
	# camera, so a spinning locket renders as a locket that never turns.
	relic = Node3D.new()
	relic.position = Vector3(4.72, 0.86, -24.34)
	relic.name = "Relic"
	add_child(relic)

	for yaw in [0.0, 90.0]:
		var face := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(0.36, 0.36)
		pm.orientation = PlaneMesh.FACE_Z
		face.mesh = pm
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/relic.png")
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.4
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		face.material_override = m
		face.rotation_degrees = Vector3(0, yaw, 0)
		relic.add_child(face)

	relic_light = OmniLight3D.new()
	relic_light.light_color = Color("ffcf8a")
	relic_light.light_energy = 0.0
	relic_light.omni_range = 4.5
	relic_light.position = Vector3(4.72, 0.90, -24.34)
	add_child(relic_light)

# ── door ─────────────────────────────────────────────────────────────────────
func _build_stats() -> void:
	stats = Stats.new()
	stats.name = "Stats"
	add_child(stats)
	stats.died.connect(_on_died)
	stats.stamina_drained.connect(func(): events.log_event("stamina_drained", {}))
	stats.stat_zero.connect(func(which): events.log_event("stat_zero", {"stat": which}))

## The four things F can use. They are gameplay objects, so they live in the game script
## rather than the dresser: the position here is the position the reach test uses.
func _build_survival() -> void:
	# a burning drum at the checkpoint — the place you rest
	var fire := Node3D.new()
	fire.position = Vector3(3.9, 0, -6.4)
	fire.name = "Fire"
	add_child(fire)
	solid_box(Vector3(0.78, 0.62, 0.78), Vector3(0, 0.31, 0), "2b2724", false, 0.9, fire)
	solid_box(Vector3(0.66, 0.05, 0.66), Vector3(0, 0.66, 0), "17140f", false, 1.0, fire)
	var coals := solid_box(Vector3(0.46, 0.05, 0.46), Vector3(0, 0.64, 0), "ff7a2a", false, 1.0, fire)
	coals.material_override = _glow_mat("ff7a2a", 1.6)
	var flame := OmniLight3D.new()
	flame.light_color = Color("ff9a4a")
	flame.light_energy = 1.15
	flame.omni_range = 7.0
	flame.position = Vector3(0, 1.0, 0)
	fire.add_child(flame)
	_use.append({"kind": "fire", "pos": Vector3(3.9, 0, -6.4), "range": USE_RANGE + 0.8,
		"node": fire})

	# water by the shutters
	var water := solid_box(Vector3(0.16, 0.34, 0.16), Vector3(-3.05, 0.17, -8.6), "7fb4c4", false, 0.55)
	_use.append({"kind": "water", "pos": Vector3(-3.05, 0, -8.6), "range": USE_RANGE, "node": water})

	# something to eat, in its paper
	var food := solid_box(Vector3(0.26, 0.14, 0.2), Vector3(2.35, 0.07, -12.55), "d8c9a0", false, 0.9)
	solid_box(Vector3(0.3, 0.02, 0.24), Vector3(2.35, 0.015, -12.55), "6f6350", false, 1.0)
	_use.append({"kind": "food", "pos": Vector3(2.35, 0, -12.55), "range": USE_RANGE, "node": food})

	# the raincoat on its hook
	var hook := solid_box(Vector3(0.06, 0.1, 0.06), Vector3(-5.34, 1.86, -7.2), "6b6250", false, 0.9)
	var coat := solid_box(Vector3(0.16, 0.86, 0.52), Vector3(-5.28, 1.36, -7.2), "3d4a3a", false, 0.95)
	_use.append({"kind": "coat", "pos": Vector3(-5.2, 0, -7.2), "range": USE_RANGE, "node": coat})

func _build_audio() -> void:
	audio = Audio.new()
	add_child(audio)

## The page's query string, or "" outside the web build. One place, because two features
## now read it (the pixel pass and the MSAA switch) and a second `eval` of the same value
## is one more JS/Wasm crossing at boot.
func _web_query() -> String:
	if not OS.has_feature("web"):
		return ""
	if _query == "":
		_query = str(JavaScriptBridge.eval("window.location.search", true))
	return _query

func _build_guidance() -> void:
	guidance = Guidance.new()
	add_child(guidance)
	var stamp := Label.new()
	stamp.text = BUILD_STAMP
	stamp.add_theme_font_size_override("font_size", 11)
	stamp.add_theme_color_override("font_color", Color(0.75, 0.82, 0.78, 0.45))
	stamp.position = Vector2(14, 700)
	guidance.add_child(stamp)
	guidance.show_controls(22.0)
	guidance.set_objective("search")

func _build_events() -> void:
	events = Events.new()
	events.log_event("session_start", {"sessionId": events.session_id})
	if memory:
		memory.closed.connect(_on_memory_closed)

func _on_memory_closed() -> void:
	events.log_event("memory_closed", {"at": snappedf(memory.elapsed(), 0.1), "revealed": memory.max_line()})

## Using an item is always a click in the bag. Consumables are spent; the raincoat toggles
## between worn and carried, and only a worn coat turns rain aside.
func _on_item_used(id: String) -> void:
	match id:
		"water":
			if stats and inventory.remove("water"):
				stats.drink(30.0)
				events.log_event("drank", {"thirst": snappedf(stats.thirst, 0.01), "from": "bag"})
		"food":
			if stats and inventory.remove("food"):
				stats.eat(25.0)
				events.log_event("ate", {"health": snappedf(stats.health, 0.01), "from": "bag"})
		"raincoat":
			var on: bool = not bool(inventory.is_active("raincoat"))
			inventory.set_active("raincoat", on)
			raincoat = on
			events.log_event("raincoat_on" if on else "raincoat_off", {})
	_after_item_used()

func _after_item_used() -> void:
	if bag_screen:
		bag_screen.refresh()
	_publish_state(true)

func _build_inventory() -> void:
	inventory = Inventory.new()
	bag_screen = BagScreen.new()
	bag_screen.setup(inventory)
	bag_screen.item_used.connect(_on_item_used)
	add_child(bag_screen)

func _build_memory() -> void:
	memory = MemoryOverlay.new()
	add_child(memory)

func _build_door() -> void:
	# A pair of leaves that part in the middle, like a tenement entrance. It was one
	# slab hinged on its left edge, which swings like a garage and hides the opening
	# behind the wall on the far side.
	door = Node3D.new()
	door.position = Vector3(0, 0, Z_DOOR - 0.02)
	door.name = "Door"
	add_child(door)

	var half := 1.30
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.name = "Leaf%s" % ("L" if side < 0.0 else "R")
		pivot.position = Vector3(side * half, 0, 0)
		door.add_child(pivot)

		var leaf := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(half, 2.75, 0.14)
		leaf.mesh = bm
		leaf.material_override = _mat("5c5850", 0.92)
		leaf.position = Vector3(-side * half * 0.5, 1.375, 0)
		pivot.add_child(leaf)

		Dress.new().dress_door(pivot, half, -side)

	# permanent masonry either side of the opening and above it
	_collider(Vector3(4.20, 9.00, 0.60), Vector3(-3.40, 4.50, Z_DOOR - 0.30))
	_collider(Vector3(4.20, 9.00, 0.60), Vector3(3.40, 4.50, Z_DOOR - 0.30))
	_collider(Vector3(2.60, 6.25, 0.60), Vector3(0, 5.875, Z_DOOR - 0.30))

	door_shape = _collider_at(Vector3(2.60, 2.75, 0.30), Vector3(0, 1.375, Z_DOOR))

func _collider_at(size: Vector3, pos: Vector3) -> CollisionShape3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = pos
	body.name = "DoorCollider"
	add_child(body)
	return shape

# ── camera ───────────────────────────────────────────────────────────────────
func _build_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 54.0
	# Depth range matched to the level, not the engine default 0.05-4000.
	#
	# The alley is 35 m long and 8 m tall. Leaving `far` at 4000 spends almost all of the
	# depth buffer's precision on distances nothing occupies, which is exactly how thin
	# proud geometry — signage 11 cm off a wall, a 12 cm trim course — starts to fight for
	# the same depth and flash as the camera moves.
	camera.near = 0.10
	camera.far = 80.0
	camera.position = Vector3(0, 3.2, 1.6)
	camera.rotation_degrees = Vector3(-7, 0, 0)
	camera.current = true
	add_child(camera)

# ─────────────────────────────────────────────────────────────────────────────
func _physics_process(delta: float) -> void:
	# The page owns the clock for the length of one `__neoAdvance` call, and can hold it
	# between calls. While either is true the engine must not tick on top of it, or the same
	# game second is simulated twice.
	if _clock_manual or _clock_hold > 0:
		return
	_tick_once(delta)

## One step of the game, at whatever delta the caller hands it.
##
## Split out of `_physics_process` when the clock bridge landed, not before: `__neoAdvance`
## has to run *this* code at a fixed 1/60, and a second copy of it would have been a second
## game that slowly drifts from the first one — the exact failure mode the bridge exists to
## remove.
func _tick_once(delta: float) -> void:
	_drain_actions()

	# `t` advances before the ending is handled: a clock that stops is indistinguishable
	# from a snapshot that stopped, and the suite reads the difference.
	_t += delta
	if ended:
		_publish_state()
		return
	if guidance:
		guidance.tick(delta)
	if memory:
		memory.tick(delta)
		overlay_open = memory.is_open

	# each newly revealed line, so the write-up can see how far they got
	if memory and memory.is_open:
		var ln: int = memory.line_index()
		if ln != _line_seen:
			_line_seen = ln
			events.log_event("memory_line", {"line": ln + 1})

	frozen = overlay_open or (bag_screen != null and bag_screen.is_open)

	var input := Vector2.ZERO
	# The page may drive the keys instead of a keyboard: `window.__neoKeys = "wd"`.
	#
	# This is the deterministic hook the Three.js build had and the Godot port lost, and
	# without it every walk in the suite is a bet on frame rate. Under software WebGL this
	# machine reads 870 ms per round trip with the clock at 0.33x, so a key press and its
	# release move the capsule about 2.3 m — and a 2.6 m doorway cannot be hit with a 2.3 m
	# step. Driving the input vector from the page removes the release lag entirely: the
	# key goes up on the next physics tick, not a second and a half later.
	#
	# The physical keyboard is still read, and still wins nothing: both are ORed. Nothing
	# in the game reads this — only the state bridge sets it.
	var kb := _keys
	# The walk stops itself at the requested z — and the stop has to be written back to
	# `_keys`, not to this frame's copy of it.
	#
	# `kb` is a local copy, so stripping "w" from it stopped her for exactly one frame and
	# then the page's held key was read again with the stop already forgotten: every leg
	# coasted until the harness released the key, which is one round trip later and ~2 m
	# further. Measured: asked for z -8.6, arrived -10.79. The same fault made the x leg
	# land against the west wall instead of at the bottle.
	if _stop_z != INF and player != null and player.position.z <= _stop_z:
		_key_drop("w")
		kb = _keys
		_stop_z = INF
	# and at the requested x — eastward when the target is east, westward when it is west
	if _stop_x != INF and player != null:
		if _stop_dir > 0.0 and player.position.x >= _stop_x:
			_key_drop("d")
			kb = _keys
			_stop_x = INF
			_stop_dir = 0
		elif _stop_dir < 0.0 and player.position.x <= _stop_x:
			_key_drop("a")
			kb = _keys
			_stop_x = INF
			_stop_dir = 0
	if _key_held("w") or Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		input.y -= 1.0
	if _key_held("s") or Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		input.y += 1.0
	if _key_held("a") or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		input.x -= 1.0
	if _key_held("d") or Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		input.x += 1.0
	var wants_move := input != Vector2.ZERO
	input = input.normalized()
	if frozen:
		input = Vector2.ZERO

	# Shift runs. Ten percent, as asked: a brisk walk,
	# not a different move set, so the vault timings and the level's pacing still hold.
	var sprint := _key_held(SPRINT_KEYS) or Input.is_physical_key_pressed(KEY_SHIFT)
	if resting and wants_move:
		resting = false          # moving gets you up off the drum
	if resting:
		input = Vector2.ZERO
	running = sprint and input != Vector2.ZERO

	# eight headings, same arithmetic as the web build
	if input != Vector2.ZERO:
		var ang := atan2(input.x, -input.y)
		heading = int(round(fposmod(ang, TAU) / (TAU / 8.0))) % 8

	# vault the broken wall — a timed arc, not a teleport.
	#
	# The spike set z = BARRIER_Z - 1.9 on every frame SPACE was held, which reads as
	# a jump cut: south of the wall in one frame, north of it in the next, with no rise
	# and no landing. The arc is what sells a body going over something, so position is
	# driven by a parabola for half a second and normal movement is suspended while it
	# runs.
	if vaulting:
		vault_p = min(vault_p + delta / VAULT_TIME, 1.0)
		var vp := vault_p
		var vpos := vault_from.lerp(vault_to, vp)
		vpos.y = lerpf(vault_from.y, vault_to.y, vp) + sin(vp * PI) * VAULT_LIFT
		player.position = vpos
		player.velocity = Vector3.ZERO
		if vault_p >= 1.0:
			vaulting = false
			player.position = vault_to
	else:
		var spd: float = SPEED * (RUN_MULT if running else 1.0)
		player.velocity.x = input.x * spd
		player.velocity.z = input.y * spd
		player.velocity.y -= 9.8 * delta
		player.move_and_slide()

	# ── survival ─────────────────────────────────────────────────────────────
	# One update per physics tick, from the same three facts the game already has: is she
	# running, is she under a hole in the roof, is she sitting at the fire.
	if stats and not stats.dead:
		exposed_now = _rain_exposed()
		stats.update(delta, {"running": running and not frozen, "exposed": exposed_now,
			"raincoat": raincoat, "resting": resting})
		if guidance:
			var sd: Dictionary = stats.as_dict()
			sd["exposed"] = exposed_now
			sd["raincoat"] = raincoat
			guidance.set_stats(sd)
		# the checkpoint is the far side of the beam: you do not have to win it again
		if player.position.z < BARRIER_Z and _checkpoint.z > BARRIER_Z:
			_checkpoint = Vector3(player.position.x, 0.9, BARRIER_Z - 1.6)

	# The sprite's column is the direction she faces, out of eight; the row selects the
	# animation and its frame. Three drawn cycles share one sheet, stacked:
	#
	#	walk   rows 0-8     run   rows 9-16     jump   rows 17-21     idle   row 22
	#
	# Built by scripts/build_player_anim.py from the three dedicated sheets, so nothing here
	# is synthesised: the walk is drawn walking, the run is drawn running, the jump is drawn
	# leaving the ground.
	if sprite:
		var moving := input != Vector2.ZERO
		# heading -> sheet column, identity because the builder writes columns in heading
		# order (N NE E SE S SW W NW).
		var col: int = heading
		var row := IDLE_ROW
		var lift := 0.0

		var airborne: bool = player != null and not player.is_on_floor()
		if vaulting or airborne:
			# One arc, five drawings: rise through the first, fall through the last. Vault
			# progress is already 0..1; a plain jump is read off the vertical speed.
			var t: float = vault_p if vaulting \
				else clampf(0.5 - player.velocity.y / (2.0 * JUMP_SPEED), 0.0, 0.999)
			row = JUMP_ROW0 + int(t * float(JUMP_FRAMES))
		elif moving:
			var spd: float = SPEED * (RUN_MULT if running else 1.0)
			_stride += spd * delta
			var cycle: float = RUN_CYCLE if running else WALK_CYCLE
			var phase: float = fmod(_stride / cycle, 1.0)
			if running:
				row = RUN_ROW0 + int(phase * float(RUN_FRAMES)) % RUN_FRAMES
				lift = sin(phase * TAU) * RUN_LIFT
			else:
				row = WALK_ROW0 + int(phase * float(WALK_FRAMES)) % WALK_FRAMES
				lift = sin(phase * TAU) * WALK_LIFT
		else:
			_stride = 0.0
			# standing still is a pose, not a frozen walk frame: breathing only
			lift = sin(_t * 1.6) * 0.008

		# Godot numbers a sheet ROW-major: frame = row * hframes + col. Writing col * rows +
		# row indexes a different cell entirely — that mistake once made the player render as
		# nothing at all.
		sprite.frame = row * 8 + col
		sprite.position.y = 0.15 + lift

	# camera trails behind, slightly above
	if camera and player:
		var target := Vector3(player.position.x * 0.55, 3.2, player.position.z + 7.6)
		# Stay inside the lane. The trailing offset is 7.6 m, and the level starts at z +2,
		# so at the spawn the camera sat 0.6 m *behind* the south wall — looking at the back
		# of it, or out of the world. Five of eight walking directions captured as a wall.
		target.z = minf(target.z, Z_SOUTH - 1.2)
		target.x = clampf(target.x, -STREET_HALF + 0.9, STREET_HALF - 0.9)
		camera.position = camera.position.lerp(target, 0.12)

	# relic bob and spin, then take it
	if relic and not relic_taken:
		relic.rotation.y += delta * 1.15
		relic.position.y = 0.86 + sin(_t * 1.9) * 0.05

	# the door opens once the locket is carried
	# A band across the alley, not a sphere in the middle of it. The pickup sends the
	# player along the east wall, and a radius centred on x=0 left them outside it —
	# standing at a shut door with the locket in the bag.
	var at_door: bool = player.position.z > Z_DOOR - 1.0 \
		and player.position.z < Z_DOOR + 3.5

	if not door_open and not _shut_logged and not inventory.has("locket") and at_door:
		_shut_logged = true
		events.log_event("door_tried_shut", {"x": snappedf(player.position.x, 0.01), "z": snappedf(player.position.z, 0.01)})

	if not door_open and inventory.has("locket") and at_door:
		door_open = true
		events.log_event("door_opened", {"bag": inventory.state()})
		if guidance:
			guidance.set_objective("leave")
		if door_shape:
			door_shape.disabled = true
		_tween_door()

	if door_open and player.position.z < Z_DOOR - 1.4 and not ended:
		ended = true
		events.log_event("ended", {"at": snappedf(_t, 0.1), "bag": inventory.state()})

	_publish_state()

## A restart is a reset with one exception: the locket.
##
## If she has already taken it, the run starts again and the find does not. Sending her
## back for an item she is carrying would be busywork, and replaying the memory would
## spend the one scene the prototype exists to show. If she has not taken it, the run
## is clean — relic back on the cabinet, bag empty — because that is a genuine retry.
## Death stops the world where it is and offers the two honest options: the checkpoint you
## reached, or the beginning. Nothing is auto-restarted — a player who dies under a hole in
## the roof should see why before choosing.
func _on_died() -> void:
	frozen = true
	running = false
	resting = false
	events.log_event("death", {"x": snappedf(player.position.x, 0.01),
		"z": snappedf(player.position.z, 0.01), "rain": exposed_now})
	if guidance:
		guidance.show_death("YOU DID NOT MAKE IT")
	_publish_state(true)

func _revive_at(pos: Vector3) -> void:
	_restart()
	player.position = pos
	player.velocity = Vector3.ZERO
	if camera:
		camera.position = Vector3(pos.x * 0.55, 3.2, pos.z + 7.6)
	stats.reset()
	frozen = false
	resting = false
	running = false
	if guidance:
		guidance.hide_death()
		guidance.set_stats(stats.as_dict())
	events.log_event("revive", {"x": snappedf(pos.x, 0.01), "z": snappedf(pos.z, 0.01)})
	_publish_state(true)

func _restart() -> void:
	if stats:
		stats.reset()
	ended = false
	door_open = false
	vaulting = false
	if _door_tween and _door_tween.is_valid():
		_door_tween.kill()
	if door:
		for side in [-1.0, 1.0]:
			var leaf: Node3D = door.get_node("Leaf%s" % ("L" if side < 0.0 else "R"))
			leaf.rotation = Vector3.ZERO
	if door_shape:
		door_shape.disabled = false

	player.position = Vector3(0, 0.9, -5.0)
	player.velocity = Vector3.ZERO
	if camera:
		camera.position = Vector3(0, 3.2, 2.6)
	_shut_logged = false
	_line_seen = -1

	if relic_taken:
		relic.visible = false
		relic_light.light_energy = 0.0
		if guidance:
			guidance.set_objective("leave")
	else:
		inventory.clear()
		relic.visible = true
		relic_light.light_energy = 0.0
		if guidance:
			guidance.set_objective("search")

	events.log_event("restart", {"at": snappedf(_t, 0.1)})

## Every edge-triggered action is handled here, as an event.
##
## None of these are polled in _physics_process any more, and that is the whole point.
## A poll only sees a key if it happens to be down on a physics frame, so a short press
## can fall entirely between two frames and vanish. That is what happened in the suite:
## in one run of five the vault never fired, the player stayed at the wall, and the test
## reported "the memory never opened" for a fault two systems away. Software WebGL made
## the frames slow enough to expose it.
##
## v0.1's main.js carries the same note: fire the vault on the event, not by polling in
## the frame loop.
func _input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return

	# the log export works anywhere, including over the ending
	if key.keycode == KEY_E and key.ctrl_pressed and events:
		events.download()
		return

	# while dead the world is frozen and only two keys do anything
	if stats and stats.dead:
		if key.keycode == KEY_R:
			_revive_at(_checkpoint)
		elif key.keycode == KEY_N:
			_revive_at(Vector3(0, 0.9, -5.0))
		return

	# overlays own their keys: the memory closes on any key, the bag on I or Esc
	if frozen or ended:
		return

	match key.keycode:
		KEY_SPACE:
			_space_action()
		KEY_I:
			if bag_screen:
				if bag_screen.is_open:
					bag_screen.close()
				else:
					bag_screen.open()
		KEY_M:
			if audio:
				audio.toggle()
		KEY_R:
			_restart()
		KEY_F:
			_try_take()

## Taking the locket is an event for the same reason the vault is. It used to be polled
## alongside movement, which means a press that fell between two frames was silently
## dropped — and at software-renderer frame rates that is most short presses. The player
## then stands next to the relic pressing F and nothing happens, which is the worst kind
## of prototype bug: the game looks broken and the input was fine.
## Nearest piece within reach. Returns false if there was nothing, so F falls through
## to the locket.
func _try_loot() -> bool:
	if player == null:
		return false
	var best: Node3D = null
	var best_d := 2.0
	for n in loot_nodes:
		if not is_instance_valid(n):
			continue
		var d := Vector2(player.position.x - n.position.x,
			player.position.z - n.position.z).length()
		if d < best_d:
			best_d = d
			best = n
	if best == null:
		return false
	inventory.add({"id": best.get_meta("item_id"), "name": best.get_meta("item_name")})
	events.log_event("loot_taken", {"item": best.get_meta("item_id"),
		"x": snappedf(best.position.x, 0.01), "z": snappedf(best.position.z, 0.01)})
	loot_nodes.erase(best)
	best.queue_free()
	loot_taken += 1
	return true

## The keys the page is holding, as a string: `__neoKeysSet("wd")` from JS. Empty until then.
##
## A callback, not a poll. The first version of this read `window.__neoKeys` with
## `JavaScriptBridge.eval` on every physics tick, which crosses the JS/Wasm boundary
## sixty times a second; on the CI runner that alone turned a 21-second boot into a
## 1.6-minute one and pushed the whole suite past its timeouts. The page now pushes the
## key string once per change and the tick reads a String member.
var _keys := ""
var _keys_cb: JavaScriptObject

func _install_key_bridge() -> void:
	if not OS.has_feature("web"):
		return
	_keys_cb = JavaScriptBridge.create_callback(_on_keys_pushed)
	JavaScriptBridge.get_interface("window").__neoKeysSet = _keys_cb

## The held keys arrive as a delimited list: "w", "w,shift", "w,a,shift".
##
## They used to be matched with `.contains()`, which is a substring test — and "wshift"
## contains an "s", so holding w and Shift also pressed south. The two cancelled, the body
## did not move at all, and the sprint read as "does nothing" rather than "walks twice".
## Token matching is the only safe form once a key name is longer than one letter.
func _key_held(k: String) -> bool:
	if _keys == "":
		return false
	for part in _keys.split(",", false):
		if part == k:
			return true
	return false

func _key_drop(k: String) -> void:
	var kept := PackedStringArray()
	for part in _keys.split(",", false):
		if part != k:
			kept.append(part)
	_keys = ",".join(kept)

func _on_keys_pushed(args: Array) -> void:
	_keys = str(args[0]) if args.size() > 0 else ""

## Named actions for the test harness: `__neoAction("space")` from the page.
##
## These call the same functions the keyboard calls — `_space_action`, `_try_take`, the
## bag toggle, `memory.close()` — but they are queued and drained inside `_physics_process`
## instead of being pushed through the input queue.
##
## Both earlier attempts failed on the CI runner only. A DOM keydown reached the canvas
## reliably for held keys and unreliably for discrete ones (I, M, Space), and
## `Input.parse_input_event` from a JavaScriptBridge callback was better but still
## intermittent — the vault failed six times in a row in #23 while the same press worked
## here. Queuing the action and running it in the frame is the same code path minus the two
## unreliable ones, and it is what the Three.js build did: tests called `take()` and
## `step()`, not the keyboard.
var _pending_actions: Array[String] = []
var _acts_seen := 0
var _action_cb: JavaScriptObject

func _install_action_bridge() -> void:
	if not OS.has_feature("web"):
		return
	_action_cb = JavaScriptBridge.create_callback(_on_action_pushed)
	JavaScriptBridge.get_interface("window").__neoAction = _action_cb

## Where northward walking should stop, in world z. Set from the page so a walk ends in the
## frame it arrives instead of whenever the release finishes its round trip.
##
## This is the second half of the same problem `__neoKeysSet` fixed for the press: the key
## now goes down on the next tick, but *coming up* still costs one CDP round trip, and on
## the runner that was 2-5 metres of overshoot — far enough past the locket's row (a 2 m
## reach) that the player ended pressed against the far wall and the pickup could never
## happen (godot #27: three tests failed at "could not reach the locket", always at x 5.06).
var _stop_z := INF
## The x stop exists for the same reason as the z stop, and its absence cost a test file:
## releasing a key from the page is one round trip, which at 870 ms and 4.4 m/s is four
## metres of coast past the target. A stop the build enforces lands in the frame.
var _stop_x := INF
var _stop_dir := 0
var _stop_cb: JavaScriptObject
var _stop_x_cb: JavaScriptObject

func _install_stop_bridge() -> void:
	if not OS.has_feature("web"):
		return
	_stop_cb = JavaScriptBridge.create_callback(_on_stop_pushed)
	JavaScriptBridge.get_interface("window").__neoStopAt = _stop_cb
	_stop_x_cb = JavaScriptBridge.create_callback(_on_stop_x_pushed)
	JavaScriptBridge.get_interface("window").__neoStopXAt = _stop_x_cb

func _on_stop_pushed(args: Array) -> void:
	if args.is_empty() or args[0] == null:
		_stop_z = INF
		return
	_stop_z = float(args[0])

func _on_stop_x_pushed(args: Array) -> void:
	if args.is_empty() or args[0] == null:
		_stop_x = INF
		_stop_dir = 0
		return
	_stop_x = float(args[0])
	_stop_dir = signf(_stop_x - player.position.x) if player else 0

## The clock, from the page: `__neoAdvance(ms)` steps game time in fixed increments.
##
## Every wait in the suite used to be a bet on the runner's frame rate, because the only
## thing moving `_t` forward was a rendered frame. Under software WebGL the same pool has
## measured 0.29x on one runner and 0.04x on the next, so the same 35-second loop cost two
## minutes there and twenty-five on the other — and the suite paid for both out of one
## monthly Actions allowance (3,084 minutes in thirteen days, ~95% of it this job's single
## `npx playwright test` step). Sizing the waits off the slowest observed machine did not
## help: it made the slow machine slow in proportion, which is the same bill.
##
## So the page can own the clock. `__neoAdvance(250)` runs 250 ms of game time through the
## same `_tick_once()` the engine calls, at a fixed 1/60, and publishes when it is done. A
## full loop costs about a second on any machine, and the same second on the runner as here
## — which is what makes it a test rather than a measurement of the pool.
##
## Real time resumes the instant the callback returns. Audio fades and the boot measurement
## are wall-clock facts and have to keep behaving like wall-clock facts.
##
## `__neoHold(delta)` is the other half: it stops the engine ticking the game at all until it
## is released, so nothing moves between two round trips of a walk. The suite needs both.
## `__neoAdvance` gives it game time on demand; hold takes game time away when it is doing
## something that measures position. Without hold, a 22-minute suite running beside it on the
## same machine moved the player past a build-enforced stop, because the game kept running
## while the harness was a round trip away — and a walk that ends 1 m long puts the capsule
## inside the door jamb, where pushing 'w' and 'a' wedges instead of slides.
##
## Callbacks on `window` are held in a member: a JavaScriptObject whose only reference is
## local gets collected and the hook goes dead mid-run.
const CLOCK_STEP_MAX := 1_800      # one call steps at most 30 s of game time
var _clock_manual := false
var _clock_hold := 0
var _clock_cb: JavaScriptObject
var _hold_cb: JavaScriptObject

func _install_clock_bridge() -> void:
	if not OS.has_feature("web"):
		return
	_clock_cb = JavaScriptBridge.create_callback(_on_advance)
	JavaScriptBridge.get_interface("window").__neoAdvance = _clock_cb
	_hold_cb = JavaScriptBridge.create_callback(_on_hold)
	JavaScriptBridge.get_interface("window").__neoHold = _hold_cb

## Counted, not a boolean: helpers call each other (walkToXZ drives a leg with driveUntil),
## and a boolean would be released by the inner one while the outer one is still mid-walk.
func _on_hold(args: Array) -> void:
	var d := int(args[0]) if args.size() > 0 else 1
	_clock_hold = maxi(_clock_hold + d, 0)

func _on_advance(args: Array) -> float:
	var ms := float(args[0]) if args.size() > 0 else 0.0
	if ms <= 0.0:
		# the harness probes for the hook with 0 before it trusts it
		return _t
	var step := 1.0 / float(Engine.physics_ticks_per_second)
	var steps := mini(int(round((ms / 1000.0) / step)), CLOCK_STEP_MAX)
	_clock_manual = true
	for i in steps:
		_tick_once(step)
	_clock_manual = false
	# `force`: the page reads `window.__neo` as soon as this returns, so the sample it looks
	# at has to be the one it just asked for, not the one from four ticks ago.
	_publish_state(true)
	return _t


func _on_action_pushed(args: Array) -> void:
	_acts_seen += 1
	if args.size() > 0:
		_pending_actions.append(str(args[0]))

func _drain_actions() -> void:
	if _pending_actions.is_empty():
		return
	var acts := _pending_actions.duplicate()
	_pending_actions.clear()
	for a in acts:
		_do_action(a)
	# Publish at once, not on the fourth tick.
	#
	# The bridge publishes every 4 physics ticks, and at the runner's frame rate that is
	# seconds apart — so a test waiting 5 s for `bagOpen` after an action was waiting for
	# one sample and sometimes lost the race (#25: "opens empty" and the audio pause both
	# failed there while passing here, where a publish lands in milliseconds). An action
	# the page requested should be observable on the next read, so it is flushed here.
	_publish_state(true)

func _do_action(name: String) -> void:
	match name.to_lower():
		"space":
			_space_action()
		"i":
			if bag_screen:
				if bag_screen.is_open:
					bag_screen.close()
				else:
					bag_screen.open()
		"m":
			if audio:
				audio.toggle()
		"r":
			# dead: R means the checkpoint, exactly as the overlay says. Alive, R is a
			# plain restart. The action bridge does not go through _input, so both roads
			# have to agree about what R does.
			if stats and stats.dead:
				_revive_at(_checkpoint)
			else:
				_restart()
		"n":
			if stats and stats.dead:
				_revive_at(Vector3(0, 0.9, -5.0))
		"f":
			if not _try_take():
				_try_use()
		"hurt":
			# Test seam, like __neoAction itself: the rain needs half a minute of game time
			# per percent, and a suite that waited for death honestly would take an hour.
			# Nothing in the game calls this.
			if stats:
				stats.damage(20.0)
		"e", "escape", "esc":
			if memory and memory.is_open:
				memory.close()
			elif bag_screen and bag_screen.is_open:
				bag_screen.close()

## The locket's reach, flat on the floor plane. One definition used by the pickup and by
## the state bridge, so "close enough to press F" cannot mean two different things in the
## game and in the test that presses it.
func _relic_distance() -> float:
	if relic == null or player == null:
		return INF
	return Vector2(player.position.x - relic.position.x,
		player.position.z - relic.position.z).length()

func _try_take() -> bool:
	if relic_taken or relic == null or player == null:
		return false
	if _relic_distance() >= PICKUP_RANGE:
		return false
	relic_taken = true
	inventory.add(Inventory.LOCKET)
	events.log_event("relic_taken", {"x": snappedf(player.position.x, 0.01), "z": snappedf(player.position.z, 0.01)})
	relic.visible = false
	relic_light.light_energy = 0.0
	if memory:
		memory.open()
		events.log_event("memory_open")
		_line_seen = -1
		if guidance:
			guidance.hide_controls()
			guidance.set_objective("remember")
	return true

## Acid rain falls on the alley, but the body only meets it through a broken roof. The six
## failures in voxel.gd are the exposure zone — which makes the roof a mechanic and not only
## a look, and gives the raincoat somewhere to matter.
func _rain_exposed() -> bool:
	if player == null or weather != "acid_rain":
		return false
	var x: float = player.position.x
	var z: float = player.position.z
	for h in VOX.HOLES:
		if x > float(h["x0"]) - 0.2 and x < float(h["x1"]) + 0.2 \
				and absf(z - float(h["z"])) < float(h["hz"]) + 0.2:
			return true
	return false

## What F would use from where she is standing, so the HUD can prompt and a test can ask.
func _nearest_use() -> String:
	if player == null:
		return ""
	var best := ""
	var best_d := 999.0
	for u in _use:
		if u.get("used", false):
			continue
		var d: float = Vector2(player.position.x - u["pos"].x, player.position.z - u["pos"].z).length()
		if d < float(u["range"]) and d < best_d:
			best = String(u["kind"])
			best_d = d
	return best

## F is contextual: the locket first, then whatever is in reach. Written as a chain of
## returns so one press cannot both take the locket and drink the water beside it.
func _try_use() -> bool:
	if player == null:
		return false
	var best: Dictionary = {}
	var best_d := 999.0
	for u in _use:
		if u.get("used", false):
			continue
		var d: float = Vector2(player.position.x - u["pos"].x, player.position.z - u["pos"].z).length()
		if d < float(u["range"]) and d < best_d:
			best = u
			best_d = d
	if best.is_empty():
		return false

	# F picks things up; the bag is where they are used. One grammar for every item, which
	# is the point of the click-to-use rule: F never consumes, clicks never pick up.
	match String(best["kind"]):
		"water":
			inventory.add(Inventory.WATER)
			best["used"] = true
			best["node"].visible = false
			events.log_event("picked_up", {"item": "water"})
		"food":
			inventory.add(Inventory.FOOD)
			best["used"] = true
			best["node"].visible = false
			events.log_event("picked_up", {"item": "food"})
		"coat":
			inventory.add(Inventory.RAINCOAT)
			best["used"] = true
			best["node"].visible = false
			events.log_event("picked_up", {"item": "raincoat"})
		"fire":
			resting = not resting
			events.log_event("rest" if resting else "rest_end",
				{"energy": snappedf(stats.energy, 0.01)})
	if guidance and best.get("kind", "") in ["water", "food", "coat"]:
		guidance.flash_hint("In the bag — press I, then click it")
	return true

## SPACE is a jump anywhere, and a vault when the beam is in reach. Before this it was
## only ever the vault, so pressing it in the open alley did nothing at all — which reads
## as a missing control rather than a deliberate one.
## The beam takes a vault from either side, so a player who has crossed can come back.
##
## The reach used to be one-way (z above BARRIER_Z only) and `_try_vault` always landed on
## the far side, which made the barrier a one-way valve: once over it the only way back was
## a restart. The band is symmetric now and the side decides the landing.
##
##   0 = out of reach, -1 = south of the beam (landing goes north), +1 = north (landing
##   goes south).
func _vault_side() -> int:
	if player == null:
		return 0
	var dz: float = player.position.z - BARRIER_Z
	if absf(dz) >= VAULT_REACH:
		return 0
	return -1 if dz > 0.0 else 1

func _space_action() -> void:
	if vaulting or player == null:
		return
	var side := _vault_side()
	if side != 0:
		_try_vault(side)
		return
	if player.is_on_floor():
		player.velocity.y = JUMP_SPEED
		if stats:
			stats.jump_cost()
		events.log_event("jump", {"x": snappedf(player.position.x, 0.01),
			"z": snappedf(player.position.z, 0.01)})

func _try_vault(side: int) -> void:
	if vaulting:
		return
	# in reach means standing at the beam, on either side of it
	var in_reach: bool = side != 0
	events.log_event("vault_attempt", {"ok": in_reach, "z": snappedf(player.position.z, 0.01),
		"side": side})
	if not in_reach:
		return
	vaulting = true
	vault_p = 0.0
	vault_from = player.position
	vault_to = Vector3(player.position.x, player.position.y, BARRIER_Z + side * VAULT_TRAVEL)
	heading = 4          # face the wall you are going over

func _tween_door() -> void:
	_door_tween = create_tween()
	# each leaf turns about its own jamb, away from the middle
	for side in [-1.0, 1.0]:
		var leaf: Node3D = door.get_node("Leaf%s" % ("L" if side < 0.0 else "R"))
		_door_tween.parallel().tween_property(leaf, "rotation:y", -side * 1.45, 0.9) \
			.set_trans(Tween.TRANS_CUBIC)

# ── JS bridge ────────────────────────────────────────────────────────────────
## ── JS bridge ────────────────────────────────────────────────────────────────
##
## One publisher, one shape, fifteen times a second. Everything a test or the pilot
## write-up needs to know about the run is in `window.__neo`; nothing else in the game
## talks to the page. Keeping it to one place is what makes the ported suite possible
## at all — the alternative is tests reaching into engine internals, which is how a
## suite becomes a second implementation of the game.
##
## Two flags sit outside the object, because they are read before it exists:
##
##   window.__neoBridge   'ok' once the bridge itself works
##   window.__neoReady    true once the first full state has been published
##
## Tests should wait on __neoReady, not on `typeof window.__neo === 'object'`: the
## object appears on the first publish, but a test that polls for it can catch a
## partially built scene that is about to finish booting.

const PUBLISH_EVERY := 4

var _announced := false

func _publish_state(force := false) -> void:
	_tick += 1
	if not OS.has_feature("web"):
		return
	# force: the page asked for this change, so it must be readable on the next call
	# rather than on the fourth tick.
	if not force and _tick % PUBLISH_EVERY != 0:
		return

	var s := {
		"v": 1,
		"build": "godot",
		"stamp": BUILD_STAMP,
		# survival, published as it is measured: the HUD draws these numbers and the
		# suite asserts them, so there is one source rather than two that can drift
		"health": snappedf(stats.health, 0.01) if stats else 0.0,
		"thirst": snappedf(stats.thirst, 0.01) if stats else 0.0,
		"stamina": snappedf(stats.stamina, 0.01) if stats else 0.0,
		"energy": snappedf(stats.energy, 0.01) if stats else 0.0,
		"dead": stats.dead if stats else false,
		"raincoat": raincoat,
		"resting": resting,
		"running": running,
		"exposed": exposed_now,
		"weather": weather,
		"raining": weather == "acid_rain",
		"usable": _nearest_use(),
		# diagnostics: where the sprite is on screen, and which cell it is showing. "She is
		# invisible" and "she is off-screen" look identical in a recording.
		"spriteFrame": sprite.frame if sprite else -1,
		"spriteVisible": sprite.visible if sprite else false,
		"camZ": snappedf(camera.position.z, 0.01) if camera else 0.0,
		"camX": snappedf(camera.position.x, 0.01) if camera else 0.0,
		"screenX": snappedf(camera.unproject_position(player.position + Vector3(0, 0.9, 0)).x, 1.0) if camera and player else -1.0,
		"screenY": snappedf(camera.unproject_position(player.position + Vector3(0, 0.9, 0)).y, 1.0) if camera and player else -1.0,
		"bagRects": bag_screen.slot_rects() if bag_screen and bag_screen.is_open else [],
		"checkpointZ": snappedf(_checkpoint.z, 0.01),
		# the drawn sprite frame, so the heading -> sheet-column table can be asserted
		"frame": sprite.frame if sprite else -1,
		"sheetCol": (sprite.frame % 8) if sprite else -1,

		# where she is
		"x": snappedf(player.position.x, 0.01),
		"y": snappedf(player.position.y, 0.01),
		"z": snappedf(player.position.z, 0.01),
		"heading": heading,
		"vaulting": vaulting,
		"airborne": not player.is_on_floor(),
		# the same test the vault uses, published so a test can wait on the condition
		"canVault": absf(player.position.z - BARRIER_Z) < VAULT_REACH,
		"vaultSide": _vault_side(),
		# the same test the pickup uses, for the same reason. A test that waits on
		# hardcoded coordinates is asserting a position rather than a behaviour: the
		# cabinet moved 0.8 m east and every setup that walked to the old spot started
		# timing out — twelve failures across four runs, read as "the suite has become
		# slow" because the 300 s test timeout swallowed the 20 s one that failed.
		"nearRelic": _relic_distance() < PICKUP_RANGE,
		"relicX": snappedf(relic.position.x, 0.01) if relic else 0.0,
		"relicZ": snappedf(relic.position.z, 0.01) if relic else 0.0,

		# the run
		"relicTaken": relic_taken,
		# publish the count, not the event: a test cannot observe queue_free()
		"loot": loot_taken,
		"doorOpen": door_open,
		"ended": ended,
		"t": snappedf(_t, 0.01),

		# what she is carrying, and the screen that shows it
		"bag": inventory.state(),
		"bagOpen": bag_screen.is_open if bag_screen else false,
		"bagSelected": bag_screen.selected_id() if bag_screen else "",
		# how many actions the page has pushed at the build: 0 means the bridge never
		# delivered, >0 means it delivered and the effect is what is missing
		"acts": _acts_seen,

		# the memory
		"memoryOpen": overlay_open,
		"memoryLine": memory.line_index() if memory else -1,

		# guidance
		"objective": guidance.objective if guidance else "",
		"controls": guidance.controls_visible if guidance else false,

		# audio
		"music": audio.is_playing() if audio else false,
		"musicPos": snappedf(audio.position(), 0.1) if audio else 0.0,
		"musicVol": snappedf(audio.player.volume_db, 0.1) if audio and audio.player else -80.0,

		# the event log
		"events": events.count() if events else 0,
		"session": events.session_id if events else "",

		# the harness's own control surface, published so a stuck walk can be read instead of
		# inferred: which keys the build currently believes are held, and where a build-enforced
		# stop is armed. A walk that misses its stop and a stop that was never armed look
		# identical from outside — this is the difference, in the snapshot.
		"keys": _keys,
		"stopZ": -9999.0 if _stop_z == INF else snappedf(_stop_z, 0.01),
		"stopX": -9999.0 if _stop_x == INF else snappedf(_stop_x, 0.01),
	}

	JavaScriptBridge.eval("window.__neo = %s;" % JSON.stringify(s), true)
	JavaScriptBridge.eval("window.__tick = %d;" % _tick, true)
	if not _announced:
		_announced = true
		JavaScriptBridge.eval("window.__neoReady = true;", true)
