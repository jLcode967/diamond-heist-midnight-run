extends SceneTree
## Deterministic input traces. Stop sample on a valid hit or terminal state.
const CASES := [
	["loop-walk", Vector2(14, 2), [Vector2(5.5, 2), Vector2(2, 6), Vector2(20, 10)],
		[Vector2(18, 2), Vector2(18, 6), Vector2(14, 6), Vector2(14, 2)], 4, false],
	["loop-sprint", Vector2(14, 2), [Vector2(5.5, 2), Vector2(2, 6), Vector2(20, 10)],
		[Vector2(18, 2), Vector2(18, 6), Vector2(14, 6), Vector2(14, 2)], 4, true],
	["loop-repeat-protected", Vector2(14, 2), [Vector2(5.5, 2), Vector2(2, 6), Vector2(20, 10)],
		[Vector2(18, 2), Vector2(18, 6), Vector2(14, 6), Vector2(14, 2)], 3, true, true],
	["straight-walk", Vector2(11, 6), [Vector2(2, 6), Vector2(3, 6), Vector2(4, 6)],
		[Vector2(19.5, 6)], 1, false],
	["intersections-reversal", Vector2(6, 10), [Vector2(5, 6), Vector2(10, 8), Vector2(6, 16)],
		[Vector2(8, 10), Vector2(8, 13), Vector2(8, 10), Vector2(4, 10)], 2, true],
	["narrow-edge", Vector2(7, 1.6), [Vector2(2, 1.6), Vector2(3, 1.6), Vector2(4, 1.6)],
		[Vector2(16, 1.6)], 1, true],
	["sanctuary-entry-exit", Vector2(8, 10), [Vector2(20, 2), Vector2(2, 20), Vector2(20, 10)],
		[Vector2(8, 11), Vector2(11, 11), Vector2(11, 14), Vector2(14, 14)], 1, false],
	["junction-cutoff", Vector2(6, 6), [Vector2(4, 6), Vector2(10, 8.5), Vector2(2, 10)],
		[Vector2(11, 6)], 1, false],
	["reversal-protected", Vector2(6, 10), [Vector2(5, 6), Vector2(10, 8), Vector2(6, 16)],
		[Vector2(8, 10), Vector2(8, 13), Vector2(8, 10), Vector2(4, 10)], 2, true, true],
	["bank-to-hideout", Vector2(1.7, 1.7), [Vector2(20, 2), Vector2(2, 20), Vector2(20, 10)],
		[Vector2(0.6, 1.7), Vector2(0.6, 21.4), Vector2(20, 21.4), Vector2(20, 20)], 1, true],
]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var output := ""
	for arg in args:
		if arg.begins_with("res://"):
			output = arg
	if not output.is_empty():
		root.size = Vector2i(1200, 840)
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	if "--speed-trial" in args:
		game.pursuit = TrialPursuit.new()
		game.build_city()
		print("PROBE ONLY: 3.20 / 3.30 / 3.40 units per second")
	game.functional_audio.effects_enabled = false
	for scenario in CASES:
		await play_case(game, scenario, output)
	game.free()
	quit()

func play_case(game: Node, scenario: Array, output: String) -> void:
	game.reset_game()
	game.player = game.ALPHA_BANK
	game.interact()
	game.player = scenario[1]
	game.cops.assign(scenario[2])
	if scenario.size() > 6 and scenario[6]:
		game.immunity = 60.0
	var ticks := 0
	var samples := 0
	var total_gap := 0.0
	var shared := 0.0
	var police_hits := 0
	var laser_hits := 0
	var cutoff_plans := 0
	var loop_plans := 0
	var captured := false
	var clear := true
	key(KEY_SHIFT, scenario[5])
	for lap in scenario[4]:
		for goal: Vector2 in scenario[3]:
			var x_axis: bool = absf(goal.x - game.player.x) >= absf(goal.y - game.player.y)
			var delta: float = goal.x - game.player.x if x_axis else goal.y - game.player.y
			var keys := leg_keys(x_axis, delta > 0.0)
			for code in keys:
				key(code, true)
			for tick in 540:
				var gap: float = goal.x - game.player.x if x_axis else goal.y - game.player.y
				if gap * signf(delta) <= 0.0 or game.state != "playing":
					break
				var prior_lives: int = game.lives
				game._process(1.0 / 60.0)
				ticks += 1
				if "cutoff_officer" in game.pursuit and game.pursuit.plan_age == 0.0 and game.pursuit.cutoff_officer >= 0:
					cutoff_plans += 1
					if game.pursuit.cutoff_kind == "loop":
						loop_plans += 1
					if not output.is_empty() and not captured and (scenario[0] == "junction-cutoff"
						or (scenario[0] == "loop-repeat-protected" and game.pursuit.cutoff_kind == "loop")):
						var overlay := CutoffOverlay.new()
						overlay.game = game
						root.add_child(overlay)
						game.queue_redraw()
						await process_frame
						await RenderingServer.frame_post_draw
						var path := output.path_join(scenario[0] + ".png")
						if root.get_texture().get_image().save_png(path) != OK:
							push_error("Could not save " + path)
						overlay.free()
						captured = true
				if game.lives < prior_lives:
					if game.message.contains("police"):
						police_hits += 1
					elif game.message.contains("laser"):
						laser_hits += 1
					if scenario[0] != "bank-to-hideout":
						break
				for cop in game.cops:
					clear = clear and not game.blocked(cop) and cop.distance_to(game.SAFE) >= game.COP_EXCLUSION_RADIUS
				if ticks % 6 == 0:
					total_gap += nearest(game)
					shared += overlap(game)
					samples += 1
			for code in keys:
				key(code, false)
			if (police_hits + laser_hits > 0 and scenario[0] != "bank-to-hideout") or game.state != "playing":
				break
		if (police_hits + laser_hits > 0 and scenario[0] != "bank-to-hideout") or game.state != "playing":
			break
	key(KEY_SHIFT, false)
	if scenario[0] == "bank-to-hideout":
		game.interact()
	print("%s duration=%.2f mean_nearest=%.3f final_nearest=%.3f overlap=%.3f police_hits=%d laser_hits=%d state=%s lives=%d clear=%s cutoff_plans=%d loop_plans=%d remaining=%.2f" % [
		scenario[0], ticks / 60.0, total_gap / maxi(1, samples), nearest(game),
		shared / maxi(1, samples), police_hits, laser_hits, game.state, game.lives, clear, cutoff_plans, loop_plans, game.remaining])

func nearest(game: Node) -> float:
	var result := INF
	for cop in game.cops:
		result = minf(result, cop.distance_to(game.player))
	return result

func overlap(game: Node) -> float:
	# First four units of each planned path, sampled every half-unit.
	var cells: Array[Dictionary] = []
	for i in 3:
		var seen := {}
		if game.pursuit.routes.size() == 3:
			var route: PackedVector2Array = game.pursuit.routes[i]
			var point: Vector2 = game.cops[i]
			var length := 0.0
			for j in range(game.pursuit.cursors[i], route.size()):
				var segment := point.distance_to(route[j])
				for k in range(1, ceili(segment * 2.0) + 1):
					var offset := minf(float(k) * 0.5, segment)
					if length + offset <= 4.0:
						seen[Vector2i(point.move_toward(route[j], offset).floor())] = true
				length += segment
				point = route[j]
				if length >= 4.0:
					break
		cells.append(seen)
	var fraction := 0.0
	for i in 3:
		for j in i:
			var common := 0
			for cell in cells[i]:
				if cells[j].has(cell):
					common += 1
			fraction += float(common) / maxi(1, cells[i].size() + cells[j].size() - common)
	return fraction / 3.0

func leg_keys(x_axis: bool, positive: bool) -> Array:
	if x_axis:
		return [KEY_D, KEY_S] if positive else [KEY_A, KEY_W]
	return [KEY_A, KEY_S] if positive else [KEY_D, KEY_W]

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


class TrialPursuit:
	extends "res://pursuit.gd"

	func officer_speed(_game: Node, index: int) -> float:
		return 3.2 + 0.1 * index

class CutoffOverlay:
	extends Node2D

	var game: Node

	func _draw() -> void:
		var chase = game.pursuit
		var cutoff: int = chase.cutoff_officer
		var primary: int = chase.primary_officer
		if cutoff < 0 or primary < 0:
			return
		var cyan := Color("67e8f9")
		var gold := Color("fbbf24")
		for i in [primary, cutoff]:
			var color := cyan if i == primary else gold
			var points := PackedVector2Array([game.iso(game.cops[i], 8)])
			var path: PackedVector2Array = chase.routes[i]
			for j in range(chase.cursors[i], path.size()):
				points.append(game.iso(path[j], 8))
			if points.size() > 1:
				draw_polyline(points, color, 2.0, true)
		draw_circle(game.iso(chase.targets[cutoff], 8), 5.0, gold)
		draw_rect(Rect2(20, 105, 350, 57), Color("101b30"))
		draw_string(ThemeDB.fallback_font, Vector2(32, 125), "Direct pressure", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, cyan)
		draw_string(ThemeDB.fallback_font, Vector2(32, 149),
			"%s cutoff: %.2fs officer / %.2fs thief" % [chase.cutoff_kind.capitalize(), chase.cutoff_eta, chase.cutoff_window],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15, gold)
