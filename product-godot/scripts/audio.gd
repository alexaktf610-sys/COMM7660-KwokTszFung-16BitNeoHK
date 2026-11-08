extends Node
## Audio — task 7.
##
## One track, off by default, started with M. v0.1 streams it lazily and nothing is
## fetched until the key is pressed; this build preloads instead, at the user's
## instruction for the Godot port.
##
## The trade is real and worth stating plainly: preloading puts all 7.5 MB into the
## pack, so the cold load carries it whether or not anyone presses M. After that the
## music starts on the first frame rather than after a download, which is the right
## choice for a game, and the wrong one for a page that is mostly a text overlay.
##
## Off by default is not a detail. The pilot runs at home, recorded, sometimes with
## someone else in the room; music that starts itself is the fastest way to make a
## participant turn the volume down and stop hearing anything.

const TRACK := "res://assets/retro-dreamscape.mp3"
const VOLUME_LINEAR := 0.34        # the level v0.1 settled on
const FADE_IN := 2.2
const FADE_OUT := 1.2

var player: AudioStreamPlayer
var muted := true

var _tween: Tween
var _loaded := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	player = AudioStreamPlayer.new()
	var s = load(TRACK)
	if s is AudioStreamMP3:
		# the track is 3:16 and the loop is the point: one pass would end the scene
		s.loop = true
	player.stream = s
	player.volume_db = -80.0
	_loaded = s != null
	add_child(player)

func toggle() -> void:
	if not _loaded:
		return
	if muted:
		muted = false
		player.stream_paused = false
		if not player.playing:
			player.play()
		_fade_to(linear_to_db(VOLUME_LINEAR), FADE_IN, false)
	else:
		muted = true
		_fade_to(-60.0, FADE_OUT, true)

## Pause rather than stop, so pressing M again picks up where it left off instead of
## starting the track over. A participant who mutes for a minute should not be thrown
## back to the opening bar every time.
func _fade_to(target_db: float, seconds: float, pause_after: bool) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(player, "volume_db", target_db, seconds)
	if pause_after:
		_tween.tween_callback(func(): player.stream_paused = true)

func is_playing() -> bool:
	return player != null and player.playing and not player.stream_paused

func position() -> float:
	return 0.0 if player == null else player.get_playback_position()

func state() -> Dictionary:
	return {
		"muted": muted,
		"playing": is_playing(),
		"pos": snappedf(position(), 0.1),
		"vol": player.volume_db if player else -80.0,
	}
