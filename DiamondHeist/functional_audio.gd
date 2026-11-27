extends Node
## FD-05–07: bounded, non-positional effects only. No prototype music/SFX pool.

var effects: Dictionary = {}
var movement := AudioStreamPlayer.new()
var outcome := AudioStreamPlayer.new()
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

func synthesize(key: String) -> AudioStreamWAV:
	# Step and win adapt the prototype's generated PCM verbatim. The prototype
	# has no defeat cue: the descending defeat phrase is newly implemented.
	var duration: float = {"step": 0.07, "win": 1.2, "defeat": 0.75}[key]
	var data := PackedByteArray()
	var rate := 22050
	data.resize(int(duration * rate) * 2)
	for n in int(duration * rate):
		var t := float(n) / rate
		var frequency := 100.0 - 45.0 * t / duration
		if key == "win":
			frequency = [523.0, 659.0, 784.0, 1047.0][mini(3, int(t * 4))]
		elif key == "defeat":
			frequency = [392.0, 311.0, 196.0][mini(2, int(t * 4))]
		var envelope := minf(t * 80.0, 1.0) * minf((duration - t) * 20.0, 1.0)
		data.encode_s16(n * 2, int(sin(TAU * frequency * t) * envelope * 0.35 * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	return stream

func reset_session() -> void:
	stop_movement()
	outcome.stop()
	result_played = false

func update_movement(moving: bool, sprinting: bool, delta: float) -> void:
	if not moving:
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
	stop_movement()
	outcome.stream = effects.win if won else effects.defeat
	outcome.play()
