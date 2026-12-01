extends SceneTree
func _initialize() -> void:
	var s = load("res://assets/evening-telecast.wav")
	print("PA loaded ", s != null, " class ", (s.get_class() if s else "none"))
	if s is AudioStreamWAV:
		var w := s as AudioStreamWAV
		print("PA length ", snappedf(w.get_length(), 0.1), " s format ", w.format,
			" loop ", w.loop_mode, " stereo ", w.stereo, " rate ", w.mix_rate)
	quit(0)
