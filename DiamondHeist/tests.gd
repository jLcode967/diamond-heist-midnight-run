extends SceneTree

var failures := 0

func check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: " + description)
	else:
		push_error("FAIL: " + description)
		failures += 1

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = load("res://full_game.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.reset_game()
	check(game.sounds.size() == 7 and game.sounds.has("gunshot"), "Seven sounds generated including police gunfire")
	for key in game.sounds:
		check(game.sounds[key].data.size() > 100, "Valid PCM sound: " + key)
	for endpoints in [[game.START, game.BANK], [game.BANK, game.SAFE], [game.SAFE, game.HOME]]:
		var path = game.nav.get_id_path(Vector2i(endpoints[0]), Vector2i(endpoints[1]))
		check(path.size() > 0, "Navigable route: " + str(endpoints))
		for cell in path:
			check(not game.blocked(Vector2(cell) + Vector2(0.5, 0.5)), "Route cell clear: " + str(cell))
	game.player = game.HOME
	game.interact()
	check(game.state == "playing", "Cannot win without the diamond")
	game.player = game.BANK
	game.interact()
	check(game.diamond, "Bank interaction steals diamond")
	game.player = game.SAFE
	game.catch_player()
	check(game.lives == 3, "Sanctuary prevents all contact damage")
	game.cops[0] = game.SAFE + Vector2(2.2, 0)
	for i in 180:
		game.update_cops(1.0 / 60.0)
	check(game.lives == 3, "Police cannot hurt player while waiting in sanctuary")
	for cop in game.cops:
		check(cop.distance_to(game.SAFE) >= 2.14, "Police remain outside sanctuary")
	game.checkpoint = true
	game.player = Vector2(16, 10)
	game.catch_player()
	check(game.lives == 2 and game.player == game.SAFE and game.diamond, "Caught thief returns to safe checkpoint with diamond")
	game.catch_player()
	check(game.lives == 2, "Respawn protection prevents repeated damage")
	game.player = game.HOME
	game.interact()
	check(game.state == "won", "Delivering diamond to hideout wins")
	game.reset_game()
	game.player = game.START
	for i in 3:
		game.immunity = 0
		game.catch_player()
	check(game.state == "lost", "Three captures end the game")
	game.reset_game()
	game.diamond = true
	game.remaining = 0.01
	game._process(0.05)
	check(game.state == "lost", "Escape timer expiration ends the game")
	game.reset_game()
	check(game.lives == 3 and not game.diamond and not game.checkpoint, "Restart resets objectives and health")
	test_combat(game)
	test_soundtrack(game)
	test_officer_spawns_and_routes(game)
	test_each_officer_combat(game)
	test_perimeter_and_buildings(game)
	test_keyboard_perimeter(game)
	test_state_flows(game)
	print("RESULT: " + str(failures) + " failures")
	game.free()
	quit(1 if failures else 0)

func test_soundtrack(game) -> void:
	var music = game.music
	music.set_process(false)
	check(game.music_muted and music.muted, "Background music is off by default")
	game.music_muted = false
	game.apply_audio_settings()
	check(music.theme.playing and music.pursuit.playing, "Both soundtrack stems start automatically")
	check(is_equal_approx(music.theme.stream.get_length(), 16.0), "Main soundtrack has a full 16-second musical loop")
	check(music.theme.stream.data.size() == music.pursuit.stream.data.size(), "Music stems have matching lengths for synchronized mixing")
	check(music.theme.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and music.pursuit.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "Both music stems repeat continuously")
	game.reset_game()
	game.diamond = true
	game.player = Vector2(6, 10)
	music._process(3.0)
	check(music.pursuit.volume_db == -20.0, "Chase brings in drums and extra synths")
	game.alarm_time = 45.0
	music._process(3.0)
	check(music.pursuit.volume_db == -15.0, "High alert intensifies soundtrack")
	game.player = game.SAFE
	music._process(3.0)
	check(music.pursuit.volume_db == -60.0, "Sanctuary fades pursuit music out")
	game.state = "paused"
	music._process(0.1)
	check(music.theme.stream_paused and music.pursuit.stream_paused, "Pause suspends both stems together")
	game.state = "playing"
	music._process(0.1)
	check(not music.theme.stream_paused and not music.pursuit.stream_paused, "Resume restarts synchronized playback")
	game.music_muted = true
	game.apply_audio_settings()
	check(music.muted and music.theme.volume_db == -80 and game.sound_players[0].volume_db == -12, "Music can be muted while effects stay audible")
	game.music_muted = false
	game.effects_muted = true
	game.apply_audio_settings()
	check(not music.muted and game.sound_players[0].volume_db == -80, "Effects can be muted while music stays on")
	game.muted = true
	game.apply_audio_settings()
	check(music.muted and game.sound_players[0].volume_db == -80, "Master mute silences music and effects")
	game.muted = false
	game.effects_muted = false
	game.apply_audio_settings()
	game.reset_game()

func test_combat(game) -> void:
	game.reset_game()
	game.diamond = true
	game.player = Vector2(6, 10)
	game.cops[0] = Vector2(6, 7)
	game.shot_cooldowns[0] = 0
	game.update_cop_gun(0, 0.01)
	check(game.aim_timers[0] > 0 and game.bullets.is_empty(), "Cops visibly aim before firing")
	game.update_cop_gun(0, 0.6)
	check(game.bullets.size() == 1, "Armed cop fires after warning")
	game.update_bullets(0.4)
	check(game.lives == 2, "Police bullet removes exactly one life")
	check(game.bullets.is_empty() and game.immunity > 0, "Hit clears bullets and gives respawn protection")
	game.reset_game()
	game.diamond = true
	game.player = Vector2(6, 10)
	game.cops[0] = Vector2(6, 7)
	game.shot_cooldowns[0] = 0
	game.update_cop_gun(0, 0.01)
	game.player = Vector2(5.3, 10)
	game.update_cop_gun(0, 0.6)
	game.update_bullets(0.4)
	check(game.lives == 3, "Moving sideways dodges locked gun aim")
	game.bullets.clear()
	game.player = Vector2(4, 4)
	game.bullets.append({"pos": Vector2(2, 4), "velocity": Vector2(9, 0), "life": 2.0})
	game.update_bullets(0.4)
	check(game.lives == 3 and game.bullets.is_empty(), "Buildings stop bullets before they reach thief")
	game.player = game.SAFE
	game.bullets.append({"pos": Vector2(8.9, 11), "velocity": Vector2(9, 0), "life": 2.0})
	game.update_bullets(0.4)
	check(game.lives == 3 and game.bullets.is_empty(), "Sanctuary barrier destroys incoming bullets")
	game.shot_cooldowns[0] = 0
	game.update_cop_gun(0, 0.1)
	check(game.aim_timers[0] == 0 and game.bullets.is_empty(), "Cops do not aim or fire into sanctuary")
	check(not game.clear_shot(Vector2(8, 11), Vector2(14, 11)), "Shooting through sanctuary is forbidden")
	game.player = Vector2(6, 4)
	game.alarm_time = 2.2
	game.update_lasers()
	check(game.lives == 3, "Laser warning phase is harmless")
	game.alarm_time = 3.0
	game.update_lasers()
	check(game.lives == 2, "Active laser costs exactly one life")
	game.reset_game()
	game.player = Vector2(6, 4)
	game.alarm_time = 3.0
	game.update_lasers()
	check(game.lives == 3, "Security lasers stay harmless before heist")
	game.diamond = true
	game.player = Vector2(6, 10)
	game.cops[0] = Vector2(6, 7)
	var before: Vector2 = game.cops[0]
	game.update_cops(0.05)
	check(game.cops[0].distance_to(before) > 0.12, "Cops chase faster than the original version")
	var normal_distance: float = game.cops[0].distance_to(before)
	game.cops[0] = before
	game.alarm_time = 45.0
	game.update_cops(0.05)
	check(game.cops[0].distance_to(before) > normal_distance, "High alert increases police chase speed")
	game.aim_timers[0] = 0.01
	game.aim_targets[0] = game.player
	game.update_cop_gun(0, 0.02)
	check(game.shot_cooldowns[0] < 2.0, "High alert increases firing frequency")
	game.bullets.clear()
	game.bullets.append({"pos": Vector2(6, 7), "velocity": Vector2(0, 9), "life": 2.0})
	game.state = "paused"
	game._process(0.05)
	check(game.bullets[0].pos == Vector2(6, 7), "Pause freezes bullets")
	game.reset_game()
	check(game.bullets.is_empty() and game.alarm_time == 0, "Restart clears combat and alert escalation")

func test_officer_spawns_and_routes(game) -> void:
	for restart in 3:
		game.reset_game()
		check(game.cops.size() == 3, "Restart %d: exactly three officers" % restart)
		check(game.shot_cooldowns == [1.0, 1.5, 2.0] and game.aim_timers == [0.0, 0.0, 0.0]
			and game.muzzle_flashes == [0.0, 0.0, 0.0] and game.aim_targets == game.cops,
			"Restart %d: combat arrays match the three officers" % restart)
		var seen: Array[Vector2] = []
		for i in game.cops.size():
			var spawn: Vector2 = game.cops[i]
			var cell := Vector2i(spawn.floor())
			check(not game.blocked(spawn) and not game.in_safe_zone(spawn)
				and not seen.has(spawn) and game.nav.region.has_point(cell)
				and not game.nav.is_point_solid(cell), "Officer %d: distinct, clear, navigable spawn" % (i + 1))
			seen.append(spawn)
	for i in 3:
		for target in [game.BANK, Vector2(18, 6), game.HOME]:
			game.reset_game()
			game.diamond = true
			game.immunity = 100.0
			game.player = target
			var clear := true
			for tick in 1200:
				game.update_cops(0.05)
				clear = clear and not game.blocked(game.cops[i])
				if game.cops[i].distance_to(target) < 0.7:
					break
			check(clear and game.cops[i].distance_to(target) < 0.7,
				"Officer %d: collision-safe pursuit from actual spawn to %s" % [i + 1, target])
	# Invalid endpoints must not reach AStarGrid2D or trigger direct fallback motion.
	for target in [Vector2(-1, 2), Vector2(22, 2), Vector2(4, 4)]:
		game.reset_game()
		game.player = target
		var before: Array = game.cops.duplicate()
		game.update_cops(0.05)
		check(game.cops == before, "Invalid target %s: officers hold position" % target)
	for source in [Vector2(-1, 2), Vector2(22, 2), Vector2(4, 4)]:
		game.reset_game()
		game.cops[0] = source
		game.update_cops(0.05)
		check(game.cops[0] == source, "Invalid source %s: officer holds position" % source)
	game.reset_game()
	game.player = Vector2(18, 2)
	# A full solid column separates otherwise valid start/target cells.
	for y in 22:
		game.nav.set_point_solid(Vector2i(19, y), true)
	var stranded: Vector2 = game.cops[0]
	game.update_cops(0.05)
	check(game.cops[0] == stranded, "Disconnected route: officer waits instead of moving directly")
	game.build_city()
	game.update_cops(0.05)
	check(game.cops[0] != stranded, "Officer retries and moves once route is restored")
	game.reset_game()

func test_each_officer_combat(game) -> void:
	for i in 3:
		for alert in [44.99, 45.0]:
			game.reset_game()
			game.diamond = true
			game.player = Vector2(6, 10)
			game.cops[i] = Vector2(6, 7)
			game.alarm_time = alert
			var before: Vector2 = game.cops[i]
			game.update_cops(0.05)
			var expected_speed := 2.65 + i * 0.12 + (0.3 if alert >= 45.0 else 0.0)
			check(is_equal_approx(game.cops[i].distance_to(before), expected_speed * 0.05),
				"Officer %d: exact movement speed at alarm %.2f" % [i + 1, alert])
			game.cops[i] = before
			game.shot_cooldowns[i] = 0.0
			game.update_cop_gun(i, 0.01)
			check(is_equal_approx(game.aim_timers[i], 0.55) and game.aim_targets[i] == game.player,
				"Officer %d: locks target with 0.55-second telegraph" % (i + 1))
			game.update_cop_gun(i, 0.54)
			check(game.bullets.is_empty(), "Officer %d: no early shot" % (i + 1))
			game.player = Vector2(5.3, 10)
			game.update_cop_gun(i, 0.011)
			check(game.bullets.size() == 1 and game.muzzle_flashes[i] > 0
				and is_equal_approx(game.shot_cooldowns[i], 1.45 if alert >= 45.0 else 2.0),
				"Officer %d: fires with correct cooldown at alarm %.2f" % [i + 1, alert])
			game.update_bullets(0.4)
			check(game.lives == 3, "Officer %d: locked aim can be dodged" % (i + 1))
		game.reset_game()
		game.diamond = true
		game.player = Vector2(6, 10)
		game.cops[i] = Vector2(6, 7)
		game.shot_cooldowns[i] = 0.0
		game.update_cop_gun(i, 0.01)
		game.update_cop_gun(i, 0.56)
		game.update_bullets(0.4)
		check(game.lives == 2 and game.bullets.is_empty() and game.immunity == 3.0,
			"Officer %d: bullet costs one life and grants protection" % (i + 1))
		game.reset_game()
		game.diamond = true
		game.player = Vector2(6, 4)
		game.cops[i] = Vector2(2, 4)
		game.shot_cooldowns[i] = 0.0
		game.update_cop_gun(i, 0.01)
		check(game.aim_timers[i] == 0 and game.bullets.is_empty(),
			"Officer %d: building blocks target acquisition" % (i + 1))
		# A shot already aimed through a building is cancelled on discharge, too.
		game.aim_targets[i] = game.player
		game.aim_timers[i] = 0.01
		game.update_cop_gun(i, 0.02)
		check(game.bullets.is_empty(), "Officer %d: building blocks discharge" % (i + 1))
		game.player = game.SAFE
		game.cops[i] = Vector2(8, 11)
		game.shot_cooldowns[i] = 0.0
		game.aim_timers[i] = 0.1
		game.update_cop_gun(i, 0.2)
		check(game.aim_timers[i] == 0 and game.bullets.is_empty(),
			"Officer %d: sanctuary cancels aiming and gunfire" % (i + 1))
	game.reset_game()

func test_perimeter_and_buildings(game) -> void:
	var starts := [Vector2(0.41, 11), Vector2(21.59, 11), Vector2(11, 0.41), Vector2(11, 21.59),
		Vector2(0.41, 0.41), Vector2(21.59, 0.41), Vector2(0.41, 21.59), Vector2(21.59, 21.59)]
	var directions := [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN,
		Vector2(-1, -1).normalized(), Vector2(1, -1).normalized(),
		Vector2(-1, 1).normalized(), Vector2(1, 1).normalized()]
	for start in starts:
		var contained := true
		for speed in [2.8, 3.7]:
			for delta in [1.0 / 60.0, 0.05]:
				for direction in directions:
					var pos: Vector2 = start
					for tick in 120:
						pos = game.move_actor(pos, direction * speed * delta)
						contained = contained and inside_perimeter(pos) and not game.blocked(pos)
		for direction in directions:
			var pos: Vector2 = game.move_actor(start, direction * 100.0)
			contained = contained and inside_perimeter(pos) and not game.blocked(pos)
		check(contained, "Perimeter %s: walk, sprint, diagonals, repetition and large motion stay clear" % start)
	for corner in [Vector2(0.4, 0.4), Vector2(21.6, 0.4), Vector2(0.4, 21.6), Vector2(21.6, 21.6)]:
		var outward: Vector2 = (corner - Vector2(11, 11)).normalized()
		check(game.move_actor(corner, outward * 100.0).is_equal_approx(corner),
			"Exact perimeter corner %s holds against outward motion" % corner)
	check(game.move_actor(Vector2(0.4, 10), Vector2(-10, 1)).is_equal_approx(Vector2(0.4, 11)),
		"Player can slide along perimeter while pressing outward")
	for block in game.buildings:
		var clear := true
		for direction in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
			var start: Vector2 = block.get_center() - direction * (0.9 + 0.23 + 0.5)
			var hit: Vector2 = game.move_actor(start, direction * 10.0)
			var tangent := Vector2(-direction.y, direction.x)
			var slide: Vector2 = game.move_actor(hit, direction + tangent * 0.2)
			var away: Vector2 = game.move_actor(hit, -direction * 0.25)
			clear = clear and not game.blocked(hit) and not game.blocked(slide) and not game.blocked(away)
			clear = clear and absf((hit - start).dot(direction) - 0.499) < 0.002
			clear = clear and absf((slide - hit).dot(tangent) - 0.2) < 0.002
			clear = clear and absf((away - hit).dot(direction) + 0.25) < 0.002
		check(clear, "Building %s: four swept faces, diagonal sliding and moving away" % block.position)
	# Resolve near a corner without entering either expanded face.
	var corner_hit: Vector2 = game.move_actor(Vector2(2.5, 2.5), Vector2(0.5, 0.5))
	check(not game.blocked(corner_hit) and corner_hit.y < 2.77, "Building corner blocks diagonal entry")
	var corridor := Vector2(0.4, 0.4)
	var loop_clear := true
	for target in [Vector2(21.6, 0.4), Vector2(21.6, 21.6), Vector2(0.4, 21.6), Vector2(0.4, 0.4)]:
		for tick in 500:
			var motion: Vector2 = corridor.direction_to(target) * minf(3.7 / 60.0, corridor.distance_to(target))
			corridor = game.move_actor(corridor, motion)
			loop_clear = loop_clear and inside_perimeter(corridor) and not game.blocked(corridor)
			if corridor.distance_to(target) < 0.001:
				break
		loop_clear = loop_clear and corridor.distance_to(target) < 0.001
	check(loop_clear, "Complete perimeter circuit at sprint speed stays clear and reaches all four corners")

func inside_perimeter(pos: Vector2) -> bool:
	# Compare in Vector2's coordinate precision, including its exact boundary.
	var lower := Vector2(0.4, 0.4)
	var upper := Vector2(21.6, 21.6)
	return pos.x >= lower.x and pos.x <= upper.x and pos.y >= lower.y and pos.y <= upper.y

func send_key(game, key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	game._unhandled_key_input(event)

func hold_physical_key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func test_keyboard_perimeter(game) -> void:
	game.reset_game()
	game.muted = true
	game.apply_audio_settings()
	game.player = Vector2(6, 10)
	hold_physical_key(KEY_D, true)
	hold_physical_key(KEY_S, true)
	game._process(0.05)
	check(game.player.is_equal_approx(Vector2(6.14, 10)), "Physical movement input uses walking speed")
	hold_physical_key(KEY_SHIFT, true)
	game._process(0.05)
	check(game.player.is_equal_approx(Vector2(6.325, 10)), "Physical Shift input uses sprint speed")
	hold_physical_key(KEY_D, false)
	hold_physical_key(KEY_S, false)
	game.player = Vector2(0.4, 0.4)
	var legs := [
		[KEY_D, KEY_S, Vector2(21.6, 0.4)],
		[KEY_A, KEY_S, Vector2(21.6, 21.6)],
		[KEY_A, KEY_W, Vector2(0.4, 21.6)],
		[KEY_D, KEY_W, Vector2(0.4, 0.4)]
	]
	for leg in legs:
		hold_physical_key(leg[0], true)
		hold_physical_key(leg[1], true)
		var clear := true
		for tick in 400:
			game._process(1.0 / 60.0)
			clear = clear and inside_perimeter(game.player) and not game.blocked(game.player)
		hold_physical_key(leg[0], false)
		hold_physical_key(leg[1], false)
		check(clear and game.player.is_equal_approx(leg[2]),
			"Physical Shift + movement: perimeter leg reaches %s without crossing wall" % leg[2])
	hold_physical_key(KEY_SHIFT, false)
	game.muted = false
	game.apply_audio_settings()
	game.reset_game()

func test_state_flows(game) -> void:
	game.reset_game()
	game.state = "title"
	game._process(0.05)
	check(game.elapsed == 0.0, "Title freezes simulation")
	send_key(game, KEY_SPACE)
	check(game.state == "playing", "Space starts the run from title")
	game.player = game.BANK
	send_key(game, KEY_E)
	check(game.diamond, "E steals diamond at bank")
	game.player = game.SAFE
	game._process(0.05)
	check(game.checkpoint and game.remaining < 150.0, "Entering sanctuary saves checkpoint while timer runs")
	send_key(game, KEY_P)
	var positions: Array = game.cops.duplicate()
	var time_left: float = game.remaining
	var alarm: float = game.alarm_time
	game._process(0.05)
	send_key(game, KEY_E)
	check(game.state == "paused" and game.cops == positions and game.remaining == time_left
		and game.alarm_time == alarm, "Pause freezes police, countdown, alarm and interaction")
	send_key(game, KEY_ESCAPE)
	check(game.state == "playing", "Escape resumes")
	game.player = game.HOME
	send_key(game, KEY_E)
	check(game.state == "won", "E delivers diamond at hideout")
	game._process(0.05)
	check(game.remaining == time_left, "Won state freezes countdown")
	send_key(game, KEY_ENTER)
	check(game.state == "playing" and game.lives == 3 and not game.diamond, "Enter replays after victory")
	game.diamond = true
	game.remaining = 0.01
	game._process(0.05)
	check(game.state == "lost", "Timeout enters lost state")
	send_key(game, KEY_SPACE)
	check(game.state == "playing", "Space replays after loss")
	game.lives = 1
	game.catch_player()
	check(game.state == "lost" and game.lives == 0, "Final contact hit enters lost state")
	send_key(game, KEY_R)
	check(game.state == "playing" and game.lives == 3 and game.remaining == 150.0,
		"R resets the run after fatal damage")
	check(game.sound_players.size() == 8 and game.sounds.size() == 7, "Eight SFX players serve seven effects")
	send_key(game, KEY_N)
	check(game.music_muted and game.music.muted, "N toggles music")
	send_key(game, KEY_V)
	check(game.effects_muted and game.sound_players[0].volume_db == -80.0, "V toggles effects")
	send_key(game, KEY_M)
	check(game.muted and game.music.muted, "M applies master mute")
	send_key(game, KEY_R)
	check(game.muted and game.effects_muted and game.music_muted, "Restart preserves audio preferences")
	send_key(game, KEY_M)
	check(not game.muted and game.music.muted and game.sound_players[0].volume_db == -80.0,
		"Master unmute respects separate music and effects toggles")
