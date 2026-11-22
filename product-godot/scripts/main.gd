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
const BUILD_STAMP := "25 Nov 12:20 a1"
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
const LootList = preload("res://scripts/loot_list.gd")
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
var _query := ""
var stats
var running := false
var resting := false
var raincoat := false
var has_pack := false
var exposed_now := false
## Weather, one word. "clear" for now: the acid-rain rule and the raincoat stay in the build
## and are switched by this value when a scenario wants them, rather than being deleted and
## re-derived. `raining` in the bridge tells a player or a test which way it is set.
var weather := "clear"
var _checkpoint := Vector3(0, 0.9, -5.0)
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
var frozen := false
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

# ─────────────────────────────────────────────────────────────────────────────
func _ready() -> void:
	for spec in [[WALK_SOUND, -9.0], [RUN_SOUND, -9.0]]:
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
		pickup_player.volume_db = -6.0
	add_child(pickup_player)

	# the opening is the roof, so "alley" has to be askable for — the harness starts there for
	# the walking tests, which were written against the ground floor
	if _web_query().contains("start=alley"):
		start_mode = "alley"
	if _web_query().contains("start=roof"):
		start_mode = "roof"
	if _web_query().contains("start=2f"):
		start_mode = "2f"
	if _web_query().contains("cam=garden"):
		_ensure_garden()      # the debug view looks at it before she has walked anywhere

	debug_top = _web_query().contains("cam=top") or _web_query().contains("cam=junction") \
		or _web_query().contains("cam=garden")
	# ?build=N bisects the level build, to find which stage produces the surface that cuts
	# the character off. 0 (or absent) builds everything.
	_stage = _stage_from_query()
	_roof_stage = _num_from_query("roof=", 9)
	if _stage >= 1:
		_build_environment()
	if _stage >= 2:
		_build_street()
	if _stage >= 3:
		_build_roof()
	_dedupe_fade()
	if _stage >= 1:
		_build_sky_dome()
	if _stage >= 2:
		_backdrop_city()
	if _stage >= 4:
		Dress.new().build(self)
	_build_alley_detail()
	_build_props()
	_build_stats()
	_build_survival()
	_build_player()
	_build_relic()
	_build_floor_loot()
	_build_door()
	_build_gate_floor()
	# the garden is built on arrival, not at boot: see _ensure_garden()
	_build_fade()
	_build_gate_veil()
	_collect_floor1()
	# open from black: the first breath of the game is a fade in, the way the old ones did it
	_fade_p = 1.0
	_fade_phase = "in"

	# ── debug switches, applied after the level exists ──────────────────────────
	if _web_query().contains("nosky") and sky_dome:
		sky_dome.visible = false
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
	env.ambient_light_color = Color("16263c")
	env.ambient_light_energy = 0.18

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
	env.fog_sky_affect = 0.15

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
	add_child(fill)

# ── materials ────────────────────────────────────────────────────────────────
## Every flat surface in the level comes through here, which is why a texture pass is a single
## function rather than four thousand edits.
##
## The texture is tinted BY the level's own colour instead of replacing it: the palette is
## art-directed (green walls, slate deck, burnt brick) and dropping generic brick on everything
## would throw that away. Triplanar mapping, because a box here can be 0.06 m one way and 30 m
## the other and none of them carry UVs.
const HI_ATLAS := preload("res://assets/atlas_hi.png")

var _hi_tiles := {}

func _hi_tile(name: String) -> ImageTexture:
	if _hi_tiles.has(name):
		return _hi_tiles[name]
	var img: Image = HI_ATLAS.get_image()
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
		pos + Vector3(-0.34, 0.980, 0.0), 0.0)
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
		pos + Vector3(0.05, 0.150, 0.0), 0.0)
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
			if band == 0:
				x = r.randf_range(-95.0, -26.0)
				z = r.randf_range(-95.0, 30.0)
			elif band == 1:
				x = r.randf_range(26.0, 95.0)
				z = r.randf_range(-95.0, 30.0)
			else:
				x = r.randf_range(-90.0, 90.0)
				z = r.randf_range(-150.0, -62.0)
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
		sleep_sprite.visible = true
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
	_after_item_used()

func _after_item_used() -> void:
	if bag_screen:
		bag_screen.refresh()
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
var _gate_blink_done := false

func _ensure_garden() -> void:
	if garden_built:
		return
	garden_built = true
	_build_garden()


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
func _build_garden() -> void:
	var gz := -50.0
	var street := 6.4          # half-width of the walkable street
	var half_d := 17.0
	var floor_y := 0.0              # the alley's ground plane. Her origin is the capsule
	                                # centre, so she stands 0.85 above this — anything built
	                                # at her standing height is a metre step, not a floor.
	var depth := 6.0

	# ── ground: wet asphalt, broken up, with standing water ─────────────────
	solid_box(Vector3(street * 2.0 + 0.2, 0.5, half_d * 2.0), Vector3(0, floor_y - 0.25, gz), "282c2c", true)
	for i in 18:
		var px: float = -street + 0.7 + fposmod(float(i) * 3.7, 1.0) * (street * 2.0 - 1.4)
		var pz: float = gz - half_d + 1.0 + fposmod(float(i) * 7.9, 1.0) * (half_d * 2.0 - 2.0)
		var pw: float = 1.0 + 1.8 * fposmod(float(i) * 2.1, 1.0)
		var pd: float = 0.9 + 1.5 * fposmod(float(i) * 5.3, 1.0)
		# puddles: flat, paler, and much smoother than the asphalt round them
		var puddle := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(pw, pd)
		puddle.mesh = pm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.16, 0.21, 0.22, 0.92)
		m.roughness = 0.08
		m.metallic = 0.25
		puddle.material_override = m
		puddle.position = Vector3(px, floor_y + 0.02, pz)
		add_child(puddle)
	# rubble and refuse across the street
	for i in 24:
		var rx: float = -street + 0.4 + fposmod(float(i) * 5.9, 1.0) * (street * 2.0 - 0.8)
		var rz: float = gz - half_d + 0.6 + fposmod(float(i) * 3.3, 1.0) * (half_d * 2.0 - 1.2)
		var sz: float = 0.12 + 0.2 * fposmod(float(i) * 1.7, 1.0)
		var chip := solid_box(Vector3(sz * 2.0, sz, sz * 1.4), Vector3(rx, floor_y + sz * 0.5, rz),
			["4a4a44", "3d3f3a", "56534a", "6b5f4c"][i % 4], false)
		chip.rotation.y = float(i) * 0.7

	# ── the tenement canyon ────────────────────────────────────────────────
	var blocks := 4
	for side in [-1.0, 1.0]:
		for b in blocks:
			var fz: float = gz + 13.0 - float(b) * 8.6
			var wide: float = 8.2
			var h: float = [22.0, 18.5, 25.0, 16.0][(b + (0 if side < 0.0 else 1)) % 4]
			var bx: float = side * (street + depth * 0.5)
			var face: float = side * (street + 0.02)      # the plane the street sees
			var concrete: String = ["5c625c", "555b55", "636862", "4e544e"][(b * 2 + (0 if side < 0.0 else 1)) % 4]
			solid_box(Vector3(depth, h, wide), Vector3(bx, floor_y + h * 0.5, fz), concrete, true)
			# rain-stained base and a roof parapet
			solid_box(Vector3(0.16, 1.6, wide), Vector3(face - side * 0.08, floor_y + 0.8, fz), "40463f", false)
			solid_box(Vector3(depth + 0.5, 0.5, wide + 0.4), Vector3(bx, floor_y + h + 0.2, fz), "4a504a", false)
			# rooftop clutter: water tanks and aerials, read from above
			solid_box(Vector3(1.6, 1.2, 1.6), Vector3(bx, floor_y + h + 1.0, fz - 2.0), "6d6a5c", false)
			solid_box(Vector3(0.12, 2.4, 0.12), Vector3(bx + side * 1.4, floor_y + h + 1.6, fz + 2.2), "3a3d38", false)

			# storeys: a window pair, a balcony slab, an air-conditioner, a laundry pole
			var rows := int(floorf((h - 3.4) / 2.8))
			for r in rows:
				var wy: float = floor_y + 3.0 + float(r) * 2.8
				# balcony slab sticking out over the street
				solid_box(Vector3(0.9, 0.16, wide - 1.0), Vector3(face - side * 0.45, wy - 0.5, fz), "6a6f66", false)
				solid_box(Vector3(0.9, 0.5, 0.1), Vector3(face - side * 0.45, wy - 0.25, fz - (wide - 1.0) * 0.5), "6a6f66", false)
				for c in 2:
					var wz: float = fz - 1.7 + float(c) * 3.2
					solid_box(Vector3(0.2, 1.5, 1.5), Vector3(face, wy, wz), "151b1d", false)
					solid_box(Vector3(0.14, 1.7, 0.12), Vector3(face - side * 0.03, wy, wz - 0.85), "7c8177", false)
					# the window frame's cross bars
					solid_box(Vector3(0.16, 0.08, 1.5), Vector3(face - side * 0.02, wy, wz), "6e736a", false)
					# air-conditioner, the single most Hong Kong object there is
					if (r + c) % 2 == 0:
						solid_box(Vector3(0.55, 0.5, 0.8),
							Vector3(face - side * 0.28, wy - 1.1, wz + 0.9), "8d8f86", false)
						solid_box(Vector3(0.5, 0.06, 0.72),
							Vector3(face - side * 0.28, wy - 0.82, wz + 0.9), "5a5f57", false)
				# laundry pole and a bit of washing still hanging
				if r % 3 == 1:
					solid_box(Vector3(0.9, 0.05, 0.05), Vector3(face - side * 0.5, wy - 0.15, fz + 1.4), "9a9a90", false)
					solid_box(Vector3(0.36, 0.5, 0.04), Vector3(face - side * 0.6, wy - 0.45, fz + 1.2),
						["5b6a7d", "7d6a58", "6b7d63"][r % 3], false)

			# ── ground floor: shuttered shopfronts ─────────────────────────
			solid_box(Vector3(0.2, 3.0, wide - 1.2), Vector3(face, floor_y + 1.5, fz), "2a2f30", false)
			for k in 3:
				# roll-shutter ribs
				solid_box(Vector3(0.1, 0.06, wide - 1.4), Vector3(face - side * 0.06, floor_y + 0.6 + float(k) * 0.9, fz),
					"3c4242", false)
			# an awning over the pavement, sagging
			var aw := solid_box(Vector3(1.5, 0.1, wide - 2.0),
				Vector3(face - side * 0.85, floor_y + 2.9, fz), ["2c4a63", "3a3f36", "5a3a33"][b % 3], false)
			aw.rotation.z = side * 0.22
			# graffiti panel
			solid_box(Vector3(0.08, 1.3, 2.2), Vector3(face - side * 0.05, floor_y + 1.1, fz + 2.6), "6a5b46", false)

			# ivy climbing the whole face
			for k in 8:
				var iy: float = floor_y + 1.4 + float(k) * (h / 9.0)
				var iw: float = 1.1 + 1.4 * fposmod(float(k * 5 + b + (0.0 if side < 0.0 else 2.0)), 3.0)
				var ih: float = 1.2 + 1.0 * fposmod(float(k * 3 + b), 2.0)
				solid_box(Vector3(0.1, ih, iw),
					Vector3(face - side * 0.04, iy, fz + 2.2 - float(k % 4) * 1.5),
					["2c4526", "35522c", "24391d"][k % 3], false)

	# ── the far end: the street does not end in sky ────────────────────────
	# The reference's canyon is sealed by another block at the vanishing point. Without it the
	# gap between the two rows opens onto flat sky and reads as a hole in the level.
	var endz: float = gz - half_d - 7.0
	solid_box(Vector3(street * 2.0 + 22.0, 30.0, 8.0), Vector3(0, floor_y + 15.0, endz), "4b524c", true)
	for r in 8:
		for c in 6:
			if (r * 3 + c * 5) % 7 < 2:
				continue
			var wy2: float = floor_y + 3.0 + float(r) * 2.7
			var wx2: float = -6.0 + float(c) * 2.4
			solid_box(Vector3(1.3, 1.4, 0.2), Vector3(wx2, wy2, endz + 3.02),
				["151b1d", "1b2326", "20282a"][(r + c) % 3], false)

	# ── signs hanging out over the street ──────────────────────────────────
	# perpendicular blades: the ones you read walking down the canyon
	var blades := [
		["res://assets/sign_restaurant.png", Vector3(-street + 0.7, floor_y + 5.4, gz + 7.0), 3.6],
		["res://assets/sign_store.png", Vector3(street - 0.7, floor_y + 6.6, gz + 1.0), 3.2],
		["res://assets/sign_noodle.png", Vector3(-street + 0.7, floor_y + 7.4, gz - 6.0), 3.0],
		["res://assets/sign_pharmacy.png", Vector3(street - 0.7, floor_y + 5.0, gz - 11.0), 2.2],
	]
	for spec in blades:
		var pos: Vector3 = spec[1]
		_sign_sprite(spec[0], pos, spec[2], PI * 0.5)
		# the bracket it hangs from
		solid_box(Vector3(0.9, 0.08, 0.08), pos + Vector3(-signf(pos.x) * 0.45, 0.62, 0), "3d423d", false)
	# one flat sign on a facade, facing down the street
	_sign_sprite("res://assets/sign_store.png", Vector3(-street + 0.05, floor_y + 4.2, gz - 2.6), 2.8, PI * 0.5 + 0.1)

	# ── market stalls, tarps and crates ────────────────────────────────────
	var stalls := [Vector3(-4.4, floor_y, gz + 4.0), Vector3(4.3, floor_y, gz - 4.5)]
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
		solid_box(Vector3(2.4, 0.4, 0.64), pos + Vector3(0, 0.2, 0), "75736a", true).rotation.y = yaw
		solid_box(Vector3(2.2, 0.56, 0.4), pos + Vector3(0, 0.68, 0), "807d72", false).rotation.y = yaw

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
	_light(Vector3(0.0, floor_y + 12.0, gz + 6.0), "9fb0b4", 4.4, 50.0)
	_light(Vector3(0.0, floor_y + 5.0, gz + 2.0), "a8b8b6", 2.4, 26.0)
	_light(Vector3(0.0, floor_y + 9.0, gz - 9.0), "8d9fa0", 2.6, 34.0)
	_light(Vector3(-3.0, floor_y + 3.2, gz + 10.5), "d8c8a8", 1.8, 14.0)
	_light(Vector3(2.0, floor_y + 3.6, gz + 1.0), "b9c6c4", 1.8, 16.0)
	_light(Vector3(0.0, floor_y + 5.0, gz - 7.0), "a6b6b4", 2.2, 22.0)
	_light(Vector3(0.0, floor_y + 4.0, gz - 14.0), "9aabaa", 2.0, 20.0)
	_tick_lights()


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
	if not _sleeping:
		return
	_sleeping = false
	if sleep_sprite:
		sleep_sprite.visible = false
	# the bubble stays up for as long as she is asleep, and goes the moment she wakes
	if sleep_words:
		sleep_words.visible = false
	if sleep_bubble:
		sleep_bubble.visible = false
	if sprite:
		sprite.visible = true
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


func _physics_process(delta: float) -> void:
	_tick_hint(delta)
	_tick_relic_glow(delta)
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

	frozen = overlay_open or (bag_screen != null and bag_screen.is_open) \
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
		var spd: float = SPEED * _pace * (RUN_MULT if running else 1.0)
		player.velocity.x = input.x * spd
		player.velocity.z = input.y * spd
		player.velocity.y -= 9.8 * delta
		player.move_and_slide()

	_tick_fade(delta)
	_tick_reveal()
	# she keeps walking through a blink: only a transition that moves her (the revive) freezes
	if _fade_phase == "out" and _fade_freezes:
		input = Vector2.ZERO

	# asleep at the fire: no movement, and the first key wakes her
	if controls_hint:
		controls_hint.visible = _sleeping
	if _sleeping:
		input = Vector2.ZERO
		player.velocity.x = 0.0
		player.velocity.z = 0.0
		if _keys != "" or Input.is_anything_pressed():
			_wake()

	# ── out through the gate ─────────────────────────────────────────────────
	# Same black-then-back as the stairwell, for the same reason: the street is a different
	# place, and cutting to it in one frame reads as a jump. Fires once, on the way out.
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
		_tick_footsteps(moving and player.is_on_floor() and not frozen, running)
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

	if camera and player and not debug_top:
		# Height and pitch follow the level. On the deck a level camera puts the horizon across
		# the middle of the frame and the night sky reads as a wall in front of the player;
		# looking down 19 degrees drops the horizon into the top third, where a sky belongs.
		# One angle for the whole game. This used to tilt to -17 degrees on the roof and -12 on
		# the second floor, and on the stairs that meant the pitch swung while she climbed —
		# which reads as the camera swooping for no reason she caused. Height and trail are
		# fixed; the only thing that varies is distance, and only when a wall demands it.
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
	if _sleeping and event is InputEventKey and event.pressed and not event.echo:
		_wake()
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
var _keys_cb: JavaScriptObject

func _install_key_bridge() -> void:
	if not OS.has_feature("web"):
		# no shell, no film: a desktop run starts the music straight away
		if audio:
			audio.start()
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
		"controls": controls_hint.visible if controls_hint else false,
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
