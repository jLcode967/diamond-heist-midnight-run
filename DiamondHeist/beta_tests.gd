extends SceneTree

var failures := 0
var assertions := 0

func check(condition: bool, description: String) -> void:
	assertions += 1
	print(("PASS: " if condition else "FAIL: ") + description)
	if not condition:
		failures += 1

func _initialize() -> void:
	call_deferred("run")

func acquire(game: Node) -> void:
	game.reset_game()
	game.player = game.ALPHA_BANK
	game.interact()

func run() -> void:
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	test_lasers(game)
	test_gate_bypass(game)
	test_audio(game)
	game.functional_audio.reset_session()
	for voice in game.functional_audio.music_voices:
		voice.stop()
	game.queue_free()
	await process_frame
	print("BETA RESULT: %d failures / %d assertions" % [failures, assertions])
	quit(0 if failures == 0 else 1)

func test_lasers(game: Node) -> void:
	game.reset_game()
	check(not game.blocked(game.ALPHA_BANK) and not game.blocked(game.SAFE)
		and not game.nav.is_point_solid(Vector2i(game.ALPHA_BANK.floor()))
		and not game.nav.is_point_solid(Vector2i(game.SAFE.floor())),
		"Both respawn anchors are within the playable map and clear of buildings")
	for gate in 4:
		check(not game.laser_active(gate), "Gate %d is inactive before theft" % gate)
	acquire(game)
	check(game.LASERS.size() == 4 and game.laser_active(2) and not game.laser_active(0),
		"Four fixed gates use independently offset cycles")
	for gate in 4:
		for phase in [0.0, 2.499, 2.5, 4.999, 5.0]:
			game.alarm_time = 5.0 - game.LASER_PHASE_OFFSETS[gate] + phase
			check(game.laser_active(gate) == (phase >= 2.5 and phase < 5.0),
				"Gate %d at %.3f seconds uses the two-phase five-second cycle" % [gate, phase])
	acquire(game)
	game.player = Vector2(6, 4)
	game.update_beta_lasers(Vector2(5.5, 4))
	check(game.lives == 3 and game.player == Vector2(6, 4), "An inactive gate is safe to cross")
	game.alarm_time = 2.5
	game.remaining = 100
	game.player = Vector2(6.5, 4)
	game.update_beta_lasers(Vector2(5.5, 4))
	check(game.lives == 2 and game.player == game.ALPHA_BANK and game.immunity == 3.0
		and game.diamond and game.remaining == 100.0, "Swept laser contact uses bank respawn and preserves diamond/time")
	game.player = Vector2(6, 6)
	game.update_beta_lasers(game.player)
	game.catch_player()
	check(game.lives == 2, "Overlapping gates and police do not deduct lives during immunity")
	game.player = game.SAFE
	game._process(0.05)
	game.immunity = 0.0
	game.player = Vector2(6, 6)
	game.update_beta_lasers(game.player)
	check(game.lives == 1 and game.player == game.SAFE and game.checkpoint,
		"Laser damage after leaving activated sanctuary respawns there")
	game.immunity = 0.0
	game.player = Vector2(6, 6)
	game.update_beta_lasers(game.player)
	check(game.lives == 0 and game.state == "lost" and game.player == Vector2(6, 6)
		and game.message.contains("Security laser"), "Final-life laser hit loses without a respawn")
	game.reset_game()
	check(game.alarm_time == 0.0 and not game.laser_active(2) and not game.checkpoint,
		"Restart clears laser cycle and checkpoint")
	acquire(game)
	game.remaining = 0.01
	game.alarm_time = 3.0
	game.player = Vector2(6, 6)
	game._process(0.05)
	check(game.lives == 3 and game.state == "lost" and game.message.contains("TIME EXPIRED"),
		"Timeout takes precedence over contact on the expiration frame")


func test_gate_bypass(game: Node) -> void:
	for phase in [0.0, 2.5]:
		acquire(game)
		game.alarm_time = phase
		var clear := true
		var time_used := 0.0
		for waypoint in [Vector2(0.6, 1.7), Vector2(0.6, 21.4), Vector2(20, 21.4), game.HOME]:
			for tick in 600:
				var previous: Vector2 = game.player
				var motion: Vector2 = previous.direction_to(waypoint) * minf(2.8 / 60.0, previous.distance_to(waypoint))
				game.player = game.move_actor(previous, motion)
				game.update_beta_lasers(previous)
				time_used += 1.0 / 60.0
				if game.lives != 3 or game.blocked(game.player):
					clear = false
					break
				if game.player.distance_to(waypoint) < 0.001:
					break
			clear = clear and game.player.distance_to(waypoint) < 0.001
		check(clear and time_used < 150.0, "Perimeter bypass reaches hideout safely at gate phase %.1f" % phase)


func test_audio(game: Node) -> void:
	game.reset_game()
	var audio: Node = game.functional_audio
	check(audio.effects.size() == 7 and audio.cue_voices.size() == 4 and audio.get_child_count() == 8,
		"Seven effects use six bounded effect voices and two music voices")
	check(not audio.master_muted and not audio.music_enabled and audio.effects_enabled,
		"Default preferences are master on, music off, effects on")
	check(not audio.music_voices[0].playing and not audio.music_voices[1].playing,
		"Music stays stopped until enabled")
	for voice in audio.music_voices:
		var stream: AudioStreamWAV = voice.stream
		check(stream != null and stream.loop_mode == AudioStreamWAV.LOOP_FORWARD
			and stream.loop_begin == 0 and stream.loop_end == 352800,
			"Each original 16-second music stem loops across the full sample")
	send_key(KEY_N)
	check(audio.music_audible() and audio.music_voices[0].playing and audio.music_voices[1].playing,
		"N starts both synchronized stems")
	audio.update_music(5.0, true, false)
	check(audio.music_voices[1].volume_db == -20.0, "Extraction fades in the pursuit stem")
	audio.update_music(5.0, false, false)
	check(audio.music_voices[1].volume_db == -60.0, "Sanctuary or no chase softens the pursuit layer")
	send_key(KEY_V)
	check(not audio.effects_audible() and audio.music_audible(), "V toggles SFX without affecting music")
	audio.play_cue("diamond")
	check(not audio.cue_voices.diamond.playing, "Muted effects do not begin playback")
	send_key(KEY_M)
	check(not audio.effects_audible() and not audio.music_audible()
		and audio.music_voices[0].stream_paused and audio.music_voices[1].stream_paused
		and audio.audio_status().contains("MUTED"), "Master mute suspends both stems and effects")
	send_key(KEY_R)
	check(not audio.effects_audible() and not audio.music_audible()
		and audio.music_enabled and not audio.effects_enabled, "Restart preserves all audio preferences")
	send_key(KEY_M)
	check(audio.music_audible() and not audio.effects_audible()
		and not audio.music_voices[0].stream_paused
		and audio.audio_status().contains("N MUSIC: ON   V SFX: OFF"), "Master unmute restores separate preferences and HUD")
	send_key(KEY_N)
	send_key(KEY_V)
	check(not audio.music_audible() and audio.effects_audible(), "Music off and SFX on operate independently")
	acquire(game)
	check(audio.cue_voices.diamond.playing and audio.cue_voices.pursuit.playing, "Acquisition starts diamond and pursuit cues once")
	audio.cue_voices.diamond.stop()
	audio.cue_voices.pursuit.stop()
	game.interact()
	check(not audio.cue_voices.diamond.playing and not audio.cue_voices.pursuit.playing, "Repeated interaction does not replay acquisition cues")
	game.player = game.SAFE
	game._process(0.05)
	check(audio.cue_voices.checkpoint.playing, "First sanctuary activation plays the checkpoint cue")
	audio.cue_voices.checkpoint.stop()
	game._process(0.05)
	check(not audio.cue_voices.checkpoint.playing, "Remaining in sanctuary does not replay checkpoint cue")
	game.player = Vector2(6, 6)
	game.alarm_time = 3.0
	game._process(0.05)
	check(audio.cue_voices.damage.playing and game.lives == 2 and game.player == game.SAFE,
		"Valid laser damage in the game loop plays a cue and uses shared recovery")
	audio.cue_voices.damage.stop()
	game.catch_player()
	check(not audio.cue_voices.damage.playing and game.lives == 2, "Rejected damage plays no cue")
	for attempt in 8:
		acquire(game)
		game.player = game.SAFE
		game._process(0.02)
		game.reset_game()
	var stopped := true
	for voice in audio.cue_voices.values():
		stopped = stopped and not voice.playing
	check(stopped and audio.get_child_count() == 8, "Restarts stop cues without accumulating voices")

func send_key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)
