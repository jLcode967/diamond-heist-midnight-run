extends SceneTree

var failures := 0
var assertions := 0

func check(condition: bool, description: String) -> void:
	assertions += 1
	print(("PASS: " if condition else "FAIL: ") + description)
	if not condition:
		failures += 1

func _initialize() -> void:
	call_deferred("run")

func acquire(game: Node) -> void:
	game.reset_game()
	game.player = game.ALPHA_BANK
	game.interact()

func run() -> void:
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	test_lasers(game)
	game.queue_free()
	await process_frame
	print("BETA RESULT: %d failures / %d assertions" % [failures, assertions])
	quit(0 if failures == 0 else 1)

func test_lasers(game: Node) -> void:
	game.reset_game()
	check(not game.blocked(game.ALPHA_BANK) and not game.blocked(game.SAFE),
		"Both respawn anchors are within the playable map and clear of buildings")
	for gate in 4:
		check(not game.laser_active(gate), "Gate %d is inactive before theft" % gate)
	acquire(game)
	check(game.LASERS.size() == 4 and game.laser_active(2) and not game.laser_active(0),
		"Four fixed gates use independently offset cycles")
	for gate in 4:
		for phase in [0.0, 2.499, 2.5, 4.999, 5.0]:
			game.alarm_time = 5.0 - game.LASER_PHASE_OFFSETS[gate] + phase
			check(game.laser_active(gate) == (phase >= 2.5 and phase < 5.0),
				"Gate %d at %.3f seconds uses the two-phase five-second cycle" % [gate, phase])
	acquire(game)
	game.player = Vector2(6, 4)
	game.update_beta_lasers(Vector2(5.5, 4))
	check(game.lives == 3 and game.player == Vector2(6, 4), "An inactive gate is safe to cross")
	game.alarm_time = 2.5
	game.remaining = 100
	game.player = Vector2(6.5, 4)
	game.update_beta_lasers(Vector2(5.5, 4))
	check(game.lives == 2 and game.player == game.ALPHA_BANK and game.immunity == 3.0
		and game.diamond and game.remaining == 100.0, "Swept laser contact uses bank respawn and preserves diamond/time")
	game.player = Vector2(6, 6)
	game.update_beta_lasers(game.player)
	game.catch_player()
	check(game.lives == 2, "Overlapping gates and police do not deduct lives during immunity")
	game.player = game.SAFE
	game._process(0.05)
	game.immunity = 0.0
	game.player = Vector2(6, 6)
	game.update_beta_lasers(game.player)
	check(game.lives == 1 and game.player == game.SAFE and game.checkpoint,
		"Laser damage after leaving activated sanctuary respawns there")
	game.immunity = 0.0
	game.player = Vector2(6, 6)
	game.update_beta_lasers(game.player)
	check(game.lives == 0 and game.state == "lost" and game.player == Vector2(6, 6)
		and game.message.contains("Security laser"), "Final-life laser hit loses without a respawn")
	game.reset_game()
	check(game.alarm_time == 0.0 and not game.laser_active(2) and not game.checkpoint,
		"Restart clears laser cycle and checkpoint")
	acquire(game)
	game.remaining = 0.01
	game.alarm_time = 3.0
	game.player = Vector2(6, 6)
	game._process(0.05)
	check(game.lives == 3 and game.state == "lost" and game.message.contains("TIME EXPIRED"),
		"Timeout takes precedence over contact on the expiration frame")
