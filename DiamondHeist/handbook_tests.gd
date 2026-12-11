extends SceneTree

var failures := 0
var assertions := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	assertions += 1
	print(("PASS: " if condition else "FAIL: ") + description)
	if not condition:
		failures += 1

func click(point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = point
	root.push_input(event, true)

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)

func run() -> void:
	root.size = Vector2i(1200, 840)
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var args := OS.get_cmdline_user_args()
	if "--exit-button" in args:
		click(game.TITLE_EXIT.get_center())
		check(game.state == "title" and game.initial_spawn == Vector2.ZERO
			and game.elapsed == 0.0 and game.cops.is_empty(), "Exit leaves the game session unstarted")
		if failures > 0:
			quit(1)
			return
		# A working exit quits this process before the timer fires.
		await create_timer(0.4).timeout
		printerr("FAIL: Exit did not close the application")
		quit(9)
		return
	check(game.state == "title", "Starts on the Title screen")
	var audio: Node = game.functional_audio
	check(not audio.music_enabled and audio.effects_enabled and not audio.master_muted
		and game.title_audio_notice_remaining == 0.0, "Fresh Title preserves audio defaults and has no notice")
	key(KEY_N)
	check(game.title_audio_notice == "Music: ON" and game.title_audio_notice_remaining == 2.0,
		"Music toggle shows the enabled preference immediately")
	game._process(1.8)
	check(is_equal_approx(game.title_audio_notice_remaining, 0.2), "Notice counts down into its fade")
	key(KEY_M)
	check(game.title_audio_notice == "Audio: OFF" and game.title_audio_notice_remaining == 2.0
		and audio.music_enabled and audio.effects_enabled, "Master mute replaces the notice and retains preferences")
	key(KEY_V)
	check(game.title_audio_notice == "Sound Effects: OFF" and not audio.effects_enabled,
		"Effects notice reflects the preference even when master-muted")
	key(KEY_N)
	check(game.title_audio_notice == "Music: OFF" and not audio.music_enabled,
		"Music notice reflects the disabled preference while muted")
	key(KEY_V)
	key(KEY_M)
	check(game.title_audio_notice == "Audio: ON" and audio.effects_enabled and not audio.music_enabled,
		"Unmute reports Audio ON without overwriting either preference")
	game._process(2.0)
	check(game.title_audio_notice_remaining == 0.0, "Title notice expires after two seconds")
	var start: Rect2 = game.TITLE_START
	var handbook: Rect2 = game.TITLE_HANDBOOK
	var exit: Rect2 = game.TITLE_EXIT
	check(start.size == handbook.size and handbook.size == exit.size
		and handbook.position - start.position == Vector2(0, 72)
		and exit.position - handbook.position == Vector2(0, 72),
		"Title buttons use a single size, alignment, and vertical spacing")
	if args.size() == 1:
		game.queue_redraw()
		await RenderingServer.frame_post_draw
		var title_file := args[0].get_base_dir().path_join("cr2-title.png")
		check(root.get_texture().get_image().save_png(title_file) == OK, "Title render saved")
	for point in [Vector2(10, 10), Vector2(200, 210), Vector2(920, 420), Vector2(205, 473)]:
		click(point)
		check(game.state == "title" and game.initial_spawn == Vector2.ZERO,
			"Click outside Title buttons leaves the session unstarted")
	click(game.TITLE_HANDBOOK.get_center())
	check(game.state == "handbook" and game.initial_spawn == Vector2.ZERO
		and game.cops.is_empty(), "Handbook button opens Help without starting a game")
	for code in [KEY_R, KEY_ENTER, KEY_SPACE, KEY_E, KEY_M, KEY_N, KEY_V]:
		key(code)
	game._process(4.0)
	check(game.state == "handbook" and game.remaining == 150.0 and game.initial_spawn == Vector2.ZERO,
		"Start and restart keys do not begin a game from the Handbook")
	if args.size() == 1:
		game.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(args[0]) == OK, "Handbook render saved")
	click(game.HANDBOOK_BACK.get_center())
	check(game.state == "title", "Return to Title button returns to Title")
	key(KEY_F1)
	key(KEY_Q)
	check(game.state == "title" and game.initial_spawn == Vector2.ZERO,
		"F1 and Q leave the Title screen open without starting gameplay")
	click(game.TITLE_HANDBOOK.get_center())
	key(KEY_ESCAPE)
	check(game.state == "title", "Esc returns from Handbook to Title")
	click(game.TITLE_START.get_center())
	check(game.state == "playing", "Start Game still begins a run")
	key(KEY_F1)
	check(game.state == "playing", "Handbook access stays on the Title screen")
	key(KEY_ESCAPE)
	check(game.state == "paused", "Esc still opens the pause menu during a run")
	game.queue_free()
	await process_frame
	print("HANDBOOK RESULT: %d failures / %d assertions" % [failures, assertions])
	quit(0 if failures == 0 else 1)
