extends Node2D

const SIZE := 22
const PERIMETER_INSET := 0.4
const ACTOR_CLEARANCE := 0.23
const COLLISION_SEPARATION := 0.001
const ORIGIN := Vector2(600, 130)
const BANK := Vector2(1.7, 1.7)
const SAFE := Vector2(11, 11)
const HOME := Vector2(20, 20)
const START := Vector2(1.7, 5.7)
const COP_STARTS := [Vector2(20, 2), Vector2(2, 20), Vector2(20, 10)]
const CYAN := Color("67e8f9")
const GOLD := Color("fbbf24")
const GREEN := Color("6ee7b7")
const COP_SPEED := 2.65
const COP_EXCLUSION_RADIUS := 2.15
const BULLET_SPEED := 9.0
const LASERS := [
	[Vector2(6, 2), Vector2(6, 6)],
	[Vector2(2, 6), Vector2(6, 6)],
	[Vector2(18, 14), Vector2(18, 18)],
	[Vector2(14, 18), Vector2(18, 18)]
]
var font: Font = ThemeDB.fallback_font
var buildings: Array[Rect2] = []
var nav := AStarGrid2D.new()
var player := START
var cops: Array[Vector2] = []
var state := "title"
var diamond := false
var checkpoint := false
var lives := 3
var remaining := 150.0
var elapsed := 0.0
var immunity := 0.0
var step_clock := 0.0
var siren_clock := 0.0
var message := "Reach the bank and press E to steal the diamond."
var muted := false
var music_muted := true
var effects_muted := false
var music: Node
var sound_players: Array[AudioStreamPlayer] = []
var sounds: Dictionary = {}
var bullets: Array[Dictionary] = []
var shot_cooldowns: Array[float] = []
var aim_timers: Array[float] = []
var aim_targets: Array[Vector2] = []
var muzzle_flashes: Array[float] = []
var alarm_time := 0.0

func _ready() -> void:
	build_city()
	make_audio()
	reset_game()
	state = "title"
	music = load("res://soundtrack.gd").new()
	add_child(music)
	apply_audio_settings()

func build_city() -> void:
	buildings.clear()
	for x in [3, 7, 11, 15, 19]:
		for y in [3, 7, 11, 15, 19]:
			var block := Rect2(x, y, 1.8, 1.8)
			if block.get_center().distance_to(SAFE) > 4.1 and block.get_center().distance_to(HOME) > 2.6:
				buildings.append(block)
	nav.region = Rect2i(0, 0, SIZE, SIZE)
	nav.cell_size = Vector2.ONE
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	for x in SIZE:
		for y in SIZE:
			var cell := Vector2i(x, y)
			var center := Vector2(cell) + Vector2(0.5, 0.5)
			nav.set_point_solid(cell, blocked(center, 0.0))
			# Prefer routes around the police exclusion zone instead of repeatedly
			# walking into its barrier. Keep edge targets reachable; physical
			# exclusion below remains authoritative even when a target is inside.
			nav.set_point_weight_scale(cell, 1000.0 if center.distance_to(SAFE) < COP_EXCLUSION_RADIUS else 1.0)

func reset_game() -> void:
	assert(valid_cop_spawns(), "Police spawns must be distinct, clear street positions outside sanctuary.")
	player = START
	cops.assign(COP_STARTS)
	bullets.clear()
	shot_cooldowns.clear()
	aim_timers.clear()
	aim_targets.assign(COP_STARTS)
	muzzle_flashes.clear()
	for i in COP_STARTS.size():
		shot_cooldowns.append(1.0 + float(i) * 0.5)
		aim_timers.append(0.0)
		muzzle_flashes.append(0.0)
	alarm_time = 0.0
	diamond = false
	checkpoint = false
	lives = 3
	remaining = 150.0
	elapsed = 0.0
	immunity = 0.0
	step_clock = 0.0
	siren_clock = 0.0
	message = "Reach the bank and press E to steal the diamond."
	state = "playing"
	queue_redraw()

func iso(p: Vector2, height: float = 0.0) -> Vector2:
	return ORIGIN + Vector2((p.x - p.y) * 25.0, (p.x + p.y) * 13.0 - height)

func valid_cop_spawns() -> bool:
	var seen: Array[Vector2] = []
	for spawn in COP_STARTS:
		var cell := Vector2i(spawn.floor())
		if blocked(spawn) or in_safe_zone(spawn) or seen.has(spawn):
			return false
		if not nav.region.has_point(cell) or nav.is_point_solid(cell):
			return false
		seen.append(spawn)
	return true

func blocked(p: Vector2, radius: float = ACTOR_CLEARANCE) -> bool:
	var lower := Vector2.ONE * PERIMETER_INSET
	var upper := Vector2.ONE * (SIZE - PERIMETER_INSET)
	if p.x < lower.x or p.y < lower.y or p.x > upper.x or p.y > upper.y:
		return true
	for block in buildings:
		if block.grow(radius).has_point(p):
			return true
	return false

func in_safe_zone(p: Vector2) -> bool:
	return p.distance_to(SAFE) <= 1.8

func move_actor(pos: Vector2, motion: Vector2) -> Vector2:
	var result := pos
	result.x = sweep_actor_axis(result, motion.x, 0)
	result.y = sweep_actor_axis(result, motion.y, 1)
	return result

func sweep_actor_axis(pos: Vector2, motion: float, axis: int) -> float:
	var destination := clampf(pos[axis] + motion, PERIMETER_INSET, SIZE - PERIMETER_INSET)
	var other_axis := 1 - axis
	# Sweep the entire segment, stopping at the nearest expanded building face.
	# Resolving X then Y preserves wall sliding without tunnelling on large steps.
	for block in buildings:
		var obstacle := block.grow(ACTOR_CLEARANCE)
		if pos[other_axis] < obstacle.position[other_axis] or pos[other_axis] > obstacle.end[other_axis]:
			continue
		if motion > 0.0 and pos[axis] <= obstacle.position[axis] and destination >= obstacle.position[axis]:
			destination = minf(destination, obstacle.position[axis] - COLLISION_SEPARATION)
		elif motion < 0.0 and pos[axis] >= obstacle.end[axis] and destination <= obstacle.end[axis]:
			destination = maxf(destination, obstacle.end[axis] + COLLISION_SEPARATION)
	return clampf(destination, PERIMETER_INSET, SIZE - PERIMETER_INSET)

func cop_path(from: Vector2, to: Vector2) -> Array[Vector2i]:
	var source := Vector2i(from.floor())
	var target := Vector2i(to.floor())
	if not nav.region.has_point(source) or not nav.region.has_point(target):
		return []
	if nav.is_point_solid(source) or nav.is_point_solid(target):
		return []
	return nav.get_id_path(source, target)

func interact() -> void:
	if not diamond and player.distance_to(BANK) < 1.5:
		diamond = true
		message = "ALARM! Armed cops incoming. Dodge bullets and red lasers; SHIFT to outrun them!"
		play_sound("diamond")
	elif diamond and player.distance_to(HOME) < 1.5:
		state = "won"
		play_sound("win")

func catch_player(cause: String = "The police caught you.") -> void:
	if in_safe_zone(player) or immunity > 0.0 or state != "playing":
		return
	lives -= 1
	bullets.clear()
	play_sound("hit")
	if lives <= 0:
		state = "lost"
		message = cause
	else:
		player = SAFE if checkpoint else START
		immunity = 3.0
		message = cause + " One life lost. Diamond kept; protected for 3 seconds."

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if state in ["title", "won", "lost"] and Rect2(375, 513, 450, 66).has_point(get_global_mouse_position()):
			reset_game()
		elif state == "paused" and Rect2(375, 513, 450, 66).has_point(get_global_mouse_position()):
			state = "playing"
		queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_ENTER, KEY_SPACE:
			if state in ["title", "won", "lost"]:
				reset_game()
		KEY_R:
			reset_game()
		KEY_ESCAPE, KEY_P:
			if state == "playing":
				state = "paused"
			elif state == "paused":
				state = "playing"
		KEY_E:
			if state == "playing":
				interact()
		KEY_M:
			muted = not muted
			apply_audio_settings()
		KEY_N:
			music_muted = not music_muted
			apply_audio_settings()
		KEY_V:
			effects_muted = not effects_muted
			apply_audio_settings()
	queue_redraw()

func apply_audio_settings() -> void:
	for audio_player in sound_players:
		audio_player.volume_db = -80.0 if muted or effects_muted else -12.0
	if music != null:
		music.set_muted(muted or music_muted)

func _process(delta: float) -> void:
	if state != "playing":
		queue_redraw()
		return
	delta = minf(delta, 0.05)
	elapsed += delta
	immunity = maxf(0.0, immunity - delta)
	var input := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	var direction := Vector2(input.x + input.y, input.y - input.x).normalized()
	var sprint := Input.is_physical_key_pressed(KEY_SHIFT)
	var old_pos := player
	player = move_actor(player, direction * (3.7 if sprint else 2.8) * delta)
	if player.distance_to(old_pos) > 0.001:
		step_clock -= delta
		if step_clock <= 0:
			play_sound("step")
			step_clock = 0.21 if sprint else 0.31
	if in_safe_zone(player) and not checkpoint:
		checkpoint = true
		message = "SANCTUARY — cops cannot touch you here. Checkpoint saved!"
		play_sound("safe")
	if diamond:
		alarm_time += delta
		remaining = maxf(0.0, remaining - delta)
		if remaining <= 0:
			state = "lost"
			message = "The escape window closed."
		if state == "playing":
			update_cops(delta)
			update_bullets(delta)
			update_lasers()
	queue_redraw()

func update_cops(delta: float) -> void:
	var nearest := 100.0
	for i in cops.size():
		var cop := cops[i]
		var target := player
		if in_safe_zone(player):
			target = SAFE + Vector2.from_angle(float(i) * TAU / cops.size()) * 3.0
		var path := cop_path(cop, target)
		var next := cop
		if not path.is_empty():
			var waypoint := target
			if path.size() > 1:
				waypoint = Vector2(path[1]) + Vector2(0.5, 0.5)
			var speed := COP_SPEED + float(i) * 0.12 + (0.3 if alarm_time >= 45.0 else 0.0)
			var motion := cop.direction_to(waypoint) * minf(speed * delta, cop.distance_to(waypoint))
			next = move_actor(cop, motion)
		if not path.is_empty() and next.distance_to(SAFE) < COP_EXCLUSION_RADIUS:
			next = SAFE + SAFE.direction_to(next) * COP_EXCLUSION_RADIUS
		cops[i] = next
		nearest = minf(nearest, next.distance_to(player))
		if next.distance_to(player) < 0.65:
			catch_player()
		update_cop_gun(i, delta)
	siren_clock -= delta
	if siren_clock <= 0 and nearest < 8.0:
		play_sound("siren")
		siren_clock = 1.3

func clear_shot(from: Vector2, to: Vector2) -> bool:
	var steps := maxi(1, ceili(from.distance_to(to) / 0.12))
	for step in range(steps + 1):
		var point := from.lerp(to, float(step) / steps)
		if blocked(point, 0.08) or in_safe_zone(point):
			return false
	return true

func update_cop_gun(index: int, delta: float) -> void:
	muzzle_flashes[index] = maxf(0.0, muzzle_flashes[index] - delta)
	shot_cooldowns[index] = maxf(0.0, shot_cooldowns[index] - delta)
	if state != "playing" or not diamond or in_safe_zone(player) or immunity > 0.0:
		aim_timers[index] = 0.0
		return
	if aim_timers[index] > 0.0:
		aim_timers[index] = maxf(0.0, aim_timers[index] - delta)
		if aim_timers[index] <= 0.0:
			if clear_shot(cops[index], aim_targets[index]):
				var direction := cops[index].direction_to(aim_targets[index])
				bullets.append({"pos": cops[index], "velocity": direction * BULLET_SPEED, "life": 1.8})
				muzzle_flashes[index] = 0.12
				play_sound("gunshot")
			shot_cooldowns[index] = 1.45 if alarm_time >= 45.0 else 2.0
	elif shot_cooldowns[index] <= 0.0 and cops[index].distance_to(player) < 8.5 and clear_shot(cops[index], player):
		# Lock the aim before firing so the player has time to dodge.
		aim_targets[index] = player
		aim_timers[index] = 0.55

func update_bullets(delta: float) -> void:
	if state != "playing":
		return
	for i in range(bullets.size() - 1, -1, -1):
		var bullet := bullets[i]
		bullet.life -= delta
		var motion: Vector2 = bullet.velocity * delta
		var steps := maxi(1, ceili(motion.length() / 0.1))
		var destroyed: bool = bullet.life <= 0.0
		for step in steps:
			if destroyed:
				break
			bullet.pos += motion / steps
			if blocked(bullet.pos, 0.08) or in_safe_zone(bullet.pos):
				destroyed = true
			elif bullet.pos.distance_to(player) < 0.46:
				destroyed = true
				if immunity <= 0.0 and not in_safe_zone(player):
					catch_player("A police bullet hit you!")
					return
		if destroyed:
			bullets.remove_at(i)

func laser_phase(index: int) -> float:
	return fmod(alarm_time + float(index) * 1.1, 5.0)

func laser_active(index: int) -> bool:
	return diamond and laser_phase(index) >= 2.8

func update_lasers() -> void:
	if state != "playing" or not diamond or immunity > 0.0 or in_safe_zone(player):
		return
	for i in LASERS.size():
		if laser_active(i):
			var closest := Geometry2D.get_closest_point_to_segment(player, LASERS[i][0], LASERS[i][1])
			if closest.distance_to(player) < 0.3:
				catch_player("You crossed an active security laser!")
				return

func make_audio() -> void:
	for i in 8:
		var audio_player := AudioStreamPlayer.new()
		audio_player.volume_db = -12
		add_child(audio_player)
		sound_players.append(audio_player)
	for key in ["step", "siren", "diamond", "safe", "hit", "win", "gunshot"]:
		var duration: float = {"step": 0.07, "siren": 0.8, "diamond": 0.48, "safe": 0.5, "hit": 0.35, "win": 1.2, "gunshot": 0.15}[key]
		var data := PackedByteArray()
		var rate := 22050
		for n in int(duration * rate):
			var t := float(n) / rate
			var frequency := 440.0
			match key:
				"step": frequency = 100.0 - 45.0 * t / duration
				"siren": frequency = 630.0 + 200.0 * sin(t * TAU * 2.0)
				"diamond": frequency = [659.0, 831.0, 988.0][mini(2, int(t * 7))]
				"safe": frequency = 523.0 if t < 0.25 else 784.0
				"hit": frequency = 240.0 - t * 480.0
				"win": frequency = [523.0, 659.0, 784.0, 1047.0][mini(3, int(t * 4))]
				"gunshot": frequency = 180.0 - 120.0 * t / duration
			var envelope := minf(t * 80.0, 1.0) * minf((duration - t) * 20.0, 1.0)
			var sample := sin(TAU * frequency * t) * envelope * 0.35
			if key == "gunshot":
				var noise := sin(float(n) * 127.1 + sin(float(n) * 311.7) * 437.5)
				sample = (noise * 0.65 + sin(TAU * frequency * t) * 0.35) * exp(-t * 28.0) * envelope
			var offset := data.size()
			data.resize(offset + 2)
			data.encode_s16(offset, int(sample * 32767.0))
		var stream := AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = rate
		stream.data = data
		sounds[key] = stream

func play_sound(key: String) -> void:
	if muted or effects_muted or not sounds.has(key):
		return
	for audio_player in sound_players:
		if not audio_player.playing:
			audio_player.stream = sounds[key]
			audio_player.play()
			return

func polygon(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)

func tile(rect: Rect2, color: Color, height: float = 0.0) -> void:
	polygon([iso(rect.position, height), iso(rect.position + Vector2(rect.size.x, 0), height), iso(rect.end, height), iso(rect.position + Vector2(0, rect.size.y), height)], color)

func label_at(text: String, pos: Vector2, size: int, color: Color, centered: bool = false) -> void:
	var offset := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5 if centered else 0.0
	draw_string(font, pos - Vector2(offset, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func ring(center: Vector2, radius: float, color: Color, width: float = 2.0) -> void:
	var points := PackedVector2Array()
	for i in 65:
		points.append(iso(center + Vector2.from_angle(float(i) / 64.0 * TAU) * radius))
	draw_polyline(points, color, width, true)

func draw_diamond(pos: Vector2, scale_value: float = 1.0) -> void:
	var points := [Vector2(-10, -5), Vector2(-5, -11), Vector2(5, -11), Vector2(10, -5), Vector2(0, 9)]
	var vertices: Array = []
	for p in points:
		vertices.append(pos + p * scale_value)
	polygon(vertices, CYAN)
	draw_line(pos + Vector2(-10, -5) * scale_value, pos + Vector2(10, -5) * scale_value, Color.WHITE, 1)
	draw_line(pos + Vector2(-5, -11) * scale_value, pos + Vector2(0, 9) * scale_value, Color("0891b2"), 1)
	draw_line(pos + Vector2(5, -11) * scale_value, pos + Vector2(0, 9) * scale_value, Color("0891b2"), 1)

func draw_actor(pos: Vector2, cop: bool, index: int = 0) -> void:
	var screen := iso(pos)
	draw_ellipse_shadow(screen)
	var bob := sin(elapsed * 12.0 + index) * 1.5
	var coat := Color("3b82f6") if cop else Color("a78bfa")
	if not cop and immunity > 0 and int(elapsed * 10) % 2 == 0:
		coat = Color.WHITE
	draw_line(screen + Vector2(-4, -6), screen + Vector2(-5, 0), Color("101827"), 4)
	draw_line(screen + Vector2(4, -6), screen + Vector2(5, 0), Color("101827"), 4)
	draw_rect(Rect2(screen + Vector2(-8, -21 + bob), Vector2(16, 15)), coat)
	draw_circle(screen + Vector2(0, -26 + bob), 7, Color("efc8a1"))
	draw_rect(Rect2(screen + Vector2(-8, -33 + bob), Vector2(16, 6)), Color("172554") if cop else Color("232036"))
	if cop:
		draw_circle(screen + Vector2(4, -17 + bob), 2, GOLD)
		draw_circle(screen + Vector2(-10, -25), 3, Color("ef4444") if sin(elapsed * 10 + index) > 0 else CYAN)
		var target := aim_targets[index] if aim_timers[index] > 0 else player
		var facing := (iso(target) - iso(pos)).normalized()
		var hand := screen + Vector2(0, -15 + bob) + facing * 8.0
		draw_line(hand - facing * 3, hand + facing * 10, Color("0a101b"), 6)
		draw_line(hand, hand + facing * 10, Color("94a3b8"), 3)
		if muzzle_flashes[index] > 0:
			draw_circle(hand + facing * 14, 6, GOLD)
			draw_circle(hand + facing * 14, 3, Color.WHITE)
	else:
		draw_rect(Rect2(screen + Vector2(-7, -28 + bob), Vector2(14, 4)), Color("161324"))
		if diamond:
			draw_circle(screen + Vector2(10, -12), 7, Color("725437"))
			draw_diamond(screen + Vector2(11, -19), 0.55)

func draw_ellipse_shadow(pos: Vector2) -> void:
	polygon([pos + Vector2(-11, 0), pos + Vector2(0, -5), pos + Vector2(11, 0), pos + Vector2(0, 5)], Color(0, 0, 0, 0.4))

func draw_building(block: Rect2, index: int) -> void:
	var h := 29.0 + float(index % 3) * 10.0
	var a := block.position
	var b := a + Vector2(block.size.x, 0)
	var c := block.end
	var d := a + Vector2(0, block.size.y)
	polygon([iso(d), iso(c), iso(c, h), iso(d, h)], Color("22354e"))
	polygon([iso(b), iso(c), iso(c, h), iso(b, h)], Color("17263d"))
	tile(block, Color("3c506c"), h)
	tile(block.grow(-0.22), Color("293b55"), h + 1)
	for n in 3:
		var w := iso(d.lerp(c, (n + 0.5) / 3.0), h * 0.5)
		draw_line(w + Vector2(-3, 0), w + Vector2(3, 3), Color("e8bc70"), 3)

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1200, 840), Color("080f20"))
	for x in SIZE:
		for y in SIZE:
			var road := x % 4 <= 1 or y % 4 <= 1
			var color := Color("1e3045") if road else Color("293c50")
			if (x + y) % 2 == 0:
				color = color.lightened(0.025)
			tile(Rect2(x, y, 0.98, 0.98), color)
	# The route and city use mirrored streets on both sides of the sanctuary.
	for i in range(3, 20):
		if i % 2 == 0:
			draw_circle(iso(Vector2(i, i)), 2, Color("69809a"))
	tile(Rect2(0.5, 0.5, 2.6, 2.6), Color("65583c"))
	tile(Rect2(18.6, 18.6, 2.8, 2.8), Color("245749"))
	for r in [1.8, 1.6]:
		ring(SAFE, r, GREEN if r == 1.8 else Color("24574c"), 3)
	label_at("+", iso(SAFE) + Vector2(0, 8), 35, GREEN, true)
	label_at("SANCTUARY", iso(SAFE) + Vector2(0, -47), 17, GREEN, true)
	label_at("POLICE CANNOT ENTER", iso(SAFE) + Vector2(0, -29), 11, GREEN, true)
	label_at("BANK", iso(BANK) + Vector2(0, -43), 20, GOLD, true)
	if not diamond:
		draw_diamond(iso(BANK) + Vector2(0, -14 + sin(elapsed * 3) * 3), 1.15)
	else:
		label_at("ALARM", iso(BANK) + Vector2(0, -13), 14, Color("fb7185"), true)
	label_at("HIDEOUT", iso(HOME) + Vector2(0, -29), 19, GREEN, true)
	label_at("E  /  DELIVER", iso(HOME) + Vector2(0, -10), 11, GREEN, true)
	for i in LASERS.size():
		var a := iso(LASERS[i][0], 5)
		var b := iso(LASERS[i][1], 5)
		var active := laser_active(i)
		var warning := diamond and laser_phase(i) >= 2.0 and not active
		var color := Color("fb475c") if active else (GOLD if warning else Color("526278"))
		if active:
			draw_line(a, b, Color(1, 0.1, 0.2, 0.16), 10)
			draw_line(a, b, color, 3)
		elif warning:
			draw_dashed_line(a, b, color, 2, 6)
		else:
			draw_dashed_line(a, b, color, 1, 3)
		draw_circle(a, 4, color)
		draw_circle(b, 4, color)
	for i in cops.size():
		if aim_timers[i] > 0 and state == "playing":
			draw_dashed_line(iso(cops[i], 15), iso(aim_targets[i], 15), GOLD, 1.5, 6)
			ring(aim_targets[i], 0.4, GOLD, 1)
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
			"building": draw_building(buildings[object.index], object.index)
			"player": draw_actor(player, false)
			"cop": draw_actor(cops[object.index], true, object.index)
	for bullet in bullets:
		var pos: Vector2 = bullet.pos
		var direction: Vector2 = bullet.velocity.normalized()
		draw_line(iso(pos - direction * 0.38, 15), iso(pos, 15), GOLD, 4, true)
		draw_circle(iso(pos, 15), 2, Color.WHITE)
	# Keep the thief easy to locate even behind a tall building.
	var marker := iso(player) + Vector2(0, -44)
	polygon([marker + Vector2(-5, -5), marker + Vector2(5, -5), marker + Vector2(0, 1)], CYAN)
	draw_hud()
	if state != "playing":
		draw_overlay()

func draw_hud() -> void:
	draw_rect(Rect2(0, 0, 1200, 96), Color("101b30"))
	label_at("DIAMOND HEIST", Vector2(34, 42), 29, Color.WHITE)
	label_at("HIGH ALERT  /  FASTER COPS + GUNFIRE" if alarm_time >= 45.0 else "ARMED PURSUIT  /  DODGE BULLETS + LASERS", Vector2(35, 67), 11, Color("fb7185") if alarm_time >= 45 else Color("8da6c5"))
	label_at("LIVES  " + str(lives) + " / 3", Vector2(465, 39), 18, Color("fda4af"))
	label_at("DIAMOND  " + ("SECURED" if diamond else "IN BANK"), Vector2(465, 65), 14, CYAN)
	label_at("ESCAPE  %02d:%02d" % [int(remaining) / 60, int(remaining) % 60], Vector2(735, 40), 24, GOLD)
	label_at("REACH THE HIDEOUT" if diamond else "TIMER STARTS AT THE HEIST", Vector2(735, 65), 11, Color("8da6c5"))
	label_at("M  " + ("ALL MUTED" if muted else "AUDIO ON"), Vector2(1030, 28), 12, GREEN)
	label_at("N  MUSIC " + ("OFF" if muted or music_muted else "ON"), Vector2(1030, 49), 12, Color("8da6c5"))
	label_at("V  SFX " + ("OFF" if muted or effects_muted else "ON"), Vector2(1030, 70), 12, Color("8da6c5"))
	draw_rect(Rect2(30, 730, 1140, 80), Color("132239"))
	var current_message := message
	if in_safe_zone(player):
		current_message = "SAFE ZONE — police and bullets cannot enter. Checkpoint saved."
	elif player.distance_to(BANK) < 1.5 and not diamond:
		current_message = "Press E to steal the diamond. This will alert all three cops!"
	elif player.distance_to(HOME) < 1.5 and diamond:
		current_message = "Press E to deliver the diamond and finish the heist!"
	label_at(current_message, Vector2(50, 759), 17, GREEN if in_safe_zone(player) else Color.WHITE)
	label_at("WASD / ARROWS  Move       SHIFT  Run       E  Steal / deliver       R  Restart       P / ESC  Pause", Vector2(50, 790), 14, Color("9fb3cc"))

func draw_overlay() -> void:
	draw_rect(Rect2(0, 96, 1200, 634), Color(0.015, 0.025, 0.06, 0.89))
	draw_rect(Rect2(275, 205, 650, 395), Color("15243c"))
	draw_line(Vector2(275, 205), Vector2(925, 205), CYAN, 3)
	var title := "ONE DIAMOND. ONE WAY OUT."
	var subtitle := "Steal the jewel. Cross the city. Make it home."
	if state == "won":
		title = "HEIST COMPLETE"
		subtitle = "Diamond delivered!  %d lives left  /  %d seconds to spare" % [lives, int(remaining)]
	elif state == "lost":
		title = "BUSTED"
		subtitle = message
	elif state == "paused":
		title = "TAKE A BREATHER"
		subtitle = "The city is paused."
	draw_diamond(Vector2(600, 259), 2.0)
	label_at(title, Vector2(600, 327), 28, Color.WHITE, true)
	label_at(subtitle, Vector2(600, 363), 17, CYAN, true)
	label_at("01   SHIFT to run. Dodge gold aim lines and bullets.", Vector2(320, 402), 16, GOLD)
	label_at("02   Red lasers hurt! Cross when off; gold means warning.", Vector2(320, 434), 16, Color("fda4af"))
	label_at("03   Sanctuary blocks bullets and saves your checkpoint.", Vector2(320, 466), 16, GREEN)
	label_at("E: steal at BANK / deliver at HIDEOUT. One hit = one life.", Vector2(320, 495), 15, CYAN)
	var hovered := Rect2(375, 513, 450, 66).has_point(get_global_mouse_position())
	draw_style_box(_button_style(hovered), Rect2(375, 513, 450, 66))
	label_at("RESUME GAME" if state == "paused" else "PLAY NOW", Vector2(600, 544), 22, Color("081020"), true)
	label_at("Click here or press " + ("P / ESC" if state == "paused" else "ENTER"), Vector2(600, 566), 13, Color("17344c"), true)

func _button_style(hovered: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color.WHITE if hovered else CYAN
	style.set_corner_radius_all(8)
	return style
