extends "res://game.gd"
## Functional Demonstration extends the received Alpha in place. Original
## prototype behavior remains in game.gd / full_game.tscn, not in the active loop.

const ALPHA_BANK := Vector2(1.7, 1.7)
const BANK_ZONE := Rect2(ALPHA_BANK - Vector2(1.3, 1.3), Vector2(2.6, 2.6))
const SPAWNS := [Vector2(2, 6), Vector2(6, 6), Vector2(10, 6),
	Vector2(14, 6), Vector2(18, 6), Vector2(6, 10),
	Vector2(10, 14), Vector2(14, 14)]
const INTERACTION_RANGE := 1.5
const STARTING_LIVES := 3
const ESCAPE_SECONDS := 150.0
const LASER_CYCLE := 5.0
const LASER_INACTIVE_TIME := 2.5
const LASER_PHASE_OFFSETS := [0.0, 1.25, 2.5, 3.75]
const LASER_CONTACT_DISTANCE := 0.3
const SCREEN_PANEL := Color("101b30")
const TITLE_CHASE := preload("res://title_chase.png")
const TITLE_START := Rect2(56, 408, 324, 58)
const TITLE_MENU_STEP := Vector2(0, 72)
const TITLE_HANDBOOK := Rect2(TITLE_START.position + TITLE_MENU_STEP, TITLE_START.size)
const TITLE_EXIT := Rect2(TITLE_HANDBOOK.position + TITLE_MENU_STEP, TITLE_START.size)
const HANDBOOK_BACK := Rect2(56, 730, 304, 54)
const CITY_BUILDING_HEIGHT := 39.0
const PAUSE_RESUME := Rect2(430, 333, 340, 50)
const PAUSE_RESTART := Rect2(430, 395, 340, 50)
const PAUSE_TITLE := Rect2(430, 457, 340, 50)
const PAUSE_CONFIRM := PAUSE_RESTART
var extraction_active := false
var initial_spawn := Vector2.ZERO
var functional_audio: Node
var pursuit := preload("res://pursuit.gd").new()
var pause_confirmation := ""
const TITLE_AUDIO_NOTICE_SECONDS := 2.0
var title_audio_notice := ""
var title_audio_notice_remaining := 0.0

func _ready() -> void:
	build_city()
	functional_audio = load("res://functional_audio.gd").new()
	add_child(functional_audio)

func build_city() -> void:
	# Reuse identical footprints plus guarded AStarGrid2D navigation/zone costs.
	super.build_city()
	pursuit.build(self)

func reset_game() -> void:
	title_audio_notice_remaining = 0.0
	pause_confirmation = ""
	player = SPAWNS.pick_random()
	initial_spawn = player
	assert(valid_cop_spawns(), "Three officers require clear street spawns.")
	cops.assign(COP_STARTS)
	pursuit.clear()
	checkpoint = false
	immunity = 0.0
	alarm_time = 0.0
	# Weapon state stays empty; prototype gun/audio initialization is never called.
	bullets.clear()
	shot_cooldowns.clear()
	aim_timers.clear()
	aim_targets.clear()
	muzzle_flashes.clear()
	if functional_audio != null:
		functional_audio.reset_session()
	diamond = false
	extraction_active = false
	lives = STARTING_LIVES
	remaining = ESCAPE_SECONDS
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
		functional_audio.play_cue("diamond")
		functional_audio.set_alarm_active(true)
		message = "Diamond acquired! Reach the southern HIDEOUT and press E to deliver."
	elif diamond and player.distance_to(HOME) < INTERACTION_RANGE:
		extraction_active = false
		state = "won"
		message = "Diamond delivered. Heist complete!"
		functional_audio.play_result(true)
	queue_redraw()

func lose_game(reason: String) -> void:
	if state != "playing":
		return
	extraction_active = false
	state = "lost"
	message = reason
	functional_audio.play_result(false)
	queue_redraw()

func catch_player(cause: String = "The police caught you.") -> void:
	apply_damage(cause)

func apply_damage(cause: String) -> void:
	if state != "playing" or not extraction_active or immunity > 0.0 or in_safe_zone(player):
		return
	lives -= 1
	functional_audio.stop_movement()
	functional_audio.play_cue("damage")
	if lives <= 0:
		lose_game(cause + " No lives remaining.")
	else:
		player = SAFE if checkpoint else ALPHA_BANK
		pursuit.clear()
		immunity = 3.0
		message = cause + " Respawned at %s. Diamond retained. Protected for 3 seconds." % ("SANCTUARY" if checkpoint else "BANK")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if state == "paused":
			if not pause_confirmation.is_empty():
				if PAUSE_RESUME.has_point(point):
					pause_confirmation = ""
					queue_redraw()
				# The confirm button occupies the same row as the pause menu’s Restart.
				elif not event.double_click and PAUSE_CONFIRM.has_point(point):
					if pause_confirmation == "title":
						return_to_title()
					else:
						reset_game()
			elif PAUSE_RESUME.has_point(point):
				set_pause(false)
			elif PAUSE_RESTART.has_point(point):
				pause_confirmation = "restart"
				queue_redraw()
			elif PAUSE_TITLE.has_point(point):
				pause_confirmation = "title"
				queue_redraw()
		elif state == "title":
			if TITLE_HANDBOOK.has_point(point):
				show_handbook()
			elif TITLE_EXIT.has_point(point):
				get_tree().quit()
			elif TITLE_START.has_point(point):
				reset_game()
		elif state == "handbook":
			if HANDBOOK_BACK.has_point(point):
				close_handbook()
		elif state in ["won", "lost"]:
			reset_game()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if state == "handbook":
		if event.keycode == KEY_ESCAPE:
			close_handbook()
		return
	if event.keycode == KEY_ESCAPE:
		match state:
			"playing":
				set_pause(true)
			"paused":
				if not pause_confirmation.is_empty():
					pause_confirmation = ""
					queue_redraw()
				else:
					set_pause(false)
			"won", "lost":
				return_to_title()
		return
	if state == "paused":
		return
	match event.keycode:
		KEY_R:
			reset_game()
		KEY_ENTER, KEY_SPACE:
			if state in ["title", "won", "lost"]:
				reset_game()
		KEY_E:
			interact()
		KEY_M:
			functional_audio.master_muted = not functional_audio.master_muted
			functional_audio.apply_preferences()
			show_title_audio_notice("Audio", not functional_audio.master_muted)
			queue_redraw()
		KEY_N:
			functional_audio.music_enabled = not functional_audio.music_enabled
			functional_audio.apply_preferences()
			show_title_audio_notice("Music", functional_audio.music_enabled)
			queue_redraw()
		KEY_V:
			functional_audio.effects_enabled = not functional_audio.effects_enabled
			functional_audio.apply_preferences()
			show_title_audio_notice("Sound Effects", functional_audio.effects_enabled)
			queue_redraw()

func show_title_audio_notice(setting: String, enabled: bool) -> void:
	if state == "title":
		title_audio_notice = "%s: %s" % [setting, "ON" if enabled else "OFF"]
		title_audio_notice_remaining = TITLE_AUDIO_NOTICE_SECONDS

func show_handbook() -> void:
	title_audio_notice_remaining = 0.0
	state = "handbook"
	queue_redraw()

func close_handbook() -> void:
	state = "title"
	queue_redraw()

func set_pause(paused: bool) -> void:
	state = "paused" if paused else "playing"
	pause_confirmation = ""
	functional_audio.set_gameplay_paused(paused)
	queue_redraw()

func return_to_title() -> void:
	reset_game()
	state = "title"

func _process(delta: float) -> void:
	if state == "title" and title_audio_notice_remaining > 0.0:
		title_audio_notice_remaining = maxf(0.0, title_audio_notice_remaining - delta)
		queue_redraw()
	if state == "paused":
		return
	functional_audio.update_music(delta, state == "playing" and extraction_active and not in_safe_zone(player),
		state in ["won", "lost"])
	if state != "playing":
		functional_audio.stop_movement()
		return
	elapsed += delta
	immunity = maxf(0.0, immunity - delta)
	var input := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	var direction := Vector2(input.x + input.y, input.y - input.x).normalized()
	var speed := 3.7 if Input.is_physical_key_pressed(KEY_SHIFT) else 2.8
	var old_pos := player
	player = move_actor(player, direction * speed * minf(delta, 0.05))
	pursuit.record_displacement(player - old_pos, delta)
	functional_audio.update_movement(player.distance_to(old_pos) > 0.001, speed > 2.8, delta)
	if in_safe_zone(player) and not checkpoint:
		checkpoint = true
		functional_audio.play_cue("checkpoint")
		message = "SANCTUARY checkpoint activated. Police cannot enter; the escape countdown continues."
	# Use real elapsed time for extraction, even if a slow frame caps movement.
	if extraction_active:
		alarm_time += delta
		remaining = maxf(0.0, remaining - delta)
		if remaining <= 0.0:
			lose_game("TIME EXPIRED: the escape countdown reached zero.")
		else:
			update_beta_lasers(old_pos)
			update_cops(minf(delta, 0.05))
	queue_redraw()

func update_cops(delta: float) -> void:
	if state != "playing" or not extraction_active:
		return
	pursuit.update_routes(self, delta)
	for i in cops.size():
		cops[i] = pursuit.move_officer(self, i, delta)
		if not blocked(player) and cops[i].distance_to(player) < 0.65:
			var before := lives
			catch_player()
			if lives != before:
				# A successful hit invalidates every route to the old position.
				break

func laser_phase(index: int) -> float:
	return fposmod(alarm_time + LASER_PHASE_OFFSETS[index], LASER_CYCLE)

func laser_active(index: int) -> bool:
	return extraction_active and state in ["playing", "paused"] and laser_phase(index) >= LASER_INACTIVE_TIME

func update_beta_lasers(previous_position: Vector2) -> void:
	if not extraction_active or state != "playing" or immunity > 0.0 or in_safe_zone(player):
		return
	# move_actor sweeps X first, then Y. Check those actual, collision-limited
	# legs so a frame cannot skip the beam or cut through a blocked corner.
	var corner := Vector2(player.x, previous_position.y)
	for i in LASERS.size():
		if not laser_active(i):
			continue
		var a: Vector2 = LASERS[i][0]
		var b: Vector2 = LASERS[i][1]
		var first_leg := Geometry2D.get_closest_points_between_segments(previous_position, corner, a, b)
		var second_leg := Geometry2D.get_closest_points_between_segments(corner, player, a, b)
		if first_leg[0].distance_to(first_leg[1]) <= LASER_CONTACT_DISTANCE or second_leg[0].distance_to(second_leg[1]) <= LASER_CONTACT_DISTANCE:
			apply_damage("Security laser hit.")
			return

func draw_beta_lasers() -> void:
	for i in LASERS.size():
		var a := iso(LASERS[i][0], 5)
		var b := iso(LASERS[i][1], 5)
		if laser_active(i):
			draw_line(a, b, Color("fb475c"), 3.0, true)
		else:
			draw_dashed_line(a, b, Color("8094ac"), 1.5, 4.0)


func draw_actor(pos: Vector2, cop: bool, index: int = 0) -> void:
	if not cop:
		super.draw_actor(pos, false, index)
		return
	# Adapt the same police artwork and bobbing, omitting weapons/aim/muzzle flashes.
	var screen := iso(pos)
	var bob := sin(elapsed * 12.0 + index) * 1.5
	draw_ellipse_shadow(screen)
	draw_line(screen + Vector2(-4, -6), screen + Vector2(-5, 0), Color("101827"), 4)
	draw_line(screen + Vector2(4, -6), screen + Vector2(5, 0), Color("101827"), 4)
	draw_rect(Rect2(screen + Vector2(-8, -21 + bob), Vector2(16, 15)), Color("3b82f6"))
	draw_circle(screen + Vector2(0, -26 + bob), 7, Color("efc8a1"))
	draw_rect(Rect2(screen + Vector2(-8, -33 + bob), Vector2(16, 6)), Color("172554"))
	draw_circle(screen + Vector2(4, -17 + bob), 2, GOLD)
	draw_circle(screen + Vector2(-10, -25), 3, Color("ef4444") if sin(elapsed * 10 + index) > 0 else CYAN)

func interaction_prompt() -> String:
	if state != "playing":
		return message
	if in_safe_zone(player):
		return "SANCTUARY: checkpoint saved. Police cannot enter. The escape countdown continues."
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
	draw_rect(Rect2(0, 0, 1200, 96), SCREEN_PANEL)
	label_at("DIAMOND HEIST", Vector2(34, 40), 28, Color.WHITE)
	label_at("MIDNIGHT RUN / DJGames", Vector2(35, 66), 11, CYAN)
	label_at("LIVES: " + str(lives), Vector2(440, 35), 18, Color("fda4af"))
	label_at("DIAMOND: " + ("Acquired" if diamond else "Not Acquired"), Vector2(440, 65), 16, CYAN)
	label_at("ESCAPE: " + escape_time_text(), Vector2(810, 36), 24, GOLD)
	label_at("EXTRACTION: " + extraction_status(), Vector2(810, 65), 16, GREEN)
	label_at(functional_audio.audio_status(), Vector2(440, 88), 13, CYAN)
	draw_rect(Rect2(30, 730, 1140, 80), Color("132239"))
	label_at(interaction_prompt(), Vector2(50, 759), 16, Color.WHITE)
	label_at("WASD / ARROWS  Move       SHIFT  Sprint       E  Acquire / deliver       R  Restart       ESC  Pause", Vector2(50, 790), 14, Color("9fb3cc"))

func escape_time_text() -> String:
	var seconds := ceili(remaining)
	return "%02d:%02d" % [seconds / 60, seconds % 60]

func draw_title_screen() -> void:
	draw_texture_rect(TITLE_CHASE, Rect2(0, 82, 1200, 676), false)
	label_at("DIAMOND", Vector2(54, 239), 62, Color.WHITE)
	label_at("HEIST", Vector2(54, 299), 62, Color.WHITE)
	label_at("MIDNIGHT RUN", Vector2(57, 337), 24, CYAN)
	draw_pause_button(TITLE_START, "Start Game", GOLD)
	draw_pause_button(TITLE_HANDBOOK, "Thief's Handbook", Color("243850"))
	draw_pause_button(TITLE_EXIT, "Exit Game", Color("243850"))
	label_at("Press Enter, Space, or R to start.", Vector2(56, 637), 17, Color.WHITE)
	if title_audio_notice_remaining > 0.0:
		var opacity := minf(1.0, title_audio_notice_remaining / 0.35)
		draw_rect(Rect2(950, 22, 224, 40), Color(SCREEN_PANEL, opacity))
		label_at(title_audio_notice, Vector2(1062, 48), 18, Color(Color.WHITE, opacity), true)

func draw_handbook() -> void:
	draw_rect(Rect2(32, 32, 1136, 776), SCREEN_PANEL)
	label_at("Thief's Handbook", Vector2(56, 105), 52, Color.WHITE)
	var left_sections := [
		["THE HEIST", [
			"Reach the northern Bank and press E to take the diamond.",
			"Once you take it, you have 150 seconds to escape.",
			"Reach the southern Hideout and press E to deliver it."]],
		["MOVEMENT AND PURSUIT", [
			"Move with WASD or the Arrow Keys. Hold Shift to sprint.",
			"Three officers coordinate their pursuit after pickup.",
			"Police contact or a live laser costs one of your three lives.",
			"Four laser gates cycle once extraction starts.",
			"Solid red gates are live. Dashed gates are safe."]],
		["SANCTUARY AND RESPAWNING", [
			"Enter the green Sanctuary to activate the checkpoint.",
			"Police cannot enter. The escape timer keeps running.",
			"Respawn at the Bank until the checkpoint is active,",
			"then respawn at the Sanctuary. You keep the diamond",
			"and have three seconds of protection after a respawn."]],
	]
	var right_sections := [
		["PAUSE AND RESTART", [
			"Press Esc during a run to pause the city and timer.",
			"Press Esc again or choose Resume Game to continue.",
			"Restart Game and Return to Title ask for confirmation.",
			"Cancel or Esc keeps the run paused.",
			"During play, R starts a fresh run immediately."]],
		["AUDIO", [
			"M toggles master mute. N toggles background music.",
			"V toggles effects, including the pursuit alarm.",
			"The alarm plays throughout active extraction."]],
		["VICTORY AND DEFEAT", [
			"Deliver the diamond before time expires to win.",
			"The run ends when you run out of time or lives."]],
	]
	draw_handbook_column(56, left_sections)
	draw_handbook_column(632, right_sections)
	draw_pause_button(HANDBOOK_BACK, "Return to Title (Esc)", GOLD)

func draw_handbook_column(x: float, sections: Array) -> void:
	var y := 168.0
	for section in sections:
		label_at(section[0], Vector2(x, y), 22, CYAN)
		y += 35.0
		for line in section[1]:
			label_at(line, Vector2(x, y), 18, Color.WHITE)
			y += 29.0
		y += 37.0

func draw_city_building(block: Rect2) -> void:
	var front_left := block.position + Vector2(0, block.size.y)
	var right := block.position + Vector2(block.size.x, 0)
	var corner := block.end
	draw_building_face(front_left, corner, Color("22354e"))
	draw_building_face(right, corner, Color("17263d"))
	tile(block, Color("3c506c"), CITY_BUILDING_HEIGHT)
	tile(block.grow(-0.22), Color("293b55"), CITY_BUILDING_HEIGHT + 1.0)

func draw_building_face(start: Vector2, end: Vector2, wall: Color) -> void:
	polygon([iso(start), iso(end), iso(end, CITY_BUILDING_HEIGHT), iso(start, CITY_BUILDING_HEIGHT)], wall)
	for column in 3:
		var left := start.lerp(end, (column + 0.30) / 3.0)
		var right := start.lerp(end, (column + 0.70) / 3.0)
		for sill in [11.0, 24.0]:
			polygon([iso(left, sill), iso(right, sill), iso(right, sill + 6.0), iso(left, sill + 6.0)],
				Color("e8bc70"))

func draw_overlay() -> void:
	draw_rect(Rect2(250, 290, 700, 190), SCREEN_PANEL)
	if state == "won":
		label_at("HEIST COMPLETE", Vector2(600, 345), 36, GREEN, true)
		label_at("Diamond delivered!", Vector2(600, 382), 20, Color.WHITE, true)
		label_at("Lives remaining: %d     Unused escape time: %s" % [lives, escape_time_text()],
			Vector2(600, 415), 18, Color.WHITE, true)
	else:
		label_at("BUSTED", Vector2(600, 355), 36, GOLD, true)
		label_at(message, Vector2(600, 401), 20, Color.WHITE, true)
	label_at("ENTER / SPACE / R or LEFT CLICK to restart   •   ESC for Title", Vector2(600, 447), 17, CYAN, true)

func draw_pause_screen() -> void:
	draw_rect(Rect2(0, 96, 1200, 634), Color(0.03, 0.06, 0.12, 0.64))
	draw_rect(Rect2(290, 238, 620, 330), SCREEN_PANEL)
	var confirming := not pause_confirmation.is_empty()
	var heading := "GAME PAUSED"
	if confirming:
		heading = "RESTART GAME?" if pause_confirmation == "restart" else "RETURN TO TITLE?"
	var hint := "This will end the current run." if confirming else "Esc resumes this run."
	label_at(heading, Vector2(600, 280), 32, GOLD, true)
	label_at(hint, Vector2(600, 310), 18, Color.WHITE, true)
	draw_pause_button(PAUSE_RESUME, "Cancel" if confirming else "Resume Game", GOLD)
	if confirming:
		var caption := "Confirm Restart" if pause_confirmation == "restart" else "End Run and Return"
		draw_pause_button(PAUSE_CONFIRM, caption, Color("243850"))
	else:
		draw_pause_button(PAUSE_RESTART, "Restart Game", Color("243850"))
		draw_pause_button(PAUSE_TITLE, "Return to Title", Color("243850"))

func draw_pause_button(bounds: Rect2, caption: String, fill: Color) -> void:
	draw_rect(bounds, fill)
	label_at(caption, bounds.get_center() + Vector2(0, 7), 20,
		Color("080f20") if fill == GOLD else Color.WHITE, true)

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1200, 840), Color("080f20"))
	if state == "title":
		draw_title_screen()
		return
	if state == "handbook":
		draw_handbook()
		return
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
	for r in [1.8, 1.6]:
		ring(SAFE, r, GREEN if r == 1.8 else Color("24574c"), 3)
	label_at("+", iso(SAFE) + Vector2(0, 8), 35, GREEN, true)
	label_at("SANCTUARY", iso(SAFE) + Vector2(0, -47), 17, GREEN, true)
	label_at("HIDEOUT", iso(HOME) + Vector2(0, -29), 19, GREEN, true)
	draw_beta_lasers()
	var objects: Array[Dictionary] = []
	# Sort ground anchors, never roof height or character bobbing. A building's
	# bottom tip is too far forward: it would cover actors beside its front walls.
	for i in buildings.size():
		objects.append({"depth": iso(buildings[i].get_center()).y, "order": objects.size(), "kind": "building", "index": i})
	objects.append({"depth": iso(player).y, "order": objects.size(), "kind": "player", "index": 0})
	for i in cops.size():
		objects.append({"depth": iso(cops[i]).y, "order": objects.size(), "kind": "cop", "index": i})
	objects.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.depth == b.depth:
			# Buildings first at equal depth, then actors in a fixed order.
			return a.order < b.order
		return a.depth < b.depth)
	for object in objects:
		match object.kind:
			"building": draw_city_building(buildings[object.index])
			"player": draw_actor(player, false)
			"cop": draw_actor(cops[object.index], true, object.index)
	# Keep the thief easy to locate even behind a tall building.
	var marker := iso(player) + Vector2(0, -44)
	polygon([marker + Vector2(-5, -5), marker + Vector2(5, -5), marker + Vector2(0, 1)], CYAN)
	draw_hud()
	if state == "paused":
		draw_pause_screen()
	elif state != "playing":
		draw_overlay()

