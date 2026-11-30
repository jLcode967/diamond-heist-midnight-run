extends SceneTree
## Repeatable, invulnerable fixtures for comparing chase geometry.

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
	for fixture in [
		["far moving", Vector2(11, 6), [Vector2(2, 6), Vector2(3, 6), Vector2(4, 6)], true],
		["close intersection", Vector2(14, 14), [Vector2(10.5, 14), Vector2(14, 10), Vector2(18, 14)], false],
		["edge street", Vector2(7, 1.6), [Vector2(2, 1.6), Vector2(3, 1.6), Vector2(4, 1.6)], true],
		["three clear approaches", Vector2(8, 14), [Vector2(6.1, 10.7091), Vector2(11.8, 14), Vector2(6.1, 17.2909)], false]
	]:
		game.reset_game()
		game.player = game.ALPHA_BANK
		game.interact()
		game.immunity = 60.0
		game.player = fixture[1]
		game.cops.assign(fixture[2])
		key(KEY_D, fixture[3])
		key(KEY_S, fixture[3])
		print(fixture[0])
		sample(game, 0.0)
		for tick in 180:
			game._process(1.0 / 60.0)
			if not args.is_empty() and fixture[0] == "three clear approaches" and tick in [0, 30, 75]:
				var overlay := ApproachOverlay.new()
				overlay.game = game
				root.add_child(overlay)
				game.queue_redraw()
				await process_frame
				await RenderingServer.frame_post_draw
				var image_file := args[0].path_join("approach-%03d.png" % (tick + 1))
				if root.get_texture().get_image().save_png(image_file) != OK:
					push_error("Cannot save capture: " + image_file)
					quit(1)
					return
				overlay.free()
			if (tick + 1) % 30 == 0:
				sample(game, (tick + 1) / 60.0)
		key(KEY_D, false)
		key(KEY_S, false)
	game.free()
	quit()

func sample(game: Node, time: float) -> void:
	var gaps: Array[float] = []
	var rays: Array[float] = []
	for cop in game.cops:
		gaps.append(cop.distance_to(game.player))
		rays.append(rad_to_deg((cop - game.player).angle()))
	rays.sort()
	var min_gap := minf(rays[1] - rays[0], minf(rays[2] - rays[1], 360.0 + rays[0] - rays[2]))
	print("%.1fs mean=%.3f nearest=%.3f min_angle=%.1f player=%s cops=%s" % [
		time, (gaps[0] + gaps[1] + gaps[2]) / 3.0, gaps.min(), min_gap, game.player, game.cops])
	var chase = game.pursuit
	print("     slots=%s radius=%.2f targets=%s" % [chase.assigned_slots, chase.formation_radius, chase.targets])

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

class ApproachOverlay:
	extends Node2D

	const COLORS := [Color("67e8f9"), Color("fbbf24"), Color("f0abfc")]
	const NAMES := ["Direct", "Interceptor", "Flanker"]
	var game: Node

	func _draw() -> void:
		var chase = game.pursuit
		for i in 3:
			var route: PackedVector2Array = chase.routes[i]
			var points := PackedVector2Array([game.iso(game.cops[i], 8)])
			for j in range(chase.cursors[i], route.size()):
				points.append(game.iso(route[j], 8))
			if points.size() > 1:
				draw_polyline(points, COLORS[i], 2, true)
			if chase.assigned_slots[i] >= 0:
				draw_circle(game.iso(chase.targets[i], 8), 5.0, COLORS[i])
			var at := Vector2(35, 125 + i * 22)
			var mode := "slot" if chase.assigned_slots[i] >= 0 else "closing"
			draw_string(ThemeDB.fallback_font, at, "%s / %s" % [NAMES[i], mode],
				HORIZONTAL_ALIGNMENT_LEFT, -1, 16, COLORS[i])
