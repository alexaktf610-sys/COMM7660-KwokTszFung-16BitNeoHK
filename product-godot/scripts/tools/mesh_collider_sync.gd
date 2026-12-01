@tool
extends StaticBody3D
## Keeps this body's collision in step with a mesh, in the editor only.
## Attach to a StaticBody3D, point `surface_path` at the MeshInstance3D, and sculpt away:
## the shape is rebuilt whenever the mesh's triangles change.

@export var surface_path: NodePath
@export var auto_sync := true
@export var rebuild_now := false:
	set(value):
		if value:
			_rebuild()
		rebuild_now = false

var _last_hash := 0


func _ready() -> void:
	if Engine.is_editor_hint():
		_rebuild()


func _process(_delta: float) -> void:
	if not Engine.is_editor_hint() or not auto_sync:
		return
	var mi := get_node_or_null(surface_path) as MeshInstance3D
	if mi == null or mi.mesh == null:
		return
	var h := hash(mi.mesh.get_faces())
	if h != _last_hash:
		_last_hash = h
		_rebuild()


func _rebuild() -> void:
	var mi := get_node_or_null(surface_path) as MeshInstance3D
	if mi == null or mi.mesh == null:
		push_warning("mesh_collider_sync: no mesh at %s" % surface_path)
		return
	var faces := mi.mesh.get_faces()
	if faces.is_empty():
		push_warning("mesh_collider_sync: mesh has no triangles")
		return
	var col := get_node_or_null("Shape") as CollisionShape3D
	if col == null:
		col = CollisionShape3D.new()
		col.name = "Shape"
		add_child(col)
		if Engine.is_editor_hint():
			col.owner = get_tree().edited_scene_root
	var sh := col.shape as ConcavePolygonShape3D
	if sh == null:
		sh = ConcavePolygonShape3D.new()
		col.shape = sh
	sh.set_faces(faces)
	# the mesh may be offset from this body: mirror its transform so the shapes line up
	col.position = mi.position - position
	col.rotation = mi.rotation
	col.scale = mi.scale
	_last_hash = hash(faces)
	print("mesh_collider_sync: rebuilt %d faces" % (faces.size() / 3))
