extends SceneTree
## Scripted FD captures. These setups are not human playthrough evidence.

var failed := false
var output_directory := "user://functional-preview"

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	root.size = Vector2i(1200, 840)
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		output_directory = args[0]
	var error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_directory))
	if error != OK:
		push_error("Cannot create capture directory: " + output_directory)
		quit(1)
		return
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	# This audit inspects images. Device playback/game feel remain manual checks.
	game.functional_audio.movement.volume_db = -80.0
	game.functional_audio.outcome.volume_db = -80.0
	await save_frame(game, "title")
	game.reset_game()
	game.player = game.SPAWNS[0]
	await save_frame(game, "playing")
	game.player = game.ALPHA_BANK
	game.interact()
	await save_frame(game, "acquired")
	game.player = Vector2(18, 6)
	for tick in 120:
		game._process(1.0 / 60.0)
	await save_frame(game, "pursuit")
	game.player = game.SAFE
	for tick in 360:
		game._process(1.0 / 60.0)
	await save_frame(game, "sanctuary")
	game.player = Vector2(6, 10)
	game.catch_player()
	await save_frame(game, "checkpoint-respawn")
	game.player = game.HOME
	game.interact()
	await save_frame(game, "won")
	game.reset_game()
	game.player = game.ALPHA_BANK
	game.interact()
	game._process(150.0)
	await save_frame(game, "lost-timeout")
	game.reset_game()
	game.player = game.ALPHA_BANK
	game.interact()
	game.player = Vector2(6, 10)
	game.lives = 1
	game.catch_player()
	await save_frame(game, "lost-lives")
	game.functional_audio.reset_session()
	game.queue_free()
	await process_frame
	await process_frame
	print("FD GRAPHICAL RESULT: %s; nine captures" % ("FAILED" if failed else "OK"))
	quit(1 if failed else 0)

func save_frame(game, stage: String) -> void:
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(output_directory.path_join(stage + ".png"))
	if result != OK:
		failed = true
		push_error("Failed to save FD capture: " + stage)
