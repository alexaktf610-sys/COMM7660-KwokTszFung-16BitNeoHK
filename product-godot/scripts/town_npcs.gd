extends Node3D
## Townsfolk: one merchant standing in each shop, and ten civilians wandering the town
## separately. Every one of them is a body with a capsule, so they collide with the buildings
## and with each other instead of walking through them.

## One merchant per file. npc_merchants.glb held both rigs in one scene, and the old code took
## the bare meshes out of it and rebuilt them as plain MeshInstance3D — which throws the skeleton
## away, so there was nothing left to attach an arm to a shoulder with. Each file is now one rig
## at 1.72 m, exported at that height so nothing here ever scales a Skeleton3D.
const MERCHANT_MODELS := [
	{"model": "res://assets/npc/m01.glb", "clip": "NPC_merchant_rig_idle"},
	{"model": "res://assets/npc/m02.glb", "clip": "NPC_merchant2_rig_idle"},
]
## One rigged civilian per file, each carrying its own baked walk clip (NPC_civNN_rig_walk).
## Nothing in this script poses a bone: the clip does the work, which is the same reason the
## player's character looks right. The only edit made to the clip is dropping the position track
## that keys the armature itself, which made the whole model slide out of its body each loop.
const CIVILIAN_MODELS := [
	"res://assets/npc/civ01.glb", "res://assets/npc/civ02.glb",
	"res://assets/npc/civ03.glb", "res://assets/npc/civ04.glb",
	"res://assets/npc/civ05.glb", "res://assets/npc/civ06.glb",
	"res://assets/npc/civ07.glb", "res://assets/npc/civ08.glb",
	"res://assets/npc/civ09.glb", "res://assets/npc/civ10.glb",
]
const FLOOR_Y := 0.0
const TARGET_HEIGHT := 1.75        # metres; the source models are far taller than a person
const CAP_RADIUS := 0.32

const MERCHANT_SPOTS := [
	{"pos": Vector3(58.1, FLOOR_Y, -63.0), "yaw": 0.0},       # food shop, faces +z
	{"pos": Vector3(50.4, FLOOR_Y, -47.0), "yaw": 180.0},     # tools shop, faces -z
]

## The town keep-out box: civilians pick targets inside this and walk to them.
const WALK_MIN := Vector2(44.0, -44.0)
const WALK_MAX := Vector2(64.0, -68.0)

## Shop interiors, which only the merchant of that shop may stand in.
const KEEP_OUT := [
	Rect2(54.6, -66.0, 7.0, 5.5),     # food shop
	Rect2(46.8, -49.4, 7.2, 5.4),     # tools shop
]

## All ten walkers. They were switched off while the sliding was being chased; the models are now
## exported at human height and driven by their own clips, so the two merchants are not the whole
## town any more.
const CIV_COUNT := 0          # wanderers off: the part that drew as bare limbs in the export

## Walkers step every other physics frame; their clip keeps the legs moving in between.
var _odd := false
## The crowd's walk clip was authored for a brisk jog: measured off the imported clip
## (probe_crowd.gd) the planted foot travels back at a mean 2.87 m/s, with only 16 of 47 frames
## carrying a foot, and the whole cycle is 0.5 s. Walking a body at a town pace while playing that
## clip at its native rate is what "the feet skate" looks like.
##
## The fix is not a fudge factor: play the clip slower by exactly the ratio of the walk speed to
## the clip's authored speed, so the stride and the ground speed stay in the same proportion and
## the feet keep their grip. At 1.3 m/s that is a 0.45x clip and a ~1.1 s cycle — a walk.
const CLIP_PACE := 2.87
const CIV_SPEED_MIN := 1.25
const CIV_SPEED_MAX := 1.45


## The shopkeepers stay, the wanderers are switched off.
##
## The civilians were the part that read as broken in the web build — rigged GLBs drawing as
## nothing (or bare limbs) while still colliding — and they are decoration, so they are gone
## (CIV_COUNT is 0). The two merchants are not decoration: they are the only way to trade, and a
## shop with no keeper cannot be used. They were also rebuilt onto their real rigs, and the
## texture export that hid the pickup sprites was fixed afterwards, so they are worth their cost.
func _ready() -> void:
	_merchants()
	_civilians()


## A mesh instance scaled so the model stands TARGET_HEIGHT tall, whatever it was authored at.
func _person(mesh: Mesh, nm: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	var h: float = mesh.get_aabb().size.y
	if h > 0.05:
		var s: float = TARGET_HEIGHT / h
		mi.scale = Vector3(s, s, s)
	return mi


func _merchants() -> void:
	var made := 0
	for i in MERCHANT_SPOTS.size():
		var spot: Dictionary = MERCHANT_SPOTS[i]
		var info: Dictionary = MERCHANT_MODELS[i % MERCHANT_MODELS.size()]
		var ps := load(String(info["model"])) as PackedScene
		if ps == null:
			push_warning("town_npcs: merchant model missing " + String(info["model"]))
			continue
		var art: Node3D = ps.instantiate() as Node3D
		var body := StaticBody3D.new()
		body.name = "Merchant%d" % i
		body.position = spot["pos"]
		body.rotation_degrees = Vector3(0.0, spot["yaw"], 0.0)
		body.add_child(art)
		# The rig stays a rig: the clip plays on the skeleton, which is what keeps the arms on
		# the shoulders and the legs under the hips.
		var anim := art.find_child("*AnimationPlayer*", true, false) as AnimationPlayer
		if anim != null:
			_play_clip(anim, String(info["clip"]))
		else:
			push_warning("town_npcs: merchant model has no AnimationPlayer")
		var col := CollisionShape3D.new()
		col.name = "Shape"
		var cap := CapsuleShape3D.new()
		cap.radius = CAP_RADIUS
		cap.height = TARGET_HEIGHT
		col.shape = cap
		col.position = Vector3(0, TARGET_HEIGHT * 0.5, 0)
		body.add_child(col)
		add_child(body)
		made += 1
	print("NP merchants ", made, " (one rig each, idle clip)")


func _civilians() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	var made := 0
	_odd = false
	for i in CIV_COUNT:
		var path: String = CIVILIAN_MODELS[i % CIVILIAN_MODELS.size()]
		var ps := load(path) as PackedScene
		if ps == null:
			push_warning("town_npcs: missing " + path)
			continue
		var body := CharacterBody3D.new()
		body.name = "Walker%d" % i
		var art: Node3D = ps.instantiate() as Node3D
		body.add_child(art)
		# No scaling here, ever. `art.scale` on a node above a Skeleton3D fights the skin matrix:
		# limbs collapse toward the hips and the arms leave the shoulders — reported as "legs
		# folded into the upper body". The models are exported at 1.72 m from Blender instead.
		for mi in art.find_children("*", "GeometryInstance3D", true, false):
			(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var anim := art.find_child("*AnimationPlayer*", true, false) as AnimationPlayer
		if anim != null:
			_play_own_clip(anim, i + 1)
		var col := CollisionShape3D.new()
		col.name = "Shape"
		var cap := CapsuleShape3D.new()
		cap.radius = CAP_RADIUS
		cap.height = TARGET_HEIGHT
		col.shape = cap
		col.position = Vector3(0, TARGET_HEIGHT * 0.5, 0)
		body.add_child(col)
		body.position = _random_point(rng)
		body.set_meta("speed", rng.randf_range(CIV_SPEED_MIN, CIV_SPEED_MAX))
		body.set_meta("target", _random_point(rng))
		body.set_meta("turn_at", Time.get_ticks_msec() * 0.001 + rng.randf_range(3.0, 9.0))
		body.set_meta("steers", i)
		body.set_meta("steer_at", 0.0)
		add_child(body)
		if anim != null:
			body.set_meta("anim", anim.get_path())
		made += 1
	print("NP civilians ", made, " using the player's baked walk clip")


## Play this model's own walk clip exactly as authored, minus the track that keys the
## armature's own position (that track slid the model out of its body every loop).
## `n` is the civilian's number, so the clip chosen is the one baked from ITS rig. Each exported
## GLB carries every rig's action, and picking the first "walk" gave all ten walkers civ01's
## clip played on their own, different skeletons.
## Play one named clip, minus the object-level position track, and report what was chosen.
##
## The object-level track (a path with no ":" in it) is the one that slides the whole model out
## of its body each loop; bone tracks look like "Skeleton3D:hips" and carry the actual walk, most
## of it as bone translation, so they stay.
func _play_clip(ap: AnimationPlayer, want: String) -> void:
	var list := ap.get_animation_list()
	if list.is_empty():
		push_warning("town_npcs: no animations on " + ap.get_parent().name)
		return
	var pick := ""
	for nm in list:
		if nm == want:
			pick = nm
			break
	if pick == "":
		for nm in list:
			if nm.to_lower().contains(want.to_lower()):
				pick = nm
				break
	if pick == "":
		pick = list[0]
		push_warning("town_npcs: %s not found, played %s" % [want, pick])
	var anim := ap.get_animation(pick)
	if anim == null:
		return
	anim.loop_mode = Animation.LOOP_LINEAR
	for t in range(anim.get_track_count() - 1, -1, -1):
		var path := str(anim.track_get_path(t))
		if anim.track_get_type(t) == Animation.TYPE_POSITION_3D and not path.contains(":"):
			anim.remove_track(t)
	ap.play(pick)
	ap.speed_scale = 1.0
	print("NP clip ", pick, " on ", ap.get_parent().name)


func _play_own_clip(ap: AnimationPlayer, n: int) -> void:
	var list := ap.get_animation_list()
	if list.is_empty():
		push_warning("town_npcs: model has no animations")
		return
	var own: String = "NPC_civ%02d_rig_walk" % n
	var pick := ""
	for nm in list:
		if nm == own:
			pick = nm
			break
	if pick == "":
		# fall back to any walk clip that names this civilian, then any walk clip
		for nm in list:
			if nm.contains("civ%02d" % n) and nm.to_lower().contains("walk"):
				pick = nm
				break
	if pick == "":
		for nm in list:
			if nm.to_lower().contains("walk"):
				pick = nm
				break
	if pick == "":
		pick = list[0]
	var anim := ap.get_animation(pick)
	if anim == null:
		return
	anim.loop_mode = Animation.LOOP_LINEAR
	for t in range(anim.get_track_count() - 1, -1, -1):
		var path := str(anim.track_get_path(t))
		# Only the object-level position track (no ":" in the path) is the one that slid the
		# model out of its body. Bone tracks look like "Skeleton3D:hips" and carry this rig's
		# actual walk, most of it as bone translation, so they must be kept.
		if anim.track_get_type(t) == Animation.TYPE_POSITION_3D and not path.contains(":"):
			anim.remove_track(t)
	ap.play(pick)
	ap.speed_scale = 1.0


func _random_point(rng: RandomNumberGenerator) -> Vector3:
	for attempt in 24:
		var p := Vector3(rng.randf_range(WALK_MIN.x, WALK_MAX.x), FLOOR_Y,
			rng.randf_range(WALK_MAX.y, WALK_MIN.y))
		if _inside_shop(p):
			continue
		return p
	return Vector3(52.0, FLOOR_Y, -37.0)


func _inside_shop(p: Vector3) -> bool:
	for r in KEEP_OUT:
		if r.has_point(Vector2(p.x, p.z)):
			return true
	return false


func _physics_process(delta: float) -> void:
	# Every walker steps every frame. This used to return on alternate frames to save skinning
	# cost, doubling delta to cover them — but `move_and_slide()` uses the physics step's own
	# delta and cannot be told otherwise, so a skipped frame is simply lost motion: the crowd
	# walked at half the speed its clip was paced for (measured 0.73 m/s against a commanded
	# 1.42), which is the feet sliding backwards while the body creeps. Ten bodies is nothing.
	for child in get_children():
		var b := child as CharacterBody3D
		if b == null or not b.has_meta("target"):
			continue
		# now and then they change their mind, with nothing in the way
		if b.has_meta("turn_at") and Time.get_ticks_msec() * 0.001 > float(b.get_meta("turn_at")):
			var rng2 := RandomNumberGenerator.new()
			rng2.seed = int(Time.get_ticks_usec() % 100000) + b.get_index() * 31
			b.set_meta("target", _random_point(rng2))
			b.set_meta("turn_at", Time.get_ticks_msec() * 0.001 + rng2.randf_range(3.0, 9.0))
		var target: Vector3 = b.get_meta("target")
		var to: Vector3 = target - b.global_position
		to.y = 0.0
		var speed: float = b.get_meta("speed")
		if to.length() < 1.2:
			# arrived: aim somewhere else, and not straight back the way they came
			var rng := RandomNumberGenerator.new()
			rng.seed = int(Time.get_ticks_usec() % 100000) + b.get_index() * 7919
			var next := _random_point(rng)
			for attempt in 6:
				if next.distance_to(b.global_position) > 6.0:
					break
				next = _random_point(rng)
			b.set_meta("target", next)
			continue
		var dir: Vector3 = to.normalized()
		b.velocity = dir * speed + Vector3(0.0, -9.8 * delta, 0.0)
		b.move_and_slide()
		# Steer once per contact, not every frame: steering every frame is what made them
		# spin on the spot. Alternate the side and wait before steering again.
		var now: float = Time.get_ticks_msec() * 0.001
		if b.get_slide_collision_count() > 0:
			if now > float(b.get_meta("steer_at", 0.0)):
				var side: float = 1.0 if int(b.get_meta("steers", 0)) % 2 == 0 else -1.0
				b.set_meta("steers", int(b.get_meta("steers", 0)) + 1)
				var detour: Vector3 = b.global_position + dir.rotated(Vector3.UP, side * 1.4) * 11.0
				detour.y = FLOOR_Y
				detour.x = clampf(detour.x, WALK_MIN.x, WALK_MAX.x)
				detour.z = clampf(detour.z, WALK_MAX.y, WALK_MIN.y)
				if not _inside_shop(detour):
					b.set_meta("target", detour)
				b.set_meta("steer_at", now + 1.4)
		# Turn toward the heading instead of snapping to it: a set rotation of up to 80 deg
		# in one frame is what reads as teleporting.
		var want: float = atan2(dir.x, dir.z)
		var rate: float = 1.0 - exp(-7.0 * delta)
		b.rotation.y = lerp_angle(b.rotation.y, want, rate)
		# Match the clip rate to the ground speed, or the feet skate: the baked walk covers
		# about 0.6 m of ground per cycle, so a walker at s m/s needs s/0.6 cycles per second.
		# Keep the stride and the ground speed in proportion: the clip's own pace is CLIP_PACE,
		# so a walker moving at s needs the clip at s / CLIP_PACE of its authored rate. Anything
		# else is a skate, and a speed-scaled clip with an unscaled body is the same skate with
		# a different sign.
		if b.has_meta("anim"):
			var ap := b.get_node_or_null(NodePath(str(b.get_meta("anim")))) as AnimationPlayer
			if ap != null:
				ap.speed_scale = speed / CLIP_PACE



## Height of a model's meshes, so it can be scaled to a person's size.
func _art_height(n: Node3D) -> float:
	var lo := INF
	var hi := -INF
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var box: AABB = mi.mesh.get_aabb()
		lo = minf(lo, box.position.y)
		hi = maxf(hi, box.position.y + box.size.y)
	if lo == INF:
		return 0.0
	return hi - lo
