class_name NpcWalk
extends RefCounted
## A walk cycle that rotates each bone BY AN ANGLE from its own rest, never aiming it at an
## absolute direction.
##
## The rig's bones do not share a rest orientation: thigh_L points down its +Y while shin_L and
## fore_L point up, and arm_L points sideways. Aiming all of them at world "down" flipped the
## shin and forearm 180 degrees, which folded the legs into the torso. A pose rotation is
## applied on top of the bone's rest, so a small angle is always a small swing, whatever the
## bone's orientation is.

const THIGH_SWING := 0.45
const KNEE_BEND := 0.70
const ARM_SWING := 0.30
const FOREARM_IN := 0.22


static func apply(skel: Skeleton3D, phase: float, strength: float, facing: Vector3) -> void:
	if skel == null:
		return
	var k: float = clampf(strength, 0.0, 1.0)
	var fwd: Vector3 = facing.normalized()
	if fwd.length() < 0.001:
		fwd = Vector3.FORWARD
	# the axis the limbs swing about: the walker's right-hand side
	var right: Vector3 = Vector3.DOWN.cross(fwd).normalized()

	# knees bend backwards only, and the bend is relative to the thigh because bones compose
	_swing(skel, "thigh_L", right, sin(phase) * THIGH_SWING * k)
	_swing(skel, "thigh_R", right, sin(phase + PI) * THIGH_SWING * k)
	var bendL: float = maxf(0.0, sin(phase + 2.6)) * KNEE_BEND * k
	var bendR: float = maxf(0.0, sin(phase + 2.6 + PI)) * KNEE_BEND * k
	_swing(skel, "shin_L", right, bendL)
	_swing(skel, "shin_R", right, bendR)
	# arms swing against the legs; forearms keep a slight bend
	_swing(skel, "arm_L", right, sin(phase + PI) * ARM_SWING * k)
	_swing(skel, "arm_R", right, sin(phase) * ARM_SWING * k)
	_swing(skel, "fore_L", right, -FOREARM_IN * k)
	_swing(skel, "fore_R", right, -FOREARM_IN * k)


## Rotate a bone by `angle` about a WORLD axis, expressed in the space the pose rotation lives
## in (the bone's parent, times the skeleton's own transform).
static func _swing(skel: Skeleton3D, bone: String, world_axis: Vector3, angle: float) -> void:
	var idx := skel.find_bone(bone)
	if idx < 0:
		return
	var parent := skel.get_bone_parent(idx)
	var parent_basis := skel.get_bone_global_pose(parent).basis if parent >= 0 else Basis()
	var to_parent: Basis = (parent_basis * skel.global_transform.basis).inverse()
	var axis: Vector3 = to_parent * world_axis
	if axis.length() < 0.0001:
		return
	skel.set_bone_pose_rotation(idx, Quaternion(axis.normalized(), angle))
