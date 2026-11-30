extends SceneTree
## Reproducible before/after chase trace. Officers start in a shared corridor.

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		root.size = Vector2i(1200, 840)
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.functional_audio.effects_enabled = false
	game.reset_game()
	game.player = game.ALPHA_BANK
	game.interact()
	game.player = Vector2(6, 10)
	game.immunity = 60.0
	game.cops.assign([Vector2(2, 10), Vector2(3, 10), Vector2(4, 10)])
	key(KEY_D, true)
	key(KEY_S, true)
	var max_lateral := Vector3.ZERO
	for tick in 180:
		if tick == 120:
			key(KEY_D, false)
			key(KEY_S, false)
			key(KEY_A, true)
			key(KEY_W, true)
		game._process(1.0 / 60.0)
		for i in 3:
			max_lateral[i] = maxf(max_lateral[i], absf(game.cops[i].y - 10.0))
		if not args.is_empty() and tick in [59, 119, 179]:
			var overlay := RouteOverlay.new()
			overlay.game = game
			root.add_child(overlay)
			game.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			var image_file := args[0].path_join("routes-%03d.png" % (tick + 1))
			if root.get_texture().get_image().save_png(image_file) != OK:
				push_error("Failed to save: " + image_file)
				quit(1)
				return
			overlay.free()
		if (tick + 1) % 30 == 0:
			print("%.1fs player=%s cops=%s" % [(tick + 1) / 60.0, game.player, game.cops])
	for code in [KEY_A, KEY_W]:
		key(code, false)
	print("Maximum lateral displacement per officer: %s" % max_lateral)
	game.free()
	quit()

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

class RouteOverlay:
	extends Node2D

	const COLORS := [Color("67e8f9"), Color("fbbf24"), Color("f0abfc")]
	const NAMES := ["Direct", "Interceptor", "Flanker"]
	var game: Node

	func _draw() -> void:
		for i in 3:
			var route: PackedVector2Array = game.pursuit.routes[i]
			var points := PackedVector2Array([game.iso(game.cops[i], 8)])
			for j in range(game.pursuit.cursors[i], route.size()):
				points.append(game.iso(route[j], 8))
			if points.size() > 1:
				draw_polyline(points, COLORS[i], 2.5, true)
				draw_circle(points[-1], 4.0, COLORS[i])
			var at := Vector2(34, 122 + i * 21)
			draw_circle(at - Vector2(7, 5), 3.0, COLORS[i])
			draw_string(ThemeDB.fallback_font, at, NAMES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, COLORS[i])
