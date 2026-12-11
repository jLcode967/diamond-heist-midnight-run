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
	test_title_music(game)
	test_pursuit(game)
	test_coordination(game)
	test_effective_pursuit(game)
	test_persistent_approaches(game)
	test_lasers(game)
	test_gate_bypass(game)
	test_live_escape(game)
	test_audio(game)
	await test_alarm(game)
	await test_pause(game)
	game.functional_audio.reset_session()
	for voice in game.functional_audio.music_voices:
		voice.stop()
	game.queue_free()
	await process_frame
	print("BETA RESULT: %d failures / %d assertions" % [failures, assertions])
	quit(0 if failures == 0 else 1)

func test_title_music(game: Node) -> void:
	var audio: Node = game.functional_audio
	var theme: AudioStreamPlayer = audio.music_voices[0]
	var layer: AudioStreamPlayer = audio.music_voices[1]
	check(game.state == "title" and not audio.master_muted and not audio.music_enabled
		and audio.effects_enabled and not theme.playing and not layer.playing,
		"Fresh Title retains the default audio preferences")
	send_key(KEY_N)
	check(game.state == "title" and theme.playing and not theme.stream_paused
		and theme.volume_db == -18.0 and layer.volume_db == -60.0,
		"First Title N starts the theme at its idle mix before any process tick")
	send_key(KEY_V)
	check(theme.playing and not theme.stream_paused and not audio.effects_audible(),
		"Title V disables effects independently of music")
	send_key(KEY_M)
	check(theme.stream_paused and not audio.music_audible(), "Title M pauses music")
	send_key(KEY_M)
	check(not theme.stream_paused and audio.music_audible(), "Title M restores enabled music")
	send_key(KEY_N)
	check(theme.stream_paused and not audio.music_audible(), "Title N turns music off")
	send_key(KEY_N)
	click_pause(game, game.TITLE_HANDBOOK.get_center())
	send_key(KEY_N)
	check(game.state == "handbook" and theme.playing and not theme.stream_paused,
		"Handbook retains music and ignores gameplay audio shortcuts")
	send_key(KEY_ESCAPE)
	send_key(KEY_ENTER)
	send_key(KEY_ESCAPE)
	check(game.state == "paused" and theme.stream_paused, "Pause suspends enabled music")
	send_key(KEY_ESCAPE)
	check(game.state == "playing" and not theme.stream_paused, "Resume restores music")
	acquire(game)
	game.player = game.HOME
	game.interact()
	game._process(1.0)
	check(game.state == "won" and not theme.stream_paused and theme.volume_db == -23.0,
		"Victory retains the existing outcome music mix")
	send_key(KEY_ESCAPE)
	game._process(1.0)
	check(game.state == "title" and theme.volume_db == -18.0 and not theme.stream_paused,
		"Returning to Title restores the idle mix with preferences retained")
	send_key(KEY_ENTER)
	game.lose_game("Audio regression fixture")
	game._process(1.0)
	check(game.state == "lost" and not theme.stream_paused and theme.volume_db == -23.0,
		"Defeat retains the existing outcome music mix")
	send_key(KEY_R)
	check(game.state == "playing" and audio.music_enabled and not audio.effects_enabled
		and not theme.stream_paused, "Restart retains independent Title audio preferences")
	send_key(KEY_N)
	send_key(KEY_V)
	game.return_to_title()
	for voice in audio.music_voices:
		voice.stop()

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
	check(audio.effects.size() == 7 and audio.cue_voices.size() == 3 and audio.get_child_count() == 8,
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
	check(audio.cue_voices.diamond.playing and audio.alarm_voice.playing, "Acquisition starts diamond cue and extraction alarm")
	audio.cue_voices.diamond.stop()
	game.interact()
	check(not audio.cue_voices.diamond.playing, "Repeated interaction does not replay the diamond cue")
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
	check(stopped and not audio.alarm_voice.playing and audio.get_child_count() == 8,
		"Restarts stop cues and alarm without accumulating voices")

func test_alarm(game: Node) -> void:
	game.reset_game()
	var audio: Node = game.functional_audio
	var alarm: AudioStreamPlayer = audio.alarm_voice
	var sample: AudioStreamWAV = alarm.stream
	check(not audio.alarm_active and not alarm.playing, "Alarm is silent before acquisition")
	check(sample.loop_mode == AudioStreamWAV.LOOP_FORWARD and sample.loop_begin == 0
		and sample.loop_end == sample.mix_rate and not audio.cue_voices.has("pursuit"),
		"Existing pursuit effect uses one dedicated voice with a complete forward loop")
	acquire(game)
	var playback := alarm.get_stream_playback()
	await create_timer(1.25).timeout
	check(alarm.playing and not alarm.stream_paused and alarm.get_stream_playback() == playback,
		"Same alarm playback survives beyond one complete loop")
	game.interact()
	game.player = game.SAFE
	game._process(0.05)
	game.player = Vector2(6, 10)
	game.catch_player()
	check(game.player == game.SAFE and game.lives == 2 and alarm.playing
		and alarm.get_stream_playback() == playback, "Repeated E, sanctuary and nonfatal recovery keep the same alarm playback")
	send_key(KEY_N)
	check(audio.music_audible() and not alarm.stream_paused and alarm.get_stream_playback() == playback,
		"N enables music independently of alarm playback")
	send_key(KEY_V)
	check(alarm.stream_paused and audio.music_audible(), "V silences alarm while music continues")
	send_key(KEY_M)
	send_key(KEY_V)
	check(alarm.stream_paused and not audio.music_audible(), "V cannot override master mute")
	send_key(KEY_M)
	check(not alarm.stream_paused and alarm.get_stream_playback() == playback,
		"Unmuting during extraction restores the same suspended playback")
	send_key(KEY_N)
	game.player = game.HOME
	game.interact()
	check(game.state == "won" and not alarm.playing and not audio.alarm_active, "Victory stops alarm immediately")
	acquire(game)
	game._process(150.0)
	check(game.state == "lost" and not alarm.playing and not audio.alarm_active, "Timeout stops alarm immediately")
	acquire(game)
	game.lives = 1
	game.catch_player()
	check(game.state == "lost" and not alarm.playing and not audio.alarm_active, "Final-life defeat stops alarm immediately")
	game.reset_game()
	send_key(KEY_V)
	acquire(game)
	check(audio.alarm_active and not alarm.playing, "Acquisition while SFX are off arms the alarm silently")
	send_key(KEY_V)
	check(alarm.playing and not alarm.stream_paused, "Enabling SFX starts the pending alarm")
	send_key(KEY_V)
	send_key(KEY_R)
	send_key(KEY_V)
	check(not alarm.playing and not alarm.stream_paused and not audio.alarm_active
		and audio.alarm_voice == alarm and audio.get_child_count() == 8,
		"Restart while muted clears the alarm and reuses the same voice")

func pause_snapshot(game: Node) -> Array:
	return [game.player, game.cops.duplicate(), game.remaining, game.alarm_time,
		game.elapsed, game.immunity, game.checkpoint, game.lives, game.diamond,
		game.extraction_active, game.pursuit.plan_age, game.pursuit.trail_clock,
		game.pursuit.routes.duplicate(), game.pursuit.cursors.duplicate(), game.functional_audio.step_remaining,
		range(game.LASERS.size()).map(func(i: int) -> bool: return game.laser_active(i))]


func click_pause(game: Node, point: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT,
		double_click: bool = false) -> void:
	var event := InputEventMouseButton.new()
	event.position = game.get_global_transform_with_canvas() * point
	event.button_index = button
	event.pressed = true
	event.double_click = double_click
	root.push_input(event, true)


func test_pause(game: Node) -> void:
	var cancel: Rect2 = game.PAUSE_RESUME
	var confirm: Rect2 = game.PAUSE_CONFIRM
	check(cancel.size == Vector2(340, 50) and confirm.size == cancel.size
		and confirm.position.x == cancel.position.x and confirm.position.y - cancel.end.y == 12.0,
		"Cancel and either confirmation action share the Beta button size, alignment and 12 px gap")
	game.reset_game()
	game.player = game.ALPHA_BANK
	send_key(KEY_ESCAPE)
	var before := pause_snapshot(game)
	send_key(KEY_E)
	send_key(KEY_R)
	send_key(KEY_ENTER)
	send_key(KEY_SPACE)
	click_pause(game, Vector2(10, 10))
	click_pause(game, game.PAUSE_RESUME.get_center(), MOUSE_BUTTON_RIGHT)
	physical_key(KEY_D, true)
	game._process(1.0)
	physical_key(KEY_D, false)
	check(game.state == "paused" and pause_snapshot(game) == before,
		"Pre-pickup Esc pauses and blocks movement, interaction, restart and outside clicks")
	send_key(KEY_ESCAPE)
	check(game.state == "playing" and pause_snapshot(game) == before, "Esc resumes the same pre-pickup run")

	acquire(game)
	send_key(KEY_N)
	var audio: Node = game.functional_audio
	game.player = Vector2(18, 6)
	physical_key(KEY_A, true)
	game._process(0.05)
	physical_key(KEY_A, false)
	var voices: Array[AudioStreamPlayer] = [audio.alarm_voice, audio.movement, audio.music_voices[0],
		audio.music_voices[1], audio.cue_voices.diamond]
	var playbacks := voices.map(func(voice: AudioStreamPlayer) -> AudioStreamPlayback: return voice.get_stream_playback())
	send_key(KEY_ESCAPE)
	before = pause_snapshot(game)
	await create_timer(0.1).timeout
	physical_key(KEY_W, true)
	game._process(160.0)
	physical_key(KEY_W, false)
	game.apply_damage("Paused contact")
	check(game.state == "paused" and pause_snapshot(game) == before,
		"Active pause freezes actors, hazards, countdown, pursuit planning and audio cadence")
	check(voices.all(func(voice: AudioStreamPlayer) -> bool: return voice.has_stream_playback() and voice.stream_paused)
		and voices.map(func(voice: AudioStreamPlayer) -> AudioStreamPlayback: return voice.get_stream_playback()) == playbacks,
		"Pause suspends alarm, footsteps, pickup cue and both music stems")
	click_pause(game, game.PAUSE_RESUME.get_center())
	check(game.state == "playing" and pause_snapshot(game) == before
		and voices.all(func(voice: AudioStreamPlayer) -> bool: return not voice.stream_paused)
		and voices.map(func(voice: AudioStreamPlayer) -> AudioStreamPlayback: return voice.get_stream_playback()) == playbacks,
		"Resume button preserves game state and the same audio playback objects")

	game.player = game.SAFE
	game._process(0.05)
	game.player = Vector2(6, 10)
	game.catch_player()
	check(game.checkpoint and game.player == game.SAFE and game.immunity == 3.0,
		"Pause fixture reaches sanctuary with active respawn immunity")
	send_key(KEY_ESCAPE)
	before = pause_snapshot(game)
	game._process(4.0)
	check(pause_snapshot(game) == before, "Sanctuary and immunity are frozen while paused")
	click_pause(game, game.PAUSE_TITLE.get_center())
	click_pause(game, game.PAUSE_TITLE.get_center())
	check(game.state == "paused" and game.pause_confirmation == "title" and pause_snapshot(game) == before,
		"A repeated Return to Title click cannot bypass confirmation or lose progress")
	send_key(KEY_ESCAPE)
	check(game.state == "paused" and game.pause_confirmation.is_empty(), "Esc cancels the exit confirmation")
	click_pause(game, game.PAUSE_TITLE.get_center())
	click_pause(game, game.PAUSE_RESUME.get_center())
	check(game.state == "paused" and game.pause_confirmation.is_empty(), "Cancel button returns to the pause menu")
	click_pause(game, game.PAUSE_RESTART.get_center())
	click_pause(game, game.PAUSE_RESTART.get_center(), MOUSE_BUTTON_LEFT, true)
	for code in [KEY_R, KEY_ENTER, KEY_SPACE, KEY_E, KEY_M, KEY_N, KEY_V]:
		send_key(code)
	game._process(8.0)
	check(game.state == "paused" and game.pause_confirmation == "restart"
		and pause_snapshot(game) == before, "Restart confirmation keeps the run frozen and ignores a double-click")
	click_pause(game, game.PAUSE_RESUME.get_center())
	check(game.state == "paused" and game.pause_confirmation.is_empty() and pause_snapshot(game) == before,
		"Cancel closes restart confirmation and preserves the suspended run")
	click_pause(game, game.PAUSE_RESTART.get_center())
	click_pause(game, game.PAUSE_CONFIRM.get_center())
	check(game.state == "playing" and game.SPAWNS.has(game.player) and game.cops == game.COP_STARTS
		and not game.diamond and not game.checkpoint and game.immunity == 0.0 and game.lives == 3
		and game.remaining == 150.0 and game.alarm_time == 0.0 and game.pursuit.routes.is_empty()
		and not audio.alarm_voice.playing and not audio.gameplay_paused and audio.music_enabled,
		"Restart button resets the whole run and restores independent audio preferences")

	acquire(game)
	send_key(KEY_ESCAPE)
	click_pause(game, game.PAUSE_TITLE.get_center())
	for code in [KEY_R, KEY_ENTER, KEY_SPACE, KEY_E, KEY_M, KEY_N, KEY_V]:
		send_key(code)
	game._process(8.0)
	check(game.state == "paused" and game.remaining == 150.0,
		"Return-to-title confirmation keeps the extraction timer suspended")
	click_pause(game, game.PAUSE_CONFIRM.get_center())
	check(game.state == "title" and not game.extraction_active and not game.diamond
		and not audio.alarm_active and not audio.alarm_voice.playing and not audio.gameplay_paused,
		"Confirmed Return to Title clears the run and stops session audio")
	send_key(KEY_ESCAPE)
	check(game.state == "title", "Esc on Title leaves Title open")
	send_key(KEY_SPACE)
	check(game.state == "playing" and game.remaining == 150.0, "Title start controls still work after exiting a run")
	for end in ["won", "lost"]:
		acquire(game)
		if end == "won":
			game.player = game.HOME
			game.interact()
		else:
			game._process(150.0)
		send_key(KEY_ESCAPE)
		check(game.state == "title" and not audio.outcome.playing, "Esc returns from %s to Title and clears result audio" % end)
	send_key(KEY_N)


func send_key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)


func test_pursuit(game: Node) -> void:
	var chase = game.pursuit
	var role = chase.Role
	check(chase.ROLES == [role.DIRECT, role.INTERCEPTOR, role.FLANKER]
		and chase.grid is AStarGrid2D, "Three fixed pursuit roles use AStarGrid2D")
	game.reset_game()
	var start: Array = game.cops.duplicate()
	game.update_cops(0.35)
	check(chase.routes.is_empty() and game.cops == start, "No routes or movement before theft")
	acquire(game)
	game.immunity = 100.0
	game.player = Vector2(5.5, 10)
	game.cops.assign([Vector2(2, 10), Vector2(3, 10), Vector2(4, 10)])
	physical_key(KEY_D, true)
	physical_key(KEY_S, true)
	var before: Vector2 = game.player
	game._process(0.05)
	var actual: Vector2 = (game.player - before) / 0.05
	check(chase.velocity.is_equal_approx(actual) and chase.velocity.x > 2.7,
		"Lead velocity uses actual player displacement")
	check(chase.coordinated and chase.orientation == 0.0,
		"Close team coordinates against the actual eastbound movement")
	var clear := true
	for tick in 60:
		game._process(1.0 / 60.0)
		clear = clear and officers_clear(game)
	check(clear, "Shared-corridor chase stays clear of buildings and sanctuary")
	physical_key(KEY_D, false)
	physical_key(KEY_S, false)
	physical_key(KEY_A, true)
	physical_key(KEY_W, true)
	for tick in 10:
		game._process(1.0 / 60.0)
	check(chase.velocity.x < -2.7 and chase.planned_heading.x < -0.9,
		"Reversal refreshes plans before the normal interval")
	physical_key(KEY_A, false)
	physical_key(KEY_W, false)

	acquire(game)
	game.immunity = 100.0
	game.player = Vector2(20.5, 6)
	chase.record_displacement(Vector2(0.14, 0), 0.05)
	game.update_cops(0.0)
	check(chase.targets[role.INTERCEPTOR] == game.player,
		"Out-of-bounds prediction falls back to the reachable player")
	acquire(game)
	game.immunity = 100.0
	game.player = Vector2(6, 4)
	chase.record_displacement(Vector2(-0.09, 0), 0.05)
	game.update_cops(0.0)
	check(chase.targets[role.INTERCEPTOR] == game.player,
		"A prediction inside a building falls back to direct pursuit")
	game.player = Vector2(21.6, 10)
	physical_key(KEY_D, true)
	physical_key(KEY_S, true)
	game._process(0.05)
	physical_key(KEY_D, false)
	physical_key(KEY_S, false)
	check(chase.velocity == Vector2.ZERO, "Movement input blocked at the boundary produces no lead velocity")

	game.player = Vector2(6, 10)
	chase.clear()
	chase.record_displacement(Vector2(0.14, 0), 0.05)
	for x in 22:
		chase.grid.set_point_solid(Vector2i(x, 8), true)
		chase.grid.set_point_solid(Vector2i(x, 11), true)
	game.cops.assign([Vector2(2, 10), Vector2(3, 10), Vector2(4, 10)])
	game.update_cops(0.05)
	check(chase.targets[role.FLANKER] == game.player and game.cops[2].x > 4.0,
		"Disconnected flank falls back and moves in a shared narrow corridor")
	game.build_city()

	acquire(game)
	game.immunity = 100.0
	game.player = Vector2(6, 10)
	game.update_cops(0.01)
	game.player = game.SAFE
	game.update_cops(0.01)
	check(chase.planned_guarding and chase.targets.all(func(point: Vector2) -> bool:
		return point.distance_to(game.SAFE) >= game.COP_EXCLUSION_RADIUS and not game.blocked(point)),
		"Sanctuary entry immediately selects clear exterior guard targets")
	var guards_clear := true
	for tick in 360:
		game.update_cops(0.05)
		guards_clear = guards_clear and officers_clear(game)
	check(guards_clear, "Guard routes stay outside buildings and sanctuary")
	game.player = Vector2(6, 10)
	game.update_cops(0.01)
	check(not chase.planned_guarding, "Leaving sanctuary immediately resumes pursuit")

	for checkpoint_active in [false, true]:
		acquire(game)
		game.player = Vector2(6, 10)
		game.checkpoint = checkpoint_active
		chase.record_displacement(Vector2(0.14, 0), 0.05)
		game.update_cops(0.01)
		var time_left: float = game.remaining
		game.catch_player()
		var recovery: Vector2 = game.SAFE if checkpoint_active else game.ALPHA_BANK
		check(game.player == recovery and game.lives == 2 and game.diamond
			and game.remaining == time_left and game.immunity == 3.0
			and chase.velocity == Vector2.ZERO and chase.routes.is_empty(),
			"Respawn clears old lead and routes while retaining extraction (checkpoint=%s)" % checkpoint_active)
		game.update_cops(0.01)
		check(chase.planned_guarding == checkpoint_active and chase.planned_heading == Vector2.ZERO
			and chase.routes.size() == 3, "First plan after respawn uses recovery position without stale lead")
	game.reset_game()
	check(chase.velocity == Vector2.ZERO and chase.routes.is_empty() and game.cops == game.COP_STARTS,
		"Next session resets routes and officer spawns")

func officers_clear(game: Node) -> bool:
	for cop in game.cops:
		if game.blocked(cop) or cop.distance_to(game.SAFE) < game.COP_EXCLUSION_RADIUS:
			return false
	return true

func physical_key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func test_coordination(game: Node) -> void:
	var chase = game.pursuit
	acquire(game)
	game.immunity = 100.0
	game.player = Vector2(11, 6)
	game.cops.assign([Vector2(2, 6), Vector2(3, 6), Vector2(4, 6)])
	chase.record_displacement(Vector2(0.14, 0), 0.05)
	game.update_cops(0.05)
	check(not chase.coordinated and chase.targets.all(func(point: Vector2) -> bool: return point == game.player)
		and game.cops[2].is_equal_approx(Vector2(4.1445, 6)),
		"Distant team closes along clear efficient routes at existing speeds")
	acquire(game)
	game.immunity = 100.0
	game.player = Vector2(8, 14)
	game.cops.assign([Vector2(6.1, 10.7091), Vector2(11.8, 14), Vector2(6.1, 17.2909)])
	chase.update_routes(game, 0.0)
	var assignments: Array = chase.assigned_slots.duplicate()
	var angles_clear := true
	for i in 3:
		var ray: Vector2 = game.player.direction_to(chase.targets[i])
		angles_clear = angles_clear and not game.blocked(chase.targets[i])
		angles_clear = angles_clear and chase.targets[i].distance_to(game.SAFE) >= game.COP_EXCLUSION_RADIUS
		for j in i:
			var angle := rad_to_deg(absf(ray.angle_to(game.player.direction_to(chase.targets[j]))))
			angles_clear = angles_clear and absf(angle - 120.0) < 0.5
	var distinct := assignments.count(0) == 1 and assignments.count(1) == 1 and assignments.count(2) == 1
	check(chase.coordinated and distinct and angles_clear,
		"Clear intersection supports three distinct reachable 120-degree approaches")
	chase.update_routes(game, 0.10)
	check(chase.assigned_slots == assignments and is_equal_approx(chase.plan_age, 0.10),
		"Stable heading keeps cached assignments within refresh interval")
	chase.update_routes(game, 0.25)
	check(chase.formation_radius < chase.INITIAL_RADIUS and chase.formation_radius > chase.FINAL_RADIUS,
		"Nearby team gradually compresses its approach radius")
	chase.update_routes(game, 1.6)
	check(is_equal_approx(chase.formation_radius, chase.FINAL_RADIUS),
		"Compression has a stable lower bound")
	var cleared := true
	for tick in 180:
		game.update_cops(1.0 / 60.0)
		cleared = cleared and officers_clear(game)
	check(cleared and game.cops.all(func(cop: Vector2) -> bool: return cop.distance_to(game.player) < 0.65),
		"Officers continue through approach posts into contact range without collisions")
	game.player = game.SAFE
	game.update_cops(0.01)
	check(chase.planned_guarding and not chase.coordinated and chase.assigned_slots == [-1, -1, -1],
		"Sanctuary transition immediately drops formation assignments")

func test_live_escape(game: Node) -> void:
	acquire(game)
	# Sprint through the central street and turn into the hideout from the south.
	# No artificial immunity, disabled hazards, or officer repositioning.
	physical_key(KEY_SHIFT, true)
	for leg in [
		[KEY_D, KEY_S, 0, 10.0, 1],
		[KEY_A, KEY_S, 1, 21.4, 1],
		[KEY_D, KEY_S, 0, 20.0, 1],
		[KEY_D, KEY_W, 1, 20.0, -1],
	]:
		physical_key(leg[0], true)
		physical_key(leg[1], true)
		for tick in 500:
			if (game.player[leg[2]] - leg[3]) * leg[4] >= 0.0 or game.state != "playing":
				break
			game._process(1.0 / 60.0)
		physical_key(leg[0], false)
		physical_key(leg[1], false)
	physical_key(KEY_SHIFT, false)
	game.interact()
	print("SCRIPTED ESCAPE: %s, %d lives, %.2f seconds left" % [game.state, game.lives, game.remaining])
	check(game.state == "won" and game.lives > 0 and game.remaining > 0.0,
		"One scripted sprint route can deliver with live police and solid hazards")


func test_effective_pursuit(game: Node) -> void:
	acquire(game)
	game.immunity = 100.0
	game.player = Vector2(6, 6)
	game.cops.assign([Vector2(4, 6), Vector2(10, 8.5), Vector2(2, 10)])
	var chase = game.pursuit
	chase.record_displacement(Vector2(0.14, 0), 0.05)
	chase.update_routes(game, 0.0)
	check(chase.primary_officer == 0 and chase.targets[0] == game.player,
		"Officer with the best route time maintains direct pressure")
	check(chase.cutoff_officer == 1 and chase.cutoff_kind == "junction"
		and chase.cutoff_eta <= chase.cutoff_window and chase.targets[1].x > game.player.x,
		"Another officer targets a junction ahead that it can reach before the thief")
	check(chase.routes[1][-1] == game.player,
		"Cutoff route continues toward the thief rather than waiting at the junction")
	game.cops.assign([Vector2(2, 6), Vector2(10, 9), Vector2(6, 5)])
	chase.update_routes(game, chase.REPLAN_INTERVAL)
	check(chase.primary_officer == 2 and chase.targets[2] == game.player,
		"Meaningfully shorter ETA hands direct pressure to another officer")
	game.cops.assign([Vector2(14, 2), Vector2(17, 2), Vector2(14, 3)])
	game.player = Vector2(14.1, 2.1)
	chase.clear()
	# Sampled history of one clockwise lap around the real building at (15,3).
	for cell in [Vector2(14, 2), Vector2(15, 2), Vector2(16, 2), Vector2(17, 2), Vector2(18, 2),
		Vector2(18, 3), Vector2(18, 4), Vector2(18, 5), Vector2(18, 6), Vector2(17, 6),
		Vector2(16, 6), Vector2(15, 6), Vector2(14, 6), Vector2(14, 5), Vector2(14, 4), Vector2(14, 3)]:
		chase.remember_cell(cell + Vector2(0.1, 0.1), 0.25)
	chase.record_displacement(Vector2(0.14, 0), 0.05)
	chase.update_routes(game, 0.05)
	var loop_options: Array = chase.predict_junctions(game, game.player, Vector2.RIGHT)
	check(loop_options.any(func(candidate: Dictionary) -> bool: return candidate.kind == "loop"),
		"Returning to a street after a lap exposes prior-route junctions")
	check(chase.cutoff_kind == "loop" and chase.cutoff_officer != chase.primary_officer
		and chase.cutoff_eta <= chase.cutoff_window, "Repeated route yields a feasible alternate cutoff")
	game.immunity = 0.0
	var time_left: float = game.remaining
	game.catch_player()
	check(chase.trail_cells.is_empty() and chase.cutoff_officer == -1 and chase.primary_officer == -1
		and game.player == game.ALPHA_BANK and game.diamond and game.remaining == time_left,
		"Bank respawn clears cutoff and loop trail without resetting extraction")


func test_persistent_approaches(game: Node) -> void:
	acquire(game)
	game.immunity = 100.0
	game.player = Vector2(12, 0.75)
	game.cops.assign([Vector2(10, 0.75), Vector2(14, 2.6), Vector2(18, 3.3)])
	var chase = game.pursuit
	chase.record_displacement(Vector2(0.14, 0), 0.05)
	chase.update_routes(game, 0.0)
	var original: Array = chase.approaches.duplicate(true)
	check(chase.primary_officer == 0 and original[0].is_empty() and not original[1].is_empty()
		and not original[2].is_empty() and chase.targets[1].distance_to(chase.targets[2]) >= 1.8,
		"Perimeter leaves one direct pursuer and assigns both available officers distinct reachable approaches")
	for tick in 8:
		game.player += Vector2(0.14, 0)
		game.update_cops(0.05)
	check(not original[2].is_empty() and chase.approaches[2] == original[2],
		"Downstream approach retains its target through a periodic replan")
	chase.record_displacement(Vector2(-0.14, 0), 0.05)
	for tick in 10:
		game.player -= Vector2(0.14, 0)
		game.update_cops(0.05)
	check(chase.approaches[2] != original[2] and officers_clear(game),
		"Perimeter reversal releases the obsolete plan without breaking movement bounds")
	game.player = game.SAFE
	game.update_cops(0.01)
	check(chase.planned_guarding and chase.approaches == [{}, {}, {}] and chase.overlap_seconds == 0.0,
		"Sanctuary instantly clears approach commitments and convergence state")
