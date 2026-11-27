extends SceneTree

var failures := 0

func check(ok: bool, description: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + description)
	if not ok:
		failures += 1

func _initialize() -> void:
	call_deferred("run")

func key(game, code: Key, pressed: bool = true) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	if pressed:
		game._unhandled_key_input(event)

func walk_route(game, destination: Vector2) -> bool:
	# Test-only BFS on clear cell centers. Production spawning needs no pathfinder.
	var first := Vector2i(game.player.floor())
	var last := Vector2i(destination.floor())
	var pending: Array[Vector2i] = [first]
	var parent := {first: first}
	var index := 0
	while index < pending.size() and not parent.has(last):
		var cell := pending[index]
		index += 1
		for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + offset
			if not parent.has(next) and not game.blocked(Vector2(next) + Vector2(0.5, 0.5)):
				parent[next] = cell
				pending.append(next)
	if not parent.has(last):
		return false
	var path: Array[Vector2] = [destination]
	var cursor := last
	while cursor != first:
		path.push_front(Vector2(cursor) + Vector2(0.5, 0.5))
		cursor = parent[cursor]
	path.push_front(Vector2(first) + Vector2(0.5, 0.5))
	for target in path:
		for tick in 300:
			var motion: Vector2 = game.player.direction_to(target) * minf(2.8 / 60.0, game.player.distance_to(target))
			game.player = game.move_actor(game.player, motion)
			if game.blocked(game.player):
				return false
			if game.player.distance_to(target) < 0.001:
				break
		if game.player.distance_to(target) >= 0.001:
			return false
	return true

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	check(game.state == "title", "Main scene opens the Alpha Title screen")
	test_screen_inputs(game)
	check(game.ALPHA_BANK == Vector2(1.7, 1.7)
		and game.BANK_ZONE.get_center().is_equal_approx(game.ALPHA_BANK)
		and not game.blocked(game.ALPHA_BANK), "Northern bank ground marker and interaction share a clear center")
	check(game.extraction_status() == "Inactive", "Extraction displays Inactive before acquisition")
	for session in 10:
		var fresh = load("res://main.tscn").instantiate()
		root.add_child(fresh)
		fresh.set_process(false)
		check(fresh.state == "title", "Fresh session opens Title")
		key(fresh, KEY_ENTER)
		check(fresh.SPAWNS.has(fresh.player) and not fresh.blocked(fresh.player)
			and not fresh.diamond and fresh.remaining == 150.0 and fresh.lives == 3,
			"Fresh session %d initializes at a valid random street position" % (session + 1))
		fresh.free()
	var fixed_buildings: Array = game.buildings.duplicate()
	for spawn in game.SPAWNS:
		check(not game.blocked(spawn) and spawn.distance_to(game.ALPHA_BANK) > 4.0 and spawn.distance_to(game.HOME) > 4.0,
			"Spawn %s is clear, bounded and separated from both zones" % spawn)
		var room := true
		for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			room = room and not game.blocked(spawn + direction * 0.4)
		check(room, "Spawn %s has initial movement clearance" % spawn)
		game.player = spawn
		check(walk_route(game, game.ALPHA_BANK), "Swept movement reaches bank from %s" % spawn)
		check(walk_route(game, game.HOME), "Swept movement reaches hideout after bank from spawn %s" % spawn)
	var selected := {}
	for attempt in 20:
		game.diamond = true
		game.extraction_active = true
		game.remaining = 0.0
		game.state = "won" if attempt % 2 == 0 else "lost"
		key(game, KEY_ENTER if attempt % 2 == 0 else KEY_R)
		selected[game.player] = true
		check(game.SPAWNS.has(game.player) and not game.blocked(game.player)
			and game.state == "playing" and not game.diamond and not game.extraction_active
			and game.remaining == 150.0 and game.lives == 3 and game.buildings == fixed_buildings
			and game.extraction_status() == "Inactive"
			and not game.interaction_prompt().contains("deliver"), "Restart %d resets session at valid spawn %s" % [attempt + 1, game.player])
	check(selected.size() > 1, "Repeated random restarts select multiple positions (%d)" % selected.size())
	game.player = game.HOME
	key(game, KEY_E)
	check(game.state == "playing" and not game.diamond, "Cannot deliver without diamond")
	game.player = Vector2(10, 1.7)
	key(game, KEY_E)
	check(not game.diamond and not game.extraction_active, "Old eastern bank location no longer permits pickup")
	game.player = game.ALPHA_BANK
	game._process(1.0)
	check(not game.diamond and game.remaining == 150.0, "Proximity alone does not collect or start timer")
	key(game, KEY_E)
	check(game.diamond and game.extraction_active and game.remaining == 150.0, "E collects and activates extraction immediately")
	check(game.extraction_status() == "Active", "Extraction displays Active during countdown")
	game._process(1.0)
	key(game, KEY_E)
	check(game.remaining == 149.0, "Real elapsed second counts down; repeated E does not reset timer")
	game.player = game.HOME
	game._process(0.01)
	check(game.state == "playing", "Hideout proximity alone does not win")
	key(game, KEY_E)
	var stopped: float = game.remaining
	game._process(5.0)
	check(game.state == "won" and not game.extraction_active and game.remaining == stopped, "E delivers, wins and freezes timer")
	check(game.extraction_status() == "Complete" and stopped > 0.0 and stopped < 150.0,
		"Complete status preserves earned remaining time rather than resetting")
	game.reset_game()
	game.player = game.ALPHA_BANK
	key(game, KEY_E)
	game._process(150.0)
	check(game.state == "lost" and game.remaining == 0.0 and not game.extraction_active, "Timeout loses and stops extraction")
	check(game.extraction_status() == "Failed", "Extraction displays Failed after expiry")
	game.player = game.HOME
	key(game, KEY_E)
	check(game.state == "lost", "Cannot deliver after timeout")
	game.reset_game()
	game.player = Vector2(6, 10)
	key(game, KEY_D)
	key(game, KEY_S)
	game._process(0.05)
	check(game.player.is_equal_approx(Vector2(6.14, 10)), "WASD walking uses original isometric movement")
	key(game, KEY_SHIFT)
	game._process(0.05)
	check(game.player.is_equal_approx(Vector2(6.325, 10)), "Held Shift increases movement speed")
	for code in [KEY_D, KEY_S, KEY_SHIFT]:
		key(game, code, false)
	key(game, KEY_RIGHT)
	key(game, KEY_DOWN)
	game._process(0.05)
	check(game.player.is_equal_approx(Vector2(6.465, 10)), "Arrow keys provide alternative movement")
	key(game, KEY_RIGHT, false)
	key(game, KEY_DOWN, false)
	var collisions := true
	for block in game.buildings:
		for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var start: Vector2 = block.get_center() - direction * 1.63
			var result: Vector2 = game.move_actor(start, direction * 10.0)
			collisions = collisions and not game.blocked(result) and result.distance_to(start) < 0.51
	check(collisions, "All building faces block large movement sweeps")
	var bounded := true
	for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var result: Vector2 = game.move_actor(Vector2(6, 6), direction * 100.0)
		bounded = bounded and not game.blocked(result)
	check(bounded, "Large movement stays within playable boundary")
	for code in [KEY_P, KEY_ESCAPE, KEY_M, KEY_N, KEY_V]:
		key(game, code)
	game.player = game.SAFE
	game._process(1.0)
	# FD deliberately enables police/checkpoint and three audio types. Preserve
	# the Alpha input negatives and explicitly check the still-deferred systems.
	check(game.state == "playing" and game.lives == 3 and game.checkpoint
		and game.cops.size() == 3 and game.bullets.is_empty() and game.sound_players.is_empty()
		and game.music == null and game.functional_audio.effects.size() == 3,
		"FD enables only police/checkpoint/audio; pause, toggles, music and weapons stay deferred")
	game.functional_audio.reset_session()
	game.queue_free()
	await process_frame
	await process_frame
	print("ALPHA RESULT: %d failures" % failures)
	quit(0 if failures == 0 else 1)

func test_screen_inputs(game) -> void:
	# Exercise Godot's viewport dispatch, including mouse versus key callbacks.
	for screen in ["title", "won", "lost"]:
		for code in [KEY_ENTER, KEY_SPACE, KEY_R, MOUSE_BUTTON_LEFT]:
			game.state = screen
			game.diamond = true
			game.extraction_active = true
			game.remaining = 12.0
			game.elapsed = 99.0
			game.message = "old session"
			game.player = game.HOME
			game._process(1.0)
			check(game.remaining == 12.0 and game.player == game.HOME, "%s freezes gameplay before start/restart" % screen)
			# Releases, key repeat, right mouse and E must not start a session.
			var ignored_key := InputEventKey.new()
			ignored_key.keycode = KEY_ENTER
			root.push_input(ignored_key, true)
			ignored_key.pressed = true
			ignored_key.echo = true
			root.push_input(ignored_key, true)
			ignored_key = InputEventKey.new()
			ignored_key.keycode = KEY_E
			ignored_key.pressed = true
			root.push_input(ignored_key, true)
			var mouse := InputEventMouseButton.new()
			mouse.button_index = MOUSE_BUTTON_LEFT
			root.push_input(mouse, true)
			mouse.button_index = MOUSE_BUTTON_RIGHT
			mouse.pressed = true
			root.push_input(mouse, true)
			check(game.state == screen and game.remaining == 12.0, "%s ignores releases, echo, E and right click" % screen)
			if code == MOUSE_BUTTON_LEFT:
				mouse.button_index = MOUSE_BUTTON_LEFT
				mouse.position = Vector2(10, 10)
				root.push_input(mouse, true)
			else:
				var event := InputEventKey.new()
				event.keycode = code
				event.pressed = true
				root.push_input(event, true)
			check(game.state == "playing" and game.SPAWNS.has(game.player)
				and not game.blocked(game.player) and not game.diamond
				and not game.extraction_active and game.remaining == 150.0
				and game.elapsed == 0.0 and game.lives == 3 and game.message != "old session",
				"%s input %s starts a fully reset randomized session" % [screen, code])
	# Enter, Space and clicks during gameplay must preserve the current run.
	game.remaining = 42.0
	for code in [KEY_ENTER, KEY_SPACE]:
		key(game, code)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click, true)
	check(game.remaining == 42.0, "Enter, Space and left click do not restart active gameplay")
	key(game, KEY_R)
	check(game.remaining == 150.0 and game.state == "playing", "R still restarts during gameplay")
