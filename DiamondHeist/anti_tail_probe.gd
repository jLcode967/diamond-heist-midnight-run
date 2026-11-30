extends "res://effectiveness_probe.gd"
## Compare identical closed routes with and without damage across revisions.

const FRAME := 1.0 / 60.0
const LOOP_CASES := [
	["perimeter-cw", [Vector2(0.75, 0.75), Vector2(21.25, 0.75),
		Vector2(21.25, 21.25), Vector2(0.75, 21.25)], 3],
	["perimeter-ccw", [Vector2(21.25, 0.75), Vector2(0.75, 0.75),
		Vector2(0.75, 21.25), Vector2(21.25, 21.25)], 3],
	["perimeter-offset", [Vector2(1.5, 1.5), Vector2(21.4, 1.5),
		Vector2(21.4, 21.4), Vector2(1.5, 21.4)], 3],
	["building-east", [Vector2(14, 2), Vector2(18, 2), Vector2(18, 6), Vector2(14, 6)], 10],
	["building-south", [Vector2(10, 14), Vector2(10, 18), Vector2(14, 18), Vector2(14, 14)], 10],
]

func run() -> void:
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	if "--speed-trial" in OS.get_cmdline_user_args():
		game.pursuit = TrialPursuit.new()
		game.build_city()
	game.functional_audio.master_muted = true
	game.functional_audio.apply_preferences()
	print("Roster %s" % [range(3).map(func(i: int) -> float: return game.pursuit.officer_speed(game, i))])
	var valid := true
	for scenario in LOOP_CASES:
		for speed in [2.8, 3.7]:
			valid = measure(game, scenario, speed, true) and valid
			valid = measure(game, scenario, speed, false) and valid
	game.free()
	await process_frame
	quit(0 if valid else 1)

func measure(game: Node, scenario: Array, speed: float, protected: bool) -> bool:
	game.reset_game()
	game.player = game.ALPHA_BANK
	game.interact()
	var corners: Array = scenario[1]
	game.player = corners[0]
	game.immunity = 120.0 if protected else 0.0
	var frames := 0
	var laps := 0
	var samples := 0
	var shared := 0.0
	var gap_sum := 0.0
	var max_file := 0
	var file_run := 0
	var file_samples := 0
	var opportunities := 0
	var contacts := 0
	var in_range := [false, false, false]
	var approaching := [false, false, false]
	var valid := true
	for lap in scenario[2]:
		for leg in range(1, corners.size() + 1):
			var goal: Vector2 = corners[leg % corners.size()]
			var heading: Vector2 = game.player.direction_to(goal)
			for tick in 550:
				var previous: Vector2 = game.player
				if previous.distance_to(goal) < 0.001 or game.lives < 3:
					break
				game.player = game.move_actor(previous, previous.direction_to(goal) * minf(speed * FRAME, previous.distance_to(goal)))
				game.pursuit.record_displacement(game.player - previous, FRAME)
				var before: Array = game.cops.duplicate()
				game.update_cops(FRAME)
				frames += 1
				valid = valid and not game.blocked(game.player)
				for i in 3:
					var cop: Vector2 = game.cops[i]
					valid = valid and not game.blocked(cop) and cop.distance_to(game.SAFE) >= game.COP_EXCLUSION_RADIUS
					if not protected or frames % 6 != 0:
						continue
					var offset: Vector2 = cop - game.player
					# Observed, not assigned: a close, forward officer moving
					# across/against the lane or materially slower along it.
					var closing: bool = offset.length() < 1.5 and offset.dot(heading) > 0.15 \
						and game.pursuit.clear_leg(game, game.player, cop) \
						and (cop - before[i]).dot(heading) < speed * FRAME * 0.65
					if closing and not approaching[i]:
						opportunities += 1
					approaching[i] = closing
				if protected:
					for i in 3:
						var touching: bool = game.cops[i].distance_to(game.player) < 0.65
						if touching and not in_range[i]:
							contacts += 1
						in_range[i] = touching
				if protected and frames % 6 == 0:
					samples += 1
					shared += overlap(game)
					gap_sum += nearest(game)
					var trailing := true
					for cop: Vector2 in game.cops:
						var offset: Vector2 = cop - game.player
						trailing = trailing and offset.dot(heading) < -0.1 and absf(offset.cross(heading)) < 1.1
					if trailing:
						file_run += 1
					else:
						if file_run >= 10:
							file_samples += file_run
						max_file = maxi(max_file, file_run)
						file_run = 0
			if game.lives < 3:
				break
			valid = valid and game.player.distance_to(goal) < 0.001
		if game.lives < 3:
			break
		laps += 1
	if file_run >= 10:
		file_samples += file_run
	max_file = maxi(max_file, file_run)
	if protected:
		print("%s %.1f continuous laps=%d seconds=%.1f file=%.1f longest=%.1f overlap=%.3f mean_gap=%.2f opportunities=%d contact_entries=%d clear=%s" %
			[scenario[0], speed, laps, frames * FRAME, file_samples * 0.1, max_file * 0.1,
			shared / maxi(1, samples), gap_sum / maxi(1, samples), opportunities, contacts, valid])
	else:
		print("%s %.1f live-contact laps=%d seconds=%.1f hits=%d clear=%s" %
			[scenario[0], speed, laps, frames * FRAME, 3 - game.lives, valid])
	return valid and (not protected or laps == scenario[2])
