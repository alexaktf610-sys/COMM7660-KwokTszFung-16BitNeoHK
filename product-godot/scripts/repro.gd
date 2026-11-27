extends Node3D
## Minimal repro for the "character cut in half by the roof" bug.
##
## Nothing here but a deck slab and the character sprite, using exactly the numbers and
## settings main.gd uses. If the sprite is still cut, the fault is in the sprite/material
## path and not in the level geometry. Run off-screen:
##   Godot --path product-godot --resolution 1280x720 --position -4000,-4000 scenes/repro.tscn

const OUT := "/Users/alexkwok/.hermes/cache/scratch/repro.png"

func _ready() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("1a2230")
	env.ambient_light_color = Color("6a86b0")
	env.ambient_light_energy = 1.0
	we.environment = env
	add_child(we)

	# the deck, same size/height/colour as the roof in main.gd
	_box(Vector3(11.2, 0.4, 20.9), Vector3(0, 9.4, -19.55), "5b6b62")

	# a back wall so the frame has depth, like the far end of the roof
	_box(Vector3(12.4, 3.2, 0.6), Vector3(0, 11.2, -30.3), "33443f")

	# the character sprite, same settings as _build_player()
	var s := Sprite3D.new()
	s.texture = load("res://assets/player.png")
	s.pixel_size = 0.028
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.hframes = 8
	s.vframes = 23
	s.frame = 13
	s.position = Vector3(0, 10.6, -27.6)
	add_child(s)

	var cam := Camera3D.new()
	cam.fov = 54.0
	cam.far = 2000.0
	cam.position = Vector3(0, 13.54, -16.45)
	cam.rotation_degrees = Vector3(-17.0, 0.0, 0.0)
	add_child(cam)
	cam.make_current()

	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(OUT)
	print("wrote ", OUT, " ", img.get_size())
	get_tree().quit()


func _box(size: Vector3, pos: Vector3, col: String) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(col)
	mi.material_override = m
	mi.position = pos
	add_child(mi)
