extends "res://game.gd"
## Alpha reuses the original art and swept collision helpers. The full game
## remains in game.gd / full_game.tscn; no deferred systems are started here.

const ALPHA_BANK := Vector2(1.7, 1.7)
const BANK_ZONE := Rect2(ALPHA_BANK - Vector2(1.3, 1.3), Vector2(2.6, 2.6))
const SPAWNS := [Vector2(2, 6), Vector2(6, 6), Vector2(10, 6),
	Vector2(14, 6), Vector2(18, 6), Vector2(6, 10),
	Vector2(10, 14), Vector2(14, 14)]
const INTERACTION_RANGE := 1.5
var extraction_active := false

func _ready() -> void:
	build_city()
	reset_game()
	state = "title"

func build_city() -> void:
	# Retain the fixed original footprints; the open center is ordinary street.
	buildings.clear()
	for x in [3, 7, 11, 15, 19]:
		for y in [3, 7, 11, 15, 19]:
			var block := Rect2(x, y, 1.8, 1.8)
			if block.get_center().distance_to(SAFE) > 4.1 and block.get_center().distance_to(HOME) > 2.6:
				buildings.append(block)

func reset_game() -> void:
	player = SPAWNS.pick_random()
	diamond = false
	extraction_active = false
	lives = 3
	remaining = 150.0
	elapsed = 0.0
	state = "playing"
	message = "Reach the northern BANK. Press E nearby to acquire the diamond."
	queue_redraw()

func interact() -> void:
	if state != "playing":
		return
	if not diamond and player.distance_to(ALPHA_BANK) < INTERACTION_RANGE:
		diamond = true
		extraction_active = true
		message = "Diamond acquired! Reach the southern HIDEOUT and press E to deliver."
	elif diamond and player.distance_to(HOME) < INTERACTION_RANGE:
		extraction_active = false
		state = "won"
		message = "Diamond delivered. Heist complete!"
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if state in ["title", "won", "lost"]:
			reset_game()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_R:
			reset_game()
		KEY_ENTER, KEY_SPACE:
			if state in ["title", "won", "lost"]:
				reset_game()
		KEY_E:
			interact()

func _process(delta: float) -> void:
	if state != "playing":
		return
	elapsed += delta
	var input := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	var direction := Vector2(input.x + input.y, input.y - input.x).normalized()
	var speed := 3.7 if Input.is_physical_key_pressed(KEY_SHIFT) else 2.8
	player = move_actor(player, direction * speed * minf(delta, 0.05))
	# Use real elapsed time for extraction, even if a slow frame caps movement.
	if extraction_active:
		remaining = maxf(0.0, remaining - delta)
		if remaining <= 0.0:
			extraction_active = false
			state = "lost"
			message = "TIME EXPIRED"
	queue_redraw()

func interaction_prompt() -> String:
	if state != "playing":
		return message
	if player.distance_to(ALPHA_BANK) < INTERACTION_RANGE and not diamond:
		return "Press E to acquire the diamond and start the 150-second escape countdown."
	if player.distance_to(HOME) < INTERACTION_RANGE:
		return "Press E to deliver the diamond." if diamond else "Acquire the diamond at the BANK before returning here."
	return message

func extraction_status() -> String:
	if state == "won":
		return "Complete"
	if state == "lost":
		return "Failed"
	return "Active" if extraction_active else "Inactive"

func draw_hud() -> void:
	draw_rect(Rect2(0, 0, 1200, 96), Color("101b30"))
	label_at("DIAMOND HEIST", Vector2(34, 40), 28, Color.WHITE)
	label_at("MIDNIGHT RUN / ALPHA / DJGames", Vector2(35, 66), 13, CYAN)
	label_at("LIVES: 3", Vector2(440, 35), 18, Color("fda4af"))
	label_at("DIAMOND: " + ("Acquired" if diamond else "Not Acquired"), Vector2(440, 65), 16, CYAN)
	var seconds := ceili(remaining)
	label_at("ESCAPE: %02d:%02d" % [seconds / 60, seconds % 60], Vector2(810, 36), 24, GOLD)
	label_at("EXTRACTION: " + extraction_status(), Vector2(810, 65), 16, GREEN)
	draw_rect(Rect2(30, 730, 1140, 80), Color("132239"))
	label_at(interaction_prompt(), Vector2(50, 759), 16, Color.WHITE)
	label_at("WASD / ARROWS  Move       SHIFT (hold)  Sprint       E  Acquire / deliver       R  Restart", Vector2(50, 790), 14, Color("9fb3cc"))

func draw_overlay() -> void:
	draw_rect(Rect2(250, 290, 700, 190), Color("101b30"))
	var title := "DIAMOND HEIST"
	var subtitle := "Acquire the diamond at BANK. Deliver it to HIDEOUT."
	if state == "won":
		title = "HEIST COMPLETE"
		subtitle = "Diamond delivered!"
	elif state == "lost":
		title = "TIME EXPIRED"
		subtitle = "The escape countdown reached zero."
	label_at(title, Vector2(600, 355), 36, GREEN if state == "won" else GOLD, true)
	label_at(subtitle, Vector2(600, 401), 20, Color.WHITE, true)
	label_at("ENTER / SPACE / R or LEFT CLICK anywhere to " + ("start" if state == "title" else "restart"), Vector2(600, 447), 18, CYAN, true)

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1200, 840), Color("080f20"))
	for x in SIZE:
		for y in SIZE:
			var road := x % 4 <= 1 or y % 4 <= 1
			var color := Color("1e3045") if road else Color("293c50")
			if (x + y) % 2 == 0:
				color = color.lightened(0.025)
			tile(Rect2(x, y, 0.98, 0.98), color)
	# Fixed street markers remain identical between sessions.
	for i in range(3, 20):
		if i % 2 == 0:
			draw_circle(iso(Vector2(i, i)), 2, Color("69809a"))
	tile(BANK_ZONE, Color("65583c"))
	tile(Rect2(18.6, 18.6, 2.8, 2.8), Color("245749"))
	label_at("BANK", iso(ALPHA_BANK) + Vector2(0, -43), 20, GOLD, true)
	if not diamond:
		draw_diamond(iso(ALPHA_BANK) + Vector2(0, -14 + sin(elapsed * 3) * 3), 1.15)
	else:
		label_at("DIAMOND ACQUIRED", iso(ALPHA_BANK) + Vector2(0, -13), 14, Color("fb7185"), true)
	label_at("HIDEOUT", iso(HOME) + Vector2(0, -29), 19, GREEN, true)
	label_at("E  /  DELIVER", iso(HOME) + Vector2(0, -10), 11, GREEN, true)
	var objects: Array[Dictionary] = []
	# Sort ground anchors, never roof height or character bobbing. A building's
	# bottom tip is too far forward: it would cover actors beside its front walls.
	for i in buildings.size():
		objects.append({"depth": iso(buildings[i].get_center()).y, "order": objects.size(), "kind": "building", "index": i})
	objects.append({"depth": iso(player).y, "order": objects.size(), "kind": "player", "index": 0})
	objects.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.depth == b.depth:
			# Buildings first at equal depth, then actors in a fixed order.
			return a.order < b.order
		return a.depth < b.depth)
	for object in objects:
		match object.kind:
			"building": draw_building(buildings[object.index], object.index)
			"player": draw_actor(player, false)
			"cop": draw_actor(cops[object.index], true, object.index)
	# Keep the thief easy to locate even behind a tall building.
	var marker := iso(player) + Vector2(0, -44)
	polygon([marker + Vector2(-5, -5), marker + Vector2(5, -5), marker + Vector2(0, 1)], CYAN)
	draw_hud()
	if state != "playing":
		draw_overlay()

