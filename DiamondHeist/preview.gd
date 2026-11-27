extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	if "--depth-audit" in OS.get_cmdline_user_args():
		await capture_depth_audit()
		return
	if "--audit" in OS.get_cmdline_user_args():
		await capture_audit()
		return
	root.size = Vector2i(1200, 840)
	var game = load("res://full_game.tscn").instantiate()
	root.add_child(game)
	game.reset_game()
	game.player = Vector2(6, 10)
	game.diamond = true
	game.alarm_time = 3.0
	game.cops[0] = Vector2(6, 7)
	game.aim_targets[0] = game.player
	game.aim_timers[0] = 0.3
	game.bullets.append({"pos": Vector2(6, 8), "velocity": Vector2(0, 9), "life": 1.0})
	game.message = "Dodge police bullets and red security lasers. SHIFT to run; sanctuary blocks gunfire."
	game.set_process(false)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://preview.png")
	game.free()
	quit()

func capture_audit() -> void:
	root.size = Vector2i(1200, 840)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://verification"))
	var game = load("res://full_game.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.music.set_process(false)
	game.muted = true
	game.apply_audio_settings()
	game.reset_game()
	await save_audit_frame(game, "spawns")
	game.player = Vector2(18, 6)
	game.diamond = true
	# Isolate movement for this capture; gunfire is covered by tests.gd.
	game.immunity = 10.0
	for tick in 120:
		game._process(1.0 / 60.0)
	for i in game.cops.size():
		assert(game.cops[i].distance_to(game.COP_STARTS[i]) > 1.0)
	await save_audit_frame(game, "pursuit")
	game.reset_game()
	game.player = Vector2(0.4, 0.4)
	audit_key(KEY_SHIFT, true)
	var legs := [[KEY_D, KEY_S], [KEY_A, KEY_S], [KEY_A, KEY_W], [KEY_D, KEY_W]]
	for i in legs.size():
		audit_key(legs[i][0], true)
		audit_key(legs[i][1], true)
		for tick in 400:
			game._process(1.0 / 60.0)
			assert(not game.blocked(game.player))
		audit_key(legs[i][0], false)
		audit_key(legs[i][1], false)
		await save_audit_frame(game, "perimeter_%d" % (i + 1))
	audit_key(KEY_SHIFT, false)
	game.queue_free()
	await process_frame
	print("VISUAL AUDIT: six rendered captures saved to res://verification")
	quit()

func capture_depth_audit() -> void:
	root.size = Vector2i(1200, 840)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://verification"))
	var game = load("res://full_game.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.music.set_process(false)
	game.muted = true
	game.apply_audio_settings()
	game.reset_game()
	# Stand just beyond both front faces of the building at (7, 7).
	# These feet are in front of the footprint center, but above its bottom tip.
	game.player = Vector2(7.9, 9.04)
	game.cops.assign([Vector2(9.04, 7.9), Vector2(9.04, 8.7), Vector2(8.7, 9.04)])
	var prefix := "depth_before" if "--baseline" in OS.get_cmdline_user_args() else "depth_after"
	await save_audit_frame(game, prefix + "_front")
	# Move to the opposite faces to verify normal occlusion behind the building.
	game.player = Vector2(7.9, 6.76)
	game.cops.assign([Vector2(6.76, 7.9), Vector2(6.76, 7.1), Vector2(7.1, 6.76)])
	await save_audit_frame(game, prefix + "_back")
	game.queue_free()
	await process_frame
	print("DEPTH AUDIT: front/back captures saved with prefix " + prefix)
	quit()

func audit_key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func save_audit_frame(game, name: String) -> void:
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png("res://verification/%s.png" % name)
	assert(error == OK, "Unable to save audit capture: " + name)
