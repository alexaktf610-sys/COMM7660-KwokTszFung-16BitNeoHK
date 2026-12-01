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

const TRACK := "res://assets/evening-telecast.wav"
const VOLUME_LINEAR := 0.34        # the level v0.1 settled on
const FADE_IN := 2.2
const FADE_OUT := 1.2

var player: AudioStreamPlayer
var muted := false
## The track waits for the intro film: it is loaded here but not played until start() is
## called, which the web shell does when the film ends or is skipped.
var started := false

var _tween: Tween
var _loaded := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	player = AudioStreamPlayer.new()
	var s = load(TRACK)
	# WAV, not MP3. Godot's MP3 decoder on the web platform decodes in chunks on the main
	# thread, and the gaps between chunks were audible as the music tearing. A WAV is already
	# PCM, so playback reads samples and never decodes anything.
	if s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		# loop_end is in sample frames; 0 means nothing, not "to the end", for this stream
		var per_frame: int = 2 * (2 if s.stereo else 1)
		s.loop_end = int(s.data.size() / per_frame)
	player.stream = s
	_loaded = s != null
	add_child(player)
	# Started at once, but the web shell holds the whole AudioContext suspended until the
	# intro film ends (see web/intro.js), so nothing is heard under the film and the music
	# begins the moment it clears. M still mutes and unmutes afterwards.
	player.volume_db = linear_to_db(VOLUME_LINEAR)
	if _loaded:
		player.play()

## Begin the track. Called once, after the intro film.
func start() -> void:
	if started or not _loaded:
		return
	started = true
	muted = false
	player.stream_paused = false
	if not player.playing:
		player.play()
	player.volume_db = linear_to_db(VOLUME_LINEAR)


func toggle() -> void:
	if not _loaded:
		return
	if not started:
		start()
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

func is_loaded() -> bool:
	return _loaded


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
