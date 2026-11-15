extends Node

# The synchronized stems share tempo and length, so intensity can change
# without restarting the song or disrupting its rhythm.
var theme := AudioStreamPlayer.new()
var pursuit := AudioStreamPlayer.new()
var muted := false

func _ready() -> void:
	theme.stream = load_loop("res://audio/midnight_theme.wav")
	pursuit.stream = load_loop("res://audio/pursuit_layer.wav")
	theme.volume_db = -18.0
	pursuit.volume_db = -60.0
	add_child(theme)
	add_child(pursuit)
	theme.play()
	pursuit.play()

func load_loop(path: String) -> AudioStreamWAV:
	# compose.py writes a standard 44-byte PCM header, mono, 22050 Hz.
	# Reading PCM directly also makes launching work before editor import.
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Cannot load soundtrack: " + path)
		return null
	var bytes := file.get_buffer(file.get_length())
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.data = bytes.slice(44)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = stream.data.size() / 2
	return stream

func set_muted(value: bool) -> void:
	muted = value
	if muted:
		theme.volume_db = -80.0
		pursuit.volume_db = -80.0

func _process(delta: float) -> void:
	var game := get_parent()
	var paused: bool = game.state == "paused"
	theme.stream_paused = paused
	pursuit.stream_paused = paused
	if paused or muted:
		return
	var chasing: bool = game.state == "playing" and game.diamond and not game.in_safe_zone(game.player)
	var theme_target := -18.0
	var pursuit_target := -60.0
	if chasing:
		theme_target = -16.0
		pursuit_target = -15.0 if game.alarm_time >= 45.0 else -20.0
	elif game.state in ["won", "lost"]:
		theme_target = -23.0
	theme.volume_db = move_toward(theme.volume_db, theme_target, delta * 24.0)
	pursuit.volume_db = move_toward(pursuit.volume_db, pursuit_target, delta * 32.0)
