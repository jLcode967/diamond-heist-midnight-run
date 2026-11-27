extends SceneTree
## Optional rendered inspection: godot --path . --script res://alpha_preview.gd
func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	root.size = Vector2i(1200, 840)
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	for stage in ["title", "start", "acquired", "won", "lost"]:
		game.reset_game()
		if stage == "title":
			game.state = "title"
		elif stage != "start":
			game.player = game.ALPHA_BANK
			game.interact()
		if stage == "won":
			game.player = game.HOME
			game.interact()
		elif stage == "lost":
			game._process(150.0)
		game.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var error := root.get_texture().get_image().save_png("res://verification/alpha-%s.png" % stage)
		if error != OK:
			push_error("Capture failed: " + stage)
			quit(1)
			return
	game.free()
	quit()
