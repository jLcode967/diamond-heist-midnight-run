extends SceneTree
## FD-01–07 integrated regressions; Alpha mechanics remain in alpha_tests.gd.

var failures := 0
var assertions := 0

func check(ok: bool, description: String) -> void:
	assertions += 1
	print(("PASS: " if ok else "FAIL: ") + description)
	if not ok:
		failures += 1

func _initialize() -> void:
	call_deferred("run")

func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func acquire(game) -> void:
	game.player = game.ALPHA_BANK
	game.interact()

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	check(game.state == "title", "FD-04: entry point still opens Title")
	check(game.SIZE == 22 and game.buildings.size() == 21 and game.SPAWNS.size() == 8,
		"22 × 22 city, 21 buildings and eight spawn choices remain unchanged")
	var building_origins := [
		Vector2(3, 3), Vector2(3, 7), Vector2(3, 11), Vector2(3, 15), Vector2(3, 19),
		Vector2(7, 3), Vector2(7, 7), Vector2(7, 15), Vector2(7, 19),
		Vector2(11, 3), Vector2(11, 15), Vector2(11, 19),
		Vector2(15, 3), Vector2(15, 7), Vector2(15, 11), Vector2(15, 15), Vector2(15, 19),
		Vector2(19, 3), Vector2(19, 7), Vector2(19, 11), Vector2(19, 15),
	]
	var expected_footprints: Array[Rect2] = []
	for origin in building_origins:
		expected_footprints.append(Rect2(origin, Vector2(1.8, 1.8)))
	check(game.buildings == expected_footprints,
		"All 21 buildings retain the Beta positions and identical collision footprints")
	test_title_is_inactive(game)
	test_pickup_and_screens(game)
	test_police(game)
	test_checkpoint_and_damage(game)
	test_audio(game)
	test_deferred_scope(game)
	game.functional_audio.reset_session()
	game.queue_free()
	# Let AudioServer release voices instead of quitting with queued audio nodes.
	await process_frame
	await process_frame
	print("FUNCTIONAL RESULT: %d failures / %d assertions" % [failures, assertions])
	quit(0 if failures == 0 else 1)

func test_title_is_inactive(game) -> void:
	check(game.initial_spawn == Vector2.ZERO and not game.functional_audio.movement.playing,
		"Title waits for a start input before selecting a spawn and stays silent")
	# Even overlapping actors and movement input must leave Title inactive.
	var position := Vector2(6, 10)
	game.player = position
	game.cops.assign(game.COP_STARTS)
	game.cops[0] = position
	var cops_before: Array = game.cops.duplicate()
	game.extraction_active = true
	key(KEY_D, true)
	game._process(0.05)
	game.update_cops(0.05)
	game.catch_player()
	key(KEY_D, false)
	check(game.state == "title" and game.player == position and game.cops == cops_before
		and game.lives == 3 and game.remaining == 150.0 and game.elapsed == 0.0
		and not game.functional_audio.movement.playing,
		"Title blocks movement, pursuit, collision damage, countdown and footsteps")

func test_pickup_and_screens(game) -> void:
	game.reset_game()
	acquire(game)
	check(game.diamond and game.extraction_active and game.remaining == 150.0,
		"FD-01: pickup retains HUD diamond state and starts 150-second extraction")
	var source := FileAccess.get_file_as_string("res://alpha.gd")
	check(not source.contains('label_at("DIAMOND ACQUIRED"') and not source.contains('label_at("ALARM"'),
		"FD-01: redundant red bank acquisition/alarm draw is absent")
	game._process(1.0)
	check(game.remaining == 149.0, "Alpha real elapsed-time countdown retained")
	game.player = Vector2(6, 10)
	game.catch_player()
	game._process(65.25)
	game.player = game.HOME
	game.interact()
	var saved_time: float = game.remaining
	game._process(10.0)
	check(game.state == "won" and game.extraction_status() == "Complete" and game.remaining == saved_time
		and game.lives == 2 and game.escape_time_text() == "01:24",
		"FD-01/04: delivery preserves actual lives and time in MM:SS")
	for state in ["title", "won", "lost"]:
		game.state = state
		var pos: Vector2 = game.player
		game._process(10.0)
		check(game.player == pos and game.remaining == saved_time,
			"FD-04: %s screen freezes movement and countdown" % state)
	game.reset_game()
	acquire(game)
	game._process(150.0)
	check(game.state == "lost" and game.extraction_status() == "Failed" and game.lives == 3
		and game.remaining == 0.0 and game.message.contains("TIME EXPIRED"),
		"FD-04: timeout shows the time-expired reason even with lives remaining")
	game.player = game.HOME
	game.interact()
	check(game.state == "lost", "FD-04: delivery after defeat is rejected")
	# Use viewport dispatch, just like the received Alpha screen tests.
	for screen in ["title", "won", "lost"]:
		for code in [KEY_ENTER, KEY_SPACE, KEY_R, MOUSE_BUTTON_LEFT]:
			game.state = screen
			game.checkpoint = true
			game.immunity = 2.0
			game.lives = 0
			game.diamond = true
			game.alarm_time = 99.0
			if code == MOUSE_BUTTON_LEFT:
				var click := InputEventMouseButton.new()
				click.button_index = MOUSE_BUTTON_LEFT
				click.pressed = true
				click.position = game.TITLE_START.get_center() if screen == "title" else Vector2(10, 10)
				root.push_input(click, true)
			else:
				var event := InputEventKey.new()
				event.keycode = code
				event.pressed = true
				root.push_input(event, true)
			check(game.state == "playing" and game.lives == 3 and not game.diamond
				and not game.checkpoint and game.immunity == 0.0 and game.alarm_time == 0.0
				and game.cops == game.COP_STARTS and game.initial_spawn == game.player
				and game.SPAWNS.has(game.player) and game.remaining == 150.0
				and not game.functional_audio.outcome.playing and not game.functional_audio.result_played,
				"FD-04: %s / %s resets all added session state and audio" % [screen, code])

func test_police(game) -> void:
	game.reset_game()
	check(game.cops.size() == 3 and game.valid_cop_spawns(), "FD-02: exactly three clear, navigable officer spawns")
	var original: Array = game.cops.duplicate()
	game._process(10.0)
	check(game.cops == original and game.lives == 3, "FD-02: police stationary before diamond acquisition")
	acquire(game)
	game._process(0.05)
	for i in 3:
		check(game.cops[i] != original[i], "FD-02: officer %d activates after acquisition" % (i + 1))
	var targets: Array = game.SPAWNS.duplicate()
	targets.append_array([game.ALPHA_BANK, game.HOME])
	for i in 3:
		for target in targets:
			game.reset_game()
			acquire(game)
			game.immunity = 1000.0
			game.player = target
			var clear := true
			for tick in 1400:
				game.update_cops(0.05)
				clear = clear and not game.blocked(game.cops[i])
				clear = clear and game.cops[i].distance_to(game.SAFE) >= game.COP_EXCLUSION_RADIUS - 0.001
				if game.cops[i].distance_to(target) < 0.7:
					break
			check(clear and game.cops[i].distance_to(target) < 0.7,
				"FD-02: officer %d safely reaches target %s from spawn" % [i + 1, target])
	for i in 3:
		for alarm in [0.0, 45.0, 90.0]:
			game.reset_game()
			acquire(game)
			game.immunity = 100.0
			game.player = Vector2(6, 10)
			game.cops[i] = Vector2(6, 7)
			game.alarm_time = alarm
			var before: Vector2 = game.cops[i]
			game.update_cops(0.05)
			check(is_equal_approx(game.cops[i].distance_to(before), (2.65 + i * 0.12) * 0.05),
				"FD-02: officer %d retains base speed at alarm %.0f (no timed difficulty)" % [i + 1, alarm])
	for target in [Vector2(-1, 2), Vector2(22, 2), Vector2(4, 4)]:
		game.reset_game()
		acquire(game)
		game.player = target
		original = game.cops.duplicate()
		game.update_cops(0.05)
		check(game.cops == original, "FD-02: invalid target %s holds police safely" % target)
	game.reset_game()
	acquire(game)
	game.player = Vector2(18, 2)
	for y in 22:
		game.pursuit.grid.set_point_solid(Vector2i(19, y), true)
	var stranded: Vector2 = game.cops[0]
	game.update_cops(0.05)
	check(game.cops[0] == stranded, "FD-02: disconnected path does not cause direct obstacle crossing")
	game.build_city()
	game.update_cops(0.05)
	check(game.cops[0] != stranded, "FD-02: police retry when path becomes available")

func test_checkpoint_and_damage(game) -> void:
	for i in 3:
		game.reset_game()
		acquire(game)
		game.remaining = 100.0
		game.player = Vector2(6, 10)
		game.cops[i] = game.player
		game.update_cops(0.0)
		check(game.lives == 2 and game.player == game.ALPHA_BANK and not game.blocked(game.player) and game.immunity == 3.0
			and game.diamond and game.extraction_active and game.remaining == 100.0,
			"FD-02/03: officer %d contact costs one life, retains diamond/time, respawns at bank before checkpoint" % (i + 1))
		game.catch_player()
		check(game.lives == 2, "FD-03: repeat contact during protection cannot remove another life")
	# Check sanctuary is navigable from every randomized spawn using the same
	# collision-safe cell graph as the existing player-route regression.
	for spawn in game.SPAWNS:
		var path: Array = game.nav.get_id_path(Vector2i(spawn.floor()), Vector2i(game.SAFE.floor()))
		var clear := not path.is_empty()
		for cell in path:
			clear = clear and not game.blocked(Vector2(cell) + Vector2(0.5, 0.5))
		check(clear, "FD-03: sanctuary accessible from %s" % spawn)
	game.reset_game()
	acquire(game)
	game.player = game.SAFE
	game._process(0.05)
	check(game.checkpoint and game.lives == 3 and game.remaining < 150.0,
		"FD-03: sanctuary activates checkpoint without healing or stopping timer")
	var saved: float = game.remaining
	var protected := true
	for tick in 300:
		game._process(1.0 / 60.0)
		for cop in game.cops:
			protected = protected and cop.distance_to(game.SAFE) >= game.COP_EXCLUSION_RADIUS - 0.001
		game.catch_player()
	check(protected and game.lives == 3 and game.remaining < saved - 4.9,
		"FD-03: sanctuary blocks all police/contact while countdown continues")
	game.player = Vector2(6, 10)
	saved = game.remaining
	game.catch_player()
	check(game.lives == 2 and game.player == game.SAFE and not game.blocked(game.player)
		and game.diamond and game.checkpoint and game.immunity == 3.0 and game.remaining == saved,
		"FD-03: checkpoint respawn retains objective, timer, valid position and three-second protection")
	# Stay away from police while checking real-time immunity expiry precisely.
	game.player = Vector2(6, 10)
	game._process(2.99)
	game.catch_player()
	check(game.lives == 2 and game.immunity > 0.0 and game.remaining < saved,
		"FD-03: invulnerability persists for 2.99 seconds, timer continues")
	game._process(0.02)
	game.player = Vector2(6, 10)
	game.catch_player()
	check(game.lives == 1 and game.player == game.SAFE, "FD-03: contact can cost one life after protection expires")
	game.player = Vector2(6, 10)
	game.immunity = 0.0
	game.catch_player()
	check(game.state == "lost" and game.lives == 0 and not game.extraction_active
		and game.extraction_status() == "Failed" and game.remaining > 0.0
		and game.message.contains("The police caught you. No lives remaining."),
		"FD-03/04: third life lost triggers Lost with correct reason")
	game.reset_game()
	check(game.SPAWNS.has(game.player) and game.initial_spawn == game.player and game.lives == 3
		and not game.checkpoint and game.immunity == 0.0 and not game.diamond,
		"FD-03/04: restart clears checkpoint, damage and immunity and selects a new-session spawn")
	game.player = game.SAFE
	game._process(0.01)
	check(game.checkpoint and not game.diamond and game.remaining == 150.0,
		"FD-03: pre-theft sanctuary can save checkpoint without starting extraction")
	acquire(game)
	game.player = Vector2(6, 10)
	game.catch_player()
	check(game.player == game.SAFE and game.diamond, "FD-03: pre-theft checkpoint remains valid after acquisition")

func test_audio(game) -> void:
	var audio = game.functional_audio
	check(audio.effects.size() == 7 and audio.effects.has_all(["step", "win", "defeat"])
		and audio.get_child_count() == 8, "Beta audio: original cue types survive in the fixed eight-voice pool")
	for name in audio.effects:
		var stream: AudioStreamWAV = audio.effects[name]
		var expected_loop := AudioStreamWAV.LOOP_FORWARD if name == "pursuit" else AudioStreamWAV.LOOP_DISABLED
		check(stream.data.size() > 100 and stream.mix_rate == 22050
			and stream.loop_mode == expected_loop,
			"Audio %s uses valid generated PCM and the expected loop mode" % name)
	game.reset_game()
	game.player = Vector2(6, 10)
	game._process(0.05)
	check(not audio.movement.playing, "FD-05: idle is silent")
	key(KEY_D, true)
	key(KEY_S, true)
	game._process(0.05)
	check(audio.movement.playing and audio.movement.stream == audio.effects.step
		and is_equal_approx(audio.step_remaining, 0.31), "FD-05: actual displacement starts walking cue")
	key(KEY_SHIFT, true)
	audio.step_remaining = 0.0
	game._process(0.05)
	check(audio.movement.playing and is_equal_approx(audio.step_remaining, 0.21),
		"FD-05: Shift uses sprint cadence without another audio instance")
	for code in [KEY_D, KEY_S, KEY_SHIFT]:
		key(code, false)
	game._process(0.05)
	check(not audio.movement.playing and audio.step_remaining == 0.0, "FD-05: release stops movement audio immediately")
	game.player = Vector2(21.6, 10)
	key(KEY_D, true)
	key(KEY_S, true)
	game._process(0.05)
	check(not audio.movement.playing, "FD-05: pressing into solid perimeter without moving is silent")
	for code in [KEY_D, KEY_S]:
		key(code, false)
	for attempt in 10:
		game.reset_game()
		game.player = Vector2(6, 10)
		key(KEY_D, true)
		game._process(0.05)
		key(KEY_D, false)
		game.reset_game()
	check(audio.get_child_count() == 8 and not audio.movement.playing and not audio.outcome.playing,
		"FD-05: repeated movement/restarts do not accumulate voices or playback")
	for attempt in 2:
		game.reset_game()
		acquire(game)
		game.player = game.HOME
		game.interact()
		check(audio.outcome.playing and audio.outcome.stream == audio.effects.win and not audio.movement.playing,
			"FD-06: delivery plays victory cue, attempt %d" % (attempt + 1))
		audio.outcome.stop()
		for tick in 20:
			game.interact()
			game._process(0.1)
		check(not audio.outcome.playing, "FD-06: result input/frames do not replay victory cue")
	for reason in ["timeout", "lives"]:
		game.reset_game()
		acquire(game)
		if reason == "timeout":
			game._process(150.0)
		else:
			game.lives = 1
			game.player = Vector2(6, 10)
			game.catch_player()
		check(audio.outcome.playing and audio.outcome.stream == audio.effects.defeat
			and not audio.movement.playing, "FD-07: %s defeat plays defeat cue once" % reason)
		audio.outcome.stop()
		for tick in 20:
			game.catch_player()
			game.interact()
			game._process(0.1)
		check(not audio.outcome.playing, "FD-07: %s loss screen cannot replay cue" % reason)
		game.reset_game()
		check(not audio.result_played and not audio.outcome.playing, "FD-07: restart rearms result audio cleanly")

func test_deferred_scope(game) -> void:
	game.reset_game()
	acquire(game)
	game.player = game.SAFE
	for tick in 1200:
		game._process(0.05)
	check(game.bullets.is_empty() and game.shot_cooldowns.is_empty() and game.aim_timers.is_empty()
		and game.aim_targets.is_empty() and game.muzzle_flashes.is_empty(),
		"Scope: extended chase never initializes weapon state, aiming or projectiles")
	check(game.LASERS.size() == 4 and game.lives == 3,
		"Beta laser gates do not damage a player waiting in sanctuary")
	check(game.music == null and game.sound_players.is_empty() and game.sounds.is_empty()
		and game.get_child_count() == 1 and game.functional_audio.effects.size() == 7,
		"Scope: Beta audio stays in its own component without the prototype pool")
	var before: Array = game.cops.duplicate()
	for state in ["title", "won", "lost"]:
		game.state = state
		game.update_cops(1.0)
		game._process(1.0)
		check(game.cops == before, "Scope/state: police stop on %s screen" % state)
