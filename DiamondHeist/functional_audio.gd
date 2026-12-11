extends Node
## Bounded Beta playback for seven effects and two synchronized music stems.

var effects: Dictionary = {}
var movement := AudioStreamPlayer.new()
var outcome := AudioStreamPlayer.new()
var alarm_voice := AudioStreamPlayer.new()
var alarm_active := false
var gameplay_paused := false
const EVENT_CUES := ["diamond", "checkpoint", "damage"]
const MUSIC_FILES := ["res://audio/midnight_theme.wav", "res://audio/pursuit_layer.wav"]
var cue_voices: Dictionary = {}
const IDLE_THEME_DB := -18.0
var music_voices: Array[AudioStreamPlayer] = []
var master_muted := false
var music_enabled := false
var effects_enabled := true
var step_remaining := 0.0
var result_played := false

func _ready() -> void:
	movement.name = "MovementAudio"
	outcome.name = "OutcomeAudio"
	for player in [movement, outcome]:
		player.volume_db = -12.0
		add_child(player)
	for key in ["step", "win", "defeat"]:
		effects[key] = synthesize(key)
	movement.stream = effects.step
	effects["pursuit"] = synthesize("pursuit")
	alarm_voice.name = "PursuitAlarm"
	alarm_voice.stream = effects.pursuit
	alarm_voice.volume_db = -24.0
	add_child(alarm_voice)
	for cue in EVENT_CUES:
		var voice := AudioStreamPlayer.new()
		voice.name = cue.capitalize() + "Audio"
		voice.volume_db = -12.0
		effects[cue] = synthesize(cue)
		voice.stream = effects[cue]
		add_child(voice)
		cue_voices[cue] = voice
	for path in MUSIC_FILES:
		var voice := AudioStreamPlayer.new()
		var sample: AudioStreamWAV
		if FileAccess.file_exists(path):
			sample = AudioStreamWAV.load_from_file(path)
		elif ResourceLoader.exists(path):
			sample = load(path).duplicate()
		if sample != null:
			sample.loop_mode = AudioStreamWAV.LOOP_FORWARD
			sample.loop_begin = 0
			sample.loop_end = roundi(sample.get_length() * sample.mix_rate)
		else:
			push_error("Unable to load music stem: " + path)
		voice.stream = sample
		voice.volume_db = IDLE_THEME_DB if music_voices.is_empty() else -60.0
		add_child(voice)
		music_voices.append(voice)

func synthesize(key: String) -> AudioStreamWAV:
	# Preserve the FD step, win and defeat samples. Adapt four prototype cues.
	var duration: float = {
		"step": 0.07, "win": 1.2, "defeat": 0.75, "diamond": 0.48,
		"pursuit": 1.0, "checkpoint": 0.5, "damage": 0.35
	}[key]
	var data := PackedByteArray()
	var rate := 22050
	data.resize(int(duration * rate) * 2)
	for n in int(duration * rate):
		var t := float(n) / rate
		if key == "pursuit":
			# Integrate the existing siren's frequency sweep. One second contains
			# two sweeps and 630 carrier cycles, so the phase joins at the seam.
			var sweep := TAU * 2.0
			var phase := TAU * (630.0 * t + 200.0 * (1.0 - cos(sweep * t)) / sweep)
			data.encode_s16(n * 2, int(sin(phase) * 0.35 * 32767.0))
			continue
		var frequency := 100.0 - 45.0 * t / duration
		if key == "win":
			frequency = [523.0, 659.0, 784.0, 1047.0][mini(3, int(t * 4))]
		elif key == "defeat":
			frequency = [392.0, 311.0, 196.0][mini(2, int(t * 4))]
		elif key == "diamond":
			frequency = [659.0, 831.0, 988.0][mini(2, int(t * 7))]
		elif key == "checkpoint":
			frequency = 523.0 if t < 0.25 else 784.0
		elif key == "damage":
			frequency = 240.0 - t * 480.0
		var envelope := minf(t * 80.0, 1.0) * minf((duration - t) * 20.0, 1.0)
		data.encode_s16(n * 2, int(sin(TAU * frequency * t) * envelope * 0.35 * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	if key == "pursuit":
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = data.size() / 2
	return stream

func reset_session() -> void:
	set_alarm_active(false)
	stop_one_shots()
	set_gameplay_paused(false)
	result_played = false

func update_movement(moving: bool, sprinting: bool, delta: float) -> void:
	if not moving or not effects_audible():
		stop_movement()
		return
	step_remaining -= delta
	if step_remaining <= 0.0:
		# One reusable voice, no new nodes and no accumulated catch-up footsteps.
		if not movement.playing:
			movement.play()
		step_remaining = 0.21 if sprinting else 0.31

func stop_movement() -> void:
	movement.stop()
	step_remaining = 0.0

func play_result(won: bool) -> void:
	if result_played:
		return
	result_played = true
	set_alarm_active(false)
	stop_movement()
	for cue in EVENT_CUES:
		if cue != "damage":
			cue_voices[cue].stop()
	if effects_audible():
		outcome.stream = effects.win if won else effects.defeat
		outcome.play()

func play_cue(key: String) -> void:
	if effects_audible():
		cue_voices[key].play()

func set_alarm_active(active: bool) -> void:
	alarm_active = active
	sync_alarm()

func sync_alarm() -> void:
	if not alarm_active:
		alarm_voice.stop()
		alarm_voice.stream_paused = false
	elif effects_audible() and not gameplay_paused:
		alarm_voice.stream_paused = false
		if not alarm_voice.has_stream_playback():
			alarm_voice.play()
	elif alarm_voice.has_stream_playback():
		alarm_voice.stream_paused = true

func effects_audible() -> bool:
	return effects_enabled and not master_muted

func music_audible() -> bool:
	return music_enabled and not master_muted

func stop_one_shots() -> void:
	stop_movement()
	outcome.stop()
	for voice in cue_voices.values():
		voice.stop()

func set_gameplay_paused(paused: bool) -> void:
	if gameplay_paused == paused:
		return
	gameplay_paused = paused
	movement.stream_paused = paused
	outcome.stream_paused = paused
	for voice in cue_voices.values():
		voice.stream_paused = paused
	apply_preferences()

func apply_preferences() -> void:
	if not effects_audible():
		stop_one_shots()
	sync_alarm()
	for voice in music_voices:
		if music_audible() and not gameplay_paused and voice.stream != null and not voice.has_stream_playback():
			voice.play()
		voice.stream_paused = not music_audible() or gameplay_paused

func audio_status() -> String:
	return "AUDIO M: %s   N MUSIC: %s   V SFX: %s" % [
		"MUTED" if master_muted else "ON",
		"ON" if music_enabled else "OFF",
		"ON" if effects_enabled else "OFF"
	]

func update_music(delta: float, chasing: bool, outcome_screen: bool) -> void:
	if not music_audible():
		return
	var theme_target := -23.0 if outcome_screen else (-16.0 if chasing else IDLE_THEME_DB)
	var pursuit_target := -20.0 if chasing else -60.0
	music_voices[0].volume_db = move_toward(music_voices[0].volume_db, theme_target, 24.0 * delta)
	music_voices[1].volume_db = move_toward(music_voices[1].volume_db, pursuit_target, 32.0 * delta)
