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
# the glTF rest pose is a T-pose, so the arms are brought down about world forward before the
# walk swing is applied: opposite signs, because the two arms hang from opposite sides
# measured in Blender for this rig: 90 degrees about -X puts the arms down from the T-pose
const ARM_DOWN_Q := Quaternion(0.707107, -0.707107, 0.0, 0.0)
const BUILD_STAMP := "30 Nov 11:40 a1"
const STREET_HALF := 5.5
const Z_SOUTH := 2.0
const Z_DOOR := -33.0
const BARRIER_Z := -14.0
# A1: the rooftop and the second floor. Heights are absolute, so the deck sits on top of the
# alley's ceiling (voxel.gd CEIL_Y = 8.0) and the corridor hangs below it at head height.
const DECK_Y := 9.6            # clear of the alley ceiling at 8.0: at 8.2 the deck's
                               # underside was coplanar with it and the surface z-fought
const FLOOR2_Y := 5.8   # clear of the shop signage that hangs into the alley at 4-5 m
const SPEED := 4.4
## Multiplier on walking speed. Only the harness sets it (?pace=N): under software WebGL the
## page renders at about 20 fps, physics advances 1/60 per frame, so a 25 m walk takes three
## minutes of wall clock and every leg budget in the suite runs out mid-walk. Assertions are
## about where she ends up, not how fast she got there.
var _pace := 1.0
# the vault: the numbers the web build settled on
const VAULT_REACH := 1.30    # how close the wall has to be to take it
const VAULT_TIME := 0.5      # the arc, mouth to landing
const VAULT_LIFT := 0.55     # how high the body rises at the top
const VAULT_TRAVEL := 1.9    # how far past the wall the landing sits
## How far from the beam a SPACE press still counts as an attempt at it, and therefore gets
## its distance named. The alley runs from z = 2 to the door at −33, and the beam sits at
## −14, so 8 m covers every press a participant made in the pilot without turning the cue
## into noise everywhere in the level.
const MISS_CUE_RANGE := 8.0
# 0.55 m. High enough to read as a jump, deliberately lower than the 0.85 m beam: a
# jump that clears the barrier would make the vault optional and let a player leave the
# route anywhere along the wall, which is the thing the vault exists to prevent.
## 3.6, not 3.3: apex = v²/2g, so 3.3 clears 0.556 m and the kerb across the bulkhead stair
## mouth is 0.55 m — six millimetres of margin, which is not a step a player can take. 3.6 gives
## 0.66 m and turns that lip into something you can deliberately hop. Nothing in the level moved.
const JUMP_SPEED := 3.6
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
const RUN_FRAMES := 4    # the dedicated run sheet carries four frames per direction
const JUMP_ROW0 := 17
const JUMP_FRAMES := 5
const IDLE_ROW := 22

const WALK_CYCLE := 1.98
const RUN_CYCLE := 0.50     # four frames, so 0.125 s each: the same sprint cadence
const WALK_LIFT := 0.026
const RUN_LIFT := 0.050    # next to the cabinet, measured on the floor plane

const Dress = preload("res://scripts/dress.gd")
const MemoryOverlay = preload("res://scripts/memory.gd")
const Inventory = preload("res://scripts/inventory.gd")
const BagScreen = preload("res://scripts/bag_screen.gd")
const TradeScreen = preload("res://scripts/trade_screen.gd")
const Shop = preload("res://scripts/items.gd")
const TownNpcs = preload("res://scripts/town_npcs.gd")
const LootList = preload("res://scripts/loot_list.gd")
const Events = preload("res://scripts/events.gd")
const Guidance = preload("res://scripts/guidance.gd")
const Audio = preload("res://scripts/audio.gd")
const Stats = preload("res://scripts/stats.gd")
const VOX := preload("res://scripts/voxel.gd")

var player: CharacterBody3D
var sprite: Sprite3D
var camera: Camera3D
const OpenAreaScript := preload("res://scripts/open_area.gd")
const WoodlandScript := preload("res://scripts/woodland.gd")
var woodland: Node3D = null
var wood_nodes := 0
var open_area: Node3D = null
var area_nodes := 0
var relic: Node3D
var relic_light: OmniLight3D
var relic_glow: Sprite3D
var _glow_t := 0.0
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
## Apex of the current (or most recent) vault, tracked by the game itself. The spec cannot
## measure this from outside: it reads a published snapshot, and a half-second arc can begin
## and end between two publishes, which reads as "the vault never rose" on a slow runner.
var _vault_peak := 0.0
var _query := ""
var stats
var running := false
var resting := false
var raincoat := false
# weather system, lazily built: the addon manages its own particles and audio, and the scene is
# put together in code, so it is instantiated once the camera and environment exist
var _world_env: WorldEnvironment
var _sun: DirectionalLight3D
var _weather_sys = null
var _rain_timer: Timer = null
var _rain_started := false
var _rain_flag := false
# The 3D character: the rigged glTF dropped in as the player's visual, replacing the sprite
# billboard. A billboard cannot show her side, which is the whole problem when the route turns
# a corner, and its walk cycle is a baked sheet rather than a rig.
var _char_model: Node3D = null
var _char_skel: Skeleton3D = null
var _char_bones := {}
var _char_phase := 0.0
var _char_coat := ""          # which variant is currently built: "" none, "off", "coat"
var _char_anim: AnimationPlayer = null
# The opening beat: she is asleep, a key starts the authored wake-up, and only when she is on her
# feet does the 3D model take over and control unlock.
var _waking := false
var _wake_t := 0.0
var _wake_slow := 1.0   # debug: slow the get-up so its keys can be photographed
var _sleep_align_t := 0.0
var _bg: Sprite3D = null
var _barrels: Array = []
var _hint_off := false
# The street runs east, but movement is world-axis: D was "forward" in there. Crossing the
# junction rotates the input basis 90 degrees so W is forward again, the same key as the
# alley, and a fade covers the swing.
var _move_yaw := 0.0
var _street_axis := false   # debug: hide the instruction card so the opening can be photographed
# The side passage runs along +X between two walls, which a rear follow camera cannot use: it
# either sits in the roof or under the floor. It gets a fixed side-on rig instead, and the near
# wall plus the facades on it are hidden while she is in there so the camera can see through.
var _passage_near: Array[Node3D] = []
var _pose_off := false
var _flat_off := true        # original materials by default; ?flat=1 re-enables the flat pass
# The collapse: a storey of the ruin comes down across the road as she walks into it, and the
# way on is the passage that opens on the right. Pieces are built standing, then tweened into
# their fallen pose; the collider arrives when the fall ends, so nothing blocks before it lands.
var _collapse_pieces: Array[Node3D] = []
var _collapse_to: Array[Transform3D] = []
var _collapse_started := false
var _collapse_done := false
# The toolkit's precipitation is instanced and its state machine runs, but its rain emitters do
# not draw in this Web export — the weather can be "acid_rain" with nothing on screen. So the
# visible rain is a MultiMesh of thin quads moved by hand: no particles, no shader, nothing the
# renderer can quietly decline.
var _rain_mm: MultiMeshInstance3D = null
var _rain_seeds: Array[Vector3] = []
var has_pack := false
var exposed_now := false
## Weather, one word. "clear" for now: the acid-rain rule and the raincoat stay in the build
## and are switched by this value when a scenario wants them, rather than being deleted and
## re-derived. `raining` in the bridge tells a player or a test which way it is set.
var weather := "clear"
var _checkpoint := Vector3(0, 0.9, -5.0)
## The campfire inside the cave beyond the rope bridge: walk into it and it becomes the
## checkpoint. World position: woodland is placed at (111, 0, -55), the fire sits at
## local (72.8, 8.73, -20.4).
const CAVE_FIRE_WORLD := Vector3(183.8, 8.73, -71.6)
var _cave_fire_claimed := false
var start_mode := "roof"     # the game opens where the story does: asleep at the fire
var debug_top := false
var sky_dome: MeshInstance3D
var _fires: Array[OmniLight3D] = []
var _fade: Array[MeshInstance3D] = []
var rng := RandomNumberGenerator.new()
var _cam_dist := 9.8
## Everything F can be pointed at, with the range that makes it "close enough". One table,
## so the prompt, the action and the bridge cannot disagree about where a thing is.
var _use: Array = []
var vault_p := 0.0
var _sleeping := false
## Where the rooftop table stands, so the contents strip can be pinned above it.
var _table_pos := Vector3.ZERO
var loot_list: Control = null
var _sprite_front: StandardMaterial3D
# Level-change fade. One full-screen black rect above the HUD, driven from _tick_once rather
# than a Tween: the test suite advances the clock through __neoAdvance(), which runs
# _tick_once() directly, and engine tweens never advance that way.
var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _fade_p := 0.0
var _fade_phase := ""
var _fade_action: Callable
var _hold_kind := ""
var _dim := 0.0
# the campfire's smoke, flame and light, animated every tick
var _fire_smoke: Array[MeshInstance3D] = []
var _fire_smoke_base: Array[Vector3] = []
var _fire_flames: Array[MeshInstance3D] = []
var _fire_flame_base: Array[Vector3] = []
var _fire_light: OmniLight3D
## Roof lamps, each with the energy it was built at and a phase so they breathe apart.
var _roof_lamps: Array[Dictionary] = []
const PLAYER_SHEET := "res://assets/player.png"
# the authored wake-up: 26 frames of 264x336, lying to standing, plus the sleeping still
const WAKE_TIME := 2.2          # length of the authored Wake clip
const PLAYER_SHEET_NOPACK := "res://assets/player_nopack.png"

const FADE_OUT := 0.5
const FADE_IN := 0.8
var _fade_out_s := FADE_OUT
var _fade_in_s := FADE_IN
var _fade_freezes := true
var _blink_count := 0
var _fall_hits := 0
var _last_drop := 0.0
var _fall_blinked := false
var _last_blink := -20.0
# the stairwell mouth only blinks once per entry, not every frame inside it
var _stair_blink_done := false
# every piece of ground-floor geometry, and how much of it is currently shown
var _floor1: Array[VisualInstance3D] = []
var _floor1_shown := -1
var _shaft_mode := false
var sleep_sprite: Sprite3D
var sleep_words: Label3D
## The dream bubble the words sit in, and the two circles that trail down to her head.
var sleep_bubble: Sprite3D
var _was_on_floor := true
var _fall_apex := 0.0
var _fade_hits := 0
var vault_from := Vector3.ZERO
var vault_to := Vector3.ZERO
var _t := 0.0
var _stride := 0.0

var memory
var overlay_open := false
var inventory
var bag_screen
var trade_screen
## The two merchants, in world space, with their stock. Built once so what she sells them
## stays sold for the session; the greeting is theirs, not a generic prompt.
var _merchants: Array = []
var _near_merchant := -1
var _bubble: NinePatchRect
var _bubble_label: Label
var frozen := false
## ── the minimap ──────────────────────────────────────────────────────────
## A 2D plan of the level in the top-right corner, drawn from the same coordinates the level is
## built with, with a yellow square for the player. It covers x -16..68, z -80..6: the alley,
## the garden, the street and the open area.
const MM_SIZE := 150.0
const MM_PAD := 14.0
const MM_X0 := -16.0
const MM_X1 := 72.0
const MM_Z0 := -78.0
const MM_Z1 := 4.0
var _mm_dot: ColorRect
var _mm_halo: ColorRect
var _mm_canvas: Control
var _mm_root: Control
## The rooftop, the stair, the floor under it and the woodland each get their own plan, drawn
## from the level itself rather than by hand: they are separate spaces at different heights, and
## a single map of the town says nothing about a corridor four metres under a roof. 64 px across
## a 44 m window is one pixel per 0.7 m — enough to read a corridor, cheap enough to rebuild
## while she walks.
const MM_RASTER := 32          # 1024 rays, not 4096: this runs while she walks
const MM_ROWS_PER_TICK := 8    # a quarter of the plan per frame, so the frame is never stalled
const MM_SPAN := 44.0
const MM_SPAN_WOOD := 64.0
var _mm_tex: TextureRect
var _mm_plan: Control
var _mm_label: Label
var _mm_area_now := ""
var _mm_last := Vector2(INF, INF)
var _mm_img: Image
var _mm_rows := 0
var _mm_pending := ""
var _mm_span := MM_SPAN

var _nofreeze := false
## Fixed debug views. These are re-applied every tick: computing them once in _ready lost them
## the moment the follow rig ran, which is why ?cam= shots kept coming back as the alley.
## How far out the camera guard currently allows the eye to sit, 0 (against her chest)
## to 1 (unobstructed). Smoothed, because snapping it every frame flinches at doorways.
var _cam_guard_t := 1.0
var _cam_fixed := false
var _camdbg := "never ran"
var _rig_off := false
var _spawn_at := Vector3(NAN, NAN, NAN)
## ?god=1 freezes health, thirst, stamina and energy at full: nothing can drain her. Used to
## walk the level and inspect geometry without the survival sim killing the walkthrough.
var _god := false
## `?scrap=1` lets the player delete whatever she is facing and see its name. Built for one job:
## a textured block that only exists at runtime cannot be found in any scene file, so the game
## has to point at it. Press X within 4 m.
var _scrap := false
var _scrap_msg := ""
var _scrap_label: Label
var _spawn_yaw := NAN
var _spawn_done := false
## a debug spawn waits for the world, then drops onto real ground
var _spawn_snap := false
var _spawn_wait := 0.0
var _cam_fixed_tf := Transform3D()
var _cam_fixed_fov := 70.0
   # debug: ?nofreeze=1, so a teleport past the door is not held by its transition
var events
var guidance
var audio
## A one-shot for every pickup: the four on the table, the locket and the alley loot.
const PICKUP_SOUND := "res://assets/pickup.mp3"
## Footsteps: one loop each for walking and sprinting, played only while she is actually
## moving on the ground. Swapping streams on a state change beats restarting the same player
## every frame, which would machine-gun the first sample.
const WALK_SOUND := "res://assets/walk.mp3"
const RUN_SOUND := "res://assets/run.mp3"
var pickup_player: AudioStreamPlayer
var walk_player: AudioStreamPlayer
var run_player: AudioStreamPlayer
var _step_state := ""      # "", "walk" or "run"
var _door_tween: Tween
var _line_seen := -1
var _stage := 6
var _roof_stage := 9

func _num_from_query(key: String, dflt: int) -> int:
	var q := _web_query()
	var at := q.find(key)
	if at < 0:
		return dflt
	var digits := ""
	for i in range(at + key.length(), q.length()):
		var ch := q[i]
		if ch >= "0" and ch <= "9":
			digits += ch
		else:
			break
	return int(digits) if digits != "" else dflt


func _stage_from_query() -> int:
	var q := _web_query()
	var at := q.find("build=")
	if at < 0:
		return 6
	var digits := ""
	for i in range(at + 6, q.length()):
		var ch := q[i]
		if ch >= "0" and ch <= "9":
			digits += ch
		else:
			break
	return int(digits) if digits != "" else 6
var _shut_logged := false
# She has stepped out of the door and into the garden. This used to set `ended`, which froze her
# on the doorstep — `_input` returns early while `ended` — so the door of the first scene was an
# invisible wall at the entrance to the second.
var _left_block := false

# ─────────────────────────────────────────────────────────────────────────────
func _ready() -> void:
	# deferred: the roof, the street and the garden are built during _ready, and the pickups have
	# to exist before they can be measured against the surfaces under them
	call_deferred("_snap_pickups")
	for spec in [[WALK_SOUND, -5.0], [RUN_SOUND, -4.0]]:
		var sp := AudioStreamPlayer.new()
		if ResourceLoader.exists(spec[0]):
			var stream = load(spec[0])
			if stream is AudioStreamMP3:
				stream.loop = true
			sp.stream = stream
			sp.volume_db = spec[1]
		add_child(sp)
		if walk_player == null:
			walk_player = sp
		else:
			run_player = sp

	pickup_player = AudioStreamPlayer.new()
	if ResourceLoader.exists(PICKUP_SOUND):
		pickup_player.stream = load(PICKUP_SOUND)
		pickup_player.volume_db = -2.0
	add_child(pickup_player)

	# the opening is the roof, so "alley" has to be askable for — the harness starts there for
	# the walking tests, which were written against the ground floor
	# harness hook: start with the raincoat on, so the coat variant can be seen without playing
	# through to the pickup
	if _web_query().contains("coat=1"):
		raincoat = true
	if _web_query().contains("rain=1"):
		_rain_flag = true
	if _web_query().contains("pose=0"):
		_pose_off = true
	if _web_query().contains("flat=1"):
		_flat_off = false
	if _web_query().contains("start=alley"):
		start_mode = "alley"
	if _web_query().contains("start=roof"):
		start_mode = "roof"
	if _web_query().contains("start=2f"):
		start_mode = "2f"
	if _web_query().contains("scrap=1"):
		_scrap = true
	# God mode is disabled while the world is being tuned: it skips damage, stamina and the
	# controls legend, so testing without it gives the real playthrough.
	_god = false
	# just outside the door, facing into the open area
	if _web_query().contains("at=door"):
		_spawn_at = Vector3(0.0, 0.35, Z_DOOR - 2.5)

	if _web_query().contains("keys=1"):
		var kl := Label.new()
		kl.text = "MOVE  WASD / arrows\nRUN   Shift\nJUMP  Space\nUSE   E (+Ctrl)\nBAG   I\nF     F\n"
		kl.position = Vector2(20, 120)
		kl.add_theme_font_size_override("font_size", 18)
		kl.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
		add_child(kl)
	if _web_query().contains("cam=garden"):
		_ensure_garden()      # the debug view looks at it before she has walked anywhere

	debug_top = _web_query().contains("cam=top") or _web_query().contains("cam=junction") \
		or _web_query().contains("cam=garden") or _web_query().contains("cam=plaza") \
		or _web_query().contains("cam=plaza2") or _web_query().contains("cam=mouth") \
		or _web_query().contains("cam=plan") or _web_query().contains("cam=store") \
		or _web_query().contains("cam=play") or _web_query().contains("cam=shop") \
		or _web_query().contains("cam=shopn") or _web_query().contains("cam=shops")
	# ?build=N bisects the level build, to find which stage produces the surface that cuts
	# the character off. 0 (or absent) builds everything.
	var sq := _web_query()
	var sp := sq.find("spawn=")
	if sp >= 0:
		var bits := sq.substr(sp + 6).split("&")[0].split(",")
		if bits.size() >= 2:
			# the town floor is at 1.8, but the trail sits near 6 and the far hillside higher.
			# ?spawn=x,z&py=6.4 sets the height explicitly instead of assuming the town.
			var floor_y: float = OA_FLOOR + 0.9
			var pq := sq.find("py=")
			if pq >= 0:
				floor_y = float(sq.substr(pq + 3).split("&")[0])
			_spawn_at = Vector3(float(bits[0]), floor_y, float(bits[1]))
			# No _ensure_garden() here: the world builds on the first tick once she is past the
			# gate (z < Z_DOOR - 0.6), which a town spawn satisfies. Building it during _ready
			# instead loads several hundred meshes before the first frame and stalls boot.
	var yq := sq.find("yaw=")
	if yq >= 0:
		_spawn_yaw = float(sq.substr(yq + 4).split("&")[0])
	_stage = _stage_from_query()
	_roof_stage = _num_from_query("roof=", 9)
	if _stage >= 1:
		_build_environment()
	var _lvl: bool = _web_query().find("lvl=1") >= 0
	print("LEVEL MODE: ", _lvl)
	if _stage >= 2 and not _lvl:
		_build_street()
	if _stage >= 3 and not _lvl:
		_build_roof()
	_dedupe_fade()
	if _stage >= 1:
		_build_sky_dome()
	if _stage >= 2:
		_backdrop_city()
	if _stage >= 4:
		Dress.new().build(self)
	if _lvl:
		# the hand-editable bake, so edits made in the editor reach the build
		var lp: PackedScene = load("res://scenes/level_edit.tscn")
		if lp != null:
			var inst: Node = lp.instantiate()
			add_child(inst)
			print("LEVEL SCENE LOADED nodes=", inst.get_child_count())
		else:
			print("LEVEL SCENE MISSING")
	else:
		_build_alley_detail()
		_build_props()
	_build_stats()
	_build_survival()
	_build_player()
	_build_relic()
	_build_floor_loot()
	_build_door()
	if not _lvl:
		_build_gate_floor()
		_build_gate_lamps()
		_build_passage_ramp()
	# the garden is built on arrival, not at boot: see _ensure_garden()
	_build_fade()
	_build_dbg()
	if not _lvl:
		_build_gate_veil()
	_build_backdrop()
	_place_barrel_fires()
	_hide_painted_panels()      # boot-time panels: the alley and street dressing
	_collect_floor1()
	# one-line truth: report any 29 m box in the scene, with its thickness, on screen and in the log
	# The on-screen wall/diagnostic block (WALLS n | … plus the Gorge/FarSide/… list) was
	# sitting across the top of the view at every boot. Removed: run it by hand if needed.
	if "--bake-level" in OS.get_cmdline_args():
		_bake_level_scene.call_deferred()
	# `--fpswalk`: a dev-only autopilot for the frame-budget check (AC7). It presses forward
	# for real — through Input.parse_input_event, the path the web harness already uses — and
	# prints position beside the frame rate, so a transcript cannot be mistaken for a game
	# standing still. Never active unless the flag is passed.
	if "--fpswalk" in OS.get_cmdline_user_args():
		_fps_walk_start.call_deferred()
	# open from black: the first breath of the game is a fade in, the way the old ones did it
	_fade_p = 1.0
	_fade_phase = "in"

	# ── debug switches, applied after the level exists ──────────────────────────
	if _web_query().contains("nosky") and sky_dome:
		sky_dome.visible = false
	if _web_query().contains("wakeslow="):
		_wake_slow = float(_web_query().split("wakeslow=")[1].split("&")[0])
	if _web_query().contains("hint=0"):
		_hint_off = true
		if controls_hint != null:
			controls_hint.visible = false
	if _web_query().contains("nofreeze=1"):
		_nofreeze = true
	if _web_query().contains("awake"):
		_wake()
	if _web_query().contains("door=1"):
		door_open = true
		if door_shape:
			door_shape.disabled = true
	if _web_query().contains("pace="):
		var pm := RegEx.create_from_string("pace=([0-9.]+)")
		var pmm := pm.search(_web_query())
		if pmm:
			_pace = clampf(float(pmm.get_string(1)), 1.0, 6.0)
	if _web_query().contains("lift="):
		var m := RegEx.create_from_string("lift=([0-9.]+)")
		var r := m.search(_web_query())
		if r:
			player.position.y += float(r.get_string(1))
	if _web_query().contains("novoxel"):
		for node in find_children("*", "MultiMeshInstance3D", true, false):
			(node as MultiMeshInstance3D).visible = false
	if _web_query().contains("nodeck"):
		var hide_all := _web_query().contains("nodeck=3")
		var band := _web_query().contains("nodeck=2")
		for ch in get_children():
			var mi2 := ch as MeshInstance3D
			if mi2 == null or not (mi2.mesh is BoxMesh):
				continue
			if hide_all:
				mi2.visible = false
			elif band and mi2.position.y > 9.9 and mi2.position.y < 13.2:
				mi2.visible = false
			elif absf(mi2.position.y - (DECK_Y - 0.2)) < 0.05:
				mi2.visible = false
	# 2x MSAA is on in project.godot so the ledges, rods and cables stop crawling as the
	# camera moves. The suite runs on a software renderer where that is a doubling of
	# shading cost, and it asserts published state rather than pixels — so `?aa=0` drops it.
	if _web_query().contains("aa=0"):
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	# Shadows are the last big per-frame cost left, and on SwiftShader they dominate: the world
	# now carries ~7,000 meshes and the page drops to ~4 fps, which moves the player three metres
	# per frame — enough that a stop-at hook overshoots a 3.9 m target and a 0.6 s speed sample
	# reads zero. The suite asserts published state, never pixels, so `?shadows=0` takes the
	# shadow pass out for tests only. Players keep their shadows.
	if _web_query().contains("shadows=0"):
		if _sun != null:
			_sun.shadow_enabled = false
		for n in find_children("*", "DirectionalLight3D", true, false):
			(n as DirectionalLight3D).shadow_enabled = false
		if _world_env != null and _world_env.environment != null:
			_world_env.environment.ssao_enabled = false
	add_child(preload("res://scripts/pixel_pass.gd").new())
	_build_camera()
	_build_memory()
	_build_minimap()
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
	# A real sky, not a background colour. Until A1 the level never showed the sky — the
	# alley has a roof over it — so BG_COLOR was enough. From the rooftop that flat colour
	# reads as a dark wall across the horizon. Gradient above, haze below the horizon so the
	# skyline sits in air rather than against a void.
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("2b4368")
	sky_mat.sky_horizon_color = Color("8aa6bf")
	sky_mat.sky_curve = 0.30
	sky_mat.ground_bottom_color = Color("0c141c")
	sky_mat.ground_horizon_color = Color("6b7f93")
	sky_mat.sun_angle_max = 0.0
	sky_mat.use_debanding = false   # dithering shows as specks on a dark sky
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("33455c")
	env.sky = sky

	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("2b2a22")
	env.ambient_light_energy = 0.34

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
	env.glow_intensity = 0.95
	env.glow_bloom = 0.28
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
	env.fog_light_color = Color("171a17")
	env.fog_density = 0.030
	env.fog_sky_affect = 0.32

	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	# ACES at exposure 1.0 clipped every lit surface in the open area to white. This is the
	# single global knob that fixes it; the lamps below are only trimmed to stop them
	# overlapping, not to compensate for over-exposure.
	env.tonemap_exposure = 1.0
	env.adjustment_enabled = false

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_world_env = we

	# low warm sun raking down the alley
	var sun := DirectionalLight3D.new()
	_sun = sun
	sun.light_color = Color("8ea9cf")
	sun.light_energy = 0.10
	# shadows off on the key: inside a roofed alley they only produced seams — a hard
	# diagonal where the shadow map ended, and black wedges cast twenty metres by the
	# barrier. The spots and lamps carry the depth instead.
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.rotation_degrees = Vector3(-72, 30, 0)
	sun.directional_shadow_max_distance = 38.0
	add_child(sun)

	# cool bounce from the west wall
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("7fb0c8")
	fill.light_energy = 0.22
	fill.shadow_enabled = false
	fill.rotation_degrees = Vector3(-20, -130, 0)
	_fill_light = fill
	add_child(fill)

# ── materials ────────────────────────────────────────────────────────────────
## Every flat surface in the level comes through here, which is why a texture pass is a single
## function rather than four thousand edits.
##
## The texture is tinted BY the level's own colour instead of replacing it: the palette is
## art-directed (green walls, slate deck, burnt brick) and dropping generic brick on everything
## would throw that away. Triplanar mapping, because a box here can be 0.06 m one way and 30 m
## the other and none of them carry UVs.
## Loaded, not preloaded. A `preload` is resolved while this script compiles, so on a clean
## checkout it needs the texture imported before the import pass can finish compiling scripts —
## the deadlock that left CI runs 47-53 with an empty import cache (export pck 72 MB instead of
## 171 MB, engine never booting). `load` defers it to the first tile request, after imports exist.
var _hi_atlas: Texture2D

var _hi_tiles := {}

func _hi_tile(name: String) -> ImageTexture:
	if _hi_tiles.has(name):
		return _hi_tiles[name]
	if _hi_atlas == null:
		_hi_atlas = load("res://assets/atlas_hi.png")
	if _hi_atlas == null:
		# never crash the level builder over a missing atlas: a flat tile is better than no scene
		return ImageTexture.create_from_image(Image.create(2, 2, false, Image.FORMAT_RGB8))
	var img: Image = _hi_atlas.get_image()
	var half := Vector2i(img.get_width() / 2, img.get_height() / 2)
	var at := Vector2i.ZERO
	match name:
		"brick": at = Vector2i.ZERO
		"concrete": at = Vector2i(half.x, 0)
		"metal": at = Vector2i(0, half.y)
		"asphalt": at = Vector2i(half.x, half.y)
	var part := img.get_region(Rect2i(at, half))
	var tex := ImageTexture.create_from_image(part)
	_hi_tiles[name] = tex
	return tex


## Which tile a colour wants, read off the palette rather than guessed per mesh: warm goes to
## brick, near-black to asphalt, blue-grey to metal, the rest to concrete.
func _hi_tile_for(c: Color) -> String:
	var mx: float = maxf(c.r, maxf(c.g, c.b))
	var mn: float = minf(c.r, minf(c.g, c.b))
	if mx < 0.18:
		return "asphalt"
	if c.r > c.g + 0.14 and c.r > c.b + 0.14:
		return "brick"
	if c.b > c.r + 0.04:
		return "metal"
	if mx - mn < 0.05 and mx > 0.35 and mx < 0.62:
		return "metal"
	return "concrete"


## Materials are cached per colour+roughness. Every box used to get its own StandardMaterial3D
## — four thousand draw-call-breaking materials against roughly forty distinct colours — and
## that, not the texture fetches, is what took the frame rate from 0.56x to 0.28x once surfaces
## were added.
var _mat_cache := {}

## Texels per metre, bucketed to half-steps so the cache stays small: without this every box
## sampled its texture once per face and small props wore giant bricks.
func _uv_for(size_hint: float) -> float:
	return clampf(roundf(size_hint * 1.1 * 2.0) / 2.0, 0.7, 12.0)


func _mat(col: String, rough := 0.92, size_hint := 0.0) -> StandardMaterial3D:
	var ck := "%s|%.2f|%.1f" % [col, rough, _uv_for(size_hint)]
	if _mat_cache.has(ck):
		return _mat_cache[ck]
	var m := StandardMaterial3D.new()
	var c := Color(col)
	m.albedo_texture = _hi_tile(_hi_tile_for(c))
	# albedo is texture * tint, so tinting by the level's own already-dark colour multiplied the
	# darkness twice: a 0.24 tile times a 0.23 tint is 5% and renders as black. Halfway to white
	# keeps the hue and stops the compounding — which is what made the road a black trench.
	m.albedo_color = c.lerp(Color(1, 1, 1, 1), 0.32)
	var u := _uv_for(size_hint)
	m.uv1_scale = Vector3(u, u, u)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = rough
	m.metallic_specular = 0.15
	_mat_cache[ck] = m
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
	mi.material_override = _mat(col, rough, maxf(size.x, maxf(size.y, size.z)))
	mi.position = pos
	if parent == null:
		add_child(mi)
	else:
		parent.add_child(mi)
	if collide:
		_collider(size, pos)
		if _may_fade(pos):
			_make_fadeable(mi)
	return mi

## Roof-level geometry is allowed to fade only inside the building. The backdrop city is
## built with solid_box as well, and fading it on a sight line made whole buildings vanish.
## The fade list picks up some meshes twice (a piece that both asks to fade and sits inside
## the building envelope). Duplicates cost a second AABB test per mesh per tick for nothing.
func _dedupe_fade() -> void:
	var seen := {}
	var out: Array[MeshInstance3D] = []
	for mi in _fade:
		if mi == null or not is_instance_valid(mi):
			continue
		var id := mi.get_instance_id()
		if seen.has(id):
			continue
		seen[id] = true
		out.append(mi)
	_fade = out


func _may_fade(pos: Vector3) -> bool:
	return pos.y > 5.0 and pos.y < 14.5 and absf(pos.x) < 7.0 and pos.z < 5.0 and pos.z > -33.0


## A sky dome: a big sphere you are inside, drawn with a vertical gradient.
##
## Environment.BG_SKY with a ProceduralSkyMaterial rendered black in this build no matter
## what colours it was given — the sky resource simply never reached the frame. A dome is
## geometry, so it cannot be skipped, and it also fixes the horizon: the gradient puts the
## sky high and the haze at eye level, which is what the roof view needed.
func _build_sky_dome() -> void:
	sky_dome = MeshInstance3D.new()
	sky_dome.name = "SkyDome"
	var sphere := SphereMesh.new()
	sphere.radius = 900.0
	sphere.height = 1800.0
	sphere.radial_segments = 32
	sphere.rings = 16
	sky_dome.mesh = sphere
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform vec3 top_col : source_color = vec3(0.02, 0.035, 0.06);
uniform vec3 hor_col : source_color = vec3(0.10, 0.14, 0.21);
uniform vec3 bot_col : source_color = vec3(0.03, 0.04, 0.06);
varying vec3 vdir;
// The dome is a sphere centred on itself, so the local vertex IS the direction. Using a
// world position interpolated across huge triangles put stars below the horizon, which is
// why a starfield appeared on the roof.
void vertex() { vdir = normalize(VERTEX); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec3 dir = normalize(vdir);
	float h = clamp(dir.y, -1.0, 1.0);
	vec3 c;
	if (h > 0.0) {
		c = mix(hor_col, top_col, pow(h, 0.55));
	} else {
		// below the horizon is ground haze, never sky: the roof hole used to show a
		// starfield down there, which read as the sky being in the wrong place
		c = mix(hor_col * 0.55, bot_col, pow(-h, 0.35));
	}
	ALBEDO = c;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	sky_dome.material_override = mat
	sky_dome.position = Vector3(0, 0, -14)
	add_child(sky_dome)


## A soft round alpha ramp, for smoke billboards. Generated rather than shipped as an
## asset: one 64 px gradient is enough for every plume on the map.
func _puff_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t


## An unshaded roof slab: same path as _slab, no collider (it is overhead).
func _box_roof(size: Vector3, pos: Vector3) -> MeshInstance3D:
	var mi := _slab(size, pos, "3a4a44", false, true)
	return mi


## An unshaded slab: albedo straight to the frame, no lighting term.
##
## The roof surfaces rendered black under a lamp pointed straight at them, while their side
## faces lit normally — so the fix is to stop asking the lighting system about these faces.
## Unshaded also suits the flat pixel-art look the rest of the level is going for.
func _slab(size: Vector3, pos: Vector3, col: String, collide := true, fade := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	# Shaded and textured like everything else. Unshaded flat colour was the one thing that
	# stayed a blank white box once the rest of the street had surfaces — rubble piles and deck
	# edges were the brightest objects on screen for no reason.
	var m := _mat(col, 0.88, maxf(size.x, maxf(size.y, size.z)))
	# Roof-level solid geometry is registered whether or not the caller asked: any slab above
	# the second-floor ceiling can come between the camera and her, and a missed registration
	# is a slab that silently hides the character.
	var fade_it := fade or (collide and _may_fade(pos))
	if fade_it:
		_fade.append(mi)
	mi.material_override = m
	mi.position = pos
	add_child(mi)
	if collide:
		_collider(size, pos)
	return mi


## One loose board. BoxMesh with its own material, so it can be rotated freely.
func _board(pos: Vector3, size: Vector3, rot: Vector3, col: String) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("46564f")
	m.roughness = 0.855
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	add_child(mi)


## A balcony railing: top rail, bottom rail and balusters every 0.22 m. Along z when
## `along_z` is true, otherwise along x.
func _railing(origin: Vector3, length: float, along_z: bool, fade := true) -> void:
	var half := length * 0.5
	# a real section: 70 mm square, so the rail reads as steel and meets its neighbour at the
	# corner point instead of overlapping it
	var size := Vector3(0.07, 0.07, length) if along_z else Vector3(length, 0.07, 0.07)
	_slab(size, origin + Vector3(0, 1.02, 0), "9aa7a0", false, fade)
	var n := int((length - 0.1) / 0.22)
	for i in range(n):
		var t := -half + 0.05 + 0.11 + float(i) * 0.22
		var pos := origin + (Vector3(0, 0.52, t) if along_z else Vector3(t, 0.52, 0))
		_slab(Vector3(0.035, 1.0, 0.035), pos, "b9c4bd", false, fade)


## Alpha of the registered fade meshes that are large enough to mask her, with position.
func _dump_fade() -> Array:
	var out := []
	for mi in _fade:
		var mm := mi.material_override as StandardMaterial3D
		if mm == null:
			continue
		var ab := mi.get_aabb()
		var area: float = maxf(ab.size.x * ab.size.z, ab.size.y * maxf(ab.size.x, ab.size.z))
		if area < 8.0:
			continue
		out.append({"x": snappedf(mi.global_position.x, 0.05), "y": snappedf(mi.global_position.y, 0.05),
			"z": snappedf(mi.global_position.z, 0.05), "a": snappedf(mm.albedo_color.a, 0.01),
			"tr": mm.transparency, "sx": snappedf(ab.size.x, 0.05), "sz": snappedf(ab.size.z, 0.05)})
	return out


## Every mesh between the corridor floor and the deck, with size and position, so the
## geometry round the corner can be read instead of guessed at from a screenshot.
## MeshInstance3D nodes that are not boxes — custom meshes, which the box-only diagnostics
## never looked at.
func _dump_custom() -> Array:
	var out := []
	for node in find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		if mi.mesh is BoxMesh or mi.mesh is PlaneMesh or mi.mesh is QuadMesh or mi.mesh is SphereMesh:
			continue
		var ab: AABB = mi.global_transform * mi.get_aabb()
		out.append({"type": mi.mesh.get_class(), "y": snappedf(ab.get_center().y, 0.05),
			"x": snappedf(ab.get_center().x, 0.05), "z": snappedf(ab.get_center().z, 0.05),
			"w": snappedf(ab.size.x, 0.05), "h": snappedf(ab.size.y, 0.05),
			"d": snappedf(ab.size.z, 0.05), "vis": mi.visible})
	return out


## Every mesh the camera-to-body sight line passes through, found recursively.
func _dump_ray_hits() -> Array:
	var out := []
	if player == null or camera == null:
		return out
	var eye: Vector3 = camera.global_position
	var body: Vector3 = player.position + Vector3(0, -0.45, 0)
	var seen := {}
	for node in find_children("*", "VisualInstance3D", true, false):
		var vi := node as VisualInstance3D
		if vi == null or not vi.visible:
			continue
		# lights report enormous debug AABBs; only geometry can occlude her
		if not (node is MeshInstance3D or node is MultiMeshInstance3D):
			continue
		var ab: AABB = vi.global_transform * vi.get_aabb()
		var kind: String = "MultiMesh" if node is MultiMeshInstance3D else (
			(vi as MeshInstance3D).mesh.get_class() if node is MeshInstance3D and (vi as MeshInstance3D).mesh else "?")
		for i in range(1, 24):
			var pt: Vector3 = eye.lerp(body, float(i) / 24.0)
			if ab.has_point(pt):
				var id: int = vi.get_instance_id()
				if not seen.has(id):
					seen[id] = true
					out.append({"x": snappedf(ab.get_center().x, 0.05), "y": snappedf(ab.get_center().y, 0.05),
						"z": snappedf(ab.get_center().z, 0.05), "w": snappedf(ab.size.x, 0.05),
						"h": snappedf(ab.size.y, 0.05), "d": snappedf(ab.size.z, 0.05),
						"t": snappedf(float(i) / 24.0, 0.01), "type": kind})
				break
	return out


## Every mesh whose world AABB contains the point 0.6 m above her feet — i.e. whatever is
## actually in front of her body, found recursively so sub-node builds are included.
func _dump_occluders() -> Array:
	var out := []
	if player == null:
		return out
	var probe := player.position + Vector3(0, -0.55, 0)
	for node in find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi == null or not mi.visible or mi.mesh == null:
			continue
		var ab: AABB = mi.global_transform * mi.get_aabb()
		if ab.has_point(probe):
			var sz := ab.size
			out.append({"x": snappedf(ab.get_center().x, 0.05), "y": snappedf(ab.get_center().y, 0.05),
				"z": snappedf(ab.get_center().z, 0.05), "w": snappedf(sz.x, 0.05),
				"h": snappedf(sz.y, 0.05), "d": snappedf(sz.z, 0.05),
				"type": mi.mesh.get_class()})
	return out


## How many meshes sit at exactly the same position AND size as another — a duplicated
## build shows up here as a large number.
func _count_dups() -> int:
	var seen := {}
	var dups := 0
	for ch in get_children():
		var mi := ch as MeshInstance3D
		if mi == null or mi.mesh == null or not (mi.mesh is BoxMesh):
			continue
		var sz: Vector3 = (mi.mesh as BoxMesh).size
		var key := "%0.2f|%0.2f|%0.2f|%0.2f|%0.2f|%0.2f" % [mi.position.x, mi.position.y,
			mi.position.z, sz.x, sz.y, sz.z]
		if seen.has(key):
			dups += 1
		else:
			seen[key] = true
	return dups


func _dump_parts() -> Array:
	var out := []
	for ch in get_children():
		var mi := ch as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var y: float = mi.global_position.y
		if y < 4.6 or y > 13.2:
			continue
		var sz := Vector3.ZERO
		if mi.mesh is BoxMesh:
			sz = (mi.mesh as BoxMesh).size
		elif mi.mesh is PlaneMesh:
			sz = Vector3((mi.mesh as PlaneMesh).size.x, 0.0, (mi.mesh as PlaneMesh).size.y)
		out.append({"x": snappedf(mi.global_position.x, 0.05), "y": snappedf(y, 0.05),
			"z": snappedf(mi.global_position.z, 0.05), "w": snappedf(sz.x, 0.05),
			"h": snappedf(sz.y, 0.05), "d": snappedf(sz.z, 0.05)})
	return out


## Register a mesh for camera-occlusion fading.
func _make_fadeable(mi: MeshInstance3D) -> void:
	if mi == null:
		return
	var mat := mi.material_override as StandardMaterial3D
	if mat == null:
		return
	mat = mat.duplicate()
	mi.material_override = mat
	_fade.append(mi)


## One omni light. Cheaper and easier to aim than a spot for these small rooms.
func _light(pos: Vector3, col: String, energy: float, rng_m: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color(col)
	l.light_energy = energy
	l.omni_range = rng_m
	l.position = pos
	add_child(l)
	return l


## Rubble: broken concrete filling a corridor bay, plus one collider so it stops her
## rather than being scenery she walks through.
func _rubble(x0: float, x1: float, z0: float, z1: float, y: float) -> void:
	for i in 11:
		var fx: float = x0 + (x1 - x0) * (0.1 + 0.8 * fposmod(i * 0.37, 1.0))
		var fz: float = z0 + (z1 - z0) * (0.12 + 0.76 * fposmod(i * 0.61, 1.0))
		var sx: float = 0.45 + 0.85 * fposmod(i * 0.43, 1.0)
		var sz: float = 0.45 + 0.85 * fposmod(i * 0.29, 1.0)
		var sy: float = 0.35 + 1.15 * fposmod(i * 0.53, 1.0)
		var col: String = "6d726c" if i % 3 else "565b58"
		_slab(Vector3(sx, sy, sz), Vector3(fx, y + sy * 0.5, fz), col)
	# absf, because callers pass the corners in either order and a negative extent reaches
	# BoxShape3D, which refuses it: three rubble bays had no collider at all and printed an
	# engine error every boot
	_collider(Vector3(absf(x1 - x0), 2.2, absf(z1 - z0)),
		Vector3((x0 + x1) * 0.5, y + 1.1, (z0 + z1) * 0.5))


## A broken parapet: five segments with the middle one missing, low enough to jump over
## so the drop to the first floor is a choice rather than a wall.
func _broken_wall(x: float, z: float, length: float, along_z: bool, y: float) -> void:
	var seg: float = length / 5.0
	for i in 5:
		if i == 2:
			continue
		var c: float = -length * 0.5 + seg * (i + 0.5)
		var h: float = 1.05 if i % 2 == 0 else 0.8
		if along_z:
			_slab(Vector3(0.3, h, seg * 0.86), Vector3(x, y + h * 0.5, z + c), "5f6a63")
		else:
			_slab(Vector3(seg * 0.86, h, 0.3), Vector3(x + c, y + h * 0.5, z), "5f6a63")


## A burning hearth on the roof: brick surround open on one side, fire in the throat, warm
## light spilling out and smoke going up.
func _fireplace(pos: Vector3) -> void:
	# a campfire, not a hearth: a ring of stones with timber laid across it
	for i in 9:
		var a: float = TAU * float(i) / 9.0
		var w: float = 0.28 + 0.06 * float(i % 3)
		solid_box(Vector3(w, 0.22, w), pos + Vector3(cos(a) * 0.74, 0.11, sin(a) * 0.74),
			"565b57" if i % 2 else "6a6f6a", true)
	# timber: two lengths across the ring, then two shorter ones on top of them
	solid_box(Vector3(1.15, 0.16, 0.19), pos + Vector3(0, 0.20, 0.10), "5a3a24", false)
	solid_box(Vector3(0.19, 0.16, 1.15), pos + Vector3(-0.10, 0.20, 0), "4e3220", false)
	solid_box(Vector3(0.95, 0.15, 0.18), pos + Vector3(0.05, 0.34, -0.12), "63412a", false)
	solid_box(Vector3(0.18, 0.15, 0.95), pos + Vector3(0.12, 0.34, 0.05), "57381f", false)
	# embers in the ash
	for i in 4:
		solid_box(Vector3(0.14, 0.09, 0.14), pos + Vector3(-0.22 + 0.16 * i, 0.12, -0.1 + 0.09 * i),
			"ff6a18", false)
	# flame: narrow tapering tongues, hot core inside the orange
	# knee-high, not a chimney: the tongues taper fast and stop just over a metre
	for i: int in 5:
		var t: float = float(i) / 4.0
		var sz: float = 0.38 - 0.15 * t
		var ftongue := solid_box(Vector3(sz, sz * 1.35, sz), pos + Vector3(0.05 * sin(i * 2.3),
			0.30 + 0.10 * i, 0.04 * cos(i * 1.7)), "ff8a2a", false)
		_fire_flames.append(ftongue)
		_fire_flame_base.append(pos + Vector3(0.05 * sin(i * 2.3), 0.30 + 0.10 * i,
			0.04 * cos(i * 1.7)))
	for i: int in 3:
		var sz2: float = 0.20 - 0.05 * i
		solid_box(Vector3(sz2, sz2 * 1.4, sz2), pos + Vector3(0, 0.34 + 0.10 * i, 0), "ffd86a", false)
	# smoke, thin and drifting
	for i: int in 5:
		var w2: float = 0.20 + 0.05 * i
		var puff := solid_box(Vector3(w2, 0.18, w2),
			pos + Vector3(-0.20 * i, 1.00 + 0.34 * i, 0.08 * i), "5c5e62", false)
		_fire_smoke.append(puff)
		_fire_smoke_base.append(pos + Vector3(-0.20 * i, 1.00 + 0.34 * i, 0.08 * i))
	var l := OmniLight3D.new()
	l.light_color = Color("ff8a3a")
	l.light_energy = 6.0
	l.omni_range = 14.0
	l.position = pos + Vector3(0, 0.7, 0)
	add_child(l)
	_fire_light = l


## The campfire's other side: a cheap folding table with the raincoat, a can and a bottle on
## it, and her pack on the ground underneath. Every piece is a pickup.
func _roof_table(pos: Vector3) -> void:
	_table_pos = pos
	var wood := "6a5237"
	var wood2 := "57422d"
	# top and four legs
	solid_box(Vector3(1.30, 0.08, 0.80), pos + Vector3(0, 0.74, 0), wood, true)
	for sx in [-0.55, 0.55]:
		for sz in [-0.30, 0.30]:
			solid_box(Vector3(0.07, 0.74, 0.07), pos + Vector3(sx, 0.37, sz), wood2, true)

	# the raincoat, laid flat on the table: a sprite tipped over so it reads as folded cloth
	# upright, not tipped: a flat sprite seen from a near-level camera is a thin sliver, and
	# its centre has to sit half its own height above the tabletop or it sinks through it
	var coat := _prop_sprite("res://assets/prop_coat.png", 0.0080,
		pos + Vector3(-0.34, 1.036, 0.0), 0.0)
	_use.append({"kind": "coat", "table": true, "pos": pos + Vector3(-0.34, 0, 0), "range": USE_RANGE, "node": coat})
	# the water bottle, standing
	var bottle := _prop_sprite("res://assets/prop_water.png", 0.0092,
		pos + Vector3(0.34, 0.925, 0.10), 0.0)
	_use.append({"kind": "water", "table": true, "pos": pos + Vector3(0.34, 0, 0.10), "range": USE_RANGE, "node": bottle})
	# the can of beef, standing on the table: 48 px at this pixel size is 0.216 m tall, so its
	# centre sits half that above the 0.78 m tabletop
	var can := _prop_sprite("res://assets/prop_food.png", 0.0045,
		pos + Vector3(0.10, 0.888, -0.14), 0.0)
	_use.append({"kind": "food", "table": true, "pos": pos + Vector3(0.10, 0, -0.14), "range": USE_RANGE, "node": can})
	# her pack, on the ground under it
	var pack := _prop_sprite("res://assets/prop_backpack.png", 0.0062,
		pos + Vector3(0.05, 0.199, 0.0), 0.0)
	_use.append({"kind": "backpack", "table": true, "pos": pos + Vector3(0.05, 0, 0), "range": USE_RANGE, "node": pack})


## A billboard sprite standing at `pos`, or tipped over by `pitch` degrees (a coat on a table).
func _prop_sprite(path: String, pixel: float, pos: Vector3, pitch: float) -> Sprite3D:
	var sp := Sprite3D.new()
	sp.texture = load(path)
	sp.pixel_size = pixel
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	if pitch != 0.0:
		sp.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		sp.rotation_degrees = Vector3(pitch, 0, 0)
	sp.position = pos
	add_child(sp)
	return sp


func _collider(size: Vector3, pos: Vector3) -> void:
	# A negative extent is a bug in the caller, but it used to reach BoxShape3D and print an
	# engine error three times at boot; say which one instead, and keep the level standing.
	if size.x <= 0.0 or size.y <= 0.0 or size.z <= 0.0:
		push_warning("negative collider at %s size %s" % [pos, size])
		size = Vector3(absf(size.x), absf(size.y), absf(size.z))
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = pos
	add_child(body)

# ── the street ───────────────────────────────────────────────────────────────
## Wall detail for the alley, the way the style spike built its street: every facade is a body
## plus parts — recessed window reveals with jambs, heads and sills, air-conditioners bolted to
## those sills, laundry poles, shutters with ribs, awnings over the pavement, rainwater pipes at
## the block joints, kerbs along both walls.
##
## All of it is decorative: nothing here takes a collider, so the alley she walks is exactly the
## one the tests know. It hangs *on* the existing walls rather than replacing them.
func _build_alley_detail() -> void:
	var xw: float = STREET_HALF - 0.02
	var z0: float = Z_SOUTH - 3.0
	var z1: float = Z_DOOR + 1.0

	# kerbs: a lip along each wall, so the road reads as a road
	for side in [-1.0, 1.0]:
		solid_box(Vector3(0.42, 0.3, absf(z1 - z0)), Vector3(side * (STREET_HALF - 0.21), 0.15, (z0 + z1) * 0.5),
			"5a5a52", false)

	var blocks := [[z0, z0 - 9.5], [z0 - 9.5, z0 - 18.5], [z0 - 18.5, z1]]
	var bi := 0
	for side in [-1.0, 1.0]:
		for b in blocks:
			var za: float = b[0]
			var zb: float = b[1]
			var mid: float = (za + zb) * 0.5
			# The west stairs come down from the second floor into the alley at x -5.3..-3.7,
			# z -17.2..-9.2. The middle block's shopfront, fascia and awning on that side cut
			# straight through the flight, so that store is dropped rather than moved: the
			# stairs are the route the chapter is built around.
			if side < 0.0 and absf(mid + 15.0) < 0.6:
				bi += 1
				continue
			var span: float = absf(zb - za)
			var tone: String = ["6a6a60", "5e5e56", "726c60"][bi % 3]
			var xf: float = side * xw

			# ground floor: a shutter, its ribs, and the fascia band over it
			solid_box(Vector3(0.12, 3.0, span - 1.4), Vector3(xf - side * 0.05, 1.6, mid), "4a504e", false)
			var ribs := int(span / 0.55)
			for k in ribs:
				solid_box(Vector3(0.06, 0.045, span - 1.6),
					Vector3(xf - side * 0.12, 0.55 + 0.55 * float(k), mid), "2f3533", false)
			solid_box(Vector3(0.34, 0.55, span - 1.0), Vector3(xf - side * 0.16, 3.25, mid), "b9b1a0", false)

			# awning over the pavement, sagging the way canvas does
			var aw := solid_box(Vector3(1.05, 0.09, span - 1.8), Vector3(xf - side * 0.6, 2.86, mid),
				["2c4a63", "3a3f36", "5a3a33"][bi % 3], false)
			aw.rotation.z = side * 0.16

			# two storeys of windows between the awning and the ceiling
			for r in 2:
				var wy: float = 4.5 + float(r) * 1.9
				var cols := int(span / 2.4)
				for c in cols:
					var wz: float = za - 1.2 - float(c) * 2.4
					if wz < zb + 1.0:
						continue
					# the reveal sits back; jambs, head and sill stand proud of it
					solid_box(Vector3(0.26, 1.5, 1.35), Vector3(xf - side * 0.16, wy, wz), "14181c", false)
					solid_box(Vector3(0.12, 1.75, 0.13), Vector3(xf - side * 0.02, wy, wz - 0.74), tone, false)
					solid_box(Vector3(0.12, 1.75, 0.13), Vector3(xf - side * 0.02, wy, wz + 0.74), tone, false)
					solid_box(Vector3(0.13, 0.13, 1.62), Vector3(xf - side * 0.02, wy + 0.82, wz), tone, false)
					solid_box(Vector3(0.42, 0.12, 1.7), Vector3(xf - side * 0.18, wy - 0.82, wz), "8a8578", false)
					if (r + c + bi) % 2 == 0:
						# an air-conditioner, the most Hong Kong object there is
						solid_box(Vector3(0.5, 0.5, 0.78), Vector3(xf - side * 0.42, wy - 1.18, wz + 1.0), "8d8f86", false)
						solid_box(Vector3(0.46, 0.05, 0.68), Vector3(xf - side * 0.42, wy - 1.46, wz + 1.0), "5a5f57", false)
				# laundry pole under one storey
				if r == 0:
					solid_box(Vector3(0.9, 0.05, 0.05), Vector3(xf - side * 0.45, wy - 1.55, mid + 1.4), "9a9a90", false)

			# rainwater pipe at the block joint
			solid_box(Vector3(0.14, 7.4, 0.14), Vector3(xf - side * 0.18, 3.7, za - 0.35), "54564f", false)
			bi += 1

	# high cool fill, standing in for the sky the alley does not have
	for zc in [-4.0, -12.0, -20.0]:
		_light(Vector3(0.0, 7.2, zc), "8ea7c8", 0.8, 13.0)

	# three lamps over the pavement: the stretch from the gate to the steps had no light at all,
	# which is where the road read as a black trench
	for spec in [[Vector3(-STREET_HALF + 0.9, 3.1, -3.5), 1.7],
			[Vector3(STREET_HALF - 0.9, 3.1, -12.0), 1.5],
			[Vector3(-STREET_HALF + 0.9, 3.1, -20.5), 1.4]]:
		_light(spec[0], "ffc78e", spec[1], 7.5)
		solid_box(Vector3(0.3, 0.12, 0.3), spec[0] + Vector3(0, 0.28, 0), "3a3d3a", false)
		solid_box(Vector3(0.22, 0.05, 0.22), spec[0] + Vector3(0, 0.2, 0), "ffd9a8", false)

	# two sign blades on brackets, over the pavement
	var blades := [
		["res://assets/sign_store.png", Vector3(-STREET_HALF + 0.75, 5.3, -6.0), 2.6],
		["res://assets/sign_restaurant.png", Vector3(STREET_HALF - 0.75, 5.9, -16.0), 2.8],
	]
	for b in blades:
		var tex := load(String(b[0])) as Texture2D
		if tex == null:
			continue
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.emission_enabled = true
		m.emission_texture = tex
		m.emission_energy_multiplier = 1.4
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(1.0, 0.356) * float(b[2]) * 0.5
		pm.orientation = PlaneMesh.FACE_Z
		mi.mesh = pm
		mi.material_override = m
		mi.position = b[1]
		mi.rotation_degrees = Vector3(0, 90, 0)
		add_child(mi)
		solid_box(Vector3(0.85, 0.07, 0.07), b[1] + Vector3(0.42 * signf(b[1].x), 0.62, 0), "3d423d", false)


func _build_street() -> void:
	# ground
	# The alley's ground runs on past the gate and under the whole street beyond it. This is the
	# one floor in the level known to hold her up, so the street extends it rather than laying a
	# second slab of its own: a separate box built at the same height still dropped her, and the
	# only difference that mattered was which call created it.
	var ground := solid_box(
		Vector3(STREET_HALF * 2.0, 0.4, abs(Z_DOOR - Z_SOUTH) + 6.0 + 44.0),
		Vector3(0, -0.2, (Z_SOUTH + Z_DOOR) * 0.5 - 22.0),
		"3b444b", true, 0.28)
	ground.name = "Ground"

	# side walls
	for side in [-1.0, 1.0]:
		var wall := solid_box(
			Vector3(1.0, 9.4, abs(Z_DOOR - Z_SOUTH) + 6.0),
			Vector3(side * (STREET_HALF + 0.5), 4.7, (Z_SOUTH + Z_DOOR) * 0.5),
			"2f4f4a", true, 0.95)
		wall.name = "Wall%d" % int(side)

	# The alley used to stop dead four metres past the gate, and that wall is still what a player
# walks into on the way out: a 9.4 m slab across the full width, invisible from inside because
# it is behind the door frame, and the only thing lit out there. The street carries on past it
# now, so the end of the alley is the far block, not this.

	# The building envelope. Above the alley walls the block had nothing: from the roof you
	# could see over them into empty space, and the corridors had no back. These four walls
	# carry the building up to the deck, so the whole block is one enclosed structure.
	# Matched to the deck, not to the alley: the roof is 11.2 x 32 (x +-5.6, z 2 .. -30), so
	# the envelope walls sit flush with that edge. They were 42 m long, 12.6 wide and ran to
	# z -37.5, which made the brown shell overshoot the green roof on all four sides.
	solid_box(Vector3(0.6, 3.2, 32.0), Vector3(-5.9, 11.2, -14.0), "33443f", true, 0.95)
	solid_box(Vector3(0.6, 3.2, 32.0), Vector3(5.9, 11.2, -14.0), "33443f", true, 0.95)
	solid_box(Vector3(12.4, 3.2, 0.6), Vector3(0, 11.2, -30.3), "33443f", true, 0.95)
	# the back wall of the block, behind the spawn, closing the south end
	solid_box(Vector3(12.4, 12.6, 0.6), Vector3(0, 6.3, 2.3), "33443f", true, 0.95)


	# the broken waist-high beam — the vault.
	#
	# Only the collider lives here. Collision stays on the single clean box: ragged
	# colliders catch the capsule on the way over and turn a vault into a snag. The
	# beam's shape, its broken end and the rebar are dressing, in dress.gd.
	var barrier := solid_box(
		Vector3(STREET_HALF * 2.0, 0.85, 0.35),
		Vector3(0, 0.42, BARRIER_Z), "2f4f4a")
	barrier.name = "Barrier"


# ── A1: the rooftop and the second floor ─────────────────────────────────────
#
# The route the player takes, and the reason each piece exists:
#
#   deck  →  bulkhead door  →  stairwell down to 2F  →  C-corridor  →  far stair  →  alley
#
# The stairwell does not continue to the ground: the annexe below it came down, and the
# rubble is what forces the corridor. That is the whole shape of A1 — one descent, then a
# walk around the block to the only other way down.
## The city the roof looks out on: ruined blocks beyond the playable area, in the same flat
## pixel palette as the level. Nothing here is reachable — there is no floor between the
## parapet and these blocks, and no collider on them, so it is backdrop and only backdrop.
func _backdrop_city() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 90210
	var body_cols := ["1c2733", "222e3b", "18222d", "26313d"]
	# two bands either side, and one across the far end
	for band in range(3):
		var count := 16
		for i in range(count):
			var w := r.randf_range(6.0, 16.0)
			var d := r.randf_range(6.0, 14.0)
			var h := r.randf_range(12.0, 46.0)
			var x := 0.0
			var z := 0.0
			# The bands used to start at x ±26 and z -62, which put backdrop skyscrapers inside
			# the town: a 10.5 x 29 x 11.4 block landed at (52.6, 14.5, -58.7), right on the
			# playground crossing, and read as a black wall. The town runs x 40..70, z -35..-72,
			# so the bands now clear it with room for the blocks' own footprint.
			if band == 0:
				x = r.randf_range(-130.0, -84.0)
				z = r.randf_range(-95.0, 30.0)
			elif band == 1:
				x = r.randf_range(84.0, 130.0)
				z = r.randf_range(-95.0, 30.0)
			else:
				x = r.randf_range(-90.0, 90.0)
				z = r.randf_range(-150.0, -96.0)
			var col: String = body_cols[r.randi() % body_cols.size()]
			if r.randf() < 0.42:
				# ruined: half height, sheared top
				_slab(Vector3(w, h * 0.45, d), Vector3(x, h * 0.225, z), col, false)
				_slab(Vector3(w * 0.6, h * 0.2, d * 0.7),
					Vector3(x + w * 0.2, h * 0.55, z), col, false)
			else:
				_slab(Vector3(w, h, d), Vector3(x, h * 0.5, z), col, false)

	# Scorched ground: the whole backdrop sits on burnt earth, not in a void.
	_slab(Vector3(260.0, 0.2, 220.0), Vector3(0, 0.0, -60.0), "1b1714", false)
	_slab(Vector3(240.0, 0.16, 200.0), Vector3(0, 0.12, -60.0), "241d18", false)

	# Rubble across it: broken slabs and dust fields between the blocks.
	for i in range(120):
		var rx := r.randf_range(-118.0, 118.0)
		var rz := r.randf_range(-160.0, 36.0)
		var rw := r.randf_range(1.5, 7.0)
		var rh := r.randf_range(0.3, 2.2)
		_slab(Vector3(rw, rh, r.randf_range(1.5, 6.0)),
			Vector3(rx, 0.2 + rh * 0.5, rz),
			["2a241f", "322a23", "3a3129"][i % 3], false)

	# Smoke from six of the ruins: soft billboards, each puff a different size, fading with
	# height. Solid slabs read as dark boxes in the sky, not as smoke.
	var puff_tex := _puff_texture()
	for k in range(6):
		var sx := r.randf_range(-88.0, 88.0)
		var sz := r.randf_range(-140.0, -20.0)
		for j in range(9):
			var mi := MeshInstance3D.new()
			var qm := QuadMesh.new()
			var size := 9.0 + j * r.randf_range(4.0, 9.0)
			qm.size = Vector2(size, size * r.randf_range(0.8, 1.3))
			mi.mesh = qm
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			m.albedo_texture = puff_tex
			m.albedo_color = Color(0.16, 0.15, 0.14)
			m.albedo_color.a = clampf(0.42 - float(j) * 0.035, 0.10, 0.42)
			mi.material_override = m
			mi.position = Vector3(sx + j * 5.5 + r.randf_range(-3.0, 3.0),
				12.0 + j * 9.5, sz + r.randf_range(-4.0, 4.0))
			add_child(mi)

	# Fires in the ruins: four burning blocks, each with a light that actually falls on the
	# ground and its neighbours, so the backdrop has a source rather than only a silhouette.
	for k in range(4):
		var fx := r.randf_range(-80.0, 80.0)
		var fz := r.randf_range(-120.0, -40.0)
		var fy := r.randf_range(8.0, 26.0)
		for j in range(5):
			var fq := MeshInstance3D.new()
			var qm := QuadMesh.new()
			var fs := r.randf_range(6.0, 16.0)
			qm.size = Vector2(fs, fs * r.randf_range(1.0, 1.6))
			fq.mesh = qm
			var fm := StandardMaterial3D.new()
			fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			fm.albedo_texture = _puff_texture()
			fm.albedo_color = Color(1.0, 0.46, 0.13) if j % 2 == 0 else Color(1.0, 0.72, 0.28)
			fm.albedo_color.a = 0.75
			fq.material_override = fm
			fq.position = Vector3(fx + r.randf_range(-5.0, 5.0), fy + r.randf_range(-3.0, 6.0),
				fz + r.randf_range(-3.0, 3.0))
			add_child(fq)
		var fire := OmniLight3D.new()
		fire.light_color = Color("ff7a2a")
		fire.light_energy = 7.0
		fire.omni_range = 55.0
		fire.position = Vector3(fx, fy + 2.0, fz)
		add_child(fire)
		_fires.append(fire)

	# a pair of wrecks close enough to read as depth, still outside the parapet
	_slab(Vector3(22.0, 15.0, 12.0), Vector3(-22.0, 7.5, -34.0), "1a2430", false)
	_slab(Vector3(10.0, 6.0, 9.0), Vector3(20.0, 3.0, -40.0), "1a2430", false)


func _build_roof() -> void:
	var _roof_from := get_child_count()
	# Four slabs, not one: the single slab capped the stairwell, so the player stood on the
	# roof directly above her own stairs and could never enter them. The hole left open is
	# the bulkhead footprint (x 1.1..4.5, z -2.8..-9.1).
	# Four slabs cut to the bulkhead footprint (x 1.1..4.5, z -2.8..-9.1) — no tiling, no
	# infill ring. The tiled version left slivers between tiles and the opening, which is the
	# gap you could see the alley through; these edges are exact.
	var deck_col := "5b6b62"
	_slab(Vector3(11.2, 0.4, 4.8), Vector3(0, DECK_Y - 0.2, -0.4), deck_col, true, true)
	_slab(Vector3(11.2, 0.4, 20.9), Vector3(0, DECK_Y - 0.2, -19.55), deck_col, true, true)
	_slab(Vector3(6.7, 0.4, 6.3), Vector3(-2.25, DECK_Y - 0.2, -5.95), deck_col, true, true)
	_slab(Vector3(1.1, 0.4, 6.3), Vector3(5.05, DECK_Y - 0.2, -5.95), deck_col, true, true)
	if _roof_stage <= 1:
		return

	# parapet: 0.9 m, so the deck reads as a roof and not as a floor with a hole in it
	_slab(Vector3(0.34, 0.9, 32.0), Vector3(-5.45, DECK_Y + 0.45, -14.0), "485a52")
	_slab(Vector3(0.34, 0.9, 32.0), Vector3(5.45, DECK_Y + 0.45, -14.0), "485a52")
	_slab(Vector3(11.2, 0.9, 0.34), Vector3(0, DECK_Y + 0.45, 1.8), "485a52")
	_slab(Vector3(11.2, 0.9, 0.34), Vector3(0, DECK_Y + 0.45, -29.8), "485a52")
	if _roof_stage <= 2:
		return

	# Invisible blockers around the parapet. The parapet is 0.9 m and the body can jump
	# 0.55 m, so the edge was jumpable and the player could leave the level. These have no
	# mesh: they are collision only, standing 2.6 m high just outside the parapet line.
	for wall in [
		[Vector3(11.6, 9.0, 0.4), Vector3(0, DECK_Y + 4.5, 2.05)],
		[Vector3(11.6, 9.0, 0.4), Vector3(0, DECK_Y + 4.5, -30.05)],
		[Vector3(0.4, 9.0, 32.4), Vector3(-5.65, DECK_Y + 4.5, -14.0)],
		[Vector3(0.4, 9.0, 32.4), Vector3(5.65, DECK_Y + 4.5, -14.0)],
	]:
		_collider(wall[0], wall[1])

	# Concrete infill either side of the bulkhead: the bulkhead is 3.4 wide in an 11.2 m
	# deck, and without this there were two open slots beside it that you could walk into.
	# Boarded up with planks, not concrete: six boards each side, staggered in depth and
	# tone, the way a building gets closed off after it is condemned.
	solid_box(Vector3(0.18, 3.4, 7.4), Vector3(1.02, DECK_Y + 1.7, -5.9), "2a2118")
	solid_box(Vector3(0.18, 3.4, 7.4), Vector3(4.58, DECK_Y + 1.7, -5.9), "2a2118")
	for side in [-1.0, 1.0]:
		for b in range(6):
			var by := DECK_Y + 0.18 + float(b) * 0.26
			var bz := -3.0 - float(b) * 0.12
			_slab(Vector3(0.16, 0.24, 6.4), Vector3(1.02 if side < 0.0 else 4.58, by, -5.9),
				["6b5030", "7a5c38", "5e4629"][b % 3])
		# two uprights holding them
		for up in [-1.0, 1.0]:
			_slab(Vector3(0.14, 1.7, 0.16),
				Vector3(1.02 if side < 0.0 else 4.58, DECK_Y + 0.85, -5.9 + up * 2.9), "4a3a22")

	# A rim round the stairwell opening. The deck is tiled in 1.87 x 2.0 m squares and the
	# opening falls between tiles, which left slivers of daylight at its edges — the "gap
	# missing concrete". The rim covers them and frames the hole as a stairwell.
	_slab(Vector3(4.1, 0.55, 0.3), Vector3(2.8, DECK_Y + 0.27, -9.28), "5a6a62")
	_slab(Vector3(0.3, 0.55, 6.96), Vector3(0.95, DECK_Y + 0.27, -5.95), "5a6a62")
	_slab(Vector3(0.3, 0.55, 6.96), Vector3(4.65, DECK_Y + 0.27, -5.95), "5a6a62")
	if _roof_stage <= 4:
		return

	if _roof_stage <= 6:
		_bulkhead()
		return
	_bulkhead()
	_corridor()
	if _roof_stage <= 7:
		return
	_roof_props()
	_collapsed_annexe()

	# Everything on the roof can fade. Walking down the stairwell the camera sits outside
	# the shaft, so the kerbs, the bulkhead walls and the deck edge all cut across it — they
	# dissolve as the sight line passes through them rather than being deleted.
	for i in range(_roof_from, get_child_count()):
		var node := get_child(i)
		var mi := node as MeshInstance3D
		if mi == null:
			continue
		if mi.position.y < DECK_Y - 3.2:
			continue          # leave the corridor and the alley below alone
		var mat := mi.material_override as StandardMaterial3D
		if mat == null:
			continue
		# Register only. Setting TRANSPARENCY_ALPHA here put every roof slab in the
		# transparent pass, which is composited AFTER the character sprite — so the deck and
		# the parapets blended over her at full alpha and cut her off at the chest. Occluders
		# are hidden now, not tinted, so they stay opaque.
		mi.material_override = mat
		_fade.append(mi)


## A flight of stairs: decorative steps, and one sloped collider underneath.
##
## CharacterBody3D has no automatic step-up — a 0.32 m riser is a wall, and the first version
## of this stairwell was a wall the player could see through. The collider is therefore a
## ramp at 38 degrees (inside floor_max_angle) and the steps on top are dressing that does
## not collide.
func _stair_run(x0: float, x1: float, z_start: float, z_end: float,
		y_top: float, y_bottom: float, col: String) -> void:
	var steps := int(round(abs(y_top - y_bottom) / 0.32))
	var rise := (y_top - y_bottom) / float(steps)
	var dz := (z_end - z_start) / float(steps)
	var w := x1 - x0
	for i in range(steps):
		var y := y_top - rise * (i + 1)
		var z := z_start + dz * (i + 0.5)
		# NOT fadeable: the steps are scenery beside the walkway, and registering them meant the
		# camera-to-player line crossed their boxes from the alley and the treads vanished,
		# leaving a smooth ramp.
		_slab(Vector3(w, 0.32, abs(dz) + 0.04),
			Vector3((x0 + x1) * 0.5, y + 0.16, z), col, false, false)

	# the ramp: one box, pitched to the flight
	var dy := y_bottom - y_top
	var run := z_end - z_start
	var length := sqrt(dy * dy + run * run)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(w, 0.24, length)
	shape.shape = box
	body.add_child(shape)
	# Sunk by half its thickness plus a little: flush with the floor it leaves means the
	# ramp's leading edge is a 10 cm lip, and CharacterBody3D cannot climb a lip either.
	body.position = Vector3((x0 + x1) * 0.5, (y_top + y_bottom) * 0.5 - 0.20,
		(z_start + z_end) * 0.5)
	# Pitch from the rise over the RUN, never over dz: dz is negative for a flight heading
	# north, and atan2(dy, dz) then returns ~141 degrees — the box lands almost upside down
	# with its walkable face pointing at the floor. That is why the first ramp was a wall.
	# Sign follows the direction of travel: +Z_local must point down the slope, so the pitch
	# is atan2(-dy, run) with the SIGNED run. Using abs(run) works only for a flight heading
	# north; a southward flight (the west stairs) came out at the wrong tilt and stood up
	# across the alley as a black slab.
	var pitch := rad_to_deg(atan2(-dy, run))
	body.rotation_degrees = Vector3(pitch, 0, 0)
	add_child(body)

	# No visible ramp: it was a pale 8 m slab that covered the treads and read as a smooth
	# wedge swallowing the shopfronts behind it. The treads are contiguous and sit proud of the
	# collider, so they are the visible staircase.


## The roof bulkhead: four walls, a door opening on the deck side, and the stairwell inside.
func _bulkhead() -> void:
	var c := "35463f"
	# open on the west (deck) side: a closed bulkhead walls the stairwell off from the
	# deck the player is standing on, which is what the first version did — she could see
	# the stairs and never reach them. Jambs only, so it still reads as a doorway.
	solid_box(Vector3(0.35, 3.0, 0.9), Vector3(1.1, DECK_Y + 1.5, -3.2), c)
	solid_box(Vector3(0.35, 3.0, 0.9), Vector3(1.1, DECK_Y + 1.5, -8.7), c)
	solid_box(Vector3(0.35, 3.0, 6.4), Vector3(4.5, DECK_Y + 1.5, -5.9), c)
	solid_box(Vector3(3.8, 3.0, 0.35), Vector3(2.8, DECK_Y + 1.5, -9.1), c)
	# door head, so the opening reads as a doorway rather than a missing wall
	solid_box(Vector3(3.8, 0.7, 0.35), Vector3(2.8, DECK_Y + 2.65, -2.7), c)
	solid_box(Vector3(4.2, 0.35, 6.9), Vector3(2.8, DECK_Y + 3.15, -5.9), "2d3d38")
	# the door leaf, hanging open against the outside wall
	solid_box(Vector3(0.12, 2.2, 1.4), Vector3(1.2, DECK_Y + 1.1, -4.0), "4a5c50")
	# stairwell: deck down to the second floor, ending on a landing that meets the corridor
	_fireplace(Vector3(-0.9, DECK_Y + 0.02, -27.9))
	# the table on the other side of the fire, opposite where she sleeps
	_roof_table(Vector3(1.25, DECK_Y, -27.9))

	_stair_run(1.35, 4.25, -2.7, -7.1, DECK_Y, FLOOR2_Y, "4a5a52")
	# concrete kerbs: solid, visible, waist high — the flight and its landing had nothing
	# along the open sides, so one wrong step dropped you into the alley
	_slab(Vector3(0.28, 5.6, 6.4), Vector3(1.24, 6.9, -5.9), "5a6a62")
	_slab(Vector3(0.28, 5.6, 6.4), Vector3(4.36, 6.9, -5.9), "5a6a62")


## The C: north along the east side, across the far end, back south along the west side,
## to the only staircase that reaches the ground.
func _corridor() -> void:
	var slab := "43544c"
	var rail := "2b3a35"
	# east run — starts behind the stairwell landing
	solid_box(Vector3(4.1, 0.3, 19.1), Vector3(3.4, FLOOR2_Y - 0.15, -18.75), slab)
	# the floor turns out to meet the flight's foot at the east end
	solid_box(Vector3(4.1, 0.3, 2.2), Vector3(3.4, FLOOR2_Y - 0.15, -8.2), slab)
	# and again at the foot of the flight: the stair is 2.9 m wide (x 1.35..4.25) but the
	# corridor floor only starts at x 3.55, so the west 2.2 m of the landing was open air and
	# she dropped straight through it to the alley.
	solid_box(Vector3(2.2, 0.3, 2.6), Vector3(2.45, FLOOR2_Y - 0.15, -9.9), slab)


	# ── the second floor is lost ──────────────────────────────────────────────
	# The corridor caved in. Rubble fills each leg so the floor cannot be walked: the
	# east stair and its platform still reach the second floor, but there is no route on.
	_rubble(1.35, 5.45, -10.2, -13.6, FLOOR2_Y)
	_rubble(-5.45, 3.55, -27.4, -29.6, FLOOR2_Y)
	_rubble(-5.45, -3.55, -17.6, -21.2, FLOOR2_Y)

	# broken parapets round the east stair's platform: gaps at the courtyard edge, so the
	# drop to the first floor is a jump she can take
	_broken_wall(1.5, -8.2, 2.1, true, FLOOR2_Y)
	_broken_wall(2.8, -7.15, 2.8, false, FLOOR2_Y)
	_broken_wall(5.3, -8.2, 2.1, true, FLOOR2_Y)
	# north cross
	solid_box(Vector3(9.07, 0.3, 1.9), Vector3(-0.915, FLOOR2_Y - 0.15, -28.8), slab)
	# west run
	solid_box(Vector3(1.9, 0.3, 11.4), Vector3(-4.5, FLOOR2_Y - 0.15, -22.4), slab)

	# railings on the inner edge, with the stair openings left clear
	# starts south of the landing mouth, not at it: the original span began at z -9.6 and
	# closed the only way off the stairwell onto the corridor
	_railing(Vector3(3.62, FLOOR2_Y, -18.45), 18.5, true)
	_collider(Vector3(0.2, 1.3, 18.3), Vector3(3.62, FLOOR2_Y + 0.65, -18.5))
	_railing(Vector3(0.0, FLOOR2_Y, -27.72), 7.24, false, false)
	_collider(Vector3(7.04, 1.3, 0.2), Vector3(0, FLOOR2_Y + 0.65, -27.72))
	_railing(Vector3(-3.62, FLOOR2_Y, -23.3), 8.85, true)
	_collider(Vector3(0.2, 1.3, 8.65), Vector3(-3.62, FLOOR2_Y + 0.65, -23.35))


	# doors and air-conditioners along the building wall, the way a Wo Che balcony reads:
	# the corridor is a walkway in front of somebody's flat, not a ledge in space
	var dz := -11.0
	while dz > -28.0:
		solid_box(Vector3(0.12, 2.0, 0.95), Vector3(5.42, FLOOR2_Y + 1.0, dz), "2f3b38", false)
		solid_box(Vector3(0.16, 2.1, 0.08), Vector3(5.40, FLOOR2_Y + 1.05, dz - 0.52), "4e5f58", false)
		if rng.randf() < 0.6:
			solid_box(Vector3(0.3, 0.55, 0.75), Vector3(5.35, FLOOR2_Y + 0.9, dz + 1.5), "6d7a72", false)
		dz -= 3.4

	# failing strip lights along the corridor, so the C can be read at night
	for i in range(4):
		var lz := -10.5 - float(i) * 5.0
		_light(Vector3(4.5, FLOOR2_Y + 2.1, lz), "bcd2c4", 0.9, 6.0)
	_light(Vector3(0.0, FLOOR2_Y + 2.1, -28.8), "bcd2c4", 0.8, 6.5)
	_light(Vector3(-4.5, FLOOR2_Y + 2.1, -23.0), "bcd2c4", 0.8, 6.5)

	# The corridor is indoors: a roof over it, so the second floor is a closed way round the
	# block rather than a walkway hanging in the night. The alley below keeps its own ceiling.
	_box_roof(Vector3(11.4, 0.35, 21.8), Vector3(0, 8.9, -19.3))
	_box_roof(Vector3(2.2, 0.3, 12.0), Vector3(-4.5, 8.6, -22.0))

	# Solid back wall along the corridor's outer edge: she can jump 1.1 m and the railing is
	# 1 m, so a railing alone never contained her. This is the building's wall, and the
	# corridor is enclosed by it.
	_slab(Vector3(0.7, 2.6, 17.0), Vector3(5.85, FLOOR2_Y + 1.3, -21.2), "3d4d47")
	_slab(Vector3(0.7, 2.6, 11.4), Vector3(-5.85, FLOOR2_Y + 1.3, -23.0), "3d4d47")
	_slab(Vector3(11.2, 2.6, 0.35), Vector3(0, FLOOR2_Y + 1.3, -28.95), "3d4d47")

	# Back wall at the corridor's rear end, with the landing doorway cut into it: the run
	# had nothing behind her there, which is where she reversed out.
	_slab(Vector3(0.7, 2.6, 6.6), Vector3(5.75, FLOOR2_Y + 1.3, -5.9), "3d4d47")
	_slab(Vector3(0.35, 2.4, 1.6), Vector3(1.15, FLOOR2_Y + 1.2, -3.6), "3d4d47")

	# Stair hall wall, as in the plan: the flight sits in its own bay, entered through a
	# doorway at the north end rather than straight off the walkway.

	# the far staircase: the only way down, landing north of the vault beam. The flight sits
	# on a solid stringer so it reads as stairs in the world and not as floating air.
	_stair_run(-5.3, -3.7, -17.2, -9.2, FLOOR2_Y, 0.0, slab)
	# The west flight is closed off. Walking up it kept firing a transition, so rather than
	# chase the trigger the stairs are blocked at the foot with a rubble pile: the alley end of
	# the flight is unreachable, and the blocked route reads as part of the ruin.
	_rubble(-5.45, -3.35, -11.8, -9.0, 0.9)
	_slab(Vector3(2.1, 0.9, 0.25), Vector3(-4.4, 1.35, -12.0), "5a6a62")
	_slab(Vector3(1.9, 0.3, 1.4), Vector3(-4.5, FLOOR2_Y - 0.15, -17.5), slab, true, false)
	# newel posts at the head, so the opening is legible from the corridor
	_slab(Vector3(0.18, 1.1, 0.18), Vector3(-3.75, FLOOR2_Y + 0.55, -17.0), "2b3a35")
	_slab(Vector3(0.18, 1.1, 0.18), Vector3(-5.25, FLOOR2_Y + 0.55, -17.0), "2b3a35")


## What the annexe did when it came down: rubble where a direct descent used to be, which
## is the fiction that makes the corridor necessary rather than decorative.
func _collapsed_annexe() -> void:
	for i in range(7):
		var w := 0.9 + float(i % 3) * 0.45
		solid_box(Vector3(w, 0.8 + float(i % 2) * 0.5, 1.0 + float(i % 3) * 0.4),
			Vector3(2.7 + float(i % 4) * 0.55 - 0.8, 0.5 + float(i % 2) * 0.45,
				-7.4 - float(i) * 0.55), "5b6a63")


## Deck dressing: broken furniture, planks, a fire ring. The brief asked for a rooftop that
## looks lived in and given up on, not an empty slab.
func _roof_props() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 4127
	# Boards, not sheets: 50 mm thick, 240 mm wide, in muted timber tones. The first version
	# was 0.5-1.5 m wide and 6-16 cm thick, which rendered as bright orange paper lying on
	# the deck. Scattered loose, with one stack and a couple propped up.
	var woods := ["4a3f30", "574632", "3f362a", "63513a"]
	for i in range(14):
		var length := r.randf_range(1.4, 3.0)
		var yaw := r.randf_range(-40.0, 40.0)
		_board(Vector3(r.randf_range(-4.2, 4.2), DECK_Y + 0.03, r.randf_range(-27.0, -1.5)),
			Vector3(0.24, 0.05, length), Vector3(0, yaw, 0), woods[i % 4])
	# a stack by the west kerb
	for i in range(4):
		_board(Vector3(-3.6 + r.randf_range(-0.1, 0.1), DECK_Y + 0.05 + float(i) * 0.055,
			-13.4 + r.randf_range(-0.15, 0.15)),
			Vector3(0.24, 0.05, 2.4), Vector3(0, 8.0 + float(i) * 3.0, 0), woods[i % 4])
	# two propped against the parapet
	_board(Vector3(-5.05, DECK_Y + 0.55, -8.2), Vector3(0.24, 0.05, 1.5),
		Vector3(0, 12.0, 62.0), woods[1])
	_board(Vector3(-4.95, DECK_Y + 0.5, -9.1), Vector3(0.24, 0.05, 1.4),
		Vector3(0, -18.0, 58.0), woods[3])

	# a table on its side, a chair with one leg
	solid_box(Vector3(1.4, 0.08, 0.9), Vector3(-3.4, DECK_Y + 0.7, -12.6), "6f5c46")
	solid_box(Vector3(0.09, 0.75, 0.09), Vector3(-3.4, DECK_Y + 0.36, -12.9), "5e4f3d")
	solid_box(Vector3(0.5, 0.5, 0.5), Vector3(3.9, DECK_Y + 0.25, -16.2), "5a4c3c")
	# the fire ring the character wakes beside
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.42
	torus.outer_radius = 0.58
	ring.mesh = torus
	ring.material_override = _mat("4a4440", 0.95)
	ring.position = Vector3(-2.6, DECK_Y + 0.08, -6.6)
	add_child(ring)
	solid_box(Vector3(0.9, 0.25, 0.9), Vector3(-2.6, DECK_Y + 0.12, -6.6), "3a3530")

	# The deck is night: without its own light it is a black plane. The fire carries the
	# spawn, a cold fill picks the parapet out, and the corridor gets failing strip lights.
	# Every one of them flickers (see _tick_lights): a roof lit by steady lamps read as a
	# studio, not as a fire on a tenement.
	_roof_lamps.append({"node": _light(Vector3(-2.6, DECK_Y + 1.2, -6.6), "ff9a4a", 12.0, 24.0), "base": 12.0, "phase": 0.0})
	_roof_lamps.append({"node": _light(Vector3(0.0, DECK_Y + 5.0, -14.0), "8fa8cc", 5.0, 46.0), "base": 5.0, "phase": 2.1})
	for i in range(4):
		_roof_lamps.append({
			"node": _light(Vector3(-3.4 if i % 2 == 0 else 3.4, DECK_Y + 2.4, -10.0 - float(i) * 5.4),
				"ffd7a8", 5.0, 16.0),
			"base": 5.0,
			"phase": 0.9 + float(i) * 1.4,
		})
	_roof_lamps.append({"node": _light(Vector3(0.0, DECK_Y + 3.0, -22.0), "8aa0c0", 1.6, 24.0), "base": 1.6, "phase": 3.3})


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
	if start_mode == "2f":
		player.position = Vector3(4.4, FLOOR2_Y + 0.9, -20.0)
		_checkpoint = player.position

	elif start_mode == "roof":
		# wakes on the deck beside the fire ring; ?start=alley keeps the alley spawn the
		# existing twenty-eight tests were written against
		player.position = Vector3(-3.15, DECK_Y + 0.9, -27.6)
		_checkpoint = player.position

	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.44
	cap.height = 1.7
	player.floor_max_angle = 50.0
	shape.shape = cap
	player.add_child(shape)

	sprite = Sprite3D.new()
	sprite.texture = load(PLAYER_SHEET_NOPACK if ResourceLoader.exists(PLAYER_SHEET_NOPACK) else PLAYER_SHEET)
	sprite.pixel_size = 0.028
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.hframes = 8          # eight headings
	sprite.vframes = 23         # walk 0-8, run 9-16, jump 17-21, idle 22
	sprite.frame = 12 + 1       # heading 4 (away from camera), middle frame
	# The seated pose gets its own node. Re-using the 23-row atlas sprite kept a stale frame
	# and drew her as a fragment, however the frame index and grid were set.
	sleep_sprite = Sprite3D.new()
	sleep_sprite.texture = load("res://assets/player_sleep.png")
	sleep_sprite.pixel_size = 0.028
	sleep_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sleep_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sleep_sprite.hframes = 1
	sleep_sprite.vframes = 1
	sleep_sprite.centered = false      # feet on her origin, so she sits on the deck
	# turned toward the fire instead of square to the camera: a flat sprite cannot face a
	# direction without becing edge-on, so it is yawed far enough to read as a three-quarter
	# view of her back and shoulders
	# square to the camera, not yawed toward the fire: a fixed 58 degrees left her drawn
	# three-quarter and, from the chase camera, half-turned away from the player
	sleep_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sleep_sprite.rotation_degrees = Vector3.ZERO
	sleep_sprite.position = Vector3(0, -0.85, 0)
	sleep_sprite.visible = false
	player.add_child(sleep_sprite)

	# the line she says before waking, floating over her
	# A thought bubble rather than bare floating text: a pixel cloud with a black outline and
	# two trailing circles running down toward her head, the way the reference draws it.
	sleep_bubble = Sprite3D.new()
	sleep_bubble.texture = load("res://assets/dream_bubble.png")
	sleep_bubble.pixel_size = 0.0057          # 456 x 236 px, about 2.6 m
	sleep_bubble.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sleep_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sleep_bubble.no_depth_test = true
	sleep_bubble.render_priority = 99
	sleep_bubble.position = Vector3(0.42, 2.05, 0)
	sleep_bubble.visible = false
	player.add_child(sleep_bubble)

	# The words are baked into the cloud texture (scripts/build_dream_bubble.py): a Label3D
	# antialiases, which inside a pixel-drawn cloud reads as a sticker rather than part of
	# the art, and it also cannot be bolded without a bold face. There is no separate text
	# node any more.
	sleep_words = null
	if start_mode == "roof":
		_sleeping = true
		sprite.visible = false
		sleep_sprite.visible = false   # second 2D character, retired with the sheet
		if sleep_words:
			sleep_words.visible = true
		if sleep_bubble:
			sleep_bubble.visible = true
	# Her sprite is drawn without a depth test while she is on the roof or the second floor.
	# Depth-tested, so a beam, a crate or a parapet hides the part of her that is behind it.
	# It used to be drawn with no depth test at all, which put her legs in front of the beam she
	# was standing behind — the whole body visible through solid timber.
	#
	# The reason it was ever off: deck slabs and roofs cut her in half from above. Those are
	# handled by the fade system now (_may_fade / _fade), which turns the offending slab
	# transparent while she is behind it, so they no longer need to be ignored wholesale.
	_sprite_front = StandardMaterial3D.new()
	_sprite_front.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_sprite_front.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sprite_front.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite_front.albedo_texture = sprite.texture
	_sprite_front.no_depth_test = false
	sprite.render_priority = 100   # drawn after the voxel shell, not interleaved with it
	sprite.material_override = _sprite_front
	_set_sheet(has_pack)
	_build_character_model()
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
		m.albedo_texture = load("res://assets/relic_closed.png")   # shut: no print before the pickup
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.4
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		face.material_override = m
		face.rotation_degrees = Vector3(0, yaw, 0)
		relic.add_child(face)

	# A quest beacon: a small sprite that pulses, so the locket reads as "this one" from across
	# the floor. It is a sprite rather than a light on purpose — a second light source here
	# would change the room's lighting, and the brief is an indicator, not illumination.
	relic_glow = Sprite3D.new()
	# a plain white dot — not the locket art: using the locket as the beacon put the family print
	# on the prop, which is the one thing that must not be visible before she picks it up
	relic_glow.texture = load("res://assets/beacon_white.png")
	relic_glow.pixel_size = 0.0032      # 0.2 m across: a marker, not a lamp
	relic_glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	relic_glow.no_depth_test = true
	relic_glow.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	relic_glow.modulate = Color(1.0, 1.0, 1.0, 0.0)     # white, per the brief: a marker, not a warm glow
	relic_glow.position = Vector3(0, 0.02, 0)
	relic.add_child(relic_glow)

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
	_scrap_label = Label.new()
	_scrap_label.add_theme_font_size_override("font_size", 20)
	_scrap_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.35))
	_scrap_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	_scrap_label.add_theme_constant_override("outline_size", 6)
	_scrap_label.position = Vector2(20, 118)
	_scrap_label.visible = false
	guidance.add_child(_scrap_label)
	# Spawning in god mode is for looking at the world, so the key legend is not shown then.
	if not _god:
		_build_controls_hint()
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
		"locket":
			# P3: a dismissed card could not be reopened — two later runs dismissed it inside two
			# seconds with nothing revealed and had no way back. The bag is the only thing that
			# holds the card, so using the locket reads it again.
			if memory != null and not memory.is_open:
				memory.open()
				events.log_event("memory_reopened", {})
		"torch":
			# The torch is a light, not a consumable: using it again puts it away, which is why
			# it toggles rather than removing itself from the bag.
			var lit: bool = not bool(inventory.is_active("torch"))
			inventory.set_active("torch", lit)
			_set_torch(lit)
			events.log_event("torch_on" if lit else "torch_off", {})
	_after_item_used()

func _after_item_used() -> void:
	if bag_screen:
		bag_screen.refresh()
	_publish_state(true)

## ── the torch ───────────────────────────────────────────────────────────
## A rubber torch from the south store: use it in the bag and it becomes the light source,
## carried at her shoulder and pointed wherever she is facing. The level is lit for daylight, so
## the only places it earns its place are the ones with a roof over them — the shaft and the
## corridor under the roof — which is also where a player without it is walking blind.
##
## The beam follows her travel rather than the camera: in the alley the camera is fixed side-on,
## and a light that pointed where the camera looked would shine into a wall she is walking past.
var _torch: SpotLight3D
var _torch_dir := Vector3(0.0, 0.0, -1.0)

func _set_torch(on: bool) -> void:
	if player == null:
		return
	if on and _torch == null:
		_torch = SpotLight3D.new()
		_torch.light_color = Color(1.0, 0.93, 0.76)
		_torch.light_energy = 4.0
		_torch.spot_range = 16.0
		_torch.spot_angle = 34.0
		_torch.spot_angle_attenuation = 0.6
		_torch.spot_attenuation = 1.2
		# No shadows: the beam is a readability aid in two dark rooms, and a shadow-casting
		# spotlight is the most expensive light in the renderer.
		_torch.shadow_enabled = false
		player.add_child(_torch)
		_torch.rotation_degrees = Vector3.ZERO
		if camera != null:
			_torch_dir = -camera.global_transform.basis.z
	if _torch != null:
		_torch.visible = on
	_tick_torch(0.0)

func _torch_on() -> bool:
	return _torch != null and _torch.visible

func _tick_torch(delta: float) -> void:
	if _torch == null or not _torch.visible or player == null:
		return
	var v := Vector2(player.velocity.x, player.velocity.z)
	if v.length() > 0.25:
		var want := Vector3(v.x, 0.0, v.y).normalized()
		_torch_dir = _torch_dir.lerp(want, clampf(delta * 8.0, 0.0, 1.0)).normalized()
	var head: Vector3 = player.global_position + Vector3(0.0, 1.35, 0.0) + _torch_dir * 0.34
	_torch.global_position = head
	_torch.look_at(head + _torch_dir, Vector3.UP)

## The merchants' side of the loop: their line appears when she is close enough to talk, and
## walking away closes the counter rather than leaving a shop open across the street.
func _build_trade_hint() -> void:
	# The merchant's line is a speech bubble from the pack the user supplied, drawn in screen
	# space over his head rather than baked into the HUD strip: it reads as him talking, and it
	# disappears with him when she walks away.
	_bubble = NinePatchRect.new()
	_bubble.texture = load("res://assets/ui/speech_bubble.png")
	_bubble.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bubble.patch_margin_left = 10
	_bubble.patch_margin_right = 10
	_bubble.patch_margin_top = 10
	_bubble.patch_margin_bottom = 14
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.visible = false

	_bubble_label = Label.new()
	_bubble_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bubble_label.offset_left = 10
	_bubble_label.offset_right = -10
	_bubble_label.offset_top = 8
	_bubble_label.offset_bottom = -16
	_bubble_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble_label.add_theme_font_size_override("font_size", 15)
	_bubble_label.add_theme_color_override("font_color", Color("2a241d"))
	_bubble_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.add_child(_bubble_label)

	var layer := CanvasLayer.new()
	layer.layer = 9
	add_child(layer)
	layer.add_child(_bubble)


func _tick_trade() -> void:
	if trade_screen == null or player == null:
		return
	var best := -1
	var best_d := 4.6
	for i in _merchants.size():
		var m: Dictionary = _merchants[i]
		var p: Vector3 = m["pos"]
		var d := Vector2(player.position.x - p.x, player.position.z - p.z).length()
		if d < best_d:
			best_d = d
			best = i
	_near_merchant = best
	if trade_screen.is_open:
		_bubble.visible = false
		# walking away closes the counter — except for the ?demo=counter view, which opens it
		# from the alley on purpose to be photographed
		if best < 0 and not _web_query().contains("demo=counter"):
			trade_screen.close()
		return
	if best >= 0 and not frozen and not ended:
		var shop: Dictionary = _merchants[best]["shop"]
		_bubble_label.text = String(shop.get("greeting", "Hello, do you need something?"))
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			var head: Vector3 = _merchants[best]["pos"] + Vector3(0.0, 2.1, 0.0)
			# behind her, the projection lands somewhere unrelated on screen, so the bubble
			# only exists while he is actually in front of the camera
			if cam.is_position_behind(head):
				_bubble.visible = false
				return
			var sp := cam.unproject_position(head)
			_bubble.size = Vector2(230, 92)
			_bubble.position = sp - Vector2(_bubble.size.x * 0.5, _bubble.size.y + 6)
		_bubble.visible = true
	else:
		_bubble.visible = false


## Returns false when she is not at a counter, so E can fall through to other interactions.
func _try_trade() -> bool:
	if _near_merchant < 0 or trade_screen == null:
		return false
	# A fade caught mid-way (the gate hop is one) freezes with `frozen`, and the counter sits
	# under the fade layer. Opening the shop then showed the whole panel at whatever alpha the
	# fade had reached - a third brightness, with icons that read as empty slots. Clear it first.
	if _fade_phase != "":
		_fade_p = 0.0
		_fade_phase = ""
		_hold_kind = ""
		if _fade_rect:
			_fade_rect.visible = false
		frozen = false
	trade_screen.open(_merchants[_near_merchant]["shop"])
	_bubble.visible = false
	return true


func _on_trade_closed() -> void:
	_publish_state(true)

func _build_inventory() -> void:
	var loot_layer := CanvasLayer.new()
	loot_layer.layer = 6
	add_child(loot_layer)
	loot_list = LootList.new()
	loot_list.set_anchors_preset(Control.PRESET_FULL_RECT)
	loot_layer.add_child(loot_list)
	inventory = Inventory.new()
	bag_screen = BagScreen.new()
	bag_screen.setup(inventory)
	bag_screen.item_used.connect(_on_item_used)
	add_child(bag_screen)

	# the counter, and the money to use at it
	trade_screen = TradeScreen.new()
	trade_screen.setup(inventory)
	trade_screen.closed.connect(_on_trade_closed)
	add_child(trade_screen)
	# The shopkeepers town_npcs.gd already puts in the two shops — read from its spots rather
	# than copied, so a moved merchant moves the counter with him. Order matches that array:
	# 0 is the food shop (north, z -63), 1 is the tools shop (south, z -47).
	var spots: Array = TownNpcs.MERCHANT_SPOTS
	_merchants = [
		{"pos": spots[0]["pos"], "shop": Shop.shop_north()},
		{"pos": spots[1]["pos"], "shop": Shop.shop_south()},
	]
	_build_trade_hint()
	# ?door=1 opens the gate at boot: the doorway could otherwise only be tested by playing all
	# the way to the locket, which is why a doorway bug survived in the first place.
	if _web_query().contains("door=1"):
		door_open = true
		if door_shape:
			door_shape.disabled = true
	# a shop demo state, so the counter can be photographed with both sides populated
	if _web_query().contains("demo=shop") or _web_query().contains("demo=counter"):
		inventory.add_n("wood", 2)
		inventory.add_n("scrap", 1)
	# ?endcard=1 raises the card at boot: the highway is a 3-minute walk past the woodland and a
	# spawn there does not boot (the world only assembles on the gate), so the card is checked
	# directly and the position trigger is left as the arithmetic it is.
	if _web_query().contains("endcard=1"):
		call_deferred("_show_endcard")
	if _web_query().contains("demo=counter"):
		# open the counter without travelling to the town: the town build is 178 MB of
		# geometry and a boot that has to build it takes longer than the harness budget,
		# which is a cost of the screenshot, not of the feature
		trade_screen.open(Shop.shop_north())

func _build_memory() -> void:
	memory = MemoryOverlay.new()
	add_child(memory)

func _build_door() -> void:
	# A pair of leaves that part in the middle, like a tenement entrance. It was one
	# slab hinged on its left edge, which swings like a garage and hides the opening
	# behind the wall on the far side.
	door = Node3D.new()
	door.position = Vector3(0, 0, Z_DOOR - 0.01)
	door.name = "Door"
	add_child(door)

	# The opening is 2.60 wide and the leaves sat exactly inside it, so from anywhere but
	# dead centre the near wall face framed them and a dark reveal showed down one side.
	# They now overhang the jambs by 0.12 and the lintel by 0.13, which the masonry hides.
	var half := 1.52
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.name = "Leaf%s" % ("L" if side < 0.0 else "R")
		pivot.position = Vector3(side * half, 0, 0)
		door.add_child(pivot)

		var leaf := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(half, 2.95, 0.14)
		leaf.mesh = bm
		leaf.material_override = _mat("5c5850", 0.92)
		leaf.position = Vector3(-side * half * 0.5, 1.475, 0)
		pivot.add_child(leaf)

		Dress.new().dress_door(pivot, half, -side)

	# permanent masonry either side of the opening and above it
	_collider(Vector3(4.20, 9.00, 0.60), Vector3(-3.40, 4.50, Z_DOOR - 0.30))
	_collider(Vector3(4.20, 9.00, 0.60), Vector3(3.40, 4.50, Z_DOOR - 0.30))
	_collider(Vector3(2.60, 6.25, 0.60), Vector3(0, 5.875, Z_DOOR - 0.30))

	door_shape = _collider_at(Vector3(3.04, 2.95, 0.30), Vector3(0, 1.475, Z_DOOR))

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
## A full-screen black rect, above the HUD, that the level changes fade through.
## Pull the camera in until nothing stands between it and her shoulder.
##
## The chase camera trails 7.6 m and the level is full of masonry thinner than that: the gate,
## the bulkhead, the stair walls. Without this the camera sits inside a wall and the player sees
## the inside of a box while their footsteps keep playing.
func _pull_camera_in(desired: Vector3) -> Vector3:
	if player == null:
		return desired
	var from: Vector3 = player.position + Vector3(0, 1.5, 0)
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, desired)
	q.collide_with_areas = false
	q.exclude = [player.get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return desired
	var back: Vector3 = (from - desired).normalized()
	return (hit["position"] as Vector3) + back * 0.45


## A plain black rect over the world for the door transition. Deliberately not part of the
## fade machine: it has two states and a tween, and nothing else can leave it stuck on.
var _gate_veil: ColorRect

func _build_gate_veil() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	_gate_veil = ColorRect.new()
	_gate_veil.color = Color(0, 0, 0, 0)
	_gate_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gate_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_gate_veil)


## The opening instruction card: which keys move her, shown while she is still asleep at the
## fire and gone the moment she wakes. Drawn as a texture (scripts/build_controls_hint.py) so the
## text sits on the same pixel grid as the rest of the game.
var controls_hint: TextureRect
var _hint_pages: Array[Texture2D] = []
var _hint_page := 0
var _hint_t := 0.0

func _build_controls_hint() -> void:
	var tex := load("res://assets/controls_hint.png") as Texture2D
	if tex == null:
		return
	controls_hint = TextureRect.new()
	controls_hint.texture = tex
	controls_hint.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	controls_hint.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	controls_hint.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	controls_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	controls_hint.size = Vector2(588, 267)     # the card is 784x356; three quarters keeps it
	controls_hint.position = Vector2(-294, -134)  # inside the 960x540 frame without crowding
	controls_hint.mouse_filter = Control.MOUSE_FILTER_STOP
	# clicking the card flips the page: TAB belongs to the browser, which uses it to move focus
	# and never delivers it to the canvas
	controls_hint.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_set_hint_page(1 - _hint_page))
	controls_hint.visible = false
	_hint_pages = [tex]
	var tex2 := load("res://assets/controls_hint2.png") as Texture2D
	if tex2:
		_hint_pages.append(tex2)
	var host: Node = guidance.get_parent() if guidance else self
	host.add_child(controls_hint)


## The ground of the street, laid down at boot.
##
## The rest of the canyon is assembled on approach, but the floor cannot be: the alley's paving
## stops at the gate, so a frame spent with no collider out there drops her into the void — and
## once she is falling, the street assembles behind her and she never lands. One box, always.
## The floor top is y 0.0, not 0.9: that is where the alley's own ground sits (a 0.4 m slab
## centred at -0.2), and the player's origin is the capsule's centre, so she stands at 0.85.
## Building the street on 0.9 put a 0.9 m step across the doorway and she fell off the edge.
## Two lamps at the gate. The level has 35 lights and none of them is between z -30 and -39, so
## the doorway was the one pitch-black stretch in it: the alley is lit for dusk and the town's
## light only ramps in from z -36. Opening the gate showed nothing but black, which reads as the
## game having hung on the door.
## The passage street meets the town platform in a 0.9 m riser at x ~31 (measured: y 1.1 up to
## x 30, y 2.0 from x 32). That ledge is what stops her at x 23.96 -> 31 rather than letting her
## walk into the town. Five shallow treads join the two levels: 0.18 rise, 0.8 tread, the width of
## the street, finishing flush with the platform at x 30.6.
func _build_passage_ramp() -> void:
	for i in 5:
		var top: float = 1.10 + 0.18 * float(i + 1)
		solid_box(Vector3(0.95, 0.22, 12.0),
			Vector3(27.4 + 0.8 * float(i), top - 0.11, -55.7), "6d6a63", true)


func _build_gate_lamps() -> void:
	_light(Vector3(0.0, 3.55, -31.4), "ffcf94", 3.4, 8.5)     # inside, over the threshold
	_light(Vector3(0.0, 3.20, -35.2), "ffd7a8", 2.6, 9.0)     # out in the street, first metres


func _build_gate_floor() -> void:
	solid_box(Vector3(14.0, 1.0, 38.0), Vector3(0, -0.5, -52.5), "282c2c", true)
	# (the alley ground now reaches under the street as well; this is the shoulder at the door)


## The street is assembled the first time she gets near the gate, not at boot.
##
## It is several hundred meshes and four lights — enough that building it up front pulled the
## whole level's frame rate down, and the suite measures game time against wall clock, so a
## third of the speed meant a third of the distance walked and three stair tests fell short.
## Nothing on the roof or in the corridors needs it loaded.
var garden_built := false
## True when the level came from scenes/world_all.tscn, which already contains the passage.
var world_loaded := false
var _gate_blink_done := false
## the alley-to-town step at the gate: fires once
var _gate_step_done := false
## set once the raised street slab has been dropped
var _ground_fixed := false
var _ground_tries := 0
var _ground_try_at := 0.0

## The court's built floor stops at x 87.1; the woodland's terrain does not begin until about
## x 100, and between them there is nothing. Walking east out of the court put her over that
## hole — black screen, falling, no way back ("stuck at the door" in the recording).
##
## The deck sits at the court's own level (top y 0.0, the same plane as its slabs) and runs to
## x 104, where the trail's ground is 0.1-0.8 and the slope takes over. Measured from the
## scenes: no ground at x 88/92/96, y 0.2 at x 100, 0.6 at 108, then 2.2 at 112.
func _build_wood_bridge() -> void:
	solid_box(Vector3(22.0, 1.0, 16.0), Vector3(93.0, -0.5, -55.0), "2c3030", true)
	# kerbs, so it reads as street rather than a plate floating in the dark
	for sz in [-8.0, 8.0]:
		solid_box(Vector3(22.0, 0.30, 0.28), Vector3(93.0, 0.15, -55.0 + sz), "3c4242", true)


## The raised bake dragged a copy of the street ground up with it: an 11 x 0.4 x 85 slab at
## y 1.8 spanning z -80..+5. That is the town's floor over the town, but over the alley it is a
## CEILING whose underside sits at y 1.60 — exactly the capsule's height. She walked into a 1.6 m
## cavity between the alley floor at 0 and that slab and could not move, and the cavity is unlit,
## which is the black screen everyone read as "stuck at the door".
##
## Free that slab and lay a town-only floor at the same raised level, from the gate to the far end,
## so the alley keeps its own ground at 0 and the town keeps its floor at 2.0.
func _fix_raised_ground() -> int:
	var dropped := 0
	for n in find_children("*", "StaticBody3D", true, false):
		var b := n as StaticBody3D
		var kill := false
		for c in b.get_children():
			if c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D:
				var box := (c as CollisionShape3D).shape as BoxShape3D
				var at: Vector3 = (c as Node3D).global_position
				if box.size.z > 60.0 and at.y > 1.0 and at.y < 2.5:
					kill = true
		if kill:
			b.queue_free()
			dropped += 1
	if dropped > 0:
		# town floor only: gate to the far end, top at y 2.0 (the level the bake sits at)
		solid_box(Vector3(11.0, 1.0, 46.4), Vector3(0.0, 1.5, -56.8), "3b444b", true)
		print("GROUND dropped ", dropped, " raised slab(s); town floor rebuilt at y 2.0")
	return dropped


func _ensure_garden() -> void:
	if garden_built:
		return
	# ?noworld=1 keeps the town out of the process. Crossing the gate assembles the whole baked
	# world - ~193 MB, 1572 nodes - synchronously inside one tick, which on a CI runner is minutes
	# of frozen page. The full-run test crosses the gate now, and that load alone was eating its
	# entire budget (runs #66, #67, #68, 20-30 minutes each on one test). The flag is for the
	# suite, not for players: the door still opens, the hop still lands, only the town is absent.
	if _web_query().contains("noworld=1"):
		print("GARDEN skipped (?noworld=1)")
		garden_built = true
		return
	garden_built = true
	_build_garden()
	_build_wood_bridge()
	# scenes/world_all.tscn holds the town, woodland and passage as instances in one scene, so
	# edits made in that tab reach the game. Loading it in preference to the three separate
	# scenes is what makes those edits live; the individual scene files are still what it
	# instances, so per-scene editing keeps working.
	#
	# open_area and woodland are still pointed at the children inside it, because the NPC
	# placement, the savepoints and the bridge all look them up by those variables — skipping
	# that would leave those systems with nothing to talk to.
	# scenes/world_baked.tscn first: a full capture of the running world, ground included (the
	# floor probe reads 5/5 at the town spawns, where the earlier bake had none). Then the
	# instancing scene, then the three separate loads.
	for baked_path in ["res://scenes/world_baked.tscn"]:
		if not ResourceLoader.exists(baked_path):
			continue
		var baked_scene := load(baked_path) as PackedScene
		if baked_scene == null:
			continue
		var baked_world: Node3D = baked_scene.instantiate() as Node3D
		baked_world.name = "World"
		add_child(baked_world)
		open_area = baked_world.get_node_or_null("OpenArea")
		woodland = baked_world.get_node_or_null("Woodland")
		if woodland != null:
			_add_bridge_at_edge()
		world_loaded = true
		area_nodes = baked_world.get_child_count()
		print("WORLD loaded ", baked_path, ": ", area_nodes, " children")
		_drop_pebble_slabs()
		_hide_painted_panels()
		# The raised slab only exists in the tree once this bake is instantiated, which happens when
		# the player approaches the gate - long after the tick's bounded retries are spent. Dropping
		# it here is the deterministic moment: for a player the alley ceiling was coming back and the
		# doorway sealed itself again, and only the tick was ever asked to look.
		if _fix_raised_ground() > 0:
			_ground_fixed = true
		return
	if ResourceLoader.exists("res://scenes/world_all.tscn"):
		var world_scene := load("res://scenes/world_all.tscn") as PackedScene
		if world_scene != null:
			var world: Node3D = world_scene.instantiate() as Node3D
			world.name = "World"
			add_child(world)
			open_area = world.get_node_or_null("OpenArea")
			woodland = world.get_node_or_null("Woodland")
			if woodland != null:
				_add_bridge_at_edge()
			area_nodes = world.get_child_count()
			world_loaded = true
			print("WORLD loaded scenes/world_all.tscn: ", area_nodes, " top-level children")
			_drop_pebble_slabs()
			return
	if open_area == null:
		# Prefer the baked, hand-editable scene. Falling back to the generator keeps the area
		# working if scenes/open_area.tscn is ever missing.
		if ResourceLoader.exists("res://scenes/open_area.tscn"):
			open_area = (load("res://scenes/open_area.tscn") as PackedScene).instantiate()
			open_area.name = "OpenArea"
			add_child(open_area)
			area_nodes = open_area.get_child_count()
		else:
			open_area = OpenAreaScript.new()
			open_area.name = "OpenArea"
			add_child(open_area)
			area_nodes = open_area.call("build")
	if woodland == null:
		# Prefer the baked, hand-editable scene; fall back to the generator if it is missing.
		if ResourceLoader.exists("res://scenes/woodland.tscn"):
			woodland = (load("res://scenes/woodland.tscn") as PackedScene).instantiate()
			woodland.name = "Woodland"
			# the baked scene is centred on the origin for editing; this is where it lives
			woodland.position = Vector3(111.0, 0.0, -55.0)
			_add_bridge_at_edge()
			add_child(woodland)
			wood_nodes = woodland.get_child_count()
		else:
			woodland = WoodlandScript.new()
			woodland.name = "Woodland"
			woodland.position = Vector3(111.0, 0.0, -55.0)
			add_child(woodland)
			wood_nodes = woodland.call("build")


## A flat shop sign, as a texture rather than geometry: the characters are baked pixel art
## (scripts/build_signs.py) because the engine's default font carries no CJK glyphs.
func _sign_sprite(path: String, pos: Vector3, width_m: float, yaw: float) -> void:
	var tex := load(path) as Texture2D
	if tex == null:
		return
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.pixel_size = width_m / float(tex.get_width())
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.shaded = true
	sp.position = pos
	sp.rotation.y = yaw
	add_child(sp)


## The street beyond the gate: the tenement canyon from the reference, at ground level.
##
## Everything stands on the one ground plane the alley already uses (y = 0.9). The blocks are
## extruded up from it and the shopfronts are cut into their bases, so the street reads as a
## place she walked into rather than a painted backdrop behind a door.
##
## What makes it Hong Kong and not generic ruin: the density. Blocks 16-26 m tall, touching,
## with a balcony band every storey, air-conditioners bolted beside every window, laundry
## poles, and signs hanging out over the street in Chinese.
## Give the garden's walls collision. The ruined plots were built as scenery — columns, stubs
## of wall, tenement faces — so every one of them could be walked through. The test here is
## shape, not a list: anything at least 1.5 m tall with a footprint of 0.45 m in both
## directions is a wall the player should hit. Beams (0.36 m deep) and kerbs (0.7 m tall) stay
## scenery, which is what keeps the detour walkable.

## Drop any pebble-textured slab that is not ground.
##
## The town's flooring wears the round-pebble texture, so a texture test alone would delete the
## streets. Orientation separates the two: a floor is at most ~0.5 m thick in y, while a slab
## standing in the view is metres tall. This runs after the world loads, so a slab that comes in
## from a scene, a bake or the generator all get caught the same way, instead of being hunted one
## at a time and deleted by hand.
## Hide every large textured mesh that has no collider — the painted scenery panels that stand in
## the world as pictures rather than geometry. Gated behind ?nobg=1 so the two states can be
## compared in the same build before anything is deleted for good.
## Name whatever the camera is pointing at, on screen. Enabled with ?pick=1 and refreshed twice a
## second, so the object in the way reports its own node path, size and material instead of being
## guessed at from screenshots.
var _pick_label := ""
var _pick_t := 0.0

func _tick_pick(delta: float) -> void:
	if not _web_query().contains("pick=1") or player == null or camera == null:
		return
	_pick_t += delta
	if _pick_t < 0.5:
		return
	_pick_t = 0.0
	var from: Vector3 = camera.global_position
	var to: Vector3 = from - camera.global_transform.basis.z * 40.0
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var ex := PhysicsRayQueryParameters3D.create(from, to)
	ex.collide_with_areas = false
	var hit: Dictionary = space.intersect_ray(ex)
	var text := "PICK: nothing"
	if not hit.is_empty():
		var col = hit.get("collider")
		text = "PICK: %s" % (String((col as Node).get_path()) if col is Node else "?")
		# and the mesh drawn at that point, which is what is actually in the way
		var mi := _mesh_at(hit.position)
		if mi != null:
			var a: AABB = mi.global_transform * mi.get_aabb()
			text = "PICK: %s  %.1fx%.1fx%.1f" % [String(mi.get_path()), a.size.x, a.size.y, a.size.z]
	if text != _pick_label:
		_pick_label = text
		print(text)
		if guidance != null:
			guidance.set_objective(_pick_label)


func _mesh_at(p: Vector3) -> MeshInstance3D:
	var best: MeshInstance3D = null
	var best_d := 1.6
	for n in find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var a: AABB = mi.global_transform * mi.get_aabb()
		var q := a.grow(0.05)
		if q.has_point(p):
			var c := a.position + a.size * 0.5
			var d: float = c.distance_to(p)
			if d < best_d:
				best_d = d
				best = mi
	return best


## The alley is lit for dusk on purpose (sun 0.10, ambient 0.34) and that look is kept. The town
## is a wide open street with no roof and no lamps of its own, so the same values left it too dark
## to read. This raises the key, the fill and the ambient once she is past the gate, easing over
## about a second so the change is not a switch.
const TOWN_SUN := 1.15
const TOWN_FILL := 0.55
const TOWN_AMBIENT := 1.15
const ALLEY_SUN := 0.10
const ALLEY_FILL := 0.22
const ALLEY_AMBIENT := 0.34
## the gate sits at z -33: the alley runs -5..-28, the town -44..-70
const TOWN_FROM_Z := -30.0
const TOWN_FULL_Z := -38.0
const WOOD_LIGHT_X := 100.0

var _fill_light: DirectionalLight3D
var _town_light := 0.0


func _tick_town_light(delta: float) -> void:
	if player == null or _sun == null or _world_env == null:
		return
	if _world_env.environment == null:
		return
	# 0 in the alley, 1 well inside the town, blended across the gate
	var want := 0.0
	if player.position.z < TOWN_FROM_Z:
		want = clampf((TOWN_FROM_Z - player.position.z) / (TOWN_FROM_Z - TOWN_FULL_Z), 0.0, 1.0)
	# The woodland sits past the town's east door and was lit by nothing at all: the bake there is
	# unlit geometry, so it came out as silhouettes. Same key and fill, reached by x.
	if player.position.x > WOOD_LIGHT_X:
		want = 1.0
	_town_light = lerpf(_town_light, want, 1.0 - exp(-4.0 * delta))
	_sun.light_energy = lerpf(ALLEY_SUN, TOWN_SUN, _town_light)
	_world_env.environment.ambient_light_energy = lerpf(ALLEY_AMBIENT, TOWN_AMBIENT, _town_light)
	if _fill_light != null:
		_fill_light.light_energy = lerpf(ALLEY_FILL, TOWN_FILL, _town_light)


func _hide_painted_panels() -> void:
	# On by default now: the painted scenery panels (large textured meshes with no collider) were
	# standing in the view as walls in the game while being absent from the scene the player was
	# editing. ?nobg=0 turns them back on for comparison.
	if _web_query().contains("nobg=0"):
		return
	var bodies: Array = find_children("*", "StaticBody3D", true, false)
	var hidden := 0
	for n in find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var tex := ""
		var mt: Material = mi.material_override
		if mt == null and mi.mesh.get_surface_count() > 0:
			mt = mi.mesh.surface_get_material(0)
		if mt is StandardMaterial3D and (mt as StandardMaterial3D).albedo_texture != null:
			tex = (mt as StandardMaterial3D).albedo_texture.resource_path.get_file()
			if tex == "":
				tex = "embedded"
		if tex == "":
			continue
		var a: AABB = mi.global_transform * mi.get_aabb()
		var area: float = maxf(a.size.x * a.size.y, maxf(a.size.y * a.size.z, a.size.x * a.size.z))
		if area < 12.0:
			continue
		var c := a.position + a.size * 0.5
		var has_col := false
		for b in bodies:
			if (b as Node3D).global_position.distance_to(c) < 2.5:
				has_col = true
				break
		if has_col:
			continue
		mi.visible = false
		hidden += 1
	print("NOBG hid ", hidden, " painted panels")


func _drop_pebble_slabs() -> void:
	var doomed: Array = []
	for n in find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var tex := ""
		var mt: Material = mi.material_override
		if mt == null and mi.mesh.get_surface_count() > 0:
			mt = mi.mesh.surface_get_material(0)
		if mt is StandardMaterial3D and (mt as StandardMaterial3D).albedo_texture != null:
			tex = (mt as StandardMaterial3D).albedo_texture.resource_path.get_file()
		if not tex.contains("pebble"):
			continue
		var a: AABB = mi.global_transform * mi.get_aabb()
		if a.size.y <= 0.6:
			continue                       # ground: keep it
		doomed.append(mi)
		print("SLAB dropped pebble slab %.2fx%.2fx%.2f at %.1f,%.1f,%.1f" % [
			a.size.x, a.size.y, a.size.z, a.position.x + a.size.x * 0.5,
			a.position.y + a.size.y * 0.5, a.position.z + a.size.z * 0.5])
		# Its collider too, or the block becomes an invisible wall. Matched by box size, not by
		# proximity: a metre-radius match also caught four unrelated town colliders standing
		# nearby, which would have opened holes in things that were working.
		var gap := (mi as Node3D).global_position
		var want := a.size
		for other in find_children("*", "StaticBody3D", true, false):
			var sb := other as StaticBody3D
			if sb.global_position.distance_to(gap) > 1.0:
				continue
			for ch in sb.get_children():
				if not (ch is CollisionShape3D):
					continue
				var shape := (ch as CollisionShape3D).shape
				if shape is BoxShape3D:
					var bs := (shape as BoxShape3D).size
					if absf(bs.x - want.x) < 0.15 and absf(bs.y - want.y) < 0.15 \
							and absf(bs.z - want.z) < 0.15:
						doomed.append(sb)
						break
	for n in doomed:
		if is_instance_valid(n):
			n.queue_free()
	if doomed.size() > 0:
		print("SLAB dropped ", doomed.size(), " nodes")


func _build_garden() -> void:
	var gz := -50.0
	var street := 6.4          # half-width of the walkable street
	var half_d := 17.0
	var floor_y := 0.0              # the alley's ground plane. Her origin is the capsule
	                                # centre, so she stands 0.85 above this — anything built
	                                # at her standing height is a metre step, not a floor.
	var depth := 6.0

	# ── ground: wet asphalt, broken up, with standing water ─────────────────
	var gw: float = street * 2.0 + 0.2
	var gd: float = half_d * 2.0
	var garden_floor := solid_box(Vector3(gw, 0.5, gd), Vector3(0, floor_y - 0.25, gz),
		"3a4040", true)
	_texture_floor(garden_floor, Vector2(gw, gd), 1.6, Color(0.85, 0.87, 0.83))
	for i in 18:
		var px: float = -street + 0.7 + fposmod(float(i) * 3.7, 1.0) * (street * 2.0 - 1.4)
		var pz: float = gz - half_d + 1.0 + fposmod(float(i) * 7.9, 1.0) * (half_d * 2.0 - 2.0)
		var pw: float = 1.0 + 1.8 * fposmod(float(i) * 2.1, 1.0)
		var pd: float = 0.9 + 1.5 * fposmod(float(i) * 5.3, 1.0)
	# rubble and refuse across the street
	for i in 24:
		var rx: float = -street + 0.4 + fposmod(float(i) * 5.9, 1.0) * (street * 2.0 - 0.8)
		var rz: float = gz - half_d + 0.6 + fposmod(float(i) * 3.3, 1.0) * (half_d * 2.0 - 1.2)
		var sz: float = 0.12 + 0.2 * fposmod(float(i) * 1.7, 1.0)
		var chip := solid_box(Vector3(sz * 2.0, sz, sz * 1.4), Vector3(rx, floor_y + sz * 0.5, rz),
			["4a4a44", "3d3f3a", "56534a", "6b5f4c"][i % 4], false)
		chip.rotation.y = float(i) * 0.7

	# ── ground out to the horizon ──────────────────────────────────────────
	# The backdrop city has its own burnt earth, but between that and the garden's street there
	# was nothing: a black band at the horizon that read as a void, with towers appearing to
	# float over it. One apron at y -0.15 joins the two without z-fighting the street.
	solid_box(Vector3(190.0, 0.3, 150.0), Vector3(0, -0.30, gz - 55.0), "171310", false)

	# ── the collapsed span that closes the road ────────────────────────────
	# Two falls, offset. The first leaves only the left side open, the second only the right, so
	# the way through is left, forward, right — the detour this beat is about. Straight ahead
	# from the door is blocked, and by looking at it the player can see why.
	# (the collapse roadblock was removed with the passage)
	# Prefer the baked, hand-editable corridor scene, the same way the town and the woodland
	# are loaded; fall back to the generator if the scene is missing.
	# The world scene already carries the passage; loading it again built a second copy on top
	# (the probe found /root/Main/Passage and /root/Main/World/Passage in the same tree).
	if world_loaded:
		return
	if ResourceLoader.exists("res://scenes/passage_level.tscn"):
		var passage_scene := load("res://scenes/passage_level.tscn") as PackedScene
		if passage_scene != null:
			var passage_inst: Node3D = passage_scene.instantiate() as Node3D
			passage_inst.name = "Passage"
			add_child(passage_inst)
		else:
			_build_passage()
	else:
		_build_passage()
	# _garden_clear() and _strip_area_textures() were left over from an experiment that wanted
	# the open area emptied of its dressing. They delete every textured mesh past z < -33, which
	# is the whole town: the food shop lost its interior shelves and its sign came back as a
	# bare white quad. Not called any more; the functions are still there if the experiment
	# ever returns.
	# Clear the garden's ruined plots BEFORE anything measures them for collision: the sweep
	# used to collide the walls, then this deleted the meshes and left the colliders standing,
	# which boxed the player in with invisible walls.

	# a cold key over the span and the passage mouth: the collapse is the beat, and it was
	# invisible at the ambient this scene had been pulled back to
	_light(Vector3(-1.5, 6.8, -50.0), "a8bccd", 3.0, 15.0)
	_light(Vector3(5.6, 3.6, -55.5), "9fb2c0", 1.8, 10.0)

	# ── the far end: closed ────────────────────────────────────────────────
	solid_box(Vector3(14.0, 4.0, 0.5), Vector3(0, 2.0, -67.0), "454b45", true)

	# ── the ruined plots either side ───────────────────────────────────────
	# This was a tenement canyon: four storeys of balconies, air-conditioners, laundry and
	# shuttered shopfronts on both sides. The garden is outdoors and outside the block, so what
	# is left of the buildings is the frame only — columns snapped off at first-floor level,
	# the beams they carried, rebar standing out of the stumps, and the odd surviving slab.
	# No shopfronts, no awnings, and nothing overhead: the sky is the point of the scene.
	var bays := 4
	for side in [-1.0, 1.0]:
		var face: float = side * (street + 0.02)
		var bx: float = side * (street + depth * 0.5)
		# a kerb wall, low enough to read over, so the street still holds her in — split on the
		# right where the side passage opens, or the detour would be walled off
		if side > 0.0:
			var zt: float = gz + half_d
			var zb: float = gz - half_d
			var g0: float = -51.0
			var g1: float = -60.0
			solid_box(Vector3(0.24, 0.7, absf(zt - g0)), Vector3(face, floor_y + 0.35, (zt + g0) * 0.5), "565c55", true)
			solid_box(Vector3(0.24, 0.7, absf(g1 - zb)), Vector3(face, floor_y + 0.35, (g1 + zb) * 0.5), "565c55", true)
		else:
			solid_box(Vector3(0.24, 0.7, half_d * 2.0), Vector3(face, floor_y + 0.35, gz), "565c55", true)
		for b in bays:
			# The ruined plots were removed at the user's request: the bay columns, the beams
			# across them, the leaning corrugated sheets and the crates stood in the garden as
			# things she walked through and into. The garden is now the open ground, its kerb
			# walls and the fire; the layout of the level is unchanged.
			continue
			if side > 0.0 and (b == 2 or b == 3):
				continue
			var fz: float = gz + 13.0 - float(b) * 8.6
			var wide: float = 8.2
			var h: float = 3.2
			var concrete: String = ["5c625c", "555b55", "636862", "4e544e"][(b * 2 + (0 if side < 0.0 else 1)) % 4]
			# columns on the grid of the building that used to stand here
			for cx in [face + side * 0.2, bx]:
				for cz in [fz - wide * 0.5 + 0.3, fz + wide * 0.5 - 0.3]:
					solid_box(Vector3(0.42, h, 0.42), Vector3(cx, floor_y + h * 0.5, cz), concrete, false)
					# snapped top, with the reinforcement standing out of it
					solid_box(Vector3(0.34, 0.12, 0.34), Vector3(cx, floor_y + h + 0.06, cz), "4a5049", false)
					for r in 3:
						solid_box(Vector3(0.05, 0.5, 0.05),
							Vector3(cx + (float(r) - 1.0) * 0.1, floor_y + h + 0.25, cz + (float(r) - 1.0) * 0.09),
							"7a4a2e", false)
			# the beams that carried the first floor, still spanning the bay
			solid_box(Vector3(depth, 0.36, 0.34), Vector3(bx, floor_y + h - 0.18, fz - wide * 0.5 + 0.3), concrete, false)
			solid_box(Vector3(depth, 0.36, 0.34), Vector3(bx, floor_y + h - 0.18, fz + wide * 0.5 - 0.3), concrete, false)
			solid_box(Vector3(0.34, 0.36, wide - 0.6), Vector3(face + side * 0.2, floor_y + h - 0.18, fz), concrete, false)
			# no slabs: nothing is left above the beams to hold one up, and a suspended square
			# of concrete over empty ground reads as a floating block, not as a ruin
			# a stub of wall where the shopfront used to be — no shutter, no awning
			if b % 3 == 1:
				solid_box(Vector3(0.18, 1.4, 2.0), Vector3(face, floor_y + 0.7, fz + 1.8), "4c524b", false)

	# ── the far end: a broken wall, not another block ──────────────────────
	# The old canyon was sealed by a thirty-metre block at the vanishing point, which is right
	# for a street and wrong for open ground: it walled the sky back in.
	# ...and nothing at all: five uneven stubs of wall across the far end read as square blocks
	# hovering over dark ground from the player's height. The garden ends in open ground and the
	# skyline beyond it, which is what "outdoors" is supposed to look like.
	# the window grid went with it. Eight rows of dark panels at three to twenty-two metres
	# were the facade of the thirty-metre block, and with the block gone they hung in the sky
	# as the floating square blocks you can see from the player's height.

	# (the shop signs went with the shops: brackets bolted to facades that no longer exist)

	# ── market stalls, tarps and crates ────────────────────────────────────
	var stalls := [Vector3(-4.7, floor_y, gz + 4.0), Vector3(4.3, floor_y, gz - 4.5)]
	for st in stalls:
		var post_h := 2.1
		for dx in [-1.0, 1.0]:
			for dz in [-1.1, 1.1]:
				solid_box(Vector3(0.08, post_h, 0.08), st + Vector3(dx, post_h * 0.5, dz), "4a4a3e", false)
		var roof := solid_box(Vector3(2.4, 0.08, 2.6), st + Vector3(0, post_h, 0), "2c4a63", false)
		roof.rotation.z = 0.12
		solid_box(Vector3(1.8, 0.6, 2.0), st + Vector3(0, 0.3, 0), "4a4237", false)
		for k in 4:
			solid_box(Vector3(0.5, 0.36, 0.4),
				st + Vector3(-0.6 + 0.4 * float(k), 0.72, 0.5 - 0.3 * float(k % 2)), "6b5c46", false)

	# ── the wrecked ambulance, shoved into the left shopfronts ─────────────
	var am := Vector3(-4.9, floor_y, gz + 11.0)
	am.x = -4.4
	solid_box(Vector3(2.3, 1.85, 4.4), am + Vector3(0, 1.2, 0), "4a4f45", true)
	solid_box(Vector3(2.1, 1.05, 1.4), am + Vector3(0, 0.9, -2.8), "3f443c", true)
	solid_box(Vector3(1.8, 0.65, 0.12), am + Vector3(0, 1.4, -3.55), "171d21", false)
	for side in [-1.0, 1.0]:
		solid_box(Vector3(0.08, 0.85, 0.85), am + Vector3(side * 1.16, 1.3, 0.5), "ded7c8", false)
		solid_box(Vector3(0.1, 0.58, 0.18), am + Vector3(side * 1.19, 1.3, 0.5), "a8322a", false)
		solid_box(Vector3(0.1, 0.18, 0.58), am + Vector3(side * 1.19, 1.3, 0.5), "a8322a", false)
		for dz in [-2.4, -0.3, 1.8]:
			var wheel := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.4
			cm.bottom_radius = 0.4
			cm.height = 0.28
			wheel.mesh = cm
			wheel.material_override = _mat("1c1e21", 0.9)
			wheel.position = am + Vector3(side * 1.08, 0.4, dz)
			wheel.rotation = Vector3(0, 0, PI * 0.5)
			add_child(wheel)

	# ── concrete barriers round the collapsed section ──────────────────────
	var barriers := [
		[Vector3(-1.2, floor_y, gz - 8.4), 0.14],
		[Vector3(0.4, floor_y, gz - 9.6), -0.22],
		[Vector3(2.6, floor_y, gz - 8.8), 0.4],
	]
	for b in barriers:
		var pos: Vector3 = b[0]
		var yaw: float = b[1]
		# 1.9x: at 2.4 m these read as kerbstones next to her, not as containers
		solid_box(Vector3(4.56, 0.76, 1.22), pos + Vector3(0, 0.38, 0), "75736a", true).rotation.y = yaw
		solid_box(Vector3(4.18, 1.06, 0.76), pos + Vector3(0, 1.29, 0), "807d72", false).rotation.y = yaw

	# ── overhead cables, sagging between the blocks ────────────────────────
	for k in 3:
		var zz: float = gz + 9.0 - float(k) * 7.0
		var a := Vector3(-street, floor_y + 7.4, zz)
		var b2 := Vector3(street, floor_y + 7.0, zz + 0.6)
		for i in 7:
			var t0 := float(i) / 7.0
			var t1 := float(i + 1) / 7.0
			var p0: Vector3 = a.lerp(b2, t0) + Vector3(0, -0.55 * sin(t0 * PI), 0)
			var p1: Vector3 = a.lerp(b2, t1) + Vector3(0, -0.55 * sin(t1 * PI), 0)
			var seg := solid_box(Vector3(0.045, 0.045, p0.distance_to(p1)), (p0 + p1) * 0.5, "1e2124", false)
			seg.look_at(p1, Vector3.UP)

	# ── ground cover: ferns at the edges, weeds in the cracks ───────────────
	for i in 28:
		var fx: float = -street + 0.3 + fposmod(float(i) * 4.7, 1.0) * (street * 2.0 - 0.6)
		var fz2: float = gz - half_d + 0.8 + fposmod(float(i) * 6.3, 1.0) * (half_d * 2.0 - 1.6)
		# keep the middle of the street walkable
		if absf(fx) < 2.2 and fposmod(float(i) * 3.1, 1.0) > 0.35:
			continue
		var leaf := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = 0.02
		lm.bottom_radius = 0.34
		lm.height = 0.7 + 0.5 * fposmod(float(i) * 2.9, 1.0)
		leaf.mesh = lm
		leaf.material_override = _mat(["2f4d27", "3a5c2c", "26401d", "456b33"][i % 4], 0.9)
		leaf.position = Vector3(fx, floor_y + lm.height * 0.5, fz2)
		leaf.rotation = Vector3(0.2 * float(i % 3) - 0.2, float(i) * 1.1, 0.15 * float(i % 5) - 0.3)
		add_child(leaf)

	# the haze belongs to this street; leaving it on for the whole level recompiles every
	# shader on the roof as well and costs the frame rate the stair walk needs
	# ── light: dim, cool and hazy, the canyon in shade ─────────────────────
	_light(Vector3(0.0, floor_y + 12.0, gz + 6.0), "9fb0b4", 1.2, 30.0)
	_light(Vector3(0.0, floor_y + 5.0, gz + 2.0), "a8b8b6", 0.5, 14.0)
	_light(Vector3(0.0, floor_y + 9.0, gz - 9.0), "8d9fa0", 0.9, 24.0)
	_light(Vector3(-3.0, floor_y + 5.6, gz + 10.5), "d8c8a8", 1.5, 9.0)
	_light(Vector3(2.0, floor_y + 3.6, gz + 1.0), "b9c6c4", 0.7, 14.0)
	_light(Vector3(0.0, floor_y + 5.0, gz - 7.0), "a6b6b4", 0.8, 18.0)
	_light(Vector3(0.0, floor_y + 4.0, gz - 14.0), "9aabaa", 0.6, 16.0)
	_tick_lights()


## The end of what is built. The highway is the last surface east of the woodland (scene 75, 8.73,
## 39 at an offset of (111, 0, -55): world x 151..221, z -31..-1), so stepping onto it is the one
## honest place to say the run stops here. The card is a plain black screen with one line.
const HIGHWAY_X := 152.0
const HIGHWAY_Z := -16.0
const HIGHWAY_HALF_Z := 16.5
const HIGHWAY_Y := 7.8

var _endcard_shown := false
var _endcard: CanvasLayer = null


func _tick_endcard() -> void:
	# Hold the player for as long as the card is up. Setting it once in _show_endcard was not
	# enough: the card can be raised before the state that reads `frozen` has settled, and the run
	# would carry on walking behind an opaque screen.
	if _endcard != null:
		frozen = true
		return
	if _endcard_shown or player == null:
		return
	var p := player.position
	if p.x > HIGHWAY_X and absf(p.z - HIGHWAY_Z) < HIGHWAY_HALF_Z and p.y > HIGHWAY_Y:
		_endcard_shown = true
		_transition(func() -> void: _show_endcard(), 1.2, 0.9, false)


func _show_endcard() -> void:
	if _endcard != null:
		return
	var cl := CanvasLayer.new()
	cl.name = "EndCard"
	cl.layer = 130            # above the fade (100) and the debug line (120)
	add_child(cl)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 1)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(bg)
	var line := Label.new()
	line.text = "to be continue..."
	line.add_theme_font_size_override("font_size", 34)
	line.add_theme_color_override("font_color", Color("e8dcc0"))
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(line)
	_endcard = cl
	# the run is over: let the fade come back up over the card, but do not let her walk on
	frozen = true
	print("ENDCARD shown at x %.1f z %.1f" % [player.position.x, player.position.z])


func _build_fade() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.name = "Fade"
	_fade_layer.layer = 100
	add_child(_fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.02, 0.02, 0.03, 1.0)
	_fade_rect.anchor_right = 1.0
	_fade_rect.anchor_bottom = 1.0
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.visible = false
	_fade_layer.add_child(_fade_rect)


## A one-line state readout for "the screen went black and I don't know where I am": `?dbg=1`
## prints her position and the space she is in, on top of everything, so a screenshot answers what
## a recording cannot. Cheap enough to leave on permanently behind the flag.
var _dbg_label: Label


func _build_dbg() -> void:
	if not _web_query().contains("dbg=1"):
		return
	var cl := CanvasLayer.new()
	cl.name = "Dbg"
	cl.layer = 120
	add_child(cl)
	var l := Label.new()
	l.name = "DbgText"
	l.position = Vector2(18, 88)
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", Color(1.0, 0.86, 0.35))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 5)
	cl.add_child(l)
	_dbg_label = l


func _tick_dbg() -> void:
	if _dbg_label == null or player == null:
		return
	var p := player.position
	var where := "passage"
	if p.y > DECK_Y + 0.9:
		where = "roof"
	elif p.y > 4.9:
		where = "first/stair"
	elif p.x > 120.0:
		where = "woodland"
	elif p.x > 30.0:
		where = "town"
	_dbg_label.text = "x %.2f  y %.2f  z %.2f   %s   fade:%s %.2f   floor2:%s" % [
		p.x, p.y, p.z, where, _fade_phase, _fade_p, str(frozen)]


## Fade to black, run `action` at the darkest point, fade back in.
##
## The action runs at full black, so whatever it moves — the player, the camera, the stats —
## is never seen jumping. Input is frozen while the fade is out.
func _transition(action: Callable, out_s := FADE_OUT, in_s := FADE_IN, freeze := true,
		hold := "") -> void:
	if _fade_phase == "out":
		return
	# "in" (or a finished fade) may be replaced: the player can reach the next trigger before
	# the previous fade has cleared, and swallowing it loses the transition entirely
	if _fade_phase != "" and _fade_phase != "in":
		return
	_fade_phase = "out"
	_fade_action = action
	_fade_out_s = out_s
	_fade_in_s = in_s
	_fade_freezes = freeze
	_hold_kind = hold
	_blink_count += 1
	if freeze:
		frozen = true


## A blink: fade out and straight back in with nothing changed. This is the old-game door
## transition — it hides the seam between two areas of one continuous level, and on a fall it
## hides the drop.
func _blink(out_s := 0.16, in_s := 0.24, hold := "") -> void:
	_transition(Callable(), out_s, in_s, false, hold)


## Is the held blackout finished? She walks in the dark until she is down on the level below.
func _hold_done() -> bool:
	if player == null:
		return true
	if _hold_kind == "":
		return true
	return player.is_on_floor() and player.position.y < FLOOR2_Y + 1.3


## Collect everything that lives on the ground floor: geometry whose top is below the second
## floor, inside the building footprint. Voxel shells included — they are what the walls and
## floor of the alley actually are.
func _collect_floor1() -> void:
	_floor1.clear()
	for node in find_children("*", "VisualInstance3D", true, false):
		var vi := node as VisualInstance3D
		if vi == null or not (node is MeshInstance3D or node is MultiMeshInstance3D):
			continue
		if node == player or node == sprite or node == sleep_sprite:
			continue
		var ab: AABB = vi.global_transform * vi.get_aabb()
		if ab.end.y > FLOOR2_Y - 0.4:
			continue
		var c := ab.get_center()
		if absf(c.x) > 8.0 or c.z > 6.0 or c.z < -36.0:
			continue
		_floor1.append(vi)


## Near the stair mouth the ground floor is not shown at all — the doorway reads as a void,
## the way a dungeon doorway does in the old games. No partial reveal: the fade covers the
## change, and whatever is below is simply absent until she is back out of the zone.
func _tick_reveal() -> void:
	if player == null or _floor1.is_empty():
		return
	var p := player.position
	var d: float = Vector2(p.x - 2.8, p.z + 2.7).length()
	var near_mouth: bool = d < 2.6 and p.y > DECK_Y - 1.0 and p.y < DECK_Y + 1.2
	# she must be UP in the shaft, not standing on the alley floor beneath it: without the
	# lower bound, walking under the stairwell at ground level hid the ground floor she was in
	var in_shaft: bool = p.x > 1.2 and p.x < 4.4 and p.z < -2.6 and p.z > -9.3 \
		and p.y < DECK_Y - 0.3 and p.y > FLOOR2_Y - 1.2
	var want_hidden := near_mouth or in_shaft
	var target: int = 0 if want_hidden else _floor1.size()
	if target != _floor1_shown:
		_set_floor1_visible(target)


func _set_floor1_visible(n: int) -> void:
	_floor1_shown = n
	for i in _floor1.size():
		_floor1[i].visible = i < n


func _tick_fade(delta: float) -> void:
	if _fade_phase == "out":
		_fade_p = minf(_fade_p + delta / maxf(_fade_out_s, 0.01), 1.0)
		if _fade_p >= 1.0:
			if _fade_action.is_valid():
				_fade_action.call()
			_fade_action = Callable()
			_fade_phase = "hold" if _hold_kind != "" else "in"
	elif _fade_phase == "hold":
		_fade_p = 1.0
		if _hold_done():
			_fade_phase = "in"
			_hold_kind = ""
	elif _fade_phase == "in":
		_fade_p = maxf(_fade_p - delta / maxf(_fade_in_s, 0.01), 0.0)
		if _fade_p <= 0.0:
			_fade_phase = ""
			if _fade_freezes:
				frozen = false
	# ── the fire ──────────────────────────────────────────────────────────────
	# smoke rises and drifts, growing as it goes and wrapping when it has climbed far enough;
	# the flames breathe and the light with them
	for i in _fire_smoke.size():
		var t: float = fposmod(_t * 0.42 + float(i) * 0.17, 1.0)
		var mi := _fire_smoke[i]
		mi.position = _fire_smoke_base[i] + Vector3(-0.55 * t, 2.0 * t, 0.35 * t)
		var sc: float = 0.55 + 1.2 * t
		mi.scale = Vector3(sc, sc, sc)
	for i in _fire_flames.size():
		var fb: Vector3 = _fire_flame_base[i]
		var flick: float = 0.85 + 0.15 * sin(_t * 9.0 + float(i) * 1.7)
		_fire_flames[i].position = fb + Vector3(0, 0.04 * sin(_t * 7.0 + float(i)), 0)
		_fire_flames[i].scale = Vector3(1.0, flick, 1.0)
	if _fire_light:
		# 5.2 clipped hard: every stone and log inside a metre of the fire rendered as cream,
		# which read as untextured white boxes rather than a campfire. The flicker is kept.
		_fire_light.light_energy = 1.7 + 0.35 * sin(_t * 8.0) + 0.16 * sin(_t * 17.0)
		_tick_lights()

	# the screen also dims as she walks up to the stair mouth, so the blackout arrives before
	# the fade does and the two read as one movement into the dark
	_dim = 0.0
	if player and _fade_phase == "":
		# the stair mouth
		var mouth := Vector3(2.8, DECK_Y, -2.7)
		var d: float = Vector2(player.position.x - mouth.x, player.position.z - mouth.z).length()
		if player.position.y > DECK_Y - 0.7 and d < 4.5:
			_dim = 0.8 * clampf((4.5 - d) / 4.5, 0.0, 1.0)
		# and the platform's open edge, so the fall dims in the same way before it blacks out
		var on_platform: bool = player.position.y > FLOOR2_Y - 0.2 \
			and player.position.y < FLOOR2_Y + 1.8 \
			and player.position.z < -6.4 and player.position.z > -11.6
		if on_platform and player.position.x > 1.3 and player.position.x < 3.8:
			var edge: float = clampf((player.position.x - 1.35) / 2.0, 0.0, 1.0)
			_dim = maxf(_dim, 0.8 * (1.0 - edge))
	if _fade_rect:
		var a := maxf(_fade_p, _dim)
		_fade_rect.visible = a > 0.002
		var c := _fade_rect.color
		c.a = a
		_fade_rect.color = c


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
	camera.far = 2000.0   # the sky dome is at 900; at 80 it was clipped away entirely
	camera.position = Vector3(0, 3.2, 1.6)
	camera.rotation_degrees = Vector3(-7, 0, 0)
	camera.current = true
	add_child(camera)
	if debug_top:
		camera.far = 400.0
		if _web_query().contains("cam=side"):
			# side elevation of the fire spot, to see what sits over her
			camera.position = Vector3(9.0, 10.6, -27.6)
			camera.rotation_degrees = Vector3(-4, 90, 0)
		elif _web_query().contains("cam=garden"):
			# over the square, looking down the length of it, to check the build
			# eye level in the canyon, looking down it at the far blocks
			camera.position = Vector3(0.0, 3.1, -38.0)
			camera.rotation_degrees = Vector3(-3, 0, 0)
		elif _web_query().contains("cam=plaza"):
			# the district's north row, which now carries the Simple Buildings Pack. The garden
			# (and with it the district) only exists once someone walks there, so build it here.
			_ensure_garden()
			camera.position = Vector3(48.0, 11.0, -64.0)
			camera.rotation_degrees = Vector3(-8, 0, 0)
			camera.fov = 66.0
		elif _web_query().contains("cam=plaza2"):
			# down the street from the west end, north row on the left
			_ensure_garden()
			camera.position = Vector3(36.5, 5.5, -48.0)
			camera.rotation_degrees = Vector3(-6, -74, 0)
			camera.fov = 70.0
		elif _web_query().contains("cam=plan"):
			_ensure_garden()
			camera.position = Vector3(49.0, 96.0, -59.0)
			camera.rotation_degrees = Vector3(-90, 0, 0)
			camera.fov = 58.0
		elif _web_query().contains("cam=store"):
			_ensure_garden()
			camera.position = Vector3(57.0, 1.9, -61.5)
			camera.rotation_degrees = Vector3(-2, 180, 0)
			camera.fov = 66.0
		elif _web_query().contains("cam=mouth"):
			# the narrowest point of the route: the garden's east face meeting the passage
			_ensure_garden()
			camera.position = Vector3(20.0, 34.0, -55.0)
			camera.rotation_degrees = Vector3(-90, 0, 0)
			camera.fov = 62.0
		elif _web_query().contains("cam=junction"):
			# looking straight at the east stairwell mouth from the corridor
			camera.position = Vector3(4.6, 7.2, -17.4)
			camera.rotation_degrees = Vector3(-12, 168, 0)
		else:
			camera.position = Vector3(0, 52, -14)
			camera.rotation_degrees = Vector3(-89, 0, 0)



# ─────────────────────────────────────────────────────────────────────────────
## The first key press ends the opening: back to the walk sheet, standing.
func _wake() -> void:
	if not _sleeping or _waking:
		return
	_start_wake()
	if sleep_sprite:
		sleep_sprite.visible = false
	# the bubble stays up for as long as she is asleep, and goes the moment she wakes
	if sleep_words:
		sleep_words.visible = false
	if sleep_bubble:
		sleep_bubble.visible = false
	if sprite:
		sprite.visible = false   # the 2D sheet is retired: she is the 3D model now
		_set_sheet(has_pack)
		sprite.hframes = 8
		sprite.vframes = 23
		sprite.frame = 22 * 8
	events.log_event("woke", {"at": "roof"})


## The locket's beacon: a slow on-off, not a strobe, and it stops the moment she takes it.
## Two pages: the keys, then the bars. The second follows the first after five seconds so a
## player who reads slowly still sees it, and TAB flips either way for anyone who does not want
## to wait — TAB because it wakes nothing, unlike every other key at this point.
func _tick_hint(delta: float) -> void:
	if controls_hint == null or not controls_hint.visible or _hint_pages.size() < 2:
		return
	_hint_t += delta
	if _hint_page == 0 and _hint_t > 5.0:
		_set_hint_page(1)


func _set_hint_page(i: int) -> void:
	if controls_hint == null or _hint_pages.is_empty():
		return
	_hint_page = clampi(i, 0, _hint_pages.size() - 1)
	controls_hint.texture = _hint_pages[_hint_page]
	_hint_t = 0.0


func _tick_relic_glow(delta: float) -> void:
	if relic != null and is_instance_valid(relic) and player != null:
		# the whole prop, case included: from the roof it is nine metres below the deck, but the
		# deck is open in places and there is no reason for it to be visible from up there
		relic.visible = player.position.y < 4.0 and not relic_taken
	if relic_glow == null or not is_instance_valid(relic_glow):
		return
	# only on the first floor, in reach of the eye, and only while it is still there
	if relic_taken or player == null or player.position.y > 4.0 \
			or player.position.distance_to(relic.position) > 26.0:
		relic_glow.modulate.a = 0.0
		return
	# a slow breath: dim, never fully dark, never bright
	_glow_t = fmod(_glow_t + delta, 2.4)
	var k: float = 0.5 - 0.5 * cos(_glow_t / 2.4 * TAU)      # 0 at the bottom of the breath
	relic_glow.modulate.a = 0.08 + 0.30 * k
	relic_glow.scale = Vector3.ONE * (0.85 + 0.10 * k)


## The 2D character is gone from the game, not merely hidden. Hiding was not enough: the dream
## bubble is switched on inside the tick, and a hidden node still costs a draw call. Each legacy
## billboard is freed outright once, on the first tick, and the references are cleared so nothing
## can switch them back on. Only the single 3D model may remain on the player.
## Barrel fires: the joined mesh plus an omni at flame height. The light is what the user asked
## for — the barrel is just what makes it believable — and the flicker is two sines rather than a
## tween per lamp, so five of them cost nothing.
const BARREL_GLB := "res://assets/barrel_fire.glb"
const BARREL_SCALE := 0.80

func _add_barrel_fire(x: float, floor_y: float, z: float, energy: float = 3.4, light_range: float = 10.0) -> void:
	if not ResourceLoader.exists(BARREL_GLB):
		return
	var ps := load(BARREL_GLB)
	if ps == null:
		return
	var n: Node3D = ps.instantiate()
	n.scale = Vector3.ONE * BARREL_SCALE
	# the mesh's lowest point is 0.13 below its origin, so lift it to stand the feet on the floor
	n.position = Vector3(x, floor_y + 0.13 * BARREL_SCALE, z)
	n.rotation.y = fmod(x * 1.7 + z * 0.6, TAU)      # nothing reads as a copy-paste row
	add_child(n)

	# the flame and smoke are keyed in Blender as a one-second loop: nine flame layers and three
	# smoke puffs, each scaling about its own base. Every barrel starts at a different point in
	# the clip and runs at a slightly different speed, or six fires pulse in unison.
	var ap := _find_anim(n)
	if ap != null:
		var names := ap.get_animation_list()
		if names.size() > 0:
			var clip_name: String = names[0]
			var a: Animation = ap.get_animation(clip_name)
			if a != null:
				a.loop_mode = Animation.LOOP_LINEAR
			var idx := float(_barrels.size())
			ap.speed_scale = 0.82 + 0.11 * float(int(idx) % 3)
			ap.play(clip_name)
			ap.seek(fmod(0.37 * idx, a.length if a != null else 1.0), true)

	var l := OmniLight3D.new()
	l.position = Vector3(x, floor_y + 1.05, z)
	l.light_color = Color(1.0, 0.56, 0.24)
	l.light_energy = energy
	l.omni_range = light_range
	l.shadow_enabled = false
	add_child(l)
	_barrels.append({"light": l, "node": n, "base": energy, "phase": float(_barrels.size()) * 1.7})

func _rain_dbg() -> String:
	if _rain_mm == null:
		return "no-mm"
	var p0 := Vector3.ZERO
	if _rain_seeds.size() > 0:
		p0 = _rain_mm.multimesh.get_instance_transform(0).origin
	return "vis=%s inst0=%.1f,%.1f,%.1f cam=%.1f,%.1f,%.1f n=%d" % [
		str(_rain_mm.is_visible_in_tree()), p0.x, p0.y, p0.z,
		camera.global_position.x if camera != null else 0.0,
		camera.global_position.y if camera != null else 0.0,
		camera.global_position.z if camera != null else 0.0,
		_rain_seeds.size()]

## Last line of defence for the camera. The lane rig eases its boom and the chase rig raycasts,
## but both EASE — so a sudden target can carry the eye through a wall, and the frame comes back
## as a full-screen texture (or black) with the player invisible. This clamps hard, every frame,
## with no smoothing: if anything is between her chest and the eye, the eye sits in front of it.
func _camera_guard() -> void:
	if camera == null or player == null:
		return
	var pivot: Vector3 = player.global_position + Vector3(0, 1.15, 0)
	var eye: Vector3 = camera.global_position
	var q := PhysicsRayQueryParameters3D.create(pivot, eye)
	q.collision_mask = 1
	q.exclude = [player.get_rid()]
	q.hit_from_inside = true
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		# Nothing between her chest and the eye — but the eye can still be INSIDE a wall, which
		# renders as a black or texture-filled frame with only the rain on top. Probe outward.
		for d in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0),
				Vector3(0, 1, 0), Vector3(0, -1, 0)]:
			var q2 := PhysicsRayQueryParameters3D.create(eye, eye + (d as Vector3) * 1.6)
			q2.collision_mask = 1
			q2.hit_from_inside = true
			var h2 := get_world_3d().direct_space_state.intersect_ray(q2)
			if not h2.is_empty() and eye.distance_to(h2.position) < 1.0:
				camera.global_position = eye + (pivot - eye).normalized() \
					* (1.05 - eye.distance_to(h2.position))
				break
		return
	var free_len: float = pivot.distance_to(eye)
	var clear: float = pivot.distance_to(hit.position) - 0.40
	if clear < 0.55:
		clear = 0.55
	# Ease the allowed distance instead of setting it: a ray that flickers on and off a door
	# frame used to snap the eye back and forth, which reads as the camera flinching.
	var want: float = clampf(clear / maxf(free_len, 0.001), 0.0, 1.0)
	var dt: float = get_physics_process_delta_time()
	if dt <= 0.0:
		dt = 1.0 / 60.0
	_cam_guard_t = lerpf(_cam_guard_t, want, 1.0 - exp(-9.0 * dt))
	if _cam_guard_t < 0.999:
		camera.global_position = pivot + (eye - pivot).normalized() * lerpf(0.55, free_len, _cam_guard_t)

## ?probe=1 casts three rays east down the street from the garden and reports the first thing
## that stops each one, by node name. Reading the geometry out of the physics state beats
## guessing from screenshots, which have been misleading all session.
func _probe_route() -> String:
	if not _web_query().contains("probe=1"):
		return "-"
	var out := PackedStringArray()
	for z in [-52.0, -55.5, -59.0]:
		var from := Vector3(2.0, 1.0, z)
		var to := Vector3(36.0, 1.0, z)
		var q := PhysicsRayQueryParameters3D.create(from, to)
		q.collision_mask = 1
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			out.append("z%.0f clear" % z)
		else:
			var col = hit.get("collider")
			var nm: String = String(col.name) if col != null else "?"
			out.append("z%.0f hit@%.1f:%s" % [z, hit.position.x, nm])
	# and the open area: from each spot, four 7 m rays. Anything that reports no hit in any
	# direction has no collision there, which is the "I can walk through it" case.
	for spot in [Vector3(38, 1.2, -46), Vector3(48, 1.2, -58), Vector3(58, 1.2, -57),
			Vector3(45, 1.2, -55), Vector3(41, 1.2, -68), Vector3(34.5, 1.2, -60)]:
		var dirs := {"N": Vector3(0, 0, -7), "S": Vector3(0, 0, 7),
			"E": Vector3(7, 0, 0), "W": Vector3(-7, 0, 0)}
		var hits := PackedStringArray()
		for k in dirs.keys():
			var q2 := PhysicsRayQueryParameters3D.create(spot, spot + (dirs[k] as Vector3))
			q2.collision_mask = 1
			var h2 := get_world_3d().direct_space_state.intersect_ray(q2)
			hits.append("%s%s" % [k, "" if not h2.is_empty() else "!"])
		out.append("(%.0f,%.0f) %s" % [spot.x, spot.z, ",".join(hits)])
	return " | ".join(out)

## One place for every fixed view. Applied after the camera update, so nothing can overwrite it.
## World (x, z) to minimap pixels. North (-z) is up, which is what a map of this level means:
## the alley runs away from the camera at the top of the screen, so it should run up the map.
func _mm_px(wx: float, wz: float) -> Vector2:
	var sx: float = MM_SIZE / (MM_X1 - MM_X0)
	var sz: float = MM_SIZE / (MM_Z1 - MM_Z0)
	return Vector2((wx - MM_X0) * sx, (MM_Z1 - wz) * sz)


func _mm_box(x0: float, x1: float, z0: float, z1: float, col: Color) -> void:
	var a: Vector2 = _mm_px(x0, z1)
	var b: Vector2 = _mm_px(x1, z0)
	var r := ColorRect.new()
	r.color = col
	r.position = a
	r.size = b - a
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mm_plan.add_child(r)


## Which plan belongs on the minimap right now. Height is the honest discriminator: the rooftop
## deck, the stair inside the shaft and the floor under it all sit at nearly the same x/z, and
## only their y tells them apart.
func _mm_area() -> String:
	if player == null:
		return "passage"
	var y: float = player.position.y
	var x: float = player.position.x
	var z: float = player.position.z
	if y > 9.0:
		return "roof"
	if y > 4.9:
		# inside the shaft rather than out on the floor below it
		if x > 0.4 and x < 5.2 and z > -9.6 and z < -2.0:
			return "stair"
		return "first"
	if x > 120.0:
		return "woodland"
	return "passage"


func _mm_clear_plan() -> void:
	for c in _mm_plan.get_children():
		_mm_plan.remove_child(c)
		c.queue_free()


## The town keeps the drawn plan it always had: it is a place someone authored, and a raster of
## it would be a worse map of a place that is mostly open ground.
func _mm_draw_passage() -> void:
	_mm_clear_plan()
	_mm_tex.visible = false
	_mm_plan.visible = true
	_mm_box(MM_X0, MM_X1, MM_Z0, MM_Z1, Color(0.08, 0.09, 0.09, 1.0))
	_mm_box(-6.0, 6.0, -34.0, 2.0, Color(0.34, 0.36, 0.30))          # the alley
	_mm_box(-12.0, 12.0, -66.0, -34.0, Color(0.26, 0.31, 0.26))      # the garden
	_mm_box(6.3, 36.0, -60.0, -51.0, Color(0.26, 0.28, 0.25))        # the passage
	_mm_box(36.0, 70.0, -60.0, -51.0, Color(0.55, 0.40, 0.16))       # corridor and exit
	_mm_box(47.0, 61.6, -64.0, -60.0, Color(0.55, 0.40, 0.16))       # north spur
	_mm_box(47.0, 61.6, -51.0, -47.5, Color(0.55, 0.40, 0.16))       # south spur
	_mm_box(54.6, 61.6, -66.0, -60.5, Color(0.52, 0.30, 0.24))       # store N
	_mm_box(46.8, 54.0, -49.4, -44.0, Color(0.52, 0.30, 0.24))       # store S
	var dia := ColorRect.new()
	dia.color = Color(0.32, 0.46, 0.60)
	dia.size = Vector2(7.0, 7.0)
	dia.pivot_offset = Vector2(3.5, 3.5)
	dia.position = _mm_px(54.0, -55.5) - Vector2(3.5, 3.5)
	dia.rotation = PI * 0.25
	dia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mm_plan.add_child(dia)


## A plan of whatever she is standing in, sampled from collision: a cell is lit when there is a
## surface under her feet within reach. That is the same test the character passes, so the map
## cannot disagree with the level — the hole in the deck is dark because she would fall in it.
## The plan is built a few rows at a time across frames. Rendering the whole thing at once was
## 4096 raycasts on the main thread in a single frame, which is exactly the hitch that reads as
## "walking got slow after I dropped off the stairs" — an area change triggered it, and the stall
## landed on the next thing the player did.
func _mm_begin(area: String) -> void:
	_mm_pending = area
	_mm_rows = 0
	_mm_img = Image.create(MM_RASTER, MM_RASTER, false, Image.FORMAT_RGBA8)
	_mm_span = MM_SPAN
	if area == "stair":
		_mm_span = 16.0
	elif area == "woodland":
		_mm_span = MM_SPAN_WOOD
	_mm_tex.visible = true
	_mm_plan.visible = false


func _mm_step() -> void:
	if _mm_img == null or _mm_pending == "" or player == null:
		return
	var space := get_world_3d().direct_space_state
	if space == null:
		return
	var feet: float = player.position.y
	var step: float = _mm_span / float(MM_RASTER)
	var ox: float = player.position.x - _mm_span * 0.5
	var oz: float = player.position.z - _mm_span * 0.5
	var stop: int = mini(_mm_rows + MM_ROWS_PER_TICK, MM_RASTER)
	for j in range(_mm_rows, stop):
		for i in MM_RASTER:
			var wx: float = ox + (float(i) + 0.5) * step
			var wz: float = oz + (float(j) + 0.5) * step
			var q := PhysicsRayQueryParameters3D.create(
				Vector3(wx, feet + 1.0, wz), Vector3(wx, feet - 1.5, wz))
			q.collide_with_areas = false
			var hit: Dictionary = space.intersect_ray(q)
			var col := Color(0.05, 0.06, 0.06, 1.0)
			if not hit.is_empty():
				if float(hit["position"].y) > feet - 1.2:
					col = Color(0.30, 0.34, 0.28, 1.0)
				else:
					col = Color(0.15, 0.17, 0.15, 1.0)
			_mm_img.set_pixel(i, j, col)
	_mm_rows = stop
	if _mm_rows >= MM_RASTER:
		_mm_tex.texture = ImageTexture.create_from_image(_mm_img)
		_mm_img = null
		_mm_pending = ""


func _build_minimap() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5            # over the fades, under nothing
	add_child(layer)
	_mm_root = Control.new()
	_mm_root.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_mm_root.offset_left = -(MM_SIZE + MM_PAD)
	_mm_root.offset_right = -MM_PAD
	_mm_root.offset_top = MM_PAD
	_mm_root.offset_bottom = MM_PAD + MM_SIZE
	_mm_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_mm_root)

	# border, then the panel inset inside it
	var edge := ColorRect.new()
	edge.color = Color(0.74, 0.78, 0.62, 1.0)
	edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mm_root.add_child(edge)
	var inner := Control.new()
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = 2.0
	inner.offset_top = 2.0
	inner.offset_right = -2.0
	inner.offset_bottom = -2.0
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.clip_contents = true
	_mm_root.add_child(inner)
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.05, 0.05, 0.94)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(bg)
	_mm_canvas = inner

	# two layers: the hand-drawn plan for the town, and a raster for the places that have no
	# drawn plan (roof, stair, floor below, woodland). Only one is visible at a time.
	_mm_plan = Control.new()
	_mm_plan.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mm_plan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(_mm_plan)

	_mm_tex = TextureRect.new()
	_mm_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mm_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_mm_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mm_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mm_tex.visible = false
	inner.add_child(_mm_tex)

	_mm_label = Label.new()
	_mm_label.text = ""
	_mm_label.add_theme_font_size_override("font_size", 11)
	_mm_label.add_theme_color_override("font_color", Color(0.82, 0.86, 0.72))
	_mm_label.position = Vector2(4.0, MM_SIZE - 16.0)
	_mm_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mm_label.z_index = 3
	inner.add_child(_mm_label)

	_mm_draw_passage()

	# the player: a yellow square, moved every tick
	var halo := ColorRect.new()
	halo.color = Color(0.05, 0.05, 0.04)
	halo.size = Vector2(11.0, 11.0)
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(halo)
	_mm_halo = halo
	_mm_dot = ColorRect.new()
	_mm_dot.color = Color(1.0, 0.86, 0.16)
	_mm_dot.size = Vector2(7.0, 7.0)
	_mm_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(_mm_dot)


func _tick_minimap() -> void:
	if _mm_dot == null or player == null:
		return
	var area := _mm_area()
	var here := Vector2(player.position.x, player.position.z)
	if area != _mm_area_now or here.distance_to(_mm_last) > 20.0:
		_mm_area_now = area
		_mm_last = here
		if area == "passage":
			_mm_draw_passage()
		else:
			_mm_begin(area)
		if _mm_label != null:
			_mm_label.text = area.to_upper()
	if _mm_pending != "":
		_mm_step()
	var p: Vector2
	if _mm_tex != null and _mm_tex.visible:
		# a raster plan is centred on her, so she is always the middle of it
		p = Vector2(MM_SIZE, MM_SIZE) * 0.5
	else:
		p = _mm_px(player.position.x, player.position.z)
	_mm_dot.position = p - _mm_dot.size * 0.5
	if _mm_halo != null:
		_mm_halo.position = p - _mm_halo.size * 0.5


func _hold_debug_camera() -> void:
	var qy := _web_query()
	if qy.contains("cam=play"):
		# eye level in the crossing, looking down the equipment
		_cam_fixed = true
		_cam_fixed_tf = Transform3D(Basis(Vector3.UP, PI), Vector3(54.3, 2.3, -46.5))
		_cam_fixed_fov = 74.0
	elif qy.contains("cam=shopn"):
		# the north-spur store, from five metres out in the spur
		_cam_fixed = true
		_cam_fixed_tf = Transform3D(Basis(Vector3.UP, 0.0), Vector3(58.1, 1.90, -58.4))
		_cam_fixed_fov = 62.0
	elif qy.contains("cam=shops"):
		# the south-spur store, seen from its entrance
		_cam_fixed = true
		_cam_fixed_tf = Transform3D(Basis(Vector3.UP, PI), Vector3(50.4, 1.75, -51.4))
		_cam_fixed_fov = 74.0
	elif qy.contains("cam=shop"):
		# legacy name for the north store view
		_cam_fixed = true
		_cam_fixed_tf = Transform3D(Basis(Vector3.UP, 0.0), Vector3(58.1, 1.75, -58.2))
		_cam_fixed_fov = 74.0
	var vcam := get_viewport().get_camera_3d()
	if vcam == null:
		return
	if _cam_fixed:
		if vcam.get_parent() != self:
			vcam.reparent(self, true)
			vcam.top_level = true
		vcam.global_transform = _cam_fixed_tf
		vcam.fov = _cam_fixed_fov
		return
	var q := _web_query()
	if not q.contains("cam="):
		return
	var pos := Vector3.ZERO
	var rot := Vector3.ZERO
	var fov := 70.0
	if q.contains("cam=plan"):
		pos = Vector3(49.0, 46.0, -59.0)
		rot = Vector3(-90, 0, 0)
		fov = 62.0
	elif q.contains("cam=store2"):
		pos = Vector3(51.0, 1.9, -60.0)
		rot = Vector3(-2, 0, 0)
		fov = 70.0
	elif q.contains("cam=store"):
		pos = Vector3(47.0, 1.9, -58.5)
		rot = Vector3(-2, 180, 0)
		fov = 70.0
	elif q.contains("cam=entry"):
		pos = Vector3(34.2, 3.0, -59.0)
		rot = Vector3(-3, -90, 0)
		fov = 74.0
	elif q.contains("cam=street"):
		pos = Vector3(36.0, 4.0, -59.0)
		rot = Vector3(-5, -90, 0)
		fov = 72.0
	else:
		return
	_ensure_garden()
	camera.global_position = pos
	camera.rotation_degrees = rot
	camera.fov = fov
	# Fixed views are for looking at the level, and the level is night-lit: from 90 m up
	# everything reads black. One tall flood light, only while a debug view is active.
	_light(Vector3(49.0, 40.0, -59.0), "ffffff", 700.0, 90.0)
	_cam_fixed_tf = camera.global_transform
	_cam_fixed_fov = fov
	_cam_fixed = true

func _cam_x() -> float:
	return camera.global_position.x if camera != null else 0.0

func _cam_z() -> float:
	return camera.global_position.z if camera != null else 0.0

func _barrel_positions() -> String:
	var out := PackedStringArray()
	for b in _barrels:
		var n: Node3D = b.get("node")
		if n != null and is_instance_valid(n):
			out.append("%.1f,%.2f,%.1f" % [n.global_position.x, n.global_position.y, n.global_position.z])
	return " | ".join(out)

func _tick_barrels() -> void:
	for b in _barrels:
		var l: OmniLight3D = b["light"]
		if l == null or not is_instance_valid(l):
			continue
		var ph: float = b["phase"]
		l.light_energy = float(b["base"]) * (1.0 + 0.06 * sin(_t * 8.5 + ph) + 0.04 * sin(_t * 23.0 + ph * 2.3))

## Two in the alley against the shop walls, three around the open square — clear of the tested
## route down the middle and clear of the roadblock detour.
func _place_barrel_fires() -> void:
	# No barrel in the alley: the only spot that fitted sat inside the stair stringer and its
	# barrel was clipping through the newel. It is deleted rather than moved — the lamp row
	# already lights that lane.

	# ONE in the open garden, clear of the faces at +-5.5 and the stall at (4.3, -54.5).
	_add_barrel_fire(3.4, 0.0, -49.0, 5.0, 13.0)

	# The street past the collapse: the corridor between the garden and the plaza (x 6..36,
	# z -50..-61) had no light at all. These line both walls and leave the middle to walk down.

	# (the open area's fires went with the open area)
	#
	# Five along the town street, one at each corner the walk passes: the north store (food,
	# x 54.6..61.6 / z -60.5..-66.0), the south store (tools, x 46.8..54.0 / z -44.0..-49.4),
	# the entrance the corridor comes in through and the exit past the crossing, plus one
	# beside the playground diamond at (54, -55.5). Each sits about a metre out from the corner
	# so its collider and its light clear the shopfront, and none of them lands on the
	# merchants' spots at (58.1, -63) and (50.4, -47).
	_add_barrel_fire(53.4, 0.0, -59.7, 3.4, 10.0)    # north (food) store, front-left corner
	_add_barrel_fire(45.9, 0.0, -49.0, 3.4, 10.0)    # south (tools) store, front-right corner
	_add_barrel_fire(39.5, 0.0, -51.0, 3.4, 10.0)    # town entrance, north corner
	_add_barrel_fire(39.5, 0.0, -60.0, 3.4, 10.0)    # town exit, south corner
	_add_barrel_fire(58.6, 0.0, -55.5, 3.4, 10.0)    # beside the playground

## The night skyline sits 130 m behind whatever the camera is looking at, so it reads as a
## distant city rather than a poster: billboarded, unshaded, depth-tested (so walls still hide
## it), and its bottom edge parked just below eye level so the silhouette lands on the horizon.
const BG_NIGHT := "res://assets/bg_night.png"
const BG_DIST := 130.0
const BG_PIXEL := 0.44          # 600x300 source -> a 264x132 m canvas at 130 m

func _build_backdrop() -> void:
	if _bg != null or not ResourceLoader.exists(BG_NIGHT):
		return
	var tex := load(BG_NIGHT)
	if tex == null:
		return
	var sp := Sprite3D.new()
	sp.name = "backdrop"
	sp.texture = tex
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.shaded = false
	sp.no_depth_test = false
	sp.render_priority = -8
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.pixel_size = BG_PIXEL
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	# the scene's night tonemapping and fog pull the source down to near-black; lift it so the
	# skyline reads as a city rather than a shadow
	sp.modulate = Color(1.85, 1.85, 1.85)
	add_child(sp)
	_bg = sp
	# the dome is a solid shell at the same distance: it would hide the skyline entirely
	if sky_dome != null:
		sky_dome.visible = false

func _tick_backdrop() -> void:
	if _bg == null or camera == null:
		return
	var basis := camera.global_transform.basis
	var base := camera.global_position + (-basis.z) * BG_DIST
	var h: float = float(_bg.texture.get_height()) * BG_PIXEL
	# centred, so shifting up by half its height minus a few metres puts the silhouette
	# baseline just under the horizon line
	_bg.global_position = base + basis.y * (h * 0.5)

## Third-person chase for the open district. Every term is damped with a delta-corrected rate —
## `1 - exp(-k * delta)` — rather than a fixed per-frame fraction, so the camera feels the same
## at 24 fps and at 144 fps instead of faster when the frame rate climbs. Level geometry between
## her and the lens pulls the boom in fast and it eases back out slowly, which is what stops a
## pillar from punching the camera through a wall and back.
const CHASE_DIST := 7.2
const CHASE_HEIGHT := 2.30
const CHASE_YAW_RATE := 4.2       # how fast the boom swings to sit behind her facing
const CHASE_MOVE_RATE := 8.0      # how fast the lens travels to its target
const CHASE_IN_RATE := 16.0       # snap in before a wall
const CHASE_OUT_RATE := 2.2       # drift back out
const CHASE_MIN_DIST := 1.9
const CHASE_LOOK_RATE := 10.0
## The boom points along a walkway, not along her body: it holds its heading while she walks
## or turns *within* one street, and only swings when she commits to a different axis — which
## is what makes the open area read as streets with corners rather than as a camera glued to
## her spine. `CHASE_AXIS_DWELL` is how long she has to travel the new axis before it counts.
const CHASE_AXIS_DWELL := 0.40
const CHASE_AXIS_SPEED := 0.9
var _chase_axis := 0.0
var _axis_cand := 0.0
var _axis_hold := 0.0
var _chase_yaw := 0.0
var _chase_dist := CHASE_DIST
var _chase_look := Vector3.ZERO

func _tick_chase(delta: float) -> bool:
	if player == null or camera == null or delta <= 0.0:
		return false
	# from the moment she turns right out of the collapse: the passage, the street and the plaza
	# all use this rig now. The old fixed side-on camera existed because the corridor is walled
	# either side — but it is open to the sky, so a boom behind her fits and reads far better.
	if player.position.x <= 6.0:
		return false
	# ── which way the boom points ──────────────────────────────────────
	# 0 = a north/south street, 1 = an east/west one. Her velocity picks the candidate; nothing
	# happens until she has actually travelled the new axis for CHASE_AXIS_DWELL, so a sidestep,
	# a wobble or turning on the spot never moves the camera.
	var v := Vector2(player.velocity.x, player.velocity.z)
	var cur_type: int = 1 if absf(sin(_chase_axis)) > 0.7 else 0
	var tgt: float = _chase_axis
	if v.length() > CHASE_AXIS_SPEED:
		var want_type: int = 1 if absf(v.x) >= absf(v.y) else 0
		if want_type != cur_type:
			if want_type == 1:
				tgt = PI * 0.5 if v.x > 0.0 else -PI * 0.5      # boom trails behind her travel
			else:
				tgt = PI if v.y < 0.0 else 0.0
	if absf(angle_difference(tgt, _chase_axis)) < 0.05:
		_axis_hold = 0.0
	else:
		if absf(angle_difference(tgt, _axis_cand)) < 0.05:
			_axis_hold += delta
		else:
			_axis_cand = tgt
			_axis_hold = delta
		if _axis_hold >= CHASE_AXIS_DWELL:
			_chase_axis = tgt
			_axis_hold = 0.0
	_chase_yaw = lerp_angle(_chase_yaw, _chase_axis, 1.0 - exp(-CHASE_YAW_RATE * delta))
	var back := Vector3(-sin(_chase_yaw), 0.0, -cos(_chase_yaw))
	var pivot := player.position + Vector3(0, 1.50, 0)
	var lens := player.position + back * CHASE_DIST + Vector3(0, CHASE_HEIGHT, 0)
	var q := PhysicsRayQueryParameters3D.create(pivot, lens)
	q.collision_mask = 1
	q.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var allowed := CHASE_DIST
	if not hit.is_empty():
		allowed = clampf(pivot.distance_to(hit.position) - 0.5, CHASE_MIN_DIST, CHASE_DIST)
	var rate := CHASE_IN_RATE if allowed < _chase_dist else CHASE_OUT_RATE
	_chase_dist = lerpf(_chase_dist, allowed, 1.0 - exp(-rate * delta))
	# the closer the boom is pulled in, the lower it sits, so a tight gap does not look down on
	# her from above like a security camera
	var height: float = CHASE_HEIGHT * (0.55 + 0.45 * (_chase_dist / CHASE_DIST))
	var pos := player.position + back * _chase_dist + Vector3(0, height, 0)
	pos.y = maxf(pos.y, player.position.y + 1.05)
	camera.position = camera.position.lerp(pos, 1.0 - exp(-CHASE_MOVE_RATE * delta))
	var want_look := player.position + Vector3(0, 1.20, 0)
	if _chase_look == Vector3.ZERO:
		_chase_look = want_look
	_chase_look = _chase_look.lerp(want_look, 1.0 - exp(-CHASE_LOOK_RATE * delta))
	camera.look_at(_chase_look, Vector3.UP)
	return true

## Godot's MeshInstance3D AABB is the rest pose, which is a standing figure — so aligning against
## it leaves a curled body floating a metre above the deck. This walks the bones instead and
## drops the model until the lowest one is on the floor.
func _ground_posed_model(pad: float = 0.10) -> void:
	if _char_model == null or _char_skel == null or player == null:
		return
	var xf := _char_skel.global_transform
	var lo := INF
	for i in _char_skel.get_bone_count():
		var y: float = (xf * _char_skel.get_bone_global_pose(i).origin).y
		lo = minf(lo, y)
	if lo == INF or lo <= -1000.0:
		return
	var deck: float = player.global_position.y - 0.85
	# a body on its side rests a little above the plank, not on its centre line
	_char_model.position.y += (deck + pad) - lo

## While she sleeps the main tick is frozen, and the imported AnimationPlayer has not populated
## its clip list at the moment the model is built — so Sleep has to be started from a live frame
## and the lying pose then aligned to the deck, or she stands there asleep.
func _tick_sleep_clip(delta: float) -> void:
	if not _sleeping or _waking:
		return
	if _char_anim == null:
		_char_anim = _find_anim(_char_model)
	if _char_anim == null:
		return
	if _char_anim.current_animation == "Sleep":
		if _sleep_align_t > 0.0:
			_sleep_align_t -= delta
			if _sleep_align_t <= 0.0:
				_ground_posed_model()
		return
	# play it by name the way _tick_character does: has_animation() reports false here even
	# though the clip is present, and that guard is what left her standing asleep
	_char_anim.play("Sleep")
	_sleep_align_t = 0.2

## She is asleep in the 3D rig's own Sleep clip. A click starts a cross-fade into standing,
## and control unlocks when the blend has had time to run.
func _tick_wake(delta: float) -> void:
	if not _waking:
		return
	_wake_t += minf(delta, 0.05) * _wake_slow
	# the clip rolls her around the model origin, so she has to be re-grounded every frame;
	# the pad eases to zero by the time she is upright and _align_feet takes over
	_ground_posed_model(lerpf(0.10, 0.0, clampf(_wake_t / WAKE_TIME, 0.0, 1.0)))
	if _wake_t >= WAKE_TIME:
		_finish_wake()

func _start_wake() -> void:
	if _waking:
		return
	_waking = true
	if controls_hint != null:
		controls_hint.visible = false
	_wake_t = 0.0
	# The Wake clip is authored in Blender: still down, up on one hand, crouched, standing. A
	# cross-fade straight from Sleep to Idle slid her upright without ever touching the floor.
	# play() is called unconditionally, the way _tick_character does — has_animation() reports
	# false on this player even when the clip is present.
	if _char_anim != null:
		_char_anim.play("Wake", 0.15)
		_char_anim.speed_scale = _wake_slow   # 1.0 in play; only a debug value slows the clip

func _finish_wake() -> void:
	_waking = false
	_sleeping = false
	if _char_model != null:
		_char_model.visible = true
	# the feet were aligned against a lying pose, so realign now that she stands
	_align_feet()
	if _char_anim != null:
		_char_anim.speed_scale = 1.0
		_char_anim.play("Idle")

func _keep_only_3d() -> void:
	if sprite != null:
		sprite.queue_free()
		sprite = null
	if sleep_sprite != null:
		sleep_sprite.queue_free()
		sleep_sprite = null
	if sleep_bubble != null:
		sleep_bubble.queue_free()
		sleep_bubble = null
	if sleep_words != null:
		sleep_words.queue_free()
		sleep_words = null
	if player == null or _char_model == null:
		return
	# asleep or mid-wake: the billboards carry her, the 3D model stays hidden
	var show_3d: bool = true   # sleeping and waking are 3D clips now, not billboards
	_char_model.visible = show_3d
	if _char_model.visible == false:
		return
	for c in player.get_children():
		if c == _char_model:
			continue
		if c is Skeleton3D or (c is Node3D and _first_skeleton(c) != null):
			c.queue_free()

func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var a := _find_anim(c)
		if a != null:
			return a
	return null

func _first_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var s := _first_skeleton(c)
		if s != null:
			return s
	return null

func _physics_process(delta: float) -> void:
	_tick_pick(delta)
	_tick_trade()
	_tick_endcard()
	_tick_town_light(delta)
	_check_cave_fire()
	_tick_hint(delta)
	_tick_relic_glow(delta)
	# The page owns the clock for the length of one `__neoAdvance` call, and can hold it
	# between calls. While either is true the engine must not tick on top of it, or the same
	# game second is simulated twice.
	if _clock_manual or _clock_hold > 0:
		return
	_tick_wake(delta)
	_tick_once(delta)
	_camera_guard()
	_keep_only_3d()

## One step of the game, at whatever delta the caller hands it.
##
## Split out of `_physics_process` when the clock bridge landed, not before: `__neoAdvance`
## has to run *this* code at a fixed 1/60, and a second copy of it would have been a second
## game that slowly drifts from the first one — the exact failure mode the bridge exists to
## remove.
func _tick_once(delta: float) -> void:
	# ── the junction: W walks the street from here ──────────────────────
	if player != null:
		var in_street: bool = player.position.x > 6.0 and player.position.x < 36.0
		if in_street != _street_axis:
			_street_axis = in_street
			_move_yaw = 0.0
			if in_street:
				# a short fade carries the 90 degree swing rather than snapping the camera
				_blink(0.18, 0.30)
				if guidance:
					guidance.flash_hint("W walks the street.")
	_tick_sleep_clip(delta)
	if _nofreeze and frozen:
		frozen = false        # debug only: the door transition must not own the player
	_tick_backdrop()
	_tick_barrels()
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

	frozen = overlay_open or (bag_screen != null and bag_screen.is_open) \
		or (trade_screen != null and trade_screen.is_open) \
		or (_fade_phase == "out" and _fade_freezes)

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
	# The opening: WASD wakes her but must not also walk her. Movement reads the engine's
	# physical-key state, not the pushed key string, so the gate has to be here.
	if _sleeping or _waking:
		input = Vector2.ZERO
	# rotate the input basis when the level turns: in the street W has to mean "east"
	# Screen-relative movement, everywhere, always.
	#
	# W is "into the screen" and A/D are "left/right on screen", derived from the camera's own
	# forward vector. That holds on the roof, down the stair, in the passage, round the
	# passage's right-hand turn and along the woodland trail, because the camera is what
	# defines "forward" in every one of those. _move_yaw stays at 0 and is no longer used to
	# rewrite the input; it only remains in the state bridge as a debug readout.
	if camera != null and is_instance_valid(camera):
		var cam_fwd := -camera.global_transform.basis.z
		cam_fwd.y = 0.0
		if cam_fwd.length() > 0.001:
			cam_fwd = cam_fwd.normalized()
			var cam_right := Vector3(-cam_fwd.z, 0.0, cam_fwd.x)
			var want := cam_fwd * (-input.y) + cam_right * input.x
			input = Vector2(want.x, want.z)
	elif absf(_move_yaw) > 0.001:
		var world := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, _move_yaw)
		input = Vector2(world.x, world.z)
	var wants_move := input != Vector2.ZERO
	input = input.normalized()
	# The end card is a hard stop in its own right: it is raised from a deferred call and the
	# opening fade's completion clears `frozen` afterwards, so the flag alone let her keep walking
	# behind an opaque screen.
	if frozen or _endcard != null:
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
		_vault_peak = maxf(_vault_peak, vpos.y)
		player.position = vpos
		player.velocity = Vector3.ZERO
		if vault_p >= 1.0:
			vaulting = false
			player.position = vault_to
	else:
		var spd: float = SPEED * _pace * (RUN_MULT if running else 1.0)
		player.velocity.x = input.x * spd
		player.velocity.z = input.y * spd
		player.velocity.y -= 9.8 * delta
		player.move_and_slide()

	_tick_fade(delta)
	_tick_dbg()
	_tick_reveal()
	# she keeps walking through a blink: only a transition that moves her (the revive) freezes
	if _fade_phase == "out" and _fade_freezes:
		input = Vector2.ZERO

	# asleep at the fire: no movement, and the first key wakes her
	if controls_hint:
		controls_hint.visible = _sleeping and not _waking and not _hint_off
	if _sleeping:
		input = Vector2.ZERO
		player.velocity.x = 0.0
		player.velocity.z = 0.0
		if _keys != "" or Input.is_anything_pressed():
			_wake()

	# ── out through the gate ─────────────────────────────────────────────────
	# Same black-then-back as the stairwell, for the same reason: the street is a different
	# place, and cutting to it in one frame reads as a jump. Fires once, on the way out.
	# The town floor sits 2 m above the alley (the bake was raised; the code-built alley was
	# not), and the doorway is only 2.75 m tall, so there is no room for stairs inside it and the
	# riser stops her dead 0.95 m short — the capsule against a wall at chest height. Step her up
	# through the threshold behind a fast fade instead, which is the same trick the stairwell and
	# the gate already use, and leaves the town's height untouched.
	if player and not _gate_step_done and player.position.z < -32.2 \
			and player.position.y < 1.5 and player.position.y > -1.0:
		_gate_step_done = true
		_transition(func() -> void:
			# land on the PASSAGE floor (~1.05, so she stands at 1.90), not the town's 2.0:
			# the town is reached further east, up the treads at x 27-31. Dropping her at 2.85
			# here put her 1.8 m above the passage floor and skipped the corridor.
			player.position = Vector3(player.position.x, 1.90, -34.6)
			player.velocity = Vector3.ZERO
			, 0.22, 0.28, false)

	if player and not _gate_blink_done and player.position.z < Z_DOOR - 0.6 and player.position.y < 4.0:
		_gate_blink_done = true
		_ensure_garden()
		# A veil, not the blink. `_blink` drives the shared fade machine, and a transition that
		# begins while the street is being built could leave its phase at "out" with input
		# suppressed — the game froze at the door with the footsteps still going. A tween on a
		# plain rect cannot deadlock: it runs on _process whatever the level is doing.
		if _gate_veil:
			var tw := create_tween()
			tw.tween_property(_gate_veil, "color:a", 1.0, 0.28)
			tw.tween_property(_gate_veil, "color:a", 0.0, 0.62)

	# ── the stairwell mouth ───────────────────────────────────────────────────
	# Stepping off the deck into the bulkhead shaft is the roof-to-second-floor transition, so
	# it blinks: once on the way in, re-armed only when she is back up on the deck.
	if player:
		var in_shaft: bool = player.position.x > 1.2 and player.position.x < 4.4 \
			and player.position.z < -2.6 and player.position.z > -9.3 \
			and player.position.y < DECK_Y - 0.35 and player.position.y > FLOOR2_Y - 1.2
		if in_shaft and not _stair_blink_done:
			_stair_blink_done = true
			# A door transition, not a walk in the dark: fade out at the mouth, put her at the
			# foot of the flight while the screen is black, fade back in on the second floor.
			# The descent is implied, the way a scene change is in an old game.
			_transition(func() -> void:
				player.position = Vector3(2.8, FLOOR2_Y + 0.95, -9.6)
				player.velocity = Vector3.ZERO
				_checkpoint = Vector3(2.8, FLOOR2_Y + 0.9, -9.6)
				events.log_event("stair_arrive", {"y": snappedf(player.position.y, 0.01)})
			, 0.5, 0.8, true)
		elif not in_shaft and player.position.y > DECK_Y - 0.2:
			_stair_blink_done = false

	# ── the drop ──────────────────────────────────────────────────────────────
	# Jumping off the ruined second floor costs 10% of health, measured from the highest
	# point she was airborne so a jump up and down on the spot does not count.
	if player:
		var grounded: bool = player.is_on_floor()
		# the fade belongs to the fall itself: fire it the instant she leaves the platform,
		# not when she lands, so the drop is what is hidden
		# x < 1.35 keeps this to the platform's open west edge (the ramp is x 1.35..4.25),
		# and the height band is generous: at the very lip her feet read 6.97, not 6.65
		if not grounded and _was_on_floor and not _fall_blinked \
				and player.position.x < 1.4 and player.position.x > -1.0 \
				and player.position.z < -6.5 and player.position.z > -11.6 \
				and player.position.y > FLOOR2_Y - 1.0 and player.position.y < DECK_Y + 0.5:
			_fall_blinked = true
			# Same handover for the drop: black at the lip, she lands on the alley floor while
			# the screen is out, and the 10% is charged at the moment of landing.
			var land_x: float = clampf(player.position.x, -4.2, 4.2)
			var land_z: float = player.position.z
			_transition(func() -> void:
				player.position = Vector3(land_x, 1.75, land_z)
				player.velocity = Vector3.ZERO
				if stats and not stats.dead:
					stats.damage(10.0)
					_fall_hits += 1
					_last_drop = FLOOR2_Y + 0.95 - 0.9
					events.log_event("fall_damage", {"drop": snappedf(_last_drop, 0.1),
						"health": snappedf(stats.health, 0.01)})
			, 0.6, 0.9, true)
		if grounded and player.position.x > 1.7 and player.position.y > FLOOR2_Y - 0.3:
			_fall_blinked = false
		if not grounded:
			_fall_apex = maxf(_fall_apex, player.position.y)
		elif not _was_on_floor:
			var drop: float = _fall_apex - player.position.y
			if drop >= 3.6 and stats and not stats.dead:
				stats.damage(10.0)
				_fall_hits += 1
				_last_drop = drop
				events.log_event("fall_damage", {"drop": snappedf(drop, 0.1),
					"health": snappedf(stats.health, 0.01)})
			_fall_apex = player.position.y
		if grounded:
			_fall_apex = player.position.y
		_was_on_floor = grounded

	# ── survival ─────────────────────────────────────────────────────────────
	# One update per physics tick, from the same three facts the game already has: is she
	# running, is she under a hole in the roof, is she sitting at the fire.
	if stats and not stats.dead:
		exposed_now = _rain_exposed()
		var want_variant := "coat" if raincoat else "off"
		if _char_model != null and _char_coat != want_variant:
			_build_character_model()
		var cq := _web_query()
		if cq.contains("cam=planS") or cq.contains("cam=planN"):
			var vc2 := get_viewport().get_camera_3d()
			if vc2 != null:
				vc2.current = true
				_rig_off = true
				vc2.top_level = true
				var southv: bool = cq.contains("cam=planS")
				vc2.global_transform = Transform3D(
					Basis.from_euler(Vector3(deg_to_rad(-52.0), 0.0, 0.0)),
					Vector3(50.4 if southv else 58.1, 14.0, -50.0 if southv else -59.0))
				vc2.fov = 78.0
				_camdbg = "plan"
		if cq.contains("cam=shopn") or cq.contains("cam=shops"):
			var south: bool = cq.contains("cam=shops")
			var vc := get_viewport().get_camera_3d()
			if vc == null:
				_camdbg = "no viewport camera"
			else:
				vc.current = true
				_rig_off = true
				if vc.get_parent() != self:
					vc.reparent(self, true)
				vc.top_level = true
				if south:
					# south shopfront faces -z, so stand in the corridor and look back at it
					vc.global_transform = Transform3D(Basis(Vector3.UP, PI),
						Vector3(50.4, 2.0, -51.6))
					vc.fov = 86.0
				else:
					vc.global_transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(-34.0), 0.0, 0.0)),
						Vector3(58.1, 7.6, -55.4))
					vc.fov = 74.0
				_camdbg = "applied %.1f,%.1f,%.1f -> viewport sees %.1f,%.1f" % [
					vc.global_position.x, vc.global_position.y, vc.global_position.z,
					get_viewport().get_camera_3d().global_position.x,
					get_viewport().get_camera_3d().global_position.z]
		# ?spawn=x,z&yaw=deg: placed once, after the level exists, so the follow camera can
		# be photographed from a known spot. Mid-run teleports are overwritten next tick.
		if not _spawn_done and player != null and not is_nan(_spawn_at.x):
			_spawn_done = true
			player.position = _spawn_at
			_spawn_snap = true
			_spawn_wait = 0.0

			player.velocity = Vector3.ZERO
			if not is_nan(_spawn_yaw):
				player.rotation.y = deg_to_rad(_spawn_yaw)
			_checkpoint = _spawn_at
		# A debug spawn is HELD at its own coordinates until there is ground under it, then dropped
		# onto that ground. Probing while she is free to fall does not work: the street is
		# assembled a tick or two after the teleport, and once she is below the floor the ray only
		# looks further down and never finds it — she fell for ever (y going negative).
		if _spawn_snap and player != null:
			player.position = _spawn_at
			player.velocity = Vector3.ZERO
			if garden_built:
				var ssp := get_world_3d().direct_space_state
				if ssp != null:
					# from just above the requested height: the baked town's floor is y 2.1, so a
					# ray that starts at her feet cannot see it (it is overhead) and she falls
					# for ever. A metre of headroom lets the floor be caught without also
					# catching the 5.5 m roofs and the shelving.
					var sq2 := PhysicsRayQueryParameters3D.create(
						_spawn_at + Vector3(0, 0.7, 0), _spawn_at - Vector3(0, 30.0, 0))
					sq2.collide_with_areas = false
					var sh: Dictionary = ssp.intersect_ray(sq2)
					if not sh.is_empty():
						player.position.y = float(sh["position"].y) + 0.85
						_spawn_snap = false
			# never hold her for ever: if there is genuinely no floor under the requested spot,
			# release the hold so at least the readout and the controls keep working
			_spawn_wait += delta
			if _spawn_wait > 3.0:
				_spawn_snap = false
		# The raised street slab has to go before she can even reach the gate, so this cannot wait
		# for _ensure_garden(). It must not run every tick either: the scan walks the whole baked
		# world, and on the CI runner that alone pushed the full-run test past its 900 s ceiling
		# twice. A handful of attempts, spaced out, is plenty - the world is loaded within a second.
		# Only spend retries once there is a world to inspect: otherwise the eight attempts are
		# used up at boot and a bake that loads later is never checked at all.
		if not _ground_fixed and world_loaded and _t > 0.4 and _t - _ground_try_at > 0.3:
			_ground_try_at = _t
			_ground_tries += 1
			if _fix_raised_ground() > 0 or _ground_tries >= 8:
				_ground_fixed = true
		_tick_character(delta)
		_hold_debug_camera()
		_tick_minimap()
		_tick_torch(delta)
		_tick_audio()
		_tick_audit()
		if _rain_flag and not _rain_started:
			_start_acid_rain()
		if _rain_started:
			_tick_rain(delta)
		if _god:
			stats.reset()   # full every tick: no thirst, no damage, no death
		else:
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
	if sprite and not _sleeping:
		var moving := input != Vector2.ZERO
		_tick_footsteps(moving and not frozen, running)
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
			var spd: float = SPEED * _pace * (RUN_MULT if running else 1.0)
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
	var eye := camera.global_position
	var body := player.position + Vector3(0, 0.9, 0) if player else eye
	var seg := body - eye
	var seg_len := maxf(seg.length(), 0.001)
	var seg_dir := seg / seg_len
	_fade_hits = 0
	for mi in _fade:
		# Segment-versus-box, not centre-versus-line. A corridor roof is 11 x 22 m, so its
		# centre is nowhere near the sight line even when the slab covers the whole screen —
		# which is exactly why the green kept covering everything.
		var box := mi.get_aabb()
		box.position += mi.global_position
		box = box.grow(0.15)
		var blocking := false
		for si in range(1, 12):
			var p := eye + seg * (float(si) / 12.0)
			if box.has_point(p):
				blocking = true
				break
		# Visibility, not alpha. A fully transparent slab still writes depth, so it kept
		# clipping whatever stood behind it — the character's legs vanished behind an
		# invisible roof. Hiding the node removes it from the depth pass entirely.
		if blocking:
			_fade_hits += 1
		mi.visible = not blocking
	for i in range(_fires.size()):
		var fl := _fires[i]
		fl.light_energy = 6.0 + 2.2 * sin(_t * 5.0 + float(i) * 2.1) + 1.1 * sin(_t * 11.0 + float(i))
	if sky_dome and player:
		sky_dome.position = Vector3(player.position.x, 0.0, player.position.z)
	# past the gate, on the ground — the roof spawn sits at z -27.6 and was waking this up
	if not garden_built and player and player.position.z < Z_DOOR + 2.0 and player.position.y < 4.0:
		_ensure_garden()

	if camera and player and not debug_top and not _rig_off:
		# Height and pitch follow the level. On the deck a level camera puts the horizon across
		# the middle of the frame and the night sky reads as a wall in front of the player;
		# looking down 19 degrees drops the horizon into the top third, where a sky belongs.
		# One angle for the whole game. This used to tilt to -17 degrees on the roof and -12 on
		# the second floor, and on the stairs that meant the pitch swung while she climbed —
		# which reads as the camera swooping for no reason she caused. Height and trail are
		# fixed; the only thing that varies is distance, and only when a wall demands it.
		# A fixed camera is for looking at the level, so nothing may move it: without this the
		# tick overwrote every ?cam= placement with the lane or chase rig one frame later.
		if debug_top:
			return
		# Past the corridor mouth the level is a 30 m plaza, and the lane rig below is wrong for
		# it twice over: it follows x at 0.55 and clamps the lens to the alley's width, which
		# left the camera parked at the origin while she walked east. Out there the boom chases.
		if _tick_chase(delta):
			return
		var cam_up := 2.6
		var pitch := -12.0
		camera.rotation_degrees.x = lerpf(camera.rotation_degrees.x, pitch, 0.10)
		var trail := 7.6
		var target := Vector3(player.position.x * 0.55, player.position.y + cam_up,
			player.position.z + trail)

		# Camera collision. A fixed offset has no idea that a wall, a roof or the bulkhead
		# has come between it and the body, so every numeric tweak traded one occlusion for
		# another: too low and she leaves the frame, too high and the bulkhead roof fills it.
		# Cast from her head back to where the camera wants to be and stop at whatever the
		# level puts in the way.
		var pivot := player.position + Vector3(0, 1.15, 0)
		var dir := (target - pivot).normalized()
		var want_dist := pivot.distance_to(target)
		var q := PhysicsRayQueryParameters3D.create(pivot, target)
		q.collision_mask = 1
		q.exclude = [player.get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		var allowed := want_dist
		if not hit.is_empty():
			allowed = maxf(pivot.distance_to(hit.position) - 0.35, 0.9)
		# Ease the DISTANCE, not the position. Snapping to the hit point every frame made the
		# camera twitch as the ray crossed edges: hit, no hit, hit again, ten times a second.
		_cam_dist = lerpf(_cam_dist, allowed, 0.10 if allowed < _cam_dist else 0.04)
		_cam_dist = clampf(_cam_dist, 0.9, want_dist)
		target = pivot + dir * _cam_dist
		# Stay inside the lane. The trailing offset is 7.6 m, and the level starts at z +2,
		# so at the spawn the camera sat 0.6 m *behind* the south wall — looking at the back
		# of it, or out of the world. Five of eight walking directions captured as a wall.
		# The lane clamp is for the ALLEY only.
		#
		# It was unconditional, so past x 6 the camera target was clamped to -4.6..4.6 —
		# 30 m behind the player in the town and 80 m behind in the woodland, which is why
		# every new zone looked like a wall instead of a path. Same mistake as _move_yaw:
		# an alley rule applied to the whole level.
		if player.position.x < 6.0:
			target.z = minf(target.z, Z_SOUTH - 1.2)
			target.x = clampf(target.x, -STREET_HALF + 0.9, STREET_HALF - 0.9)
		camera.position = camera.position.lerp(target, 0.28 if not hit.is_empty() else 0.12)
		# Never let the eye fall below the roof she is standing on: from underneath, the deck
		# slab covers the whole screen and she disappears behind it.
		# Anywhere above the alley: hold the eye over the roof. The old test was `> DECK_Y -
		# 0.6` (9.0), so a player standing on the corridor roof at 8.6 slipped under it — and
		# from below, the deck's underside fills the screen and she is behind it.
		if player.position.y > FLOOR2_Y - 1.4:
			camera.position.y = maxf(camera.position.y, DECK_Y + 1.1)
		# Nothing between her and the camera. Clamping the camera past the door was worse than
		# the problem: it pushed the camera *in front* of her and left the whole street behind
		# it, which read as a stuck view with the footsteps still going. A ray does the job for
		# every wall in the level, not just this one.
		# Pull in along the same line, never up. Lifting the camera to clear a wall changed the
		# angle looking down at her — on the stairs, where walls are always close, it turned the
		# camera nearly top-down. Distance is the only thing allowed to give way.
		var pulled := _pull_camera_in(camera.position)
		var lens_at: Vector3 = player.position + Vector3(0, 1.5, 0)
		var gap := pulled.distance_to(lens_at)
		if gap < 1.2:
			# a floor, not a lift: at 1.2 m she still fills a readable part of the frame
			pulled = lens_at + (pulled - lens_at).normalized() * 1.2
		# At the edge of the stairwell the ray found nothing to stop against — the hole is open
		# — and the camera slid below the deck, where what it saw was the underside of the roof
		# slab and the rubble on it. Height is the one dimension that can move without touching
		# the angle's pitch, because -12 degrees is what the frame is aimed at, not where it sits.
		pulled.y = maxf(pulled.y, player.position.y + 1.35)
		camera.position = pulled
		# Turn toward her, never tilt. `look_at` solves the whole orientation, so once the camera
		# was pulled in close — on the stairs it always is — the pitch it solved was whichever
		# one pointed at her from that distance, and the view swung down onto her head as she
		# climbed. Yaw only: the pitch above stays where it was set.
		var to_body: Vector3 = pivot - camera.position
		to_body.y = 0.0
		if to_body.length() > 0.4:
			var want_yaw: float = atan2(-to_body.x, -to_body.z)
			camera.rotation.y = lerp_angle(camera.rotation.y, want_yaw, 0.18)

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
		# P5 reached this gate at 16.1 s, before ever holding the relic, and found it shut with
		# nothing on it explaining why. One line, once, while she is standing at it.
		if guidance:
			guidance.flash_hint("The gate is chained shut. Something on the shelf will open it.")

	if not door_open and inventory.has("locket") and at_door:
		door_open = true
		events.log_event("door_opened", {"bag": inventory.state()})
		if guidance:
			guidance.set_objective("leave")
			# P2: six presses after the door opened, four of them successful vaults — the level
			# kept answering with nothing left to ask. Say out loud that the question is over.
			guidance.flash_hint("The chain is off. The way out is east.")
		if door_shape:
			door_shape.disabled = true
		# and anything else standing in the doorway: the leaf's own body, the frame's sill.
		# `door_shape` alone left collision on the opening, so the door read as shut.
		for bod in get_children():
			if bod is StaticBody3D:
				var bp: Vector3 = (bod as StaticBody3D).position
				if absf(bp.x) < 3.0 and absf(bp.z - Z_DOOR) < 1.8:
					bod.queue_free()
		_tween_door()

	if door_open and player.position.z < Z_DOOR - 1.4 and not _left_block:
		_left_block = true
		# The collapse used to be built by _build_passage(); the passage became a baked scene and
		# the storey stopped existing, so the trigger had nothing to drop and the beat was silently
		# gone. Build it here instead: through the gate, fifteen metres before the fall, so she
		# sees it standing and then sees it come down.
		_build_collapse()
		_start_rain_clock()
		events.log_event("left_block", {"at": snappedf(_t, 0.1), "bag": inventory.state()})
		if guidance:
			guidance.set_objective("garden")

	# The run ends at the far side of the garden, not on the doorstep: the door was the end of
	# the prototype before the garden existed, and freezing there strands her in the doorway of
	# the scene she was supposed to walk into.
	# she walks into the fall: the trigger is a few metres short of the span, so it comes down
	# ahead of her rather than on top of her
	if _left_block and not _collapse_started and player.position.z < -47.0:
		_start_collapse()

	# the passage on the right is the way on now
	if _left_block and player.position.x > 62.0 and not ended:
		ended = true
		events.log_event("ended", {"at": snappedf(_t, 0.1), "bag": inventory.state(), "via": "passage"})
	elif _left_block and player.position.z < -60.0 and not ended:
		ended = true
		events.log_event("ended", {"at": snappedf(_t, 0.1), "bag": inventory.state()})

	_poll_intro_flag(delta)
	_update_loot_list()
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
	_transition(func() -> void:
		_restart()
		player.position = pos
		_place_camera_after_revive(pos))
	player.velocity = Vector3.ZERO
	stats.reset()
	frozen = false
	resting = false
	running = false
	if guidance:
		guidance.hide_death()
		guidance.set_stats(stats.as_dict())
	events.log_event("revive", {"x": snappedf(pos.x, 0.01), "z": snappedf(pos.z, 0.01)})
	_publish_state(true)

## After a revive: put the eye where the chase camera would have it, not at the old fixed
## height, so the first frame out of black is not a jump.
func _place_camera_after_revive(pos: Vector3) -> void:
	if camera == null or player == null:
		return
	camera.position = Vector3(pos.x * 0.55, player.position.y + 3.4, pos.z + 9.8)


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
	if start_mode == "2f":
		player.position = Vector3(4.4, FLOOR2_Y + 0.9, -20.0)
		_checkpoint = player.position
	elif start_mode == "roof":
		# wakes on the deck beside the fire ring; ?start=alley keeps the alley spawn the
		# existing twenty-eight tests were written against
		player.position = Vector3(-3.15, DECK_Y + 0.9, -27.6)
		_checkpoint = player.position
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
	# Any real key press ends the opening. Polling `_keys` in _physics_process misses a tap that
	# starts and ends between two frames — which is what a nudge of a key looks like, and what
	# the tests send — so the event wakes her directly.
	if _sleeping and event is InputEventMouseButton and event.pressed:
		_wake()     # the opening listens for a click
	if _sleeping and event is InputEventKey and event.pressed and not event.echo:
		_wake()
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return

	# Jump. The row exists in the animation set, but there was never any input for it: the space
	# bar now lifts her the same 0.55 m the level was designed around, so barriers still hold.
	if key.keycode == KEY_SPACE and player != null and not _sleeping and not _waking and not frozen and not ended:
		if player.is_on_floor():
			player.velocity.y = JUMP_SPEED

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

	# An open overlay must still be closable. The trade counter sets `frozen` while it is up, and
	# the early return below then swallowed E and Esc — the only two keys that close it — so the
	# counter could only be dismissed by walking away from the shopkeeper.
	if trade_screen != null and trade_screen.is_open:
		if key.keycode == KEY_E or key.keycode == KEY_ESCAPE or key.keycode == KEY_I:
			trade_screen.close()
			get_viewport().set_input_as_handled()
			return
	if memory != null and memory.is_open and key.keycode == KEY_ESCAPE:
		memory.close()
		get_viewport().set_input_as_handled()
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
		KEY_E:
			if not _try_trade():
				pass
		KEY_M:
			if audio:
				audio.toggle()
		KEY_R:
			_restart()
		KEY_X:
			if _scrap:
				_scrap_facing()
		KEY_F:
			# The locket first, then whatever is in reach. The action bridge below already
			# falls through like this; the keyboard did not, so F picked the locket up and
			# silently ignored the table beside it.
			if not _try_take():
				_try_use()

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
	_play_pickup()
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
var _fps_walk_steps := 0
var _keys_cb: JavaScriptObject

func _install_key_bridge() -> void:
	if not OS.has_feature("web"):
		# A desktop build has no HTML shell, and the shell is where the title menu and the film
		# live. It draws both itself, in the same order: menu, film, then the music and the run.
		_show_title_screen()
		return
	_keys_cb = JavaScriptBridge.create_callback(_on_keys_pushed)
	JavaScriptBridge.get_interface("window").__neoKeysSet = _keys_cb
	# Teleport hook, for reproducing a masking report at an exact spot instead of walking
	# there: "__neoTeleport(x, z)".
	_tp_cb = JavaScriptBridge.create_callback(_on_teleport)
	JavaScriptBridge.get_interface("window").__neoTeleport = _tp_cb
	# The intro film lives in the web shell, so the shell tells the engine when it is over and
	# the music starts then. The flag covers the case where the player skips before the engine
	# has finished booting and this callback did not exist yet.
	_intro_cb = JavaScriptBridge.create_callback(_on_intro_done)
	JavaScriptBridge.get_interface("window").__neoIntroDone = _intro_cb
	if bool(JavaScriptBridge.eval("window.__neoIntroDoneFlag === true")):
		_on_intro_done([])
	else:
		# The film can end before the engine has booted (a skip a few seconds in, on a slow
		# load), which means the callback above did not exist when the shell fired it. Poll
		# the flag the shell leaves behind instead of relying on the call alone.
		_intro_timer = Timer.new()
		_intro_timer.wait_time = 0.5
		_intro_timer.autostart = true
		_intro_timer.timeout.connect(_poll_intro)
		add_child(_intro_timer)


## The native title screen. It owns the menu and the film, then hands over through
## `_on_intro_done` exactly as the web shell does, so the rest of the boot is unchanged.
var _title_screen: CanvasLayer = null


func _show_title_screen() -> void:
	if _title_screen != null or _web_query().contains("nointro"):
		_on_intro_done([])
		return
	var t = load("res://scripts/title_screen.gd")
	if t == null:
		_on_intro_done([])
		return
	_title_screen = t.new()
	add_child(_title_screen)
	_title_screen.started.connect(_on_title_started)
	frozen = true


func _on_title_started() -> void:
	frozen = false
	if _title_screen != null:
		_title_screen.queue_free()
		_title_screen = null
	_on_intro_done([])


var _tp_cb: JavaScriptObject
var _intro_cb: JavaScriptObject
var _intro_timer: Timer

## The intro film is tracked by a flag the web shell leaves on `window`, polled from the
## frame loop. The JavaScript-to-Godot callback is still registered, but it proved unreliable
## to fire from a plain `window.__neoIntroDone()` call, and the music waiting on it simply
## never started. A flag that is already true cannot be missed.
var _music_released := false
var _intro_poll := 0.0

func _poll_intro_flag(delta: float) -> void:
	if _music_released or not OS.has_feature("web"):
		return
	_intro_poll += delta
	if _intro_poll < 0.25:
		return
	_intro_poll = 0.0
	if bool(JavaScriptBridge.eval("window.__neoIntroDoneFlag === true")):
		_music_released = true
		if audio:
			audio.start()


## The film has ended (or been skipped): the music may begin.
func _on_intro_done(_args: Array) -> void:
	if _intro_timer:
		_intro_timer.stop()
		_intro_timer.queue_free()
		_intro_timer = null
	_music_released = true
	if audio:
		audio.start()


func _poll_intro() -> void:
	if OS.has_feature("web") and bool(JavaScriptBridge.eval("window.__neoIntroDoneFlag === true")):
		_on_intro_done([])

func _on_teleport(args: Array) -> void:
	if player == null or args.size() < 2:
		return
	player.position = Vector3(float(args[0]), float(args[1]), float(args[2]) if args.size() > 2 else player.position.y)
	player.velocity = Vector3.ZERO
	_sleeping = false
	_wake()

## The held keys arrive as a delimited list: "w", "w,shift", "w,a,shift".
##
## They used to be matched with `.contains()`, which is a substring test — and "wshift"
## contains an "s", so holding w and Shift also pressed south. The two cancelled, the body
## did not move at all, and the sprint read as "does nothing" rather than "walks twice".
## Token matching is the only safe form once a key name is longer than one letter.
func _key_held(k: String) -> bool:
	# the key that wakes her must not also walk her: holding W through the opening would
	# otherwise start the level mid-cutscene
	if _sleeping or _waking:
		return false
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

## Frame-budget autopilot for AC7 (`--fpswalk`). Presses forward through the real input queue
## and prints the player's position beside the frame rate, so the log proves both that frames
## were counted and that the level was being traversed while they were counted.
func _fps_walk_start() -> void:
	var t := Timer.new()
	t.wait_time = 1.0
	add_child(t)
	t.timeout.connect(_fps_walk_tick)
	_fps_walk_press(true)
	t.start()

func _fps_walk_press(down: bool) -> void:
	# a fresh press each tick keeps `is_physical_key_pressed(KEY_W)` true, which is what the
	# movement code reads — the same route into the engine that the web harness uses
	var e := InputEventKey.new()
	e.keycode = KEY_W
	e.physical_keycode = KEY_W
	e.pressed = down
	Input.parse_input_event(e)

func _fps_walk_tick() -> void:
	_fps_walk_steps += 1
	_fps_walk_press(true)
	if _fps_walk_steps % 2 == 0:
		_fps_walk_tap(KEY_SPACE)     # the vault, once the beam is in reach
	if _fps_walk_steps % 6 == 0:
		_fps_walk_tap(KEY_F)         # take the locket when the cabinet is in front of her
	var p: Vector3 = player.global_position if player != null else Vector3.ZERO
	print("FPSWALK t=%d fps=%d x=%.2f z=%.2f" % [_fps_walk_steps, Engine.get_frames_per_second(), p.x, p.z])

func _fps_walk_tap(code: int) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = pressed
		Input.parse_input_event(e)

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
## ?audit=1 — list every mesh within 6 m of the player, with name, size and whether it carries
## a texture. The editor shows a snapshot; the game builds at runtime, so this is the only way to
## name what is actually standing in front of her.
var _audit := ""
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
			elif trade_screen and trade_screen.is_open:
				trade_screen.close()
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
	_play_pickup()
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
## The rain is not instant: five seconds in the open is enough for her to notice the sky and
## still short enough that a player who walks straight through sees it start.
func _apply_rain_flag() -> void:
	if not _rain_flag or _rain_started:
		return
	_start_acid_rain()

func _start_rain_clock() -> void:
	if _rain_timer != null or _rain_started:
		return
	_rain_timer = Timer.new()
	_rain_timer.wait_time = 5.0
	_rain_timer.one_shot = true
	add_child(_rain_timer)
	_rain_timer.timeout.connect(_start_acid_rain)
	_rain_timer.start()

func _start_acid_rain() -> void:
	_rain_started = true
	weather = "acid_rain"
	_ensure_weather()
	_build_rain()
	if _weather_sys != null:
		var prof = load("res://addons/weather_atmosphere/presets/steady_rain.tres")
		if prof != null:
			_weather_sys.transition_to(prof, 3.0)
	events.log_event("weather", {"state": weather})

## The toolkit's system is instanced in code because the whole scene is: it needs the camera,
## the environment and the sun, none of which exist until the level is built.
func _ensure_weather() -> void:
	if _weather_sys != null or _world_env == null:
		return
	var path := "res://addons/weather_atmosphere/weather_system_3d.tscn"
	if not ResourceLoader.exists(path):
		return
	var ws = load(path).instantiate()
	if ws == null:
		return
	# Everything is assigned BEFORE the node enters the tree. The controller's children build
	# their emitters in _ready(), and the precipitation component reads `controller.camera`
	# there: adding the node first and wiring it afterwards left `camera` null, so `_process`
	# returned on the first line for ever and nothing was ever emitted — the rain was "on" in
	# the state and invisible on screen.
	ws.name = "WeatherSystem3D"
	ws.camera = camera
	ws.world_environment = _world_env
	ws.sun_light = _sun
	ws.effect_target = player
	# the level's own fog and tonemap are load-bearing for its look; the weather only adds
	# particles here
	ws.manage_environment = false
	ws.duplicate_environment_on_ready = false
	add_child(ws)
	_weather_sys = ws

## A storey of the ruin, standing. It comes down when she walks into the trigger zone; each piece
## has the transform it will fall into, and the tween drives them there.
func _build_collapse() -> void:
	if not _collapse_pieces.is_empty():
		return
	var pieces := [
		# a slab of first floor, held on two columns — the thing that comes down
		[Vector3(5.4, 0.3, 3.2), Vector3(-2.6, 3.35, -52.0), Vector3(-2.2, 0.55, -51.4), Vector3(0.0, 0.0, -0.55)],
		[Vector3(0.55, 3.2, 0.55), Vector3(-4.9, 1.6, -52.6), Vector3(-5.1, 0.4, -51.8), Vector3(0.3, 0.0, 1.35)],
		[Vector3(0.55, 3.2, 0.55), Vector3(-0.4, 1.6, -52.6), Vector3(-0.1, 0.38, -52.1), Vector3(-0.2, 0.2, 1.45)],
		# the wall panel behind it, which is what actually closes the road
		[Vector3(4.6, 2.4, 0.35), Vector3(-2.7, 4.4, -53.1), Vector3(-2.5, 0.5, -52.6), Vector3(0.0, 0.0, 1.5)],
		[Vector3(2.2, 1.2, 0.5), Vector3(-4.4, 4.0, -53.0), Vector3(-4.9, 0.35, -52.2), Vector3(0.4, 0.0, -1.5)],
	]
	for spec in pieces:
		var size: Vector3 = spec[0]
		var from: Vector3 = spec[1]
		var to: Vector3 = spec[2]
		var rot: Vector3 = spec[3]
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = _mat("5b615a", 0.95)
		mi.position = from
		# no collider while it stands: it is scenery until it falls
		add_child(mi)
		_collapse_pieces.append(mi)
		var xf := Transform3D(Basis.from_euler(rot), to)
		_collapse_to.append(xf)
	# dust, ready but hidden until the fall
	var r := RandomNumberGenerator.new()
	r.seed = 5511
	for i in 14:
		var puff := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		puff.mesh = sm
		var pm := StandardMaterial3D.new()
		pm.albedo_color = Color(0.62, 0.6, 0.55, 0.5)
		pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		puff.material_override = pm
		puff.position = Vector3(r.randf_range(-5.4, 0.2), r.randf_range(0.3, 2.4), r.randf_range(-53.6, -50.4))
		puff.visible = false
		puff.name = "Dust"
		add_child(puff)

## The passage that opens on the right of the fallen span: floor, two walls, and the way out.
## It exists from the start; what changes is that the road becomes impassable and this does not.
## Beyond the corridor the level opens into a district she can roam: four sides of buildings from
## the modular pack, a few free-standing shells to walk around, and lamps. Everything solid, so it
## reads as a place rather than scenery.
var _roam_built := false

## ── the passage and the open area ────────────────────────────────────────
## One corridor, in the order the plan draws it: passage out of the collapse, entry, the
## playground at the crossing, exit. Two spurs open off the crossing, one north and one south,
## each ending at a store. Everything black in the plan is unbuildable ground and is closed off
## with white walls, so the only floor she can reach is the orange shape.
##
##   corridor   x 6.3..70, z -60..-51   (the passage is x 6.3..36 of it)
##   north spur x 47..61.6, z -64..-60  ending at store N
##   south spur x 47..61.6, z -51..-47.5 ending at store S
##   playground diamond at (54, -55.5)
##   store N    x 54.6..61.6, z -66..-60.5, opens south
##   store S    x 46.8..54.0, z -49.4..-44.0, opens north
const PS_X0 := 6.3
const PS_X1 := 36.0
const OA_X1 := 70.0
const OA_Z0 := -76.0         # block edge, north
const OA_Z1 := -42.0         # block edge, south
const CR_N := -60.0          # corridor, north edge
const CR_S := -51.0          # corridor, south edge
const SP_W := 47.0           # spur, west edge
const SP_E := 61.6           # spur, east edge
const SP_N := -64.0          # north spur, far end
const SP_S := -47.5          # south spur, far end
const FAC_X := 54.3           # the play facility: one connected set, centred in the crossing
const FAC_Y := 0.9
const FAC_Z := -55.5
const WALL_H := 5.0

var _oa_mats := {}

func _oa_mat(col: String) -> StandardMaterial3D:
	if _oa_mats.has(col):
		return _oa_mats[col]
	var m := _mat(col, 0.95)
	_oa_mats[col] = m
	return m


func _oa_palette(n: Node, col: String) -> void:
	if n is MeshInstance3D:
		(n as MeshInstance3D).material_override = _oa_mat(col)
	for c in n.get_children():
		_oa_palette(c, col)


func _oa_glb(asset: String, pos: Vector3, yaw := 0.0, scl := 1.0, solid := true,
		col := "6a6f64") -> Node3D:
	var path: String = "res://assets/openarea/" + asset
	if not ResourceLoader.exists(path):
		push_warning("open area asset missing: " + asset)
		return null
	var ps: PackedScene = load(path)
	if ps == null:
		return null
	var inst: Node3D = ps.instantiate()
	inst.name = asset.get_file().get_basename()
	inst.position = pos
	inst.rotation.y = yaw
	inst.scale = Vector3.ONE * scl
	add_child(inst)
	_oa_palette(inst, col)
	if solid:
		var a: AABB = _model_world_aabb(inst)
		_collider(a.size, a.position + a.size * 0.5)
	return inst


## The passage section: same corridor the collapse detour walks into, rebuilt so it lines up
## with the area beyond it. Its walls carry the collider; the pack facades sit inside them.
## Clear the garden of everything that stands up in it. The ruined plots were built in several
## places and disabling one loop did not remove them, so this is the blunt version: any mesh
## inside the garden footprint taller than 0.8 m is deleted. Kerbs (0.7 m), the ground slabs and
## the fire barrels stay. Whatever the circled panels and crates were made by, they go.


var _garden_removed := 0
func _garden_clear() -> void:
	var doomed: Array = []
	_walk_meshes(self, doomed)
	for mi in doomed:
		var a: AABB = _model_world_aabb(mi)
		var c := a.position + a.size * 0.5
		if absf(c.x) > 12.5 or c.z > -33.0 or c.z < -66.0:
			continue
		var nm := String(mi.name).to_lower()
		if nm.begins_with("barrel") or nm.begins_with("floor"):
			continue
		if a.size.y < 0.8 or a.size.x > 20.0 or a.size.z > 30.0:
			continue
		mi.queue_free()
		_garden_removed += 1
	# and their colliders: deleting a mesh never deletes its StaticBody
	var bodies: Array = []
	_walk_bodies(self, bodies)
	for sb in bodies:
		var bp: Vector3 = (sb as StaticBody3D).position
		if absf(bp.x) > 12.5 or bp.z > -33.0 or bp.z < -66.0:
			continue
		var tall := 0.0
		for ch in (sb as StaticBody3D).get_children():
			if ch is CollisionShape3D and (ch as CollisionShape3D).shape is BoxShape3D:
				tall = maxf(tall, ((ch as CollisionShape3D).shape as BoxShape3D).size.y)
		if tall > 1.0:
			(sb as StaticBody3D).queue_free()


func _walk_meshes(node: Node, out: Array) -> void:
	for n in node.get_children():
		if n == player:
			continue
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			out.append(n)
		_walk_meshes(n, out)


func _walk_bodies(node: Node, out: Array) -> void:
	for n in node.get_children():
		if n is StaticBody3D:
			out.append(n)
		_walk_bodies(n, out)
func _build_play_facility() -> void:
	# One connected set: two towers, a plank bridge, pipe rails, cream infill panels, a
	# pitched roof, a tube slide, an open slide and a stair run, on red rubber.
	var o := Vector3(FAC_X, FAC_Y, FAC_Z)
	var parts := [
		["b", Vector3(9.000, 0.120, 7.000), Vector3(0.000, 0.060, 0.000), Vector3(0.000, 0.000, 0.000), "6e4a44"],
		["b", Vector3(0.140, 1.450, 0.140), Vector3(-0.950, 0.725, -0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.140, 1.450, 0.140), Vector3(-0.950, 0.725, 0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.140, 1.450, 0.140), Vector3(0.950, 0.725, -0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.140, 1.450, 0.140), Vector3(0.950, 0.725, 0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(2.000, 0.100, 2.000), Vector3(0.000, 1.340, 0.000), Vector3(0.000, 0.000, 0.000), "6b5b4f"],
		["b", Vector3(1.700, 0.720, 0.060), Vector3(0.000, 1.860, -0.950), Vector3(0.000, 0.000, 0.000), "c9bda2"],
		["b", Vector3(0.060, 0.720, 1.700), Vector3(-0.950, 1.860, 0.000), Vector3(0.000, 0.000, 0.000), "c9bda2"],
		["b", Vector3(0.550, 0.340, 0.040), Vector3(0.200, 1.920, -0.980), Vector3(0.000, 0.000, 0.000), "4a4d57"],
		["b", Vector3(1.900, 0.040, 0.040), Vector3(0.000, 2.340, -0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(-0.950, 1.840, -0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(-0.633, 1.840, -0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(-0.317, 1.840, -0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(-0.000, 1.840, -0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(0.317, 1.840, -0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(0.633, 1.840, -0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(0.950, 1.840, -0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.040, 0.040, 1.900), Vector3(0.950, 2.340, 0.000), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(0.950, 1.840, -0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(0.950, 1.840, -0.633), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(0.950, 1.840, -0.317), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(0.950, 1.840, -0.000), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(0.950, 1.840, 0.317), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(0.950, 1.840, 0.633), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(0.950, 1.840, 0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(1.900, 0.040, 0.040), Vector3(0.000, 2.340, 0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(-0.950, 1.840, 0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(-0.633, 1.840, 0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(-0.317, 1.840, 0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(-0.000, 1.840, 0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(0.317, 1.840, 0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(0.633, 1.840, 0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(0.950, 1.840, 0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.040, 0.040, 1.900), Vector3(-0.950, 2.340, 0.000), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(-0.950, 1.840, -0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(-0.950, 1.840, -0.633), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(-0.950, 1.840, -0.317), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(-0.950, 1.840, -0.000), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(-0.950, 1.840, 0.317), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(-0.950, 1.840, 0.633), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(-0.950, 1.840, 0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(2.200, 0.080, 1.441), Vector3(0.000, 2.925, -0.615), Vector3(31.373, 0.000, 0.000), "7d9490"],
		["b", Vector3(2.200, 0.080, 1.441), Vector3(0.000, 2.925, 0.615), Vector3(-31.373, 0.000, 0.000), "7d9490"],
		["b", Vector3(0.100, 1.210, 0.100), Vector3(-1.070, 1.945, -1.070), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.100, 1.210, 0.100), Vector3(-1.070, 1.945, 1.070), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.100, 1.210, 0.100), Vector3(1.070, 1.945, -1.070), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.100, 1.210, 0.100), Vector3(1.070, 1.945, 1.070), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.140, 2.050, 0.140), Vector3(2.050, 1.025, -0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.140, 2.050, 0.140), Vector3(2.050, 1.025, 0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.140, 2.050, 0.140), Vector3(3.950, 1.025, -0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.140, 2.050, 0.140), Vector3(3.950, 1.025, 0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(2.000, 0.100, 2.000), Vector3(3.000, 1.940, 0.000), Vector3(0.000, 0.000, 0.000), "6b5b4f"],
		["b", Vector3(1.700, 0.720, 0.060), Vector3(3.000, 2.460, -0.950), Vector3(0.000, 0.000, 0.000), "c9bda2"],
		["b", Vector3(0.060, 0.720, 1.700), Vector3(2.050, 2.460, 0.000), Vector3(0.000, 0.000, 0.000), "c9bda2"],
		["b", Vector3(0.550, 0.340, 0.040), Vector3(3.200, 2.520, -0.980), Vector3(0.000, 0.000, 0.000), "4a4d57"],
		["b", Vector3(1.900, 0.040, 0.040), Vector3(3.000, 2.940, -0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(2.050, 2.440, -0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(2.367, 2.440, -0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(2.683, 2.440, -0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(3.000, 2.440, -0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(3.317, 2.440, -0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(3.633, 2.440, -0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(3.950, 2.440, -0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.040, 0.040, 1.900), Vector3(3.950, 2.940, 0.000), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(3.950, 2.440, -0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(3.950, 2.440, -0.633), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(3.950, 2.440, -0.317), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(3.950, 2.440, -0.000), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(3.950, 2.440, 0.317), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(3.950, 2.440, 0.633), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(3.950, 2.440, 0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(1.900, 0.040, 0.040), Vector3(3.000, 2.940, 0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(2.050, 2.440, 0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(2.367, 2.440, 0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(2.683, 2.440, 0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(3.000, 2.440, 0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(3.317, 2.440, 0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(3.633, 2.440, 0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(3.950, 2.440, 0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.040, 0.040, 1.900), Vector3(2.050, 2.940, 0.000), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(2.050, 2.440, -0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(2.050, 2.440, -0.633), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(2.050, 2.440, -0.317), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(2.050, 2.440, -0.000), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(2.050, 2.440, 0.317), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(2.050, 2.440, 0.633), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.046, 1.000, 0.046), Vector3(2.050, 2.440, 0.950), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(2.200, 0.080, 1.441), Vector3(3.000, 3.525, -0.615), Vector3(31.373, 0.000, 0.000), "c63a2e"],
		["b", Vector3(2.200, 0.080, 1.441), Vector3(3.000, 3.525, 0.615), Vector3(-31.373, 0.000, 0.000), "c63a2e"],
		["b", Vector3(0.100, 1.210, 0.100), Vector3(1.930, 2.545, -1.070), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.100, 1.210, 0.100), Vector3(1.930, 2.545, 1.070), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.100, 1.210, 0.100), Vector3(4.070, 2.545, -1.070), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.100, 1.210, 0.100), Vector3(4.070, 2.545, 1.070), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(1.100, 0.080, 1.050), Vector3(1.550, 1.520, 0.000), Vector3(0.000, 0.000, 0.000), "6b5b4f"],
		["b", Vector3(1.100, 0.050, 0.050), Vector3(1.550, 2.470, -0.520), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.040, 0.950, 0.040), Vector3(1.100, 2.000, -0.520), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.040, 0.950, 0.040), Vector3(1.320, 2.000, -0.520), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.040, 0.950, 0.040), Vector3(1.540, 2.000, -0.520), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.040, 0.950, 0.040), Vector3(1.760, 2.000, -0.520), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.040, 0.950, 0.040), Vector3(1.980, 2.000, -0.520), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(1.100, 0.050, 0.050), Vector3(1.550, 2.470, 0.520), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.040, 0.950, 0.040), Vector3(1.100, 2.000, 0.520), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.040, 0.950, 0.040), Vector3(1.320, 2.000, 0.520), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.040, 0.950, 0.040), Vector3(1.540, 2.000, 0.520), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.040, 0.950, 0.040), Vector3(1.760, 2.000, 0.520), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.040, 0.950, 0.040), Vector3(1.980, 2.000, 0.520), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.270, 0.090, 1.050), Vector3(-1.918, 0.277, 0.000), Vector3(0.000, 0.000, 0.000), "8b8579"],
		["b", Vector3(0.270, 0.090, 1.050), Vector3(-1.654, 0.454, 0.000), Vector3(0.000, 0.000, 0.000), "8b8579"],
		["b", Vector3(0.270, 0.090, 1.050), Vector3(-1.389, 0.631, 0.000), Vector3(0.000, 0.000, 0.000), "8b8579"],
		["b", Vector3(0.270, 0.090, 1.050), Vector3(-1.125, 0.809, 0.000), Vector3(0.000, 0.000, 0.000), "8b8579"],
		["b", Vector3(0.270, 0.090, 1.050), Vector3(-0.861, 0.986, 0.000), Vector3(0.000, 0.000, 0.000), "8b8579"],
		["b", Vector3(0.270, 0.090, 1.050), Vector3(-0.596, 1.163, 0.000), Vector3(0.000, 0.000, 0.000), "8b8579"],
		["b", Vector3(0.270, 0.090, 1.050), Vector3(-0.332, 1.340, 0.000), Vector3(0.000, 0.000, 0.000), "8b8579"],
		["b", Vector3(2.227, 0.050, 0.050), Vector3(-1.125, 1.670, -0.555), Vector3(0.000, 0.000, 33.833), "8f5148"],
		["b", Vector3(0.050, 0.950, 0.050), Vector3(-2.050, 0.580, -0.555), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.050, 0.950, 0.050), Vector3(-0.200, 1.820, -0.555), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(2.227, 0.050, 0.050), Vector3(-1.125, 1.670, 0.555), Vector3(0.000, 0.000, 33.833), "8f5148"],
		["b", Vector3(0.050, 0.950, 0.050), Vector3(-2.050, 0.580, 0.555), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.050, 0.950, 0.050), Vector3(-0.200, 1.820, 0.555), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.335, 0.090, 1.000), Vector3(-0.464, 1.163, 1.950), Vector3(0.000, 0.000, 0.000), "8b8579"],
		["b", Vector3(0.335, 0.090, 1.000), Vector3(-0.793, 0.986, 1.950), Vector3(0.000, 0.000, 0.000), "8b8579"],
		["b", Vector3(0.335, 0.090, 1.000), Vector3(-1.121, 0.809, 1.950), Vector3(0.000, 0.000, 0.000), "8b8579"],
		["b", Vector3(0.335, 0.090, 1.000), Vector3(-1.450, 0.631, 1.950), Vector3(0.000, 0.000, 0.000), "8b8579"],
		["b", Vector3(0.335, 0.090, 1.000), Vector3(-1.779, 0.454, 1.950), Vector3(0.000, 0.000, 0.000), "8b8579"],
		["b", Vector3(0.335, 0.090, 1.000), Vector3(-2.107, 0.277, 1.950), Vector3(0.000, 0.000, 0.000), "8b8579"],
		["b", Vector3(0.335, 0.090, 1.000), Vector3(-2.436, 0.100, 1.950), Vector3(0.000, 0.000, 0.000), "8b8579"],
		["b", Vector3(2.613, 0.050, 0.050), Vector3(-1.450, 1.670, 1.420), Vector3(0.000, 0.000, -151.670), "8f5148"],
		["b", Vector3(0.050, 0.950, 0.050), Vector3(-0.300, 1.820, 1.420), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.050, 0.950, 0.050), Vector3(-2.600, 0.580, 1.420), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(2.613, 0.050, 0.050), Vector3(-1.450, 1.670, 2.480), Vector3(0.000, 0.000, -151.670), "8f5148"],
		["b", Vector3(0.050, 0.950, 0.050), Vector3(-0.300, 1.820, 2.480), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(0.050, 0.950, 0.050), Vector3(-2.600, 0.580, 2.480), Vector3(0.000, 0.000, 0.000), "8f5148"],
		["b", Vector3(3.463, 0.060, 0.920), Vector3(5.475, 1.120, -0.550), Vector3(0.000, 0.000, -28.267), "6f7f96"],
		["b", Vector3(3.463, 0.260, 0.050), Vector3(5.475, 1.290, -1.010), Vector3(0.000, 0.000, -28.267), "6f7f96"],
		["b", Vector3(3.463, 0.260, 0.050), Vector3(5.475, 1.290, -0.090), Vector3(0.000, 0.000, -28.267), "6f7f96"],
		["b", Vector3(0.100, 0.300, 0.100), Vector3(7.000, 0.150, -0.970), Vector3(0.000, 0.000, 0.000), "6b5b4f"],
		["b", Vector3(0.100, 0.300, 0.100), Vector3(7.000, 0.150, -0.130), Vector3(0.000, 0.000, 0.000), "6b5b4f"],
		["b", Vector3(0.424, 0.015, 0.251), Vector3(1.298, 0.128, -2.822), Vector3(0.000, 48.229, 0.000), "2a241f"],
		["b", Vector3(0.450, 0.015, 0.207), Vector3(0.064, 0.128, -3.053), Vector3(0.000, 39.028, 0.000), "2a241f"],
		["b", Vector3(0.264, 0.015, 0.223), Vector3(-0.649, 0.128, 2.157), Vector3(0.000, 11.142, 0.000), "2a241f"],
		["b", Vector3(0.361, 0.015, 0.475), Vector3(3.850, 0.128, 0.509), Vector3(0.000, 35.701, 0.000), "2a241f"],
		["b", Vector3(0.835, 0.015, 0.202), Vector3(3.083, 0.128, -1.389), Vector3(0.000, 12.983, 0.000), "2a241f"],
		["b", Vector3(0.294, 0.015, 0.325), Vector3(2.719, 0.128, -2.107), Vector3(0.000, 52.344, 0.000), "2a241f"],
		["b", Vector3(0.623, 0.015, 0.355), Vector3(0.411, 0.128, -2.886), Vector3(0.000, 5.364, 0.000), "2a241f"],
		["b", Vector3(0.350, 0.015, 0.500), Vector3(-0.623, 0.128, -1.227), Vector3(0.000, 52.701, 0.000), "2a241f"],
		["b", Vector3(0.506, 0.015, 0.321), Vector3(2.532, 0.128, 1.313), Vector3(0.000, 21.969, 0.000), "2a241f"],
		["b", Vector3(0.582, 0.015, 0.427), Vector3(3.226, 0.128, 1.514), Vector3(0.000, 25.914, 0.000), "2a241f"],
		["b", Vector3(0.838, 0.015, 0.235), Vector3(-0.704, 0.128, 1.697), Vector3(0.000, 13.679, 0.000), "2a241f"],
		["b", Vector3(0.528, 0.015, 0.198), Vector3(1.447, 0.128, 1.746), Vector3(0.000, 51.572, 0.000), "2a241f"],
		["b", Vector3(0.772, 0.015, 0.327), Vector3(1.680, 0.128, 0.623), Vector3(0.000, 52.191, 0.000), "2a241f"],
		["b", Vector3(0.507, 0.015, 0.575), Vector3(3.824, 0.128, -0.171), Vector3(0.000, 59.774, 0.000), "2a241f"],
		["b", Vector3(0.258, 0.015, 0.510), Vector3(1.265, 0.128, 3.254), Vector3(0.000, 73.973, 0.000), "2a241f"],
		["b", Vector3(0.399, 0.015, 0.361), Vector3(1.450, 0.128, -3.151), Vector3(0.000, 41.553, 0.000), "2a241f"],
		["b", Vector3(0.326, 0.015, 0.235), Vector3(-3.793, 0.128, 1.770), Vector3(0.000, 11.641, 0.000), "2a241f"],
		["b", Vector3(0.376, 0.015, 0.364), Vector3(3.194, 0.128, -2.768), Vector3(0.000, 40.427, 0.000), "2a241f"],
		["b", Vector3(0.566, 0.015, 0.595), Vector3(2.746, 0.128, 2.402), Vector3(0.000, 25.058, 0.000), "2a241f"],
		["b", Vector3(0.482, 0.015, 0.349), Vector3(3.304, 0.128, 3.021), Vector3(0.000, 13.583, 0.000), "2a241f"],
		["b", Vector3(0.331, 0.015, 0.289), Vector3(-2.293, 0.128, -0.099), Vector3(0.000, 53.021, 0.000), "2a241f"],
		["b", Vector3(0.386, 0.015, 0.182), Vector3(-0.697, 0.128, -0.863), Vector3(0.000, 50.971, 0.000), "2a241f"],
		["b", Vector3(0.820, 0.015, 0.505), Vector3(0.133, 0.128, 0.776), Vector3(0.000, 60.858, 0.000), "2a241f"],
		["b", Vector3(0.254, 0.015, 0.603), Vector3(2.408, 0.128, 2.472), Vector3(0.000, 71.809, 0.000), "2a241f"],
		["b", Vector3(0.467, 0.015, 0.368), Vector3(-3.410, 0.128, 0.886), Vector3(0.000, 5.602, 0.000), "2a241f"],
		["b", Vector3(0.262, 0.015, 0.278), Vector3(-2.904, 0.128, -1.056), Vector3(0.000, 4.732, 0.000), "2a241f"],
		["b", Vector3(0.220, 0.015, 0.251), Vector3(-3.427, 0.128, -0.900), Vector3(0.000, 2.295, 0.000), "2a241f"],
		["b", Vector3(0.771, 0.015, 0.469), Vector3(-3.022, 0.128, -1.635), Vector3(0.000, 31.265, 0.000), "2a241f"],
		["b", Vector3(0.449, 0.015, 0.238), Vector3(3.001, 0.128, 3.254), Vector3(0.000, 41.939, 0.000), "2a241f"],
		["b", Vector3(0.525, 0.015, 0.220), Vector3(-3.421, 0.128, -1.039), Vector3(0.000, 23.828, 0.000), "2a241f"],
		["b", Vector3(0.742, 0.015, 0.256), Vector3(-4.101, 0.128, 2.977), Vector3(0.000, 47.543, 0.000), "2a241f"],
		["b", Vector3(0.312, 0.015, 0.435), Vector3(-4.067, 0.128, 0.186), Vector3(0.000, 88.065, 0.000), "2a241f"],
		["b", Vector3(0.764, 0.015, 0.507), Vector3(-2.054, 0.128, -0.880), Vector3(0.000, 15.034, 0.000), "2a241f"],
		["b", Vector3(0.706, 0.015, 0.430), Vector3(2.400, 0.128, -1.124), Vector3(0.000, 20.074, 0.000), "2a241f"],
		["b", Vector3(0.731, 0.015, 0.643), Vector3(3.033, 0.128, 2.020), Vector3(0.000, 73.650, 0.000), "2a241f"],
		["b", Vector3(0.686, 0.015, 0.287), Vector3(0.152, 0.128, -0.953), Vector3(0.000, 2.608, 0.000), "2a241f"],
		["b", Vector3(0.238, 0.015, 0.311), Vector3(-2.071, 0.128, 1.271), Vector3(0.000, 86.086, 0.000), "2a241f"],
		["b", Vector3(0.502, 0.015, 0.620), Vector3(4.197, 0.128, 3.003), Vector3(0.000, 32.817, 0.000), "2a241f"],
		["b", Vector3(0.359, 0.015, 0.287), Vector3(-2.608, 0.128, -1.951), Vector3(0.000, 56.166, 0.000), "2a241f"],
		["b", Vector3(0.787, 0.015, 0.575), Vector3(-0.177, 0.128, 1.010), Vector3(0.000, 71.968, 0.000), "2a241f"],
		["b", Vector3(0.273, 0.015, 0.490), Vector3(3.524, 0.128, 1.863), Vector3(0.000, 67.513, 0.000), "2a241f"],
		["b", Vector3(0.521, 0.015, 0.264), Vector3(2.487, 0.128, -1.105), Vector3(0.000, 72.074, 0.000), "2a241f"],
		["b", Vector3(0.832, 0.015, 0.366), Vector3(-0.848, 0.128, 2.949), Vector3(0.000, 65.232, 0.000), "2a241f"],
		["b", Vector3(0.327, 0.015, 0.240), Vector3(-3.000, 0.128, 2.672), Vector3(0.000, 72.585, 0.000), "2a241f"],
		["b", Vector3(0.312, 0.015, 0.568), Vector3(4.131, 0.128, 1.038), Vector3(0.000, 31.537, 0.000), "2a241f"],
		["b", Vector3(0.566, 0.015, 0.242), Vector3(-4.178, 0.128, 3.108), Vector3(0.000, 58.471, 0.000), "2a241f"],
		["b", Vector3(0.349, 0.012, 0.383), Vector3(-0.113, 1.400, 0.632), Vector3(0.000, 74.354, 0.000), "2a241f"],
		["b", Vector3(0.248, 0.012, 0.205), Vector3(-0.352, 1.400, -0.441), Vector3(0.000, 52.779, 0.000), "2a241f"],
		["b", Vector3(0.263, 0.012, 0.249), Vector3(-0.627, 1.400, 0.697), Vector3(0.000, 31.841, 0.000), "2a241f"],
		["b", Vector3(0.327, 0.012, 0.292), Vector3(0.687, 1.400, -0.135), Vector3(0.000, 82.595, 0.000), "2a241f"],
		["b", Vector3(0.341, 0.012, 0.278), Vector3(0.040, 1.400, -0.818), Vector3(0.000, 39.611, 0.000), "2a241f"],
		["b", Vector3(0.239, 0.012, 0.141), Vector3(0.509, 1.400, -0.557), Vector3(0.000, 42.614, 0.000), "2a241f"],
		["b", Vector3(0.412, 0.012, 0.285), Vector3(-0.296, 1.400, 0.031), Vector3(0.000, 49.990, 0.000), "2a241f"],
		["b", Vector3(0.431, 0.012, 0.168), Vector3(0.103, 1.400, -0.428), Vector3(0.000, 24.923, 0.000), "2a241f"],
		["b", Vector3(0.427, 0.012, 0.272), Vector3(0.105, 1.400, 0.442), Vector3(0.000, 82.124, 0.000), "2a241f"],
		["b", Vector3(0.322, 0.012, 0.299), Vector3(0.009, 1.400, 0.021), Vector3(0.000, 62.346, 0.000), "2a241f"],
		["b", Vector3(0.325, 0.012, 0.279), Vector3(2.963, 2.000, 0.751), Vector3(0.000, 62.930, 0.000), "2a241f"],
		["b", Vector3(0.460, 0.012, 0.385), Vector3(2.591, 2.000, 0.101), Vector3(0.000, 84.894, 0.000), "2a241f"],
		["b", Vector3(0.449, 0.012, 0.176), Vector3(2.357, 2.000, -0.098), Vector3(0.000, 6.529, 0.000), "2a241f"],
		["b", Vector3(0.257, 0.012, 0.159), Vector3(3.288, 2.000, 0.483), Vector3(0.000, 80.732, 0.000), "2a241f"],
		["b", Vector3(0.229, 0.012, 0.326), Vector3(3.272, 2.000, -0.607), Vector3(0.000, 79.455, 0.000), "2a241f"],
		["b", Vector3(0.490, 0.012, 0.197), Vector3(3.769, 2.000, -0.173), Vector3(0.000, 43.853, 0.000), "2a241f"],
		["b", Vector3(0.497, 0.012, 0.356), Vector3(2.424, 2.000, -0.116), Vector3(0.000, 46.404, 0.000), "2a241f"],
		["b", Vector3(0.289, 0.012, 0.191), Vector3(2.691, 2.000, 0.378), Vector3(0.000, 1.753, 0.000), "2a241f"],
		["b", Vector3(0.247, 0.376, 0.020), Vector3(-0.771, 1.499, -0.980), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.020, 0.450, 0.238), Vector3(-0.980, 1.379, 0.776), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.301, 0.589, 0.020), Vector3(-0.632, 1.470, -0.980), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.020, 0.216, 0.299), Vector3(-0.980, 1.472, -0.593), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.217, 0.565, 0.020), Vector3(0.510, 1.466, -0.980), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.020, 0.260, 0.331), Vector3(-0.980, 1.607, 0.321), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.141, 0.223, 0.020), Vector3(0.301, 1.541, -0.980), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.020, 0.229, 0.336), Vector3(-0.980, 1.635, 0.483), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.139, 0.542, 0.020), Vector3(-0.693, 1.738, -0.980), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.020, 0.382, 0.198), Vector3(-0.980, 1.599, 0.683), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.182, 0.252, 0.020), Vector3(0.043, 1.457, -0.980), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.020, 0.244, 0.157), Vector3(-0.980, 1.373, -0.477), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.192, 0.322, 0.020), Vector3(0.415, 1.480, -0.980), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.020, 0.400, 0.161), Vector3(-0.980, 1.506, -0.771), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.178, 0.206, 0.020), Vector3(0.373, 1.598, -0.980), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.020, 0.276, 0.229), Vector3(-0.980, 1.771, -0.630), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.308, 0.373, 0.020), Vector3(-0.008, 1.726, -0.980), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.020, 0.357, 0.237), Vector3(-0.980, 1.659, 0.772), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.199, 0.533, 0.020), Vector3(0.331, 1.636, -0.980), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.020, 0.362, 0.200), Vector3(-0.980, 1.374, -0.592), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.136, 0.496, 0.020), Vector3(-0.391, 1.423, -0.980), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.020, 0.234, 0.313), Vector3(-0.980, 1.742, 0.273), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.185, 0.297, 0.020), Vector3(-0.331, 1.557, -0.980), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.020, 0.263, 0.223), Vector3(-0.980, 1.468, 0.739), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.344, 0.419, 0.020), Vector3(-0.409, 1.785, -0.980), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.020, 0.324, 0.202), Vector3(-0.980, 1.350, -0.189), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.229, 0.401, 0.020), Vector3(-0.478, 1.577, -0.980), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.020, 0.202, 0.181), Vector3(-0.980, 1.390, -0.161), Vector3(0.000, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.217, 0.010, 0.207), Vector3(-0.274, 3.050, -0.374), Vector3(5.135, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.412, 0.010, 0.425), Vector3(0.221, 3.050, 0.302), Vector3(22.745, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.356, 0.010, 0.298), Vector3(0.679, 3.050, -0.491), Vector3(13.449, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.457, 0.010, 0.213), Vector3(0.469, 3.050, 0.549), Vector3(7.640, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.494, 0.010, 0.444), Vector3(-0.505, 3.050, 0.033), Vector3(0.262, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.534, 0.010, 0.441), Vector3(0.457, 3.050, 0.118), Vector3(23.570, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.473, 0.010, 0.408), Vector3(-0.378, 3.050, -0.656), Vector3(-22.014, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.344, 0.010, 0.231), Vector3(0.470, 3.050, 0.082), Vector3(7.666, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.450, 0.010, 0.404), Vector3(-0.015, 3.050, -0.695), Vector3(17.862, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.499, 0.010, 0.351), Vector3(0.049, 3.050, 0.223), Vector3(-26.037, 0.000, 0.000), "2a241f"],
		["b", Vector3(0.160, 0.942, 0.160), Vector3(-0.950, 1.830, -0.950), Vector3(0.000, 0.000, 0.000), "7a5a44"],
		["b", Vector3(0.160, 0.545, 0.160), Vector3(-0.950, 1.837, 0.950), Vector3(0.000, 0.000, 0.000), "7a5a44"],
		["b", Vector3(0.160, 0.938, 0.160), Vector3(0.950, 1.807, -0.950), Vector3(0.000, 0.000, 0.000), "7a5a44"],
		["b", Vector3(0.160, 0.944, 0.160), Vector3(0.950, 2.198, 0.950), Vector3(0.000, 0.000, 0.000), "7a5a44"],
		["b", Vector3(0.160, 0.796, 0.160), Vector3(2.050, 2.727, -0.950), Vector3(0.000, 0.000, 0.000), "7a5a44"],
		["b", Vector3(0.160, 0.787, 0.160), Vector3(2.050, 2.943, 0.950), Vector3(0.000, 0.000, 0.000), "7a5a44"],
		["b", Vector3(0.160, 0.960, 0.160), Vector3(3.950, 2.895, -0.950), Vector3(0.000, 0.000, 0.000), "7a5a44"],
		["b", Vector3(0.160, 0.886, 0.160), Vector3(3.950, 2.508, 0.950), Vector3(0.000, 0.000, 0.000), "7a5a44"],
	]
	for p in parts:
		var col := String(p[4])
		if String(p[0]) == "b":
			var sz: Vector3 = p[1]
			var rt: Vector3 = p[3]
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = sz
			mi.mesh = bm
			mi.material_override = _fac_mat(col)
			mi.position = o + (p[2] as Vector3)
			mi.rotation_degrees = rt
			add_child(mi)
			var sb := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var shp := BoxShape3D.new()
			shp.size = sz
			cs.shape = shp
			sb.position = mi.position
			sb.rotation_degrees = rt
			sb.add_child(cs)
			add_child(sb)
		else:
			var rr: float = (p[1] as Vector3).x
			var hh: float = (p[1] as Vector3).y
			var cm := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = rr
			cyl.bottom_radius = rr
			cyl.height = hh
			cyl.radial_segments = 14
			cm.mesh = cyl
			cm.material_override = _fac_mat(col)
			cm.position = o + (p[2] as Vector3)
			cm.rotation_degrees = p[3]
			add_child(cm)


func _fac_mat(hex_in: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.html(hex_in)
	m.roughness = 0.85
	return m


## Give a floor slab the paving texture, tiled at `tile` metres per repeat. A plain colour on a
## 70 m corridor reads as an untextured void under the passage lamps.
func _texture_floor(mi: MeshInstance3D, size: Vector2, tile: float, tint := Color(1, 1, 1),
		mat_path := "res://assets/materials/town_ground.tres") -> void:
	if mi == null or mi.mesh == null:
		return
	# a real resource, triplanar, so the passage and garden floors read the same as the town
	var shared: StandardMaterial3D = load(mat_path)
	var m: StandardMaterial3D
	if shared != null:
		m = shared.duplicate() as StandardMaterial3D
	else:
		m = StandardMaterial3D.new()
		var tex: Texture2D = load("res://assets/floor_paving.png")
		if tex != null:
			m.albedo_texture = tex
	m.albedo_color = tint
	m.uv1_scale = Vector3(size.x / tile, 1.0, size.y / tile)
	# align the tile grid to the world, so neighbouring slabs do not restart the pattern at
	# their own corner and double up where they meet
	var wp: Vector3 = mi.global_position if mi.is_inside_tree() else mi.position
	m.uv1_offset = Vector3(fposmod(wp.x / tile, 1.0), fposmod(wp.z / tile, 1.0), 0.0)
	mi.material_override = m


func _build_passage() -> void:
	var cz: float = (CR_N + CR_S) * 0.5
	var pas_w: float = PS_X1 - PS_X0
	var pas_d: float = CR_S - CR_N
	# a thin skin sitting just proud of ground level: as a 0.4 m box its top was level with
	# whatever else owns that plane, which is why it never showed
	var floor_mi := solid_box(Vector3(pas_w, 0.08, pas_d),
		Vector3((PS_X0 + PS_X1) * 0.5, 0.02, cz), "4c524c", true)
	# straight assignment of the shared resource — no duplication, nothing to fall back to
	var pg: StandardMaterial3D = load("res://assets/materials/passage_ground.tres")
	if pg != null:
		floor_mi.material_override = pg
	else:
		print("PASSAGE MATERIAL FAILED TO LOAD")
	for zz in [CR_N, CR_S]:
		solid_box(Vector3(PS_X1 - PS_X0, 7.0, 0.4), Vector3((PS_X0 + PS_X1) * 0.5, 3.5, zz),
			"4d534c", true)
	# a denser, brighter lamp row: five pairs could not light 35 m of corridor, so the cobble
	# read as a dark void even though it was there
	for lz in [8.0, 11.5, 15.0, 18.5, 22.0, 25.5, 29.0, 32.5]:
		_light(Vector3(lz, 3.2, cz - 3.2), "e2dcc4", 9.0, 20.0)
		_light(Vector3(lz, 3.2, cz + 2.8), "e2dcc4", 9.0, 20.0)
	for lz2 in [9.5, 16.5, 23.5, 30.5]:
		_light(Vector3(lz2, 4.0, cz), "b6c4d0", 6.0, 26.0)


## A shop you can look into but not walk into. `facing` is +1 when the opening looks toward +Z.
## A plain wooden trade counter: receded body, chunky overhanging top, plank lines so it reads
## as boards, a lower shelf, and a metal wear strip on the customer side.
## Dirt: wall stains, a filthy counter top, scuffed floor, and rubble kicked against the
## base. Fixed seed so the shop looks the same every run.
## The open area stands on a slab whose top is at y 0.9; the shop geometry is authored from
## ground zero, so every vertical inside the stores goes through this.
const OA_FLOOR := 0.9


func _sy(y: float) -> float:
	return y + OA_FLOOR


## Shelving stock, a produce table, a clothes rack, rusty sheets and broken bricks — the
## difference between an empty shell and a shop that was trading before the collapse.
## Real goods from the Food_Collection pack, one model per item, placed straight on the shelf
## boards. They keep their own materials — the flat palette override is for the level, not food.
const FOOD_ITEMS := [
	"bread", "bread_lemonloaf", "crackers", "cereal", "cereal_001", "pasta", "rice",
	"can", "cansmall", "can_001", "sodacan", "sodacan_001", "milk", "butter", "egg",
	"egg_carton", "meatbox_beef", "meatbox_chicken", "meatbox_fish", "meatbox_pork",
	"biscuit_tin", "snacks1", "snacks2", "snacks3", "snack_small", "bar_choc", "bar_choc_2",
	"bar_granola", "watersmall", "waterbig", "wqtertall", "orange_juice", "tube1", "tube2",
	"tube3", "potato1", "potato2", "onions", "onion_bag", "potato_bag", "meal_container",
]


const TOOL_ITEMS := [
	"m_bandage", "m_bottle_of_pills_blue", "m_bottle_of_pills_yellow", "m_door",
	"m_first_aid_1", "m_first_aid_2", "m_first_aid_3", "m_first_aid_4", "m_first_aid_5",
	"m_pills", "m_syringe_empty", "m_syringe_green", "m_syringe_yellow",
	"m_wall_mounted_cabinet", "t_bolt_cutters", "t_bolt_cutters_a", "t_bolt_cutters_b",
	"t_bolt_cutters_c", "t_bolt_cutters_d", "t_bolt_cutters_e", "t_bolt_cutters_f",
	"t_bolt_cutters_g", "t_bolt_cutters_h", "t_brush", "t_brush_a", "t_brush_b", "t_brush_c",
	"t_hammer", "t_hammer_a", "t_hammer_b", "t_saw", "t_saw_a", "t_saw_b", "t_screwdriver",
	"t_screwdriver_a", "t_screwdriver_b", "t_spade", "t_spade_a", "t_spade_b", "t_spade_c",
	"t_wrench", "t_wrench_a", "t_wrench_b",
]


func _oa_food(rel: String, pos: Vector3, yaw := 0.0) -> void:
	var packed: PackedScene = load("res://assets/" + rel)
	if packed == null:
		return
	# Every item was exported with its origin at the base centre and scaled to shelf size, so
	# placing it is a straight "stand here". The old runtime AABB re-centring is what put all
	# 438 goods outside both shops.
	var model: Node3D = packed.instantiate()
	model.position = pos
	model.rotation.y = yaw
	add_child(model)
	_tint_goods(model, rel)


## Muted, varied tints: the packs ship flat grey metal and clinical white, which vanishes
## against the shelves. Deterministic from the item name.
const GOODS_TINT := [
	"b8452f", "c8892a", "3f7a52", "2f6a8a", "8a3a52", "b06a28",
	"5a8a3a", "2f7a72", "a04a2a", "7a5aa8", "8a7a2a", "3a5a8a",
]


func _tint_goods(model: Node3D, rel: String) -> void:
	var seed := 0
	for c in rel:
		seed = (seed * 31 + c.unicode_at(0)) % 100003
	var col := Color.html(GOODS_TINT[seed % GOODS_TINT.size()])
	for m in _food_meshes(model):
		var mi := m as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat := StandardMaterial3D.new()
			mat.albedo_color = col.lightened(0.10 if i % 2 == 0 else -0.05)
			mat.roughness = 0.86
			mi.set_surface_override_material(i, mat)


func _food_meshes(node: Node) -> Array:
	var out: Array = []
	for n in node.get_children():
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			out.append(n)
		out.append_array(_food_meshes(n))
	return out


func _oa_store_dressing(cx: float, front_z: float, back_z: float, w: float, d: float,
		facing: float, broken: bool, kind := "food") -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = int(absf(cx) * 613.0) + 7
	var wood := "5b4632"
	var back_in: float = back_z + facing * 1.45
	var fruit := ["9e4a3a", "b08a3e", "7d7a3a", "8a5a2e"]
	var drink := ["4a6a72", "5a6a4a", "6a5a72", "7a6a4a"]
	var cloth := ["5e5a52", "6b5f50", "4f5458", "736a5e"]
	# three shelf units down the back wall, four tiers each, stocked left to right
	solid_box(Vector3(w - 0.6, 2.90, 0.06),
		Vector3(cx, _sy(1.45), back_z + facing * 0.21), "3a332c", false)
	# a warm strip over the shelves: without it the goods sit in the wall's shadow and the
	# racks read as a flat brown face from the street
	var strip := solid_box(Vector3(w - 1.0, 0.07, 0.10),
		Vector3(cx, _sy(2.16), back_in) + Vector3(0, 0, 0), "ffe6b8", false)
	var stm := StandardMaterial3D.new()
	stm.albedo_color = Color(1.0, 0.92, 0.78)
	stm.emission_enabled = true
	stm.emission = Color(1.0, 0.90, 0.72)
	stm.emission_energy_multiplier = 2.6
	stm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	strip.material_override = stm
	# Open racks, their backs to the wall and the tiers facing the street, so the goods read
	# from outside. They used to be solid blocks with the stock on the far side.
	for u in 3:
		var ux: float = cx + (float(u) - 1.0) * 2.25
		# No back panel. Three solid backs filled the opening and read as wood blocks; without
		# them the shelves are open front and back, and the stock sits at the front edge.
		solid_box(Vector3(1.90, 0.08, 0.44), Vector3(ux, _sy(1.90), back_in), wood, true)   # top
		for sd in [-1.0, 1.0]:
			solid_box(Vector3(0.07, 1.90, 0.44), Vector3(ux + sd * 0.915, _sy(0.95), back_in), wood, true)
		for tier in 4:
			var ty: float = 0.24 + float(tier) * 0.46
			solid_box(Vector3(1.80, 0.05, 0.44), Vector3(ux, _sy(ty), back_in), wood, false)
			for k in 8:
				var it: float = ux - 0.79 + float(k) * 0.225
				var pick: String = FOOD_ITEMS[(u * 9 + tier * 4 + k) % FOOD_ITEMS.size()]
				_oa_food("food/%s.glb" % pick,
					Vector3(it, _sy(ty + 0.03), back_in + facing * 0.04), rnd.randf_range(-0.5, 0.5))
	# clothes rack against the east wall
	var rk: float = cx + w * 0.32
	solid_box(Vector3(0.08, 1.85, 0.08), Vector3(rk - 0.85, _sy(0.93), back_in + facing * 0.9), "4a4a44", true)
	solid_box(Vector3(0.08, 1.85, 0.08), Vector3(rk + 0.85, _sy(0.93), back_in + facing * 0.9), "4a4a44", true)
	solid_box(Vector3(1.80, 0.05, 0.05), Vector3(rk, _sy(1.82), back_in + facing * 0.9), "4a4a44", false)
	for i in 7:
		solid_box(Vector3(0.20, 0.62, 0.06), Vector3(rk - 0.78 + float(i) * 0.26, _sy(1.48),
			back_in + facing * 0.9), cloth[i % cloth.size()], false)
	# rusty sheet metal on the interior walls, edges curled
	for sd in [-1.0, 1.0]:
		var wx: float = cx + sd * (w * 0.5 - 0.22)
		for i in 4:
			var ry: float = 0.6 + float(i) * 0.62 + rnd.randf_range(-0.1, 0.1)
			solid_box(Vector3(0.05, 0.55, rnd.randf_range(0.5, 1.0)),
				Vector3(wx, _sy(ry), lerpf(front_z, back_z, rnd.randf_range(0.15, 0.85))),
				("7a4a30" if i % 2 == 0 else "66402a"), false)
	solid_box(Vector3(w * 0.55, 0.52, 0.04), Vector3(cx, _sy(2.4), back_in - facing * 0.30), "6e4630", false)
	# broken bricks: a collapsed stack and loose halves along the back wall
	for i in 6:
		solid_box(Vector3(0.24, 0.11, 0.12), Vector3(cx - 1.6 + float(i % 3) * 0.26,
			_sy(0.06 + float(int(i) / 3) * 0.12), back_in - facing * 0.95), "8a5a4a", false)
	for i in 14:
		solid_box(Vector3(rnd.randf_range(0.10, 0.22), 0.08, rnd.randf_range(0.08, 0.16)),
			Vector3(cx + rnd.randf_range(-w * 0.42, w * 0.42), _sy(0.05),
				lerpf(front_z, back_z, rnd.randf_range(0.1, 0.9))), "7d5142", false)
	if broken:
		# Painted plank. This is the arrangement the food shop already reads correctly on
		# screen: a quad whose UVs run the right way for its shopfront, texture per shop.
		var seg_w := (w - 2.6) * 0.5 - 0.3
		var sig_x: float = cx - facing * (1.3 + seg_w * 0.5 + 0.15)
		var quad := MeshInstance3D.new()
		var pm := QuadMesh.new()
		pm.size = Vector2(1.72, 0.57)
		quad.mesh = pm
		var sm := StandardMaterial3D.new()
		var tex: Texture2D = load("res://assets/sign_tools.png" if kind == "tools" else "res://assets/sign_food.png")
		if tex != null:
			sm.albedo_texture = tex
		sm.albedo_color = Color(1, 1, 1)
		sm.roughness = 0.92
		sm.emission_enabled = true
		sm.emission_texture = tex
		sm.emission_energy_multiplier = 0.4
		sm.cull_mode = BaseMaterial3D.CULL_DISABLED
		quad.material_override = sm
		quad.position = Vector3(sig_x, _sy(2.02), front_z - facing * 0.16)
		quad.rotation_degrees = Vector3(0, 0.0 if facing > 0.0 else 180.0, 0)
		add_child(quad)
		for sd in [-1.0, 1.0]:
			solid_box(Vector3(0.03, 0.03, 0.03),
				Vector3(sig_x + sd * 0.72, _sy(2.30), front_z - facing * 0.16), "3a2f24", false)
		# security bars across both window bays — vertical rods between the sill and the head
		for sxw in [-1.0, 1.0]:
			var seg_x: float = cx + sxw * (1.3 + seg_w * 0.5 + 0.15)
			var n := 7
			for i in n:
				var bx: float = seg_x - seg_w * 0.5 + seg_w * (float(i) + 0.5) / float(n)
				solid_box(Vector3(0.05, 2.35, 0.05), Vector3(bx, _sy(1.42), front_z - facing * 0.1),
					"4e3a2c", true)
			solid_box(Vector3(seg_w, 0.06, 0.06), Vector3(seg_x, _sy(1.70), front_z - facing * 0.1),
				"4e3a2c", false)


func _oa_grime(cx: float, front_z: float, back_z: float, w: float, d: float, facing: float) -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = int(absf(cx) * 977.0) + 13
	var stain := "241f1a"
	var dust := "4a423a"
	for i in 9:                       # stains down the front and back walls
		solid_box(Vector3(rnd.randf_range(0.25, 1.1), rnd.randf_range(0.3, 1.5), 0.03),
			Vector3(cx + rnd.randf_range(-w * 0.4, w * 0.4), rnd.randf_range(0.5, 2.8),
				front_z - facing * 0.18), stain, false)
	for i in 6:
		solid_box(Vector3(rnd.randf_range(0.3, 1.0), rnd.randf_range(0.3, 1.2), 0.03),
			Vector3(cx + rnd.randf_range(-w * 0.4, w * 0.4), rnd.randf_range(0.4, 2.4),
				back_z + facing * 0.18), stain, false)
	for i in 10:                      # dust and scuffs on the floor
		solid_box(Vector3(rnd.randf_range(0.25, 0.9), 0.02, rnd.randf_range(0.2, 0.8)),
			Vector3(cx + rnd.randf_range(-w * 0.42, w * 0.42), 0.105,
				lerpf(front_z, back_z, rnd.randf())), dust, false)
	for i in 4:                       # on the counter top
		solid_box(Vector3(rnd.randf_range(0.15, 0.5), 0.015, rnd.randf_range(0.12, 0.3)),
			Vector3(cx + rnd.randf_range(-1.0, 1.0), 0.965, front_z - facing * rnd.randf_range(0.15, 0.4)),
			stain, false)
	for i in 5:                       # rubble against the frontage
		solid_box(Vector3(rnd.randf_range(0.12, 0.3), rnd.randf_range(0.08, 0.22),
				rnd.randf_range(0.12, 0.3)),
			Vector3(cx + rnd.randf_range(-w * 0.45, w * 0.45), 0.12,
				front_z + facing * rnd.randf_range(0.2, 0.7)), "4a443c", false).rotation_degrees.y = rnd.randf_range(0, 90)


func _oa_wood_counter(cx: float, z: float, facing: float, width: float) -> void:
	var wood := "6b4a30"
	var dark := "4a3220"
	var top := "7d5738"
	# plain: one body, one top slab, no trim
	solid_box(Vector3(width, _sy(0.90), 0.42), Vector3(cx, _sy(0.45), z - facing * 0.28), wood, true)
	solid_box(Vector3(width + 0.06, _sy(0.06), 0.52), Vector3(cx, _sy(0.93), z - facing * 0.26), top, true)
	solid_box(Vector3(width - 0.20, _sy(0.34), 0.05), Vector3(cx, _sy(0.30), z - facing * 0.06), dark, false)


func _oa_store(x0: float, x1: float, front_z: float, back_z: float, facing: float,
		broken := false, kind := "food") -> void:
	var w := x1 - x0
	var d := absf(back_z - front_z)
	var cx := (x0 + x1) * 0.5
	var cz := (front_z + back_z) * 0.5
	var wall := "4c443b"
	solid_box(Vector3(w, _sy(0.1), d), Vector3(cx, _sy(0.05), cz), "5f5749", false)
	solid_box(Vector3(w + 0.5, _sy(0.24), d + 0.5), Vector3(cx, _sy(3.3), cz), "38312a", true)
	solid_box(Vector3(w, _sy(3.3), 0.35), Vector3(cx, _sy(1.65), back_z), wall, true)
	solid_box(Vector3(0.35, _sy(3.3), d), Vector3(x0, _sy(1.65), cz), wall, true)
	solid_box(Vector3(0.35, _sy(3.3), d), Vector3(x1, _sy(1.65), cz), wall, true)
	solid_box(Vector3(w, _sy(0.44), 0.3), Vector3(cx, _sy(3.08), front_z), "2b251f", true)
	solid_box(Vector3(0.3, _sy(3.3), 0.32), Vector3(x0 + 0.16, _sy(1.65), front_z), "2b251f", true)
	solid_box(Vector3(0.3, _sy(3.3), 0.32), Vector3(x1 - 0.16, _sy(1.65), front_z), "2b251f", true)
	# Front elevation. The shopfront used to be one open span between two corner pillars,
	# which read as a hole rather than a shop. Now: sill and head band either side of a 2.6 m
	# opening, glass between them — snapped and hanging as shards on the north store, intact on
	# the south — and a wooden counter across the opening. The counter plus the threshold
	# collider keep her outside; she trades over it when the owner goes in.
	var open_w := 2.6
	var glass := "7f939a"
	var frame := "3a322a"
	# The shopfront is OPEN above a low sill. Both side panels used to be solid wall (and
	# before that, one full-height pane), which is why the stores read as closed boxes and the
	# stock was invisible. Now: 0.55 m sill, jambs, and clear air from there to the head band.
	for sxw in [-1.0, 1.0]:
		var seg_w := (w - open_w) * 0.5 - 0.3
		var seg_x: float = cx + sxw * (open_w * 0.5 + seg_w * 0.5 + 0.15)
		solid_box(Vector3(seg_w, _sy(0.55), 0.30), Vector3(seg_x, _sy(0.28), front_z), wall, true)
		solid_box(Vector3(0.11, _sy(2.60), 0.34), Vector3(seg_x - seg_w * 0.5, _sy(1.30), front_z), frame, true)
		solid_box(Vector3(0.11, _sy(2.60), 0.34), Vector3(seg_x + seg_w * 0.5, _sy(1.30), front_z), frame, true)
		solid_box(Vector3(seg_w, _sy(0.24), 0.34), Vector3(seg_x, _sy(2.96), front_z), frame, true)
		if broken:
			for i in 4:                     # shards hanging in the opening
				var sh: float = 0.34 + fmod(float(i) * 0.41, 0.52)
				var shard := solid_box(Vector3(seg_w * 0.13, _sy(sh), 0.07),
					Vector3(seg_x - seg_w * 0.40 + i * seg_w * 0.27, _sy(2.84 - sh * 0.5), front_z),
					glass, false)
				shard.rotation_degrees.z = float(i) * 8.0 - 12.0
			for i in 3:                     # and fallen on the sill
				solid_box(Vector3(seg_w * 0.11, _sy(0.05), 0.15),
					Vector3(seg_x - seg_w * 0.30 + i * seg_w * 0.30, _sy(0.57), front_z + 0.06),
					glass, false)
	_oa_wood_counter(cx, front_z, facing, open_w + 0.6)
	_oa_grime(cx, front_z, back_z, w, d, facing)
	_oa_store_dressing(cx, front_z, back_z, w, d, facing, broken, kind)
	var panel := solid_box(Vector3(w - 0.8, _sy(0.08), d - 1.2), Vector3(cx, _sy(3.06), cz), "fff0cf", false)
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(1.0, 0.96, 0.87)
	pm.emission_enabled = true
	pm.emission = Color(1.0, 0.94, 0.82)
	pm.emission_energy_multiplier = 2.1
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	panel.material_override = pm
	_light(Vector3(cx, _sy(2.85), cz), "ffe3b8", 34.0, 16.0)
	_light(Vector3(cx, _sy(1.7), front_z - facing * 1.4), "ffeccd", 12.0, 9.0)
	_light(Vector3(cx, _sy(2.0), front_z + facing * 1.0), "ffe6c0", 7.0, 7.0)
	# the threshold: solid, invisible, exactly in the opening
	_collider(Vector3(w - 0.7, _sy(3.2), 0.3), Vector3(cx, _sy(1.6), front_z - facing * 0.3))

	var back := back_z + facing * 0.6
	var mid := cz - facing * 0.3
	var q := PI * 0.5
	var wood := "5a5045"
	# Every prop inset 0.75 m from each side wall: at true scale the cooler and the checkout
	# counter were wide enough to push through the wall panels.
	var inset := 0.75
	var inner_l := x0 + inset
	var inner_r := x1 - inset
	_oa_glb("store/SM_Glass_Drink_Cooler_Double.glb", Vector3(maxf(inner_l + 0.4, cx - 1.5), 0.0, back), q, 1.0, true, "556052")
	_oa_glb("store/SM_Ice_Cream_Freezer_Chest.glb", Vector3(minf(inner_r - 0.4, cx + 1.5), 0.0, back), q, 1.0, true, "6d6a5c")
	_oa_glb("store/SM_Open_Snack_Gondola_Rack.glb", Vector3(cx, _sy(0.0), mid), q, 1.0, true, wood)
	_oa_glb("store/SM_Checkout_Counter_L.glb", Vector3(minf(inner_r - 0.9, x1 - 2.0), 0.0, front_z + facing * 1.7), PI, 1.0, true, wood)
	_oa_glb("store/SM_Magazine_Newspaper_Stand.glb", Vector3(maxf(inner_l + 0.5, x0 + 2.0), 0.0, front_z + facing * 1.2), 0.0, 1.0, true, wood)
	_oa_glb("store/SM_Shopping_Basket_Stack.glb", Vector3(minf(inner_r - 0.3, cx + 2.1), 0.0, front_z + facing * 1.3), 0.0, 1.0, false, "5e5a4e")
	_oa_glb("store/SM_Neon_Open_Sign_Box.glb", Vector3(cx, _sy(2.55), front_z - facing * 0.25), 0.0 if facing > 0.0 else PI, 1.0, false, "c05a4a")
	_oa_glb("store/SM_Open_Snack_Gondola_Rack.glb", Vector3(cx - 1.9, _sy(0.0), mid + facing * 0.5), q, 1.0, true, "554a3c")


## The open area: corridor continuing from the passage, two spurs, the playground at the
## crossing, and the black ground closed off with white walls.
## Stone paving across the whole open area. The floor east of the door had no material at all,
## which is why it read as a void once she was out of the garden.
func _oa_ground_texture() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(OA_X1 - PS_X0 + 6.0, OA_Z1 - OA_Z0 + 4.0)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	var tex: Texture2D = load("res://assets/floor_stones.png")
	if tex != null:
		m.albedo_texture = tex
	m.albedo_color = Color(0.86, 0.86, 0.84)
	m.roughness = 0.95
	m.uv1_scale = Vector3(pm.size.x / 2.0, pm.size.y / 1.0, 1.0)
	mi.material_override = m
	mi.position = Vector3((PS_X0 + OA_X1) * 0.5, OA_FLOOR + 0.012, (OA_Z0 + OA_Z1) * 0.5)
	add_child(mi)


## ── the open area, rebuilt ───────────────────────────────────────────────────
## Stone paving, two shops you can look into but not enter, and the composite play facility.
## Everything here is built from the numbers used in the Blender proofs, and nothing is shared
## with the older builders that were still running.
func _v2_box(size: Vector3, pos: Vector3, col: String, solid := false,
		yaw := 0.0) -> MeshInstance3D:
	var mi := solid_box(size, pos, col, solid)
	if mi != null and yaw != 0.0:
		mi.rotation_degrees.y = yaw
	return mi


func _v2_ground() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(OA_X1 - PS_X0 + 8.0, OA_Z1 - OA_Z0 + 6.0)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	var tex: Texture2D = load("res://assets/floor_stones.png")
	if tex != null:
		m.albedo_texture = tex
	m.albedo_color = Color(0.80, 0.80, 0.78)
	m.roughness = 0.95
	m.uv1_scale = Vector3(pm.size.x / 2.0, pm.size.y / 1.0, 1.0)
	mi.material_override = m
	mi.position = Vector3((PS_X0 + OA_X1) * 0.5, OA_FLOOR + 0.014, (OA_Z0 + OA_Z1) * 0.5)
	add_child(mi)


## One shop. `kind` picks the goods and the board; `broken` adds snapped glass.
func _v2_store(x0: float, x1: float, front_z: float, back_z: float, facing: float,
		kind: String, broken := true) -> void:
	var w := x1 - x0
	var d := absf(back_z - front_z)
	var cx := (x0 + x1) * 0.5
	var zc := (front_z + back_z) * 0.5
	var h := 3.3
	var ow := 2.6
	var wall := "4c443b"
	var trim := "2b251f"
	var wood := "6b4a30"
	var topc := "7d5738"
	var frame := "3a322a"
	var glass := "7f939a"

	# shell
	_v2_box(Vector3(w, 0.10, d), Vector3(cx, _sy(0.05), zc), "5f5749", false)
	_v2_box(Vector3(w, h, 0.35), Vector3(cx, _sy(h * 0.5), back_z), wall, true)
	_v2_box(Vector3(0.35, h, d), Vector3(x0, _sy(h * 0.5), zc), wall, true)
	_v2_box(Vector3(0.35, h, d), Vector3(x1, _sy(h * 0.5), zc), wall, true)
	_v2_box(Vector3(w + 0.5, 0.24, d + 0.5), Vector3(cx, _sy(h + 0.05), zc), trim, true)
	_v2_box(Vector3(w, 0.44, 0.30), Vector3(cx, _sy(3.08), front_z), trim, true)
	_v2_box(Vector3(0.30, h, 0.32), Vector3(x0 + 0.16, _sy(h * 0.5), front_z), trim, true)
	_v2_box(Vector3(0.30, h, 0.32), Vector3(x1 - 0.16, _sy(h * 0.5), front_z), trim, true)

	# front elevation: low sill, jambs, head band, bars and glass either side of the opening
	var seg_w := (w - ow) * 0.5 - 0.3
	for sxw in [-1.0, 1.0]:
		var seg_x: float = cx + sxw * (ow * 0.5 + seg_w * 0.5 + 0.15)
		_v2_box(Vector3(seg_w, 0.55, 0.30), Vector3(seg_x, _sy(0.28), front_z), wall, true)
		_v2_box(Vector3(0.11, 2.60, 0.34), Vector3(seg_x - seg_w * 0.5, _sy(1.30), front_z),
			frame, true)
		_v2_box(Vector3(0.11, 2.60, 0.34), Vector3(seg_x + seg_w * 0.5, _sy(1.30), front_z),
			frame, true)
		_v2_box(Vector3(seg_w, 0.24, 0.34), Vector3(seg_x, _sy(2.96), front_z), frame, true)
		if broken:
			for i in 4:
				var sh: float = 0.34 + fmod(float(i) * 0.41, 0.52)
				var shard := _v2_box(Vector3(seg_w * 0.09, sh, 0.07),
					Vector3(seg_x - seg_w * 0.40 + i * seg_w * 0.27, _sy(2.80 - sh * 0.4),
						front_z - facing * 0.02), glass, false)
				shard.rotation_degrees.z = float(i) * 8.0 - 12.0
			for i in 3:
				_v2_box(Vector3(seg_w * 0.11, 0.05, 0.15),
					Vector3(seg_x - seg_w * 0.30 + i * seg_w * 0.30, _sy(0.57),
						front_z - facing * 0.06), glass, false)
		for i in 7:
			_v2_box(Vector3(0.05, 2.35, 0.05),
				Vector3(seg_x - seg_w * 0.5 + seg_w * (float(i) + 0.5) / 7.0, _sy(1.42),
					front_z - facing * 0.10), "4e3a2c", true)
		_v2_box(Vector3(seg_w, 0.06, 0.06), Vector3(seg_x, _sy(1.70), front_z - facing * 0.10),
			"4e3a2c", false)

	# the counter across the opening: her barrier, the owner's trading point
	_v2_box(Vector3(ow + 0.6, 0.90, 0.42), Vector3(cx, _sy(0.45), front_z + facing * 0.28),
		wood, true)
	_v2_box(Vector3(ow + 0.66, 0.06, 0.52), Vector3(cx, _sy(0.93), front_z + facing * 0.26),
		topc, true)
	_v2_box(Vector3(ow + 0.4, 0.34, 0.05), Vector3(cx, _sy(0.30), front_z + facing * 0.06),
		"4a3220", false)

	# interior: plaster back, lit strip, three open racks facing the street
	_v2_box(Vector3(w - 0.6, 2.90, 0.06), Vector3(cx, _sy(1.45), back_z - facing * 0.21),
		"3a332c", false)
	_light(Vector3(cx, _sy(2.9), zc), "ffe3b8", 30.0, 15.0)
	_light(Vector3(cx, _sy(1.7), front_z + facing * 1.4), "ffeccd", 12.0, 9.0)
	var strip := _v2_box(Vector3(w - 1.0, 0.07, 0.10),
		Vector3(cx, _sy(2.16), back_z - facing * 1.45), "ffe6b8", false)
	var stm := StandardMaterial3D.new()
	stm.albedo_color = Color(1.0, 0.92, 0.78)
	stm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	strip.material_override = stm

	var zback: float = back_z - facing * 1.45
	var pool: Array = TOOL_ITEMS if kind == "tools" else FOOD_ITEMS
	var folder: String = "tools" if kind == "tools" else "food"
	for u in 3:
		var ux: float = cx + (float(u) - 1.0) * 2.25
		_v2_box(Vector3(1.90, 0.08, 0.44), Vector3(ux, _sy(1.90), zback), wood, true)
		for sd in [-1.0, 1.0]:
			_v2_box(Vector3(0.07, 1.90, 0.44), Vector3(ux + sd * 0.915, _sy(0.95), zback),
				wood, true)
		for tier in 4:
			var ty: float = 0.24 + float(tier) * 0.46
			_v2_box(Vector3(1.80, 0.05, 0.44), Vector3(ux, _sy(ty), zback), wood, false)
			for k in 8:
				var it: float = ux - 0.79 + float(k) * 0.225
				var pick: String = String(pool[(u * 9 + tier * 8 + k) % pool.size()])
				_oa_food("%s/%s.glb" % [folder, pick],
					Vector3(it, _sy(ty + 0.03), zback + facing * 0.04), 0.0)

	# rust sheets and brick rubble
	for sd in [-1.0, 1.0]:
		for i in 4:
			_v2_box(Vector3(0.05, 0.55, 0.85),
				Vector3(cx + sd * (w * 0.5 - 0.22), _sy(0.60 + float(i) * 0.62),
					zc + (float(i) - 1.5) * 1.1),
				"7a4a30" if i % 2 == 0 else "66402a", false)
	_v2_box(Vector3(w * 0.55, 0.52, 0.04), Vector3(cx, _sy(2.40), back_z - facing * 0.28),
		"6e4630", false)
	for i in 6:
		_v2_box(Vector3(0.24, 0.11, 0.12),
			Vector3(cx - 1.6 + float(i % 3) * 0.26, _sy(0.06 + float(int(i) / 3) * 0.12),
				back_z - facing * 0.50), "8a5a4a", false)
	for i in 14:
		_v2_box(Vector3(0.16, 0.08, 0.12),
			Vector3(x0 + 0.6 + fmod(float(i) * 0.37, w - 1.2), _sy(0.05),
				zc + (float(i % 5) - 2.0) * 0.6), "7d5142", false)

	# the board, right-hand bay from the street
	if kind == "tools":
		return
	var sig_x: float = cx - facing * (ow * 0.5 + seg_w * 0.5 + 0.15)
	var quad := MeshInstance3D.new()
	var pm2 := QuadMesh.new()
	pm2.size = Vector2(1.72, 0.57)
	quad.mesh = pm2
	var sm := StandardMaterial3D.new()
	var tex2: Texture2D = load("res://assets/sign_food.png")
	if tex2 != null:
		sm.albedo_texture = tex2
	sm.emission_enabled = true
	sm.emission_texture = tex2
	sm.emission_energy_multiplier = 0.4
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material_override = sm
	quad.position = Vector3(sig_x, _sy(2.02), front_z - facing * 0.16)
	quad.rotation_degrees = Vector3(0, 0.0 if facing > 0.0 else 180.0, 0)
	add_child(quad)
	for sd in [-1.0, 1.0]:
		_v2_box(Vector3(0.03, 0.03, 0.03),
			Vector3(sig_x + sd * 0.72, _sy(2.30), front_z - facing * 0.16), "3a2f24", false)


func _build_open_area_v2() -> void:
	_v2_ground()
	# walkable paving colour over the block, so the stone reads warm rather than grey
	_v2_box(Vector3(OA_X1 - PS_X0 - 4.0, 0.06, CR_S - CR_N - 2.0),
		Vector3((PS_X0 + OA_X1) * 0.5, OA_FLOOR + 0.02, (CR_N + CR_S) * 0.5), "8a7250", false)
	_v2_store(54.6, 61.6, -60.5, -66.0, 1.0, "food", true)
	_v2_store(46.8, 54.0, -49.4, -44.0, -1.0, "tools", true)
	_build_play_facility()


func _build_open_area() -> void:
	var cx: float = (PS_X1 + OA_X1) * 0.5
	var cz: float = (OA_Z0 + OA_Z1) * 0.5
	var ccz: float = (CR_N + CR_S) * 0.5

	# floor for the whole block, then the walkable orange shape laid over it
	solid_box(Vector3(OA_X1 - PS_X1 + 8.0, 0.4, OA_Z1 - OA_Z0 + 8.0), Vector3(cx, -0.2, cz), "555b52", true)
	solid_box(Vector3(OA_X1 - PS_X1, 0.07, CR_S - CR_N), Vector3(cx, 0.035, ccz), "c9963f", false)
	solid_box(Vector3(SP_E - SP_W, 0.07, CR_N - SP_N), Vector3((SP_W + SP_E) * 0.5, 0.035, (SP_N + CR_N) * 0.5), "c9963f", false)
	solid_box(Vector3(SP_E - SP_W, 0.07, SP_S - CR_S), Vector3((SP_W + SP_E) * 0.5, 0.035, (CR_S + SP_S) * 0.5), "c9963f", false)

	# ── white walls over every black quadrant ──
	# Four corner masses plus the strips beyond each spur end, so every surface she can reach
	# is the orange shape and nothing else.
	var wc := "e2e2dc"
	var wh := WALL_H
	solid_box(Vector3(SP_W - PS_X1, wh, CR_N - OA_Z0), Vector3((PS_X1 + SP_W) * 0.5, wh * 0.5, (OA_Z0 + CR_N) * 0.5), wc, true)
	solid_box(Vector3(OA_X1 - SP_E, wh, CR_N - OA_Z0), Vector3((SP_E + OA_X1) * 0.5, wh * 0.5, (OA_Z0 + CR_N) * 0.5), wc, true)
	solid_box(Vector3(SP_W - PS_X1, wh, CR_S - OA_Z1), Vector3((PS_X1 + SP_W) * 0.5, wh * 0.5, (CR_S + OA_Z1) * 0.5), wc, true)
	solid_box(Vector3(OA_X1 - SP_E, wh, CR_S - OA_Z1), Vector3((SP_E + OA_X1) * 0.5, wh * 0.5, (CR_S + OA_Z1) * 0.5), wc, true)
	# beyond the far end of the north spur, and beyond the south spur
	solid_box(Vector3(SP_E - SP_W, wh, SP_N - OA_Z0), Vector3((SP_W + SP_E) * 0.5, wh * 0.5, (OA_Z0 + SP_N) * 0.5), wc, true)
	solid_box(Vector3(SP_E - SP_W, wh, OA_Z1 - SP_S), Vector3((SP_W + SP_E) * 0.5, wh * 0.5, (SP_S + OA_Z1) * 0.5), wc, true)

	_oa_ground_texture()

	# ── the two shops, at the ends of the spurs ──
	_oa_store(54.6, 61.6, -60.5, -66.0, 1.0, true, "food")     # north spur, opens south
	_oa_store(46.8, 54.0, -49.4, -44.0, -1.0, true, "tools")    # south spur, opens north

	# ── the playground: one connected set in the crossing ──
	_build_play_facility()

	# ── lighting: the crossing, the entry, the exit ──
	_light(Vector3(FAC_X, 6.5, FAC_Z), "a8bccd", 6.0, 26.0)
	_light(Vector3(PS_X1 + 6.0, 5.5, ccz), "9fb2c0", 3.4, 16.0)
	_light(Vector3(OA_X1 - 3.0, 5.5, ccz), "9fb2c0", 3.4, 16.0)
	_light(Vector3((SP_W + SP_E) * 0.5, 5.0, SP_N + 1.5), "9fb2c0", 2.8, 14.0)
	_light(Vector3((SP_W + SP_E) * 0.5, 5.0, SP_S - 1.5), "9fb2c0", 2.8, 14.0)


func _place_building(part: String, pos: Vector3, yaw: float, width_m: float, solid := false,
		fill := true) -> Node3D:
	var path := "res://assets/buildings/" + part
	if not ResourceLoader.exists(path):
		return null
	var mesh = load(path)
	if not (mesh is Mesh):
		return null
	var a: AABB = (mesh as Mesh).get_aabb()
	if a.size.x <= 0.0:
		return null
	var k: float = width_m / a.size.x
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.scale = Vector3(k, k, k)
	mi.material_override = _mat("5c625c", 0.95)
	mi.position = Vector3(pos.x - (a.position.x + a.size.x * 0.5) * k,
		pos.y - a.position.y * k, pos.z)
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# the OBJ geometry has no collision of its own, so a box matching its footprint stands in for
	# it. Without this the district looks solid and is walked straight through.
	if solid and fill:
		# The modular pack's pieces are open shells — a shopfront face with no back and no sides — so from
		# inside the plaza you could see straight through them into the void. A filler box of
		# the same footprint closes each one. No collision: the StaticBody below already has it.
		solid_box(Vector3(absf(a.size.x * k) - 0.25, absf(a.size.y * k) - 0.1,
			absf(a.size.z * k) - 0.25),
			pos + Vector3(0.0, a.size.y * k * 0.5, 0.0), "3d423a", false)
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		# A pack part scaled to a 5.4 m frontage can end up thinner than the 0.15 m trim, which
		# made BoxShape3D reject the size and left that building with NO collision at all — the
		# "I can walk through it" parts. Clamped, never negative.
		box.size = Vector3(maxf(absf(a.size.x * k) - 0.15, 0.12), maxf(absf(a.size.y * k), 0.12),
			maxf(absf(a.size.z * k) - 0.15, 0.12))
		shape.shape = box
		body.add_child(shape)
		body.position = pos + Vector3(0.0, a.size.y * k * 0.5, 0.0)
		body.rotation.y = yaw
		add_child(body)
	return mi

## The fall itself: pieces go over together, the front one first, and the collider lands with the
## rubble at the end so the player is never pushed through a wall that has not arrived yet.
func _start_collapse() -> void:
	if _collapse_started or _collapse_pieces.is_empty():
		return
	_collapse_started = true
	# (no cutscene wall: it sealed the garden)
	var longest := 0.0
	for i in _collapse_pieces.size():
		var piece: Node3D = _collapse_pieces[i]
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(piece, "transform", _collapse_to[i], 1.1).set_delay(float(i) * 0.07) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		longest = maxf(longest, float(i) * 0.07 + 1.1)
	# dust on landing, not on take-off
	for child in get_children():
		if child.name.begins_with("Dust") and child is MeshInstance3D:
			var puff := child as MeshInstance3D
			puff.visible = true
			puff.scale = Vector3(0.4, 0.4, 0.4)
			var dt := create_tween()
			dt.set_parallel(true)
			dt.tween_property(puff, "scale", Vector3(2.2, 1.6, 2.2), 1.6).set_delay(0.5)
			dt.tween_property(puff, "position:y", puff.position.y + 0.9, 1.6).set_delay(0.5)
			dt.tween_property(puff.material_override, "albedo_color:a", 0.0, 1.8).set_delay(0.7)
	var land := create_tween()
	land.tween_interval(longest)
	land.tween_callback(_collapse_landed)

func _collapse_landed() -> void:
	if _collapse_done:
		return
	_collapse_done = true
	# the collider arrives with the rubble
	_add_roadblock(-52.4, -6.4, 2.2)
	events.log_event("collapse", {"at": snappedf(_t, 0.1)})

## A fall of building across the street: a mound of snapped slabs and concrete with a real
## collider, so it is a detour rather than scenery the player walks through. Two of these, offset
## across the road, make the dog-leg the scene is built around — left round the first, forward,
## right round the second.
func _add_roadblock(z: float, x0: float, x1: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(absf(z) * 131.0) + int(absf(x0) * 17.0)
	var span: float = x1 - x0
	var n := int(maxf(4.0, span / 0.85))
	# the blocking mass: axis-aligned boxes only, so the collider matches what is drawn
	for i in n:
		var x: float = lerpf(x0, x1, (float(i) + 0.5) / float(n))
		var h: float = r.randf_range(1.7, 3.3)
		solid_box(Vector3(span / float(n) * 1.1, h, r.randf_range(1.3, 2.6)),
			Vector3(x, h * 0.5, z + r.randf_range(-0.35, 0.35)),
			["5c625c", "555b55", "4e544e", "636862"][i % 4], true)
		# rebar standing out of the broken top
		for k in 2:
			solid_box(Vector3(0.05, 0.55, 0.05),
				Vector3(x + r.randf_range(-0.35, 0.35), h + 0.22, z + r.randf_range(-0.5, 0.5)),
				"7a4a2e", false)
	# loose slabs leaning on the pile, decorative only: a rotated box cannot be trusted to carry
	# its collider with it
	for k in 3:
		var lean := solid_box(Vector3(1.6, 0.26, 1.0),
			Vector3(lerpf(x0, x1, r.randf()), r.randf_range(0.8, 2.0), z + r.randf_range(1.2, 2.4)),
			"5a605a", false)
		lean.rotation.z = r.randf_range(-0.5, 0.5)
	# dust and chips at the foot of it
	for i in 14:
		var s2: float = r.randf_range(0.14, 0.38)
		solid_box(Vector3(s2 * 2.0, s2, s2 * 1.5),
			Vector3(lerpf(x0, x1, r.randf()), s2 * 0.5, z + r.randf_range(0.9, 3.2)),
			["4a4a44", "3d3f3a", "56534a"][i % 3], false)

## 420 quads is enough to read as rain at this camera distance and cheap enough that moving them
## by hand each tick stays under the suite's budget. Each drop is a billboard, so the streaks face
## the camera whatever direction she walks.
func _build_rain() -> void:
	if _rain_mm != null:
		return
	var q := QuadMesh.new()
	q.size = Vector2(0.036, 0.68)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = 420
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# the drops are lit only by their own emission: at the old 50% alpha and 0.5 energy they
	# vanished wherever the level was dark, which read as "the rain stopped" in the open area
	m.albedo_color = Color(0.74, 0.84, 0.96, 0.74)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.emission_enabled = true
	# Depth-test off: in the open garden something opaque writes depth in front of the drops and
	# they disappear completely — the instances are there, the node is visible, and nothing
	# draws. Drawing them last, without a depth test, puts the rain back in view everywhere.
	m.no_depth_test = true
	m.emission = Color(0.52, 0.66, 0.85)
	m.emission_energy_multiplier = 1.35
	# A MultiMesh's AABB is derived once from where its instances were when it was built, so as
	# soon as the drops follow her 40 m down the street the whole node sits outside its own
	# bounds and the renderer culls it — which is why the rain stopped the moment she reached
	# the open area. An explicit world-sized AABB keeps it drawn everywhere.
	mm.custom_aabb = AABB(Vector3(-200.0, -40.0, -300.0), Vector3(460.0, 120.0, 480.0))
	_rain_mm = MultiMeshInstance3D.new()
	_rain_mm.name = "AcidRain"
	_rain_mm.multimesh = mm
	_rain_mm.material_override = m
	_rain_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain_mm.render_priority = 2
	add_child(_rain_mm)
	var r := RandomNumberGenerator.new()
	r.seed = 8117
	for i in 420:
		_rain_seeds.append(Vector3(r.randf_range(-15.0, 15.0), r.randf_range(0.0, 17.0), r.randf_range(-15.0, 15.0)))
	# place them once so the first frame is not a wall of quads at the origin
	_tick_rain(0.0)

## Drops fall and the volume follows her: the seeds are relative to her, the height is absolute,
## so walking forward brings fresh air into the volume instead of dragging the same curtain.
func _tick_rain(delta: float) -> void:
	if _rain_mm == null or player == null:
		return
	var o: Vector3 = player.position
	var fall := 16.0 * delta
	for i in _rain_seeds.size():
		var s3: Vector3 = _rain_seeds[i]
		s3.y -= fall
		if s3.y < -0.6:
			s3.y += 17.6
		_rain_seeds[i] = s3
		_rain_mm.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(o.x + s3.x, s3.y, o.z + s3.z)))

## What the sprite is actually drawing: the bound texture's path and size, the material's
## tint, and the colour of the pixel at the top of the current cell. Written because the head
## renders pale in game while the atlas file is brown, and guessing at that cost several passes.
const CHAR_GLB := "res://assets/character.glb"
const CHAR_GLB_COAT := "res://assets/character_coat.glb"
const CHAR_GLB_NOPACK := "res://assets/character_nopack.glb"   # the opening: she has not found her pack yet
const CHAR_HEIGHT := 3.824          # the model's own height in Blender units

## Loads the rigged glTF and takes over from the billboard. Returns silently if the asset is
## missing, so a build without it still plays with the sheet.
## The two variants share a rig and bone names, so everything downstream is identical: only the
## mesh differs. pick_coat decides which blend was exported.
func _build_character_model() -> void:
	var want := "coat" if raincoat else ("pack" if has_pack else "nopack")
	if _char_model != null and _char_coat == want:
		return
	var path := CHAR_GLB_NOPACK
	if want == "coat":
		path = CHAR_GLB_COAT
	elif want == "pack":
		path = CHAR_GLB
	if not ResourceLoader.exists(path):
		path = CHAR_GLB
	if not ResourceLoader.exists(path):
		return
	if _char_model != null:
		_char_model.queue_free()
		_char_model = null
		_char_skel = null
		_char_bones.clear()
	_char_coat = want
	var ps = load(path)
	if ps == null:
		return
	_char_model = ps.instantiate()
	if _char_model == null:
		return
	# no scaling here: the GLB is exported at 1.75 m with its transforms applied, because scaling
	# the parent of a Skeleton3D collapses a skinned mesh's limbs into its torso in Godot
	_char_model.scale = Vector3.ONE
	# the player's origin is the capsule's centre, so drop the model to put her feet on the ground
	_char_model.position = Vector3(0, -0.85, 0)
	player.add_child(_char_model)
	_char_anim = _find_anim(_char_model)
	if _char_anim != null:
		for n in _char_anim.get_animation_list():
			var a: Animation = _char_anim.get_animation(n)
			if a == null:
				continue
			# only the cycles loop; Idle, Jump and Sleep are held or played once
			a.loop_mode = Animation.LOOP_LINEAR if n in ["Walk", "Run"] else Animation.LOOP_NONE
		# while she is asleep the tick is frozen, so the clip has to be right at build time
		if _sleeping and _char_anim.has_animation("Sleep"):
			_char_anim.play("Sleep")
		elif _char_anim.has_animation("Idle"):
			_char_anim.play("Idle")
	_char_skel = _find_skeleton(_char_model)
	if _char_skel == null:
		return
	for i in _char_skel.get_bone_count():
		_char_bones[_char_skel.get_bone_name(i)] = i
	# the sheet is what this replaces
	if sprite != null:
		sprite.visible = false
	if not _flat_off:
		_flat_shade_character()
	_align_feet()
	if player.get_node_or_null("char_light") == null:
		var cl := OmniLight3D.new()
		cl.name = "char_light"
		cl.position = Vector3(0, 1.9, 0.6)
		cl.light_energy = 2.6
		cl.omni_range = 7.0
		cl.light_color = Color(1.0, 0.94, 0.86)
		cl.shadow_enabled = false
		player.add_child(cl)
	for b in ["thigh_L", "thigh_R", "shin_L", "shin_R", "arm_L", "arm_R", "fore_L", "fore_R"]:
		if not _char_bones.has(b):
			push_warning("character rig is missing bone " + b)

## Put her boots on the ground. The imported model's origin is not her feet — measuring the
## world-space AABB is the only reliable way, and without it she stands with her legs inside the
## floor, which also hides the leg animation entirely.
## The model ships with smooth, lit materials, which is what makes her read as a smooth 3D figure
## pasted into a pixel-art street — and which also means she goes nearly invisible in the unlit
## stretches, where "feet missing" was really "nothing lit down there". Every surface is replaced
## with an unshaded, palette-quantised version of its own colour: flat fills, hard edges, always
## legible, and it matches the level's flat look instead of fighting it.
func _flat_shade_character() -> void:
	if _char_model == null:
		return
	var quant := 12.0    # steps per channel: enough to keep her colours, few enough to read flat
	for mi in _all_meshes(_char_model):
		var count: int = mi.mesh.get_surface_count() if mi.mesh != null else 0
		for surf in count:
			var src := mi.get_active_material(surf)
			var col := Color(0.7, 0.7, 0.7)
			if src is BaseMaterial3D:
				col = (src as BaseMaterial3D).albedo_color
				if (src as BaseMaterial3D).albedo_texture != null:
					col = (src as BaseMaterial3D).albedo_texture.get_image().get_pixel(
						int((src as BaseMaterial3D).albedo_texture.get_width() * 0.5),
						int((src as BaseMaterial3D).albedo_texture.get_height() * 0.5))
			var q := Color(
				roundf(col.r * quant) / quant,
				roundf(col.g * quant) / quant,
				roundf(col.b * quant) / quant, 1.0)
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = q
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.set_surface_override_material(surf, m)

func _all_meshes(n: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if n is MeshInstance3D:
		out.append(n as MeshInstance3D)
	for c in n.get_children():
		out.append_array(_all_meshes(c))
	return out

func _align_feet() -> void:
	if _char_model == null or player == null:
		return
	var box := _model_world_aabb(_char_model)
	if box.size.y <= 0.0:
		return
	var ground: float = player.global_position.y - 0.85
	_char_model.position.y -= box.position.y - ground

func _model_world_aabb(n: Node) -> AABB:
	var out := AABB()
	var first := true
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		var b: AABB = mi.global_transform * mi.get_aabb()
		out = b
		first = false
	for c in n.get_children():
		var cb := _model_world_aabb(c)
		if cb.size.y <= 0.0:
			continue
		if first:
			out = cb
			first = false
		else:
			out = out.merge(cb)
	return out

func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n as Skeleton3D
	for c in n.get_children():
		var found := _find_skeleton(c)
		if found != null:
			return found
	return null

## Point a bone at a direction in WORLD space. Rather than guessing which local axis is the swing
## axis — which produced arms out at head height and legs folded into the torso — this computes the
## rotation from the bone's rest direction to the wanted one, so it holds for any roll and any
## heading. Godot bones point along their local +Y.
## Set a bone's pose rotation directly in its own space. No conversion, no target direction:
## the rotation values come from Blender, where they were measured against this exact rig.
func _pose_local(name: String, q: Quaternion) -> void:
	if not _char_bones.has(name):
		return
	_char_skel.set_bone_pose_rotation(_char_bones[name], q)

func _pose_dir(name: String, target_world: Vector3) -> void:
	if not _char_bones.has(name):
		return
	_pose_dir_on(_char_skel, _char_bones, name, target_world)

## set_bone_pose_rotation works in the PARENT's space, applied on top of the bone's rest. So the
## target has to be brought into the parent's space, and compared against the bone's rest direction
## in that same space. Mixing skeleton space with the local rest basis rotated limbs the wrong way:
## a thigh asked to point down ended up pointing up, which is the folded lower body.
static func _pose_dir_on(skel: Skeleton3D, bones: Dictionary, name: String, target_world: Vector3) -> void:
	if skel == null or not bones.has(name):
		return
	var idx: int = bones[name]
	var parent_g := Basis()
	var parent: int = skel.get_bone_parent(idx)
	if parent >= 0:
		parent_g = skel.get_bone_global_pose(parent).basis
	var to_parent: Basis = (parent_g.inverse() * skel.global_transform.basis).inverse()
	var target: Vector3 = (to_parent * target_world).normalized()
	var rest_dir: Vector3 = (skel.get_bone_rest(idx).basis * Vector3.UP).normalized()
	if rest_dir.dot(target) > 0.9999:
		skel.set_bone_pose_rotation(idx, Quaternion())
		return
	var axis: Vector3 = rest_dir.cross(target)
	if axis.length() < 0.0001:
		skel.set_bone_pose_rotation(idx, Quaternion())
		return
	skel.set_bone_pose_rotation(idx, Quaternion(axis.normalized(), rest_dir.angle_to(target)))

## Pose a bone by a rotation expressed in WORLD axes, converted into the bone's own space.
## Local axes were the bug behind the lower body folding into the torso: a glTF bone's local X is
## not the swing axis, so a thigh rotated about it lifts the leg up against the chest instead of
## swinging it forward. rest⁻¹ · R · rest is the similarity transform that makes an intended
## world rotation land correctly whatever the bone's roll is.
func _pose_world(name: String, axis: Vector3, deg: float) -> void:
	if not _char_bones.has(name):
		return
	var idx: int = _char_bones[name]
	# LOCAL rest, not global: set_bone_pose_rotation takes a rotation relative to the parent's
	# pose, so converting with the global rest basis scaled her badly — which is what turned her
	# into a mushroom in game while the same GLB rendered correctly on its own
	var rest: Basis = _char_skel.get_bone_rest(idx).basis
	var q := Quaternion(axis, deg_to_rad(deg))
	var local := rest.inverse() * Basis(q) * rest
	var cur: Quaternion = _char_skel.get_bone_pose_rotation(idx)
	_char_skel.set_bone_pose_rotation(idx, (local.get_rotation_quaternion() * cur).normalized())

## Both bones of a pair get the same world rotation with opposite signs, which is what makes a
## walk read as a walk: left leg forward while the right goes back.
## Every bone back to its rest rotation before the cycle is applied: compositions would otherwise
## accumulate frame after frame and the pose would drift into nonsense.
func _reset_pose() -> void:
	if _char_skel == null:
		return
	for idx in _char_bones.values():
		_char_skel.set_bone_pose_rotation(int(idx), Quaternion())

func _pose_pair(a: String, b: String, axis: Vector3, deg: float) -> void:
	_pose_world(a, axis, deg)
	_pose_world(b, axis, -deg)

## Turn her body to the direction of travel and run the cycle. Counter-phase by construction:
## the left arm swings opposite the left leg, and the right arm opposite the right leg.
func _tick_character(delta: float) -> void:
	if _char_skel == null or _char_model == null or player == null:
		return
	var spd := Vector2(player.velocity.x, player.velocity.z).length()
	var moving := spd > 0.35
	if moving:
		# the model faces +Z, so the yaw is the plain direction of travel
		var want := atan2(player.velocity.x, player.velocity.z)
		_char_model.rotation.y = lerp_angle(_char_model.rotation.y, want, clampf(delta * 10.0, 0.0, 1.0))
		_char_phase += delta * (8.4 if running else 5.4)
	else:
		_char_phase = lerpf(_char_phase, round(_char_phase / PI) * PI, clampf(delta * 6.0, 0.0, 1.0))
	# keep her boots on the ground: the one-shot alignment at build time ran before the player's
	# transform had settled, and she stood a capsule-radius into the floor with her feet and the
	# whole leg cycle out of sight
	# while she is asleep or getting up the AABB describes the standing rest pose, and applying
	# it here undid _ground_posed_model every frame — which is why she rose through the air
	if not (_sleeping or _waking):
		var box := _model_world_aabb(_char_model)
		var ground_now: float = player.global_position.y - 0.85
		var off: float = box.position.y - ground_now
		if absf(off) > 0.004:
			_char_model.position.y -= off

	var amp := 1.0 if moving else 0.0
	if not player.is_on_floor():
		amp = 0.35
	# The standing pose is baked into the GLB's REST pose in Blender (arms down, legs straight),
	# so nothing here rotates a bone. Every attempt to pose the rig arithmetically folded a limb:
	# rotating a bone by a guessed axis folded the legs into the torso, and converting world axes
	# through the wrong space sent the thighs upwards. A baked rest pose cannot do either.
	# The walk and the standing pose are baked animation clips inside the GLB (authored in Blender
	# and exported), so the engine plays them instead of rotating bones itself. Hand-posing the rig
	# is what folded her legs into her torso and lifted her arms to head height.
	# while the get-up is running the clip belongs to _start_wake: without this guard the tick
	# re-selects "Sleep" every frame (she is still _sleeping) and the Wake clip never shows,
	# which is what made the wake look instant
	if _char_anim != null and not _waking:
		var clip := "Idle"
		if _sleeping:
			clip = "Sleep"
		elif not player.is_on_floor():
			clip = "Jump"
		elif moving:
			clip = "Run" if running else "Walk"
		if _char_anim.current_animation != clip:
			_char_anim.play(clip)
			if clip == "Jump":
				_char_anim.seek(0.0, true)

## The 3D character's state: whether the rig was found, where the model sits, and what the thigh
## bone is doing right now — the difference between "animation is off" and "animation is playing
## where you cannot see it" is not visible in a screenshot.
func _bones_for_dbg() -> int:
	return _char_bones.size()

func _char_dbg() -> String:
	if _char_model == null:
		return "no-model"
	var box := _model_world_aabb(_char_model)
	var ground: float = (player.global_position.y - 0.85) if player else 0.0
	var thigh := "-"
	if _char_skel != null and _char_bones.has("thigh_L"):
		var q := _char_skel.get_bone_pose_rotation(_char_bones["thigh_L"])
		thigh = "%.2f" % q.get_euler().x
	# count the meshes and name them: "too many arms and legs" is either a duplicate instance or
	# a model with duplicated limb meshes, and only the names tell them apart
	var meshes: int = _all_meshes(_char_model).size()
	var names: Array[String] = []
	for mi in _all_meshes(_char_model):
		names.append(mi.name)
	var kids: int = 0
	if player != null:
		for c in player.get_children():
			if c is Node3D and not (c is CollisionShape3D):
				kids += 1
	var chars: int = 0
	if player != null:
		for c in player.get_children():
			if c is Skeleton3D or (c is Node3D and _first_skeleton(c) != null):
				chars += 1
	return "clip=%s chars=%d sprite=%s sleep=%s bones=%d meshes=%d kids=%d feet=%.2f ground=%.2f top=%.2f thigh=%s names=%s" % [
		_char_anim.current_animation if _char_anim != null else "-",
		chars, str(sprite != null and sprite.visible), str(sleep_sprite != null and sleep_sprite.visible),
		_bones_for_dbg(), meshes, kids, box.position.y, ground, box.position.y + box.size.y,
		thigh, ",".join(names).substr(0, 160)]
	return "bones=%d meshes=%d kids=%d feet=%.2f ground=%.2f top=%.2f thigh=%s names=%s" % [
		_char_bones.size(), meshes, kids, box.position.y, ground, box.position.y + box.size.y,
		thigh, ",".join(names).substr(0, 160)]

func _sprite_dbg() -> String:
	if sprite == null or sprite.texture == null:
		return "no-texture"
	var tex: Texture2D = sprite.texture
	var tint := "-"
	if _sprite_front != null:
		var c := _sprite_front.albedo_color
		tint = "%.2f,%.2f,%.2f,%.2f" % [c.r, c.g, c.b, c.a]
	var px := "-"
	var img := tex.get_image()
	if img != null and not img.is_empty():
		var col: int = sprite.frame % 8
		var row: int = int(sprite.frame / 8)
		var x: int = col * 48 + 24
		var y: int = row * 64 + 14
		if x < img.get_width() and y < img.get_height():
			var c2 := img.get_pixel(x, y)
			px = "%.2f,%.2f,%.2f,%.2f" % [c2.r, c2.g, c2.b, c2.a]
	return "%s %s tint=%s px=%s" % [tex.resource_path, str(tex.get_size()), tint, px]

func _rain_exposed() -> bool:
	if player == null or weather != "acid_rain":
		return false
	var x: float = player.position.x
	var z: float = player.position.z
	# out in the garden there is nothing overhead at all, so every drop reaches her
	if z < Z_DOOR:
		return true
	for h in VOX.HOLES:
		if x > float(h["x0"]) - 0.2 and x < float(h["x1"]) + 0.2 \
				and absf(z - float(h["z"])) < float(h["hz"]) + 0.2:
			return true
	return false

## The sprite is drawn through a material override, so setting `sprite.texture` alone changed
## nothing on screen: the material kept the sheet it was built with. Every swap goes through
## here so the atlas and the albedo texture can never disagree.
func _set_sheet(packed: bool) -> void:
	var path := PLAYER_SHEET
	if not packed:
		path = PLAYER_SHEET_NOPACK if ResourceLoader.exists(PLAYER_SHEET_NOPACK) else PLAYER_SHEET
	if not ResourceLoader.exists(path):
		return
	var tex = load(path)
	if sprite:
		sprite.texture = tex
	if _sprite_front:
		_sprite_front.albedo_texture = tex


## Footsteps follow the same rule as the walk cycle: sound only while she is moving along
## the floor. Airborne, frozen or standing still and both loops are silent.
func _tick_footsteps(moving: bool, sprinting: bool) -> void:
	var want := "run" if (moving and sprinting) else ("walk" if moving else "")
	if want == _step_state:
		return
	_step_state = want
	if walk_player and walk_player.playing:
		walk_player.stop()
	if run_player and run_player.playing:
		run_player.stop()
	if want == "walk" and walk_player and walk_player.stream:
		walk_player.play()
	elif want == "run" and run_player and run_player.stream:
		run_player.play()


## Flicker for the roof lamps: two slow sines at different rates per lamp, never below 70%,
## so the light breathes the way a failing bulb or a fire across the deck does.
func _tick_lights() -> void:
	for i in _roof_lamps.size():
		var lamp: Dictionary = _roof_lamps[i]
		var node: OmniLight3D = lamp["node"]
		if not is_instance_valid(node):
			continue
		var ph: float = float(lamp["phase"])
		var k: float = 0.86 + 0.10 * sin(_t * 6.3 + ph) + 0.06 * sin(_t * 11.1 + ph * 1.7)
		node.light_energy = float(lamp["base"]) * k


## One sound per pickup. Restarting the stream rather than mixing two, so a fast double
## take does not stack into a clipped burst.
## Every collider body within 8 m of the alley's south end, with its size. This is how the
## blocker gets named instead of guessed at.

## Delete every textured mesh in the garden, the passage and the open area. Those are the
## imported leftovers — the corrugated sheet, the crates, the poles — and they are the things
## that read as walls but carry no collision. The game's own geometry is palette-only, so this
## cannot touch it; her model and the sky are exempt.
var _tex_removed := 0

func _strip_area_textures() -> void:
	var meshes: Array = []
	_walk_all_meshes(self, meshes)
	for m in meshes:
		var mi := m as MeshInstance3D
		if String(mi.name).begins_with("Sky"):
			continue
		var a: AABB = _model_world_aabb(mi)
		var c := a.position + a.size * 0.5
		if c.z > -33.0:
			continue                      # the alley keeps its dressing
		if not _has_texture(mi):
			continue
		mi.queue_free()
		_tex_removed += 1


## Delete the mesh in front of the player and print what it was. `?scrap=1` only.
func _scrap_facing() -> void:
	if player == null:
		return
	var from: Vector3 = player.global_position + Vector3(0, 1.0, 0)
	var to: Vector3 = from - player.global_transform.basis.z * 4.0
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collide_with_areas = false
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		_show_scrap("X: nothing in front")
		return
	var body = hit.get("collider")
	var col = hit.get("collider")
	# find the mesh that sits on the collider's transform
	var target: Node3D = null
	if col is Node3D:
		target = col
		for ch in (col as Node).get_children():
			if ch is MeshInstance3D:
				target = ch
				break
	var label := String(target.name) if target != null else "?"
	if target is MeshInstance3D:
		var a: AABB = (target as MeshInstance3D).get_aabb()
		_scrap_msg = "%s  %.1fx%.1fx%.1f  @%.1f,%.1f,%.1f" % [label, a.size.x, a.size.y, a.size.z,
			(target as Node3D).global_position.x, (target as Node3D).global_position.y,
			(target as Node3D).global_position.z]
		print("SCRAP ", _scrap_msg)
		_show_scrap("X removed: " + _scrap_msg)
		target.get_parent().remove_child(target)
		target.queue_free()
		if col is Node3D and col != target and not (col is MeshInstance3D):
			(col as Node).get_parent().remove_child(col)
			(col as Node).queue_free()
	else:
		_show_scrap("X hit %s (no mesh)" % label)


## Put the scrap result on screen in large text: the audit string only ever went to the debug
## JSON, so pressing X looked like it did nothing.
func _show_scrap(text: String) -> void:
	_scrap_msg = text
	if _scrap_label != null:
		_scrap_label.text = text
		_scrap_label.visible = true


func _tick_audit() -> void:
	# Off unless asked for: ?audit=1 shows the nearby mesh names, which is a debugging aid and
	# nothing else. It sat on screen for a while during the slab hunt and read as clutter.
	if not _web_query().contains("audit=1"):
		return
	if player == null:
		return
	var out := PackedStringArray()
	var meshes: Array = []
	_walk_all_meshes(self, meshes)
	if _scrap_msg != "":
		out.append("[X] " + _scrap_msg)
	for m in meshes:
		var mi := m as MeshInstance3D
		var a: AABB = _model_world_aabb(mi)
		var c := a.position + a.size * 0.5
		if Vector2(c.x - player.position.x, c.z - player.position.z).length() > 6.0:
			continue
		var tex := "tex" if _has_texture(mi) else "pal"
		out.append("%s %s %.1fx%.1fx%.1f @%.1f,%.1f" % [String(mi.name).substr(0, 18), tex,
			a.size.x, a.size.y, a.size.z, c.x, c.z])
	_audit = " | ".join(out)


func _walk_all_meshes(node: Node, out: Array) -> void:
	for n in node.get_children():
		if n == player:
			continue
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			out.append(n)
		_walk_all_meshes(n, out)


func _has_texture(mi: MeshInstance3D) -> bool:
	if mi.material_override is StandardMaterial3D:
		return (mi.material_override as StandardMaterial3D).albedo_texture != null
	for i in mi.mesh.get_surface_count():
		var m = mi.mesh.surface_get_material(i)
		if m is StandardMaterial3D and (m as StandardMaterial3D).albedo_texture != null:
			return true
	return false


func _aud_tag(p: AudioStreamPlayer) -> String:
	if p == null:
		return "none"
	if p.stream == null:
		return "nostream"
	return "on" if p.playing else "off"

## Footsteps, driven from the player's own velocity rather than from the movement flags: the
## old call site never ran, which is why the walk and run loops were silent while everything else
## in the audio set worked.
func _tick_audio() -> void:
	if player == null:
		return
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	var want := ""
	# Which loop to play is the SHIFT key, not a speed threshold: the speed varies with the
	# pacing multiplier, so a threshold picked the run loop at walking pace.
	if not (_sleeping or _waking or frozen or ended) and speed > 0.35:
		want = "run" if running else "walk"
	if want == _step_state:
		return
	_step_state = want
	if walk_player and walk_player.playing:
		walk_player.stop()
	if run_player and run_player.playing:
		run_player.stop()
	if want == "walk" and walk_player and walk_player.stream:
		walk_player.play()
	elif want == "run" and run_player and run_player.stream:
		run_player.play()


## Delete every textured mesh in the level. The game's own geometry is built from palette
## materials only, so a textured surface is always a leftover import — the corrugated sheets,
## the crates, the door slabs. Those were the things that read as walls you could walk through,
## because they were scenery standing in the open. The player's model is exempt: it is a baked
## atlas and is the one thing here that is meant to be textured.



func _play_pickup() -> void:
	if pickup_player != null and pickup_player.stream != null:
		pickup_player.play()


## What is on the table, listed above it while she is close enough to take it.
##
## The row F would pick is lit, so the strip doubles as the prompt: there is no separate
## "press F" hint for these four, the highlighted row is the hint.
const LOOT_NAMES := {
	"water": "Water Bottle",
	"food": "Canned Beef",
	"coat": "Raincoat",
	"backpack": "Backpack",
	"beans1": "Canned Beans", "beans2": "Canned Beans",
	"fish1": "Canned Fish", "fish2": "Canned Fish",
	"bottle1": "Water Bottle",
	"wood1": "Wood Stick", "wood2": "Wood Stick",
	"scrap1": "Metal Scrap", "scrap2": "Metal Scrap",
}
const LOOT_ICONS := {
	"water": "res://assets/icon_water.png",
	"food": "res://assets/icon_food.png",
	"coat": "res://assets/icon_coat.png",
	"backpack": "res://assets/icon_backpack.png",
	"beans1": "res://assets/icon_beans.png", "beans2": "res://assets/icon_beans.png",
	"fish1": "res://assets/icon_fish.png", "fish2": "res://assets/icon_fish.png",
	"bottle1": "res://assets/icon_bottle.png",
	"wood1": "res://assets/icon_wood.png", "wood2": "res://assets/icon_wood.png",
	"scrap1": "res://assets/icon_scrap.png", "scrap2": "res://assets/icon_scrap.png",
}
const LOOT_REACH := 3.4

func _update_loot_list() -> void:
	if loot_list == null or player == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if _sleeping or overlay_open or (bag_screen != null and bag_screen.is_open):
		loot_list.hide_items()
		return

	# Whatever is nearest to her among the things that can be taken, then everything sitting
	# close enough to it to read as the same pile. The strip used to be welded to the roof
	# table; this is what puts it over a can in the street as well.
	var anchor: Dictionary = {}
	var anchor_d := LOOT_REACH
	for u in _use:
		if u.get("used", false) or not LOOT_NAMES.has(String(u["kind"])):
			continue
		var node = u.get("node", null)
		if node != null and not node.visible:
			continue
		# Same floor. The check was x/z only, so standing on the deck put the strip over a can
		# nine metres below her — the list belonged to a thing she could not reach or see.
		if absf(player.position.y - u["pos"].y) > 2.2:
			continue
		var d: float = Vector2(player.position.x - u["pos"].x, player.position.z - u["pos"].z).length()
		if d < anchor_d:
			anchor = u
			anchor_d = d
	if anchor.is_empty():
		loot_list.hide_items()
		return

	var here: Vector3 = anchor["pos"]
	var take := _nearest_use()
	var rows: Array = []
	var picked := -1
	# Sorted by name so the rows keep their order as she moves between two piles; the lit row
	# is still whatever F would take, which is pure distance.
	var cluster: Array = []
	for u in _use:
		if u.get("used", false) or not LOOT_NAMES.has(String(u["kind"])):
			continue
		var node = u.get("node", null)
		if node != null and not node.visible:
			continue
		if absf(here.y - u["pos"].y) > 1.5:
			continue
		if Vector2(here.x - u["pos"].x, here.z - u["pos"].z).length() > 1.8:
			continue
		cluster.append(u)
	cluster.sort_custom(func(a, b): return String(LOOT_NAMES[a["kind"]]) < String(LOOT_NAMES[b["kind"]]))

	var counts := {}
	for u in cluster:
		var k := String(u["kind"])
		counts[k] = int(counts.get(k, 0)) + 1
	for u in cluster:
		var kind := String(u["kind"])
		if int(counts.get(kind, 0)) <= 0:
			continue
		rows.append({
			"name": String(LOOT_NAMES[kind]),
			"icon": load(String(LOOT_ICONS[kind])),
			"count": int(counts[kind]),
		})
		if kind == take:
			picked = rows.size() - 1
		counts[kind] = 0                  # one row per stack, not one per item

	if rows.is_empty():
		loot_list.hide_items()
		return
	var screen := cam.unproject_position(here + Vector3(0, 1.02, 0))
	loot_list.show_items(screen, rows, picked)


## Debug: what is one stride south of her, and where. Names the mystery wall instead of
## guessing at it — the alley's south facade and the street's own geometry overlap here.
func _probe_ahead() -> String:
	if player == null:
		return ""
	var from: Vector3 = player.position + Vector3(0, -0.35, 0)
	var to: Vector3 = from + Vector3(0, 0, -1.6)
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return "clear"
	var pos: Vector3 = hit["position"]
	return "hit %.2f,%.2f,%.2f" % [pos.x, pos.y, pos.z]


## What F would use from where she is standing, so the HUD can prompt and a test can ask.
func _nearest_use() -> String:
	if player == null:
		return ""
	var best := ""
	var best_d := 999.0
	for u in _use:
		if u.get("used", false):
			continue
		# reach is three-dimensional: a can on the floor below is not in reach
		if absf(player.position.y - u["pos"].y) > 2.2:
			continue
		var d: float = Vector2(player.position.x - u["pos"].x, player.position.z - u["pos"].z).length()
		if d < float(u["range"]) and d < best_d:
			best = String(u["kind"])
			best_d = d
	return best

## Put every pickup ON the surface under it.
##
## The item heights were hardcoded against a deck that has since moved: after the world was raised
## the four roof-table items sat at y 9.60 while the tabletop was at 10.38 — buried 0.78 m inside
## the floor. They stayed pickable because usability is measured in XZ, and drew nothing, which
## reads as "the items have disappeared". A ray under each one fixes that for any future height
## edit, and a pickup that is floating is dropped onto the surface the same way.
func _snap_pickups() -> void:
	if player == null:
		return
	var space := get_world_3d().direct_space_state
	if space == null:
		return
	var moved := 0
	for u in _use:
		if u.get("used", false):
			continue
		# the table things are already placed against the tabletop by _roof_table(), and their
		# entry carries only X/Z (y is the deck), so measuring them here would lift them twice
		if u.get("table", false):
			continue
		var nd = u.get("node")
		if not (nd is Node3D):
			continue
		var p: Vector3 = u["pos"]
		# from just above the item, not from the sky: a ray from eight metres up hits the deck
		# OVER the alley and lifted the ground loot onto the roof.
		var q := PhysicsRayQueryParameters3D.create(
			Vector3(p.x, p.y + 1.2, p.z), Vector3(p.x, p.y - 2.5, p.z))
		q.collide_with_areas = false
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty():
			continue
		var top: float = float(hit["position"].y)
		# a surface further than a metre away is not the one it stands on
		if absf(top - p.y) < 0.03 or absf(top - p.y) > 1.0:
			continue
		# A Sprite3D is centred on its origin, so sitting its origin on the tabletop buries half
		# the item: lift it by half its own drawn height so it rests ON the surface.
		var rest: float = top
		if nd is Sprite3D:
			var sp := nd as Sprite3D
			if sp.centered and sp.texture != null:
				rest = top + sp.texture.get_height() * sp.pixel_size * 0.5
		# lift from where the node ACTUALLY is, not from the entry: for the roof things those
		# two differ by the item's own height above the deck, which is what doubled the lift
		var base: float = (nd as Node3D).global_position.y
		(nd as Node3D).global_position.y = rest
		u["pos"] = Vector3(p.x, rest, p.z)
		moved += 1
	if moved > 0:
		print("PICKUPS snapped ", moved, " onto their surfaces")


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
	# Take it out of the list BEFORE acting. The "used" flag alone left a window: a second
	# press in the same frame read the same entry and added a second bottle to the bag.
	_use.erase(best)

	# F picks things up; the bag is where they are used. One grammar for every item, which
	# is the point of the click-to-use rule: F never consumes, clicks never pick up.
	match String(best["kind"]):
		"water":
			inventory.add(Inventory.WATER)
			best["used"] = true
			best["node"].visible = false
			_play_pickup()
			events.log_event("picked_up", {"item": "water"})
		"food":
			inventory.add(Inventory.FOOD)
			best["used"] = true
			best["node"].visible = false
			_play_pickup()
			events.log_event("picked_up", {"item": "food"})
		"backpack":
			best["used"] = true
			best["node"].visible = false
			has_pack = true
			_set_sheet(true)
			# the pack is part of the mesh, so she is swapped for the variant that wears it
			_build_character_model()
			_play_pickup()
			events.log_event("picked_up", {"item": "backpack"})
			if guidance:
				guidance.flash_hint("Your pack. Put it on.")
		"coat":
			inventory.add(Inventory.RAINCOAT)
			best["used"] = true
			best["node"].visible = false
			_play_pickup()
			events.log_event("picked_up", {"item": "raincoat"})
		"fire":
			resting = not resting
			events.log_event("rest" if resting else "rest_end",
				{"energy": snappedf(stats.energy, 0.01)})
		_:
			var it := _loot_item(String(best["kind"]))
			if it.is_empty():
				return false
			inventory.add(it)
			best["used"] = true
			best["node"].visible = false
			_play_pickup()
			events.log_event("picked_up", {"item": it["id"]})
			if guidance:
				guidance.flash_hint("%s — press I for the bag" % it["name"])
	if guidance and best.get("kind", "") in ["water", "food", "coat"]:
		guidance.flash_hint("In the bag — press I, then click it")
	return true

## A picked-up thing as the bag wants it: one entry per id, because the inventory is keyed by id
## and two copies of a can would otherwise collapse into one.
func _loot_item(kind: String) -> Dictionary:
	if not LOOT_NAMES.has(kind):
		return {}
	var desc := "Salvage from the block. It may be worth something to someone."
	match kind:
		"beans1", "beans2":
			desc = "A tin of beans, label bleached white. The ring pull is intact; the contents have not been a bean for some time."
		"fish1", "fish2":
			desc = "Canned fish, the kind that tastes of the tin. Still sealed."
		"bottle1":
			desc = "A plastic bottle, filled and re-filled until the sides went soft."
		"wood1", "wood2":
			desc = "A stick of split timber, banded with wire. Good for a fire, or for a barricade."
		"scrap1", "scrap2":
			desc = "A plate of rusted steel, torn at one edge. Sharp enough to be useful."
	return {
		"id": kind,
		"name": LOOT_NAMES[kind],
		"tag": "Salvage",
		"icon": LOOT_ICONS[kind],
		"description": desc,
	}


## Nine things left on the ground floor: two tins of beans, two of fish, a bottle, and four
## pieces of salvage. Placed along the alley where the player already walks — by the drum, in
## the rubble, against the shutters — so they are found rather than hunted.
func _build_floor_loot() -> void:
	# A billboard sprite is centred on its position, so a can placed at y 0.06 had its lower
	# half inside the paving and never showed above it. Each y below is half its own height plus
	# a centimetre of clearance, and the pixel sizes are up: at 0.2 m these read as grit.
	var drops := [
		["beans1", "res://assets/prop_beans.png", 0.0090, Vector3(1.60, 0.23, -9.20), 0.0],
		["beans2", "res://assets/prop_beans.png", 0.0090, Vector3(-1.80, 0.23, -13.40), 0.0],
		["fish1", "res://assets/prop_fish.png", 0.0090, Vector3(2.40, 0.23, -17.20), 0.0],
		["fish2", "res://assets/prop_fish.png", 0.0090, Vector3(-2.60, 0.23, -21.00), 0.0],
		["bottle1", "res://assets/prop_bottle.png", 0.0120, Vector3(0.90, 0.21, -25.20), 0.0],
		["wood1", "res://assets/prop_stick.png", 0.0115, Vector3(-3.90, 0.20, -8.00), 0.0],
		["wood2", "res://assets/prop_stick.png", 0.0115, Vector3(3.60, 0.20, -12.00), 0.0],
		["scrap1", "res://assets/prop_scrap.png", 0.0068, Vector3(-0.80, 0.28, -18.60), 0.0],
		["scrap2", "res://assets/prop_scrap.png", 0.0068, Vector3(2.20, 0.28, -22.60), 0.0],
	]
	for d in drops:
		var sp := _prop_sprite(d[1], d[2], d[3], d[4])
		sp.name = "Loot_" + String(d[0])
		_use.append({"kind": String(d[0]), "pos": d[3], "range": USE_RANGE, "node": sp})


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
		# P1 and P5: 22 of 35 presses failed at a boundary the player cannot see, and a miss
		# taught nothing — it did nothing and said nothing. SPACE near the beam without being
		# in reach is a person trying to get over it, so it is logged as an attempt and the
		# distance is named; the jump still happens, because SPACE is the jump key as well.
		#
		# Before this, the cue in `_try_vault` was unreachable: `_try_vault` was only ever
		# called with a side, so the branch that names a miss could not run. The fix is the
		# call, not the sentence.
		if absf(player.position.z - BARRIER_Z) <= MISS_CUE_RANGE:
			_try_vault(0)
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
		"side": side, "after_goal": door_open})
	if not in_reach:
		# P1 and P5: 22 of 35 presses failed at a boundary the player cannot see, and a miss
		# taught nothing — it did nothing and said nothing. Name the distance instead.
		if guidance and player != null:
			var gap: float = absf(player.position.z - BARRIER_Z)
			guidance.flash_hint("Nothing to vault here — the beam is %.1f m away." % gap)
		return
	vaulting = true
	vault_p = 0.0
	_vault_peak = player.position.y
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
		# A1: which spawn the page asked for, and the height, so a test can tell the deck
		# (8.2+0.9) from the second floor (4.2+0.9) from the alley (0.9) without guessing
		"start": start_mode,
		"py": snappedf(player.position.y, 0.01) if player else 0.0,
		"px": snappedf(player.position.x, 0.01) if player else 0.0,
		"pz": snappedf(player.position.z, 0.01) if player else 0.0,
		"cy": snappedf(camera.position.y, 0.01) if camera else 0.0,
		"cz": snappedf(camera.position.z, 0.01) if camera else 0.0,
		"parts": _dump_parts(),
		"fading": _dump_fade(),
		"fade_hits": _fade_hits,
		"fade": snappedf(_fade_p, 0.01),
		"transition": _fade_phase,
		"dim": snappedf(_dim, 0.01),
		"blinks": _blink_count,
		"has_pack": has_pack,
		"falls": _fall_hits,
		"floor1": _floor1_shown,
		"floor1_total": _floor1.size(),
		"last_drop": snappedf(_last_drop, 0.1),
		"children": get_child_count(),
		"dups": _count_dups(),
		"occluders": _dump_occluders(),
		"ray_hits": _dump_ray_hits(),
		"mm_count": find_children("*", "MultiMeshInstance3D", true, false).size(),
		"custom": _dump_custom(),
		"sprite_front": sprite != null and sprite.material_override != null,
		"sprite_y": snappedf(sprite.global_position.y, 0.01) if sprite else 0.0,
		"fade_n": _fade.size(),
		"deck": has_node("RoofDeckSouth"),
		"roofkids": get_node_or_null("RoofDeckSouth") != null,
		"stamp": BUILD_STAMP,
		"area": area_nodes,
		"wood": wood_nodes,
		"query": _web_query(),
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
		"steps": _step_state,
		"steps_playing": (walk_player != null and walk_player.playing) or (run_player != null and run_player.playing),
		"music_loaded": audio.is_loaded() if audio else false,
		"music_started": audio.started if audio else false,
		# diagnostics: where the sprite is on screen, and which cell it is showing. "She is
		# invisible" and "she is off-screen" look identical in a recording.
		"spriteFrame": sprite.frame if sprite else -1,
		"spriteVisible": sprite.visible if sprite else false,
		"camZ": snappedf(camera.position.z, 0.01) if camera else 0.0,
		"camY": snappedf(camera.position.y, 0.01) if camera else 0.0,
		"camPitch": snappedf(camera.rotation_degrees.x, 0.1) if camera else 0.0,
		"camX": snappedf(camera.position.x, 0.01) if camera else 0.0,
		"screenX": snappedf(camera.unproject_position(player.position + Vector3(0, 0.9, 0)).x, 1.0) if camera and player else -1.0,
		"screenY": snappedf(camera.unproject_position(player.position + Vector3(0, 0.9, 0)).y, 1.0) if camera and player else -1.0,
		"bagRects": bag_screen.slot_rects() if bag_screen and bag_screen.is_open else [],
		"checkpointZ": snappedf(_checkpoint.z, 0.01),
		# the drawn sprite frame, so the heading -> sheet-column table can be asserted
		"frame": sprite.frame if sprite else -1,
		"sheetCol": (sprite.frame % 8) if sprite else -1,
		"sprite_dbg": _sprite_dbg(),
		"char_dbg": _char_dbg(),
		"roam": _roam_built,
		"barrels": _barrels.size(),
		"barrel_pos": _barrel_positions(),
		"cam_pos": "%.1f,%.1f" % [_cam_x(), _cam_z()],
		"rain_dbg": _rain_dbg(),
		"move_yaw": "%.0f" % rad_to_deg(_move_yaw),
		"chase_yaw": "%.0f" % rad_to_deg(_chase_yaw),
		"probe": _probe_route(),
		"cleared": _garden_removed,
		"audit": _audit,
		"camdbg": _camdbg,
		"tex": _tex_removed,
		"aud": "%s/%s/%s" % [_aud_tag(walk_player), _aud_tag(run_player), _aud_tag(pickup_player)],
		"mm": "%d,%d" % [int(_mm_dot.position.x), int(_mm_dot.position.y)] if _mm_dot != null else "-",
		"asleep": _sleeping,
		"table": str(_table_pos),
		"waking": _waking,
		"wake_t": _wake_t,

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
		# the counter: no money in this world, only what each side is holding
		"tradeOpen": trade_screen.is_open if trade_screen else false,
		"nearMerchant": _near_merchant,
		"demoCounter": _web_query().contains("demo=counter"),
		"vaultPeak": _vault_peak,
		"torchOn": _torch_on(),
		"tradeOpenRaw": trade_screen.is_open if trade_screen else "no screen",
		"stock": _merchants[_near_merchant]["shop"]["stock"] if _near_merchant >= 0 else {},
		"bagSelected": bag_screen.selected_id() if bag_screen else "",
		# how many actions the page has pushed at the build: 0 means the bridge never
		# delivered, >0 means it delivered and the effect is what is missing
		"acts": _acts_seen,

		# the memory
		"memoryOpen": overlay_open,
		"memoryLine": memory.line_index() if memory else -1,

		# guidance
		"objective": guidance.objective if guidance else "",
		"controls": controls_hint.visible if controls_hint else false,
		# the words on screen, so a test can assert what the build told the player — the
		# pilot's vault finding is about a miss that said nothing, and "" is that nothing
		"hint": guidance.hint_text() if guidance else "",
		"frozen": frozen, "phase": _fade_phase, "fp": snappedf(_fade_p, 0.01),
		"blocker": _probe_ahead(),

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


## Bake from a live, fully built game: every builder has run in its real order, so the packed
## scene has the passage walls, the garden and the props that calling builders by hand missed.
func _bake_level_scene() -> void:
	for i in 3:
		await get_tree().process_frame
	var holder := Node3D.new()
	holder.name = "Level"
	add_child(holder)
	var moved := 0
	var skipped := 0
	for c in get_children():
		if c == holder:
			continue
		var is_world: bool = c is Node3D and not (c is Camera3D) and not (c is Control) \
			and not (c is CanvasLayer) and c != player and c != relic
		if not is_world:
			skipped += 1
			continue
		remove_child(c)
		holder.add_child(c)
		moved += 1
	_own_bake(holder, holder)
	print("BAKE moved=", moved, " skipped=", skipped)
	var packed := PackedScene.new()
	print("BAKE pack ", packed.pack(holder))
	print("BAKE nodes ", packed.get_state().get_node_count())
	print("BAKE save ", ResourceSaver.save(packed, "res://scenes/level_runtime.tscn"))
	get_tree().quit()


func _own_bake(n: Node, o: Node) -> void:
	for c in n.get_children():
		(c as Node).owner = o
		_own_bake(c, o)


## Prints the thickness of every 29 m box in the loaded world and puts it on screen, so the
## question "does the running game see 0.4 or 7.508" is answerable without the console.
func _report_passage_walls() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var lines := PackedStringArray()
	for n in find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is BoxMesh:
			var bm := mi.mesh as BoxMesh
			if bm.size.x > 25.0:
				lines.append("%s: %.3f x %.1f x %.3f" % [mi.name, bm.size.x, bm.size.y, bm.size.z])
	# do the new pieces exist in the running world at all?
	var wood := get_node_or_null("Woodland")
	var found := PackedStringArray()
	if wood != null:
		for nm in ["Gorge", "FarSide", "SwingingBridge", "PixelWaterfall", "Trees"]:
			var n := wood.get_node_or_null(nm)
			if n == null:
				found.append(nm + "=MISSING")
			else:
				var p3 := (n as Node3D).position if n is Node3D else Vector3.ZERO
				found.append("%s=%d@%.0f,%.0f" % [nm, n.get_child_count(), p3.x, p3.z])
	else:
		found.append("no Woodland node")
	print("WALLPROBE world ", " ".join(found))
	for l in lines:
		print("WALLPROBE ", l)
	if true:
		var lab := Label.new()
		lab.text = "WALLS %d | %s\n%s" % [lines.size(), lines[0], " ".join(found)]
		lab.position = Vector2(24, 120)
		lab.add_theme_color_override("font_color", Color(1, 1, 0))
		var layer := CanvasLayer.new()
		add_child(layer)
		layer.add_child(lab)


## The rope bridge, mouth on the measured edge of the hillside: 141.5, 8.55, -45, deck level.
func _add_bridge_at_edge() -> void:
	if not ResourceLoader.exists("res://scenes/rope_bridge.tscn"):
		print("BRIDGE missing")
		return
	var rb: Node3D = (load("res://scenes/rope_bridge.tscn") as PackedScene).instantiate() as Node3D
	rb.name = "RopeBridge"
	add_child(rb)
	rb.global_position = Vector3(141.5, 8.55, -45.0)
	rb.rotation = Vector3.ZERO
	for c in rb.get_children():
		if String(c.name).begins_with("INDICATOR_"):
			c.queue_free()
	print("BRIDGE at ", rb.global_position, " children ", rb.get_child_count())


## The cave campfire is the savepoint past the rope bridge: stand in its warmth once and the
## death restart returns you there instead of to the alley.
func _check_cave_fire() -> void:
	if _cave_fire_claimed or player == null:
		return
	if player.position.distance_to(CAVE_FIRE_WORLD) < 3.2:
		_cave_fire_claimed = true
		_checkpoint = CAVE_FIRE_WORLD + Vector3(0.0, 0.9, 1.6)
		print("SAVEPOINT cave campfire ", _checkpoint)
