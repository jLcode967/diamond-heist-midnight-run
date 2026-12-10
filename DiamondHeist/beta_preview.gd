extends SceneTree
## Scripted visual fixtures. Use a new output directory to keep prior evidence.

var output := "user://beta-preview"
var failed := false

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		output = args[0]
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output)) != OK:
		push_error("Cannot create capture directory: " + output)
		quit(1)
		return
	if "--keep-window-size" not in args:
		root.size = Vector2i(1200, 840)
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var audio: Node = game.functional_audio
	audio.effects_enabled = false
	audio.apply_preferences()
	if "--pause-only" in args:
		game.reset_game()
		game.player = game.SPAWNS[0]
		game.set_pause(true)
		await frame(game, "pause-before-pickup")
		game.set_pause(false)
		game.player = game.ALPHA_BANK
		game.interact()
		game.player = Vector2(18, 6)
		game._process(0.05)
		game.set_pause(true)
		await frame(game, "pause-during-extraction")
		game.pause_confirmation = "restart"
		await frame(game, "pause-confirm-restart")
		game.pause_confirmation = "title"
		await frame(game, "pause-confirm-title")
		game.queue_free()
		await process_frame
		print("PAUSE GRAPHICAL RESULT: %s at %s" % ["FAILED" if failed else "OK", root.size])
		quit(1 if failed else 0)
		return
	await frame(game, "title")
	game.reset_game()
	game.player = game.SPAWNS[0]
	await frame(game, "playing-inactive")
	game.player = game.ALPHA_BANK
	game.interact()
	game.player = Vector2(18, 6)
	for tick in 72:
		game._process(1.0 / 60.0)
	await frame(game, "pursuit-mixed-phases")
	game.player = Vector2(6, 6)
	game.alarm_time = 3.0
	game._process(0.05)
	await frame(game, "bank-respawn")
	game.player = game.SAFE
	game._process(0.05)
	await frame(game, "checkpoint")
	game.immunity = 0.0
	game.player = Vector2(6, 6)
	game.alarm_time = 3.0
	game._process(0.05)
	await frame(game, "sanctuary-respawn")
	game.player = game.HOME
	game.interact()
	await frame(game, "won")
	game.reset_game()
	game.player = game.ALPHA_BANK
	game.interact()
	game.player = Vector2(6, 6)
	game.alarm_time = 3.0
	game.lives = 1
	game._process(0.05)
	await frame(game, "lost-laser")
	game.reset_game()
	game.player = game.ALPHA_BANK
	game.interact()
	game._process(150.0)
	await frame(game, "lost-timeout")
	game.queue_free()
	await process_frame
	print("BETA GRAPHICAL RESULT: %s; nine scripted captures" % ("FAILED" if failed else "OK"))
	quit(1 if failed else 0)

func frame(game: Node, name: String) -> void:
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var file := output.path_join(name + ".png")
	if root.get_texture().get_image().save_png(file) != OK:
		failed = true
		push_error("Could not write " + file)
