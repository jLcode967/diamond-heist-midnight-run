extends RefCounted
## Team approach planning on a police grid with hard sanctuary exclusion.

enum Role { DIRECT, INTERCEPTOR, FLANKER }
const ROLES := [Role.DIRECT, Role.INTERCEPTOR, Role.FLANKER]
const REPLAN_INTERVAL := 0.35
const EARLY_REPLAN_MIN := 0.12
const LEAD_SECONDS := 0.9
const JOIN_DISTANCE := 6.5
const LEAVE_DISTANCE := 7.25
const INITIAL_RADIUS := 2.6
const FINAL_RADIUS := 1.5
const COMPRESSION_SECONDS := 1.6
const MAX_DETOUR := 2.0
const PRESS_DISTANCE := 1.6
const HANDOFF_ADVANTAGE := 0.30
const SAMPLE_STEP := 0.15
const MAX_INTERCEPT_TIME := 2.4
const CONTACT_ALLOWANCE := 0.35
const TRAIL_LIFETIME := 34.0
const REPEAT_HORIZON := 7.2
const COMMIT_MIN := 0.8
const COMMIT_LATE := 0.25
const EDGE_LANE := 0.75
const EDGE_BAND := 1.9
const TAIL_PRESSURE_SECONDS := 1.0
const OVERLAP_WEIGHT := 0.65
const ASSIGNMENTS := [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]
const STOP_SPEED := 0.1
const SANCTUARY_GRID_MARGIN := 0.36

var grid := AStarGrid2D.new()
var velocity := Vector2.ZERO
var routes: Array[PackedVector2Array] = []
var targets: Array[Vector2] = []
var cursors: Array[int] = []
var plan_age := REPLAN_INTERVAL
var planned_heading := Vector2.ZERO
var planned_guarding := false
var coordinated := false
var formation_time := 0.0
var formation_radius := INITIAL_RADIUS
var orientation := 0.0
var assigned_slots: Array[int] = [-1, -1, -1]
var pressing: Array[bool] = [false, false, false]
var primary_officer := -1
var cutoff_officer := -1
var cutoff_kind := ""
var cutoff_eta := 0.0
var cutoff_window := 0.0
var trail_clock := 0.0
var trail_cells: Array[Vector2i] = []
var trail_times: Array[float] = []
var approaches: Array[Dictionary] = [{}, {}, {}]
var overlap_seconds := 0.0
var primary_until := 0.0

func build(game: Node) -> void:
	grid.region = game.nav.region
	grid.cell_size = Vector2.ONE
	grid.offset = Vector2(0.5, 0.5)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in game.SIZE:
		for y in game.SIZE:
			var cell := Vector2i(x, y)
			var center := grid.get_point_position(cell)
			grid.set_point_solid(cell, game.blocked(center)
				or center.distance_to(game.SAFE) < game.COP_EXCLUSION_RADIUS + SANCTUARY_GRID_MARGIN)
	clear()

func clear() -> void:
	velocity = Vector2.ZERO
	routes.clear()
	targets.clear()
	cursors.clear()
	plan_age = REPLAN_INTERVAL
	planned_heading = Vector2.ZERO
	planned_guarding = false
	primary_officer = -1
	clear_approaches()
	clear_cutoff()
	trail_clock = 0.0
	trail_cells.clear()
	trail_times.clear()
	reset_formation()

func record_displacement(displacement: Vector2, delta: float) -> void:
	velocity = displacement / delta if delta > 0.0 else Vector2.ZERO

func update_routes(game: Node, delta: float) -> void:
	plan_age += delta
	var heading := velocity.normalized() if velocity.length() > STOP_SPEED else Vector2.ZERO
	var guarding: bool = game.player.distance_to(game.SAFE) <= game.COP_EXCLUSION_RADIUS
	if guarding != planned_guarding:
		clear_approaches()
		trail_cells.clear()
		trail_times.clear()
	if not guarding:
		remember_cell(game.player, delta)
	var turned := heading.is_zero_approx() != planned_heading.is_zero_approx()
	if heading != Vector2.ZERO and planned_heading != Vector2.ZERO:
		turned = heading.dot(planned_heading) < 0.6
	if routes.size() == ROLES.size() and plan_age < REPLAN_INTERVAL and guarding == planned_guarding:
		if not turned or plan_age < EARLY_REPLAN_MIN:
			return
	if turned or guarding != planned_guarding:
		clear_cutoff()
	var elapsed := plan_age
	plan_age = 0.0
	planned_heading = heading
	planned_guarding = guarding
	if guarding:
		primary_officer = -1
		clear_cutoff()
		reset_formation()
		routes.clear()
		targets.clear()
		for i in ROLES.size():
			var route := guard_route(game, i)
			routes.append(route)
			targets.append(route[-1] if not route.is_empty() else game.cops[i])
	else:
		plan_team(game, heading, elapsed)
	cursors.assign([0, 0, 0])

func reset_formation() -> void:
	coordinated = false
	formation_time = 0.0
	formation_radius = INITIAL_RADIUS
	assigned_slots.fill(-1)
	pressing.fill(false)

func guard_route(game: Node, index: int) -> PackedVector2Array:
	var angle := float(index) * TAU / ROLES.size()
	for offset in [0.0, PI / 3.0, -PI / 3.0]:
		var point: Vector2 = game.SAFE + Vector2.from_angle(angle + offset) * 3.2
		var route := route_to(game, game.cops[index], point)
		if not route.is_empty():
			return route
	return PackedVector2Array()

func plan_team(game: Node, heading: Vector2, elapsed: float) -> void:
	var player: Vector2 = game.player
	var previous_targets := targets.duplicate()
	var direct: Array[PackedVector2Array] = []
	var lengths: Array[float] = []
	var participants := 0
	var limit := LEAVE_DISTANCE if coordinated else JOIN_DISTANCE
	for i in ROLES.size():
		var route := route_to(game, game.cops[i], player)
		direct.append(route)
		var cost := route_length(game.cops[i], route)
		lengths.append(cost)
		if cost <= limit:
			participants += 1

	var prior_cutoff := cutoff_officer
	var prior_point := targets[prior_cutoff] if prior_cutoff >= 0 else Vector2.INF
	var prior_routes := routes.duplicate()
	var prior_cursors := cursors.duplicate()
	track_convergence(game, heading, elapsed, prior_routes, prior_cursors)
	if primary_officer < 0 or trail_clock >= primary_until or lengths[primary_officer] == INF:
		select_primary(game, lengths)
	clear_cutoff()
	routes.assign(direct)
	targets.clear()
	for i in ROLES.size():
		targets.append(direct[i][-1] if not direct[i].is_empty() else game.cops[i])
	var edge := perimeter_side(game, player, heading)
	var predictions: Array[Dictionary] = []
	if heading != Vector2.ZERO:
		predictions = predict_junctions(game, player, heading)
	var repeated := predictions.any(func(candidate: Dictionary) -> bool: return candidate.kind == "loop")
	var committed := approaches.any(func(approach: Dictionary) -> bool: return not approach.is_empty())
	if heading != Vector2.ZERO and primary_officer >= 0 and (edge >= 0 or repeated
			or overlap_seconds >= TAIL_PRESSURE_SECONDS or committed):
		var forecast: Array[Dictionary] = []
		forecast.assign(predictions)
		if edge >= 0:
			forecast.append_array(perimeter_forecast(game, player, heading, edge))
		assign_approaches(game, player, heading, forecast, direct, prior_routes, prior_cursors)
		if edge >= 0 or repeated or approaches.any(func(approach: Dictionary) -> bool: return not approach.is_empty()):
			reset_formation()
			return
	else:
		clear_approaches(false)
	if heading != Vector2.ZERO and primary_officer >= 0:
		plan_cutoff(game, player, heading, direct, predictions, prior_cutoff, prior_point)
	if participants < 2:
		reset_formation()
		return

	var desired := player.direction_to(game.cops[Role.INTERCEPTOR]).angle() if heading == Vector2.ZERO else heading.angle()
	if not coordinated:
		orientation = desired
	else:
		formation_time += elapsed
		if heading != Vector2.ZERO:
			orientation = rotate_toward(orientation, desired, PI / 5.0)
	coordinated = true
	formation_radius = lerpf(INITIAL_RADIUS, FINAL_RADIUS, minf(formation_time / COMPRESSION_SECONDS, 1.0))

	for i in ROLES.size():
		# Arriving at an assigned post leads into contact pressure. Do not keep
		# sending the same officer back out to a slot it has just approached.
		if lengths[i] > 3.5:
			pressing[i] = false
		if lengths[i] <= PRESS_DISTANCE or (assigned_slots[i] >= 0 and previous_targets.size() == 3
			and game.cops[i].distance_to(previous_targets[i]) <= 0.6):
			pressing[i] = true

	var lead := Vector2.ZERO if heading == Vector2.ZERO else (velocity * LEAD_SECONDS).limit_length(formation_radius * 0.35)
	var slots: Array[Vector2] = []
	var tails: Array[PackedVector2Array] = []
	for slot in 3:
		var angle := orientation + float(slot) * TAU / 3.0
		var point := Vector2.INF
		var tail := PackedVector2Array()
		# Try nearby angles around each 120-degree sector. Preserve spacing and
		# require a path from the position into actual pursuit.
		for offset in [0.0, PI / 6.0, -PI / 6.0]:
			var candidate := player + lead + Vector2.from_angle(angle + offset) * formation_radius
			if slots.any(func(other: Vector2) -> bool: return other.distance_to(candidate) < 0.85):
				continue
			tail = route_to(game, candidate, player)
			if tail.is_empty():
				continue
			point = candidate
			break
		slots.append(point)
		tails.append(tail)

	var options: Array[Array] = []
	var costs: Array[Array] = []
	for i in 3:
		var row: Array[PackedVector2Array] = []
		var cost_row: Array[float] = []
		for slot in 3:
			var route := PackedVector2Array()
			var cost := INF
			if lengths[i] <= limit and not pressing[i] and slots[slot].is_finite() and i != cutoff_officer:
				if heading != Vector2.ZERO and i == primary_officer:
					row.append(route)
					cost_row.append(cost)
					continue
				var approach := route_to(game, game.cops[i], slots[slot])
				if not approach.is_empty() and approach[-1].is_equal_approx(slots[slot]):
					cost = route_length(game.cops[i], approach) + route_length(slots[slot], tails[slot])
					if cost <= lengths[i] + MAX_DETOUR:
						route = approach
						route.append_array(tails[slot])
					else:
						cost = INF
			row.append(route)
			cost_row.append(cost)
		options.append(row)
		costs.append(cost_row)

	var best: Array = []
	var best_cost := INF
	for assignment in ASSIGNMENTS:
		var score := 0.0
		var chosen: Array[PackedVector2Array] = []
		for i in 3:
			var slot: int = assignment[i]
			var candidate: PackedVector2Array = options[i][slot]
			chosen.append(candidate)
			if candidate.is_empty():
				# An unavailable sector leaves the direct path intact.
				score += MAX_DETOUR + 0.8 if lengths[i] <= limit and not pressing[i] else 0.0
			else:
				score += costs[i][slot] - lengths[i]
				if i == Role.INTERCEPTOR and slot == 0:
					score -= 0.30
				if i == primary_officer:
					score += 0.15 * route_length(slots[slot], tails[slot])
				if i == Role.FLANKER and slot != 0:
					score -= 0.15
				if heading != Vector2.ZERO and primary_officer >= 0 and i != primary_officer:
					score += OVERLAP_WEIGHT * route_overlap(game.cops[i], candidate,
						game.cops[primary_officer], routes[primary_officer])
				if assigned_slots[i] == slot:
					score -= 0.25
				for j in i:
					score += OVERLAP_WEIGHT * route_overlap(game.cops[i], candidate, game.cops[j], chosen[j])
		if score < best_cost:
			best_cost = score
			best = assignment
	for i in 3:
		var slot: int = best[i]
		var route: PackedVector2Array = options[i][slot]
		assigned_slots[i] = -1
		if not route.is_empty():
			routes[i] = route
			targets[i] = slots[slot]
			assigned_slots[i] = slot

func select_primary(game: Node, lengths: Array[float]) -> void:
	var best := -1
	var earliest := INF
	for i in 3:
		var eta := lengths[i] / officer_speed(game, i)
		if eta < earliest:
			earliest = eta
			best = i
	if primary_officer < 0 or best < 0 or earliest + HANDOFF_ADVANTAGE < lengths[primary_officer] / officer_speed(game, primary_officer):
		primary_officer = best

func clear_cutoff() -> void:
	cutoff_officer = -1
	cutoff_kind = ""
	cutoff_eta = 0.0
	cutoff_window = 0.0

func clear_approaches(reset_overlap: bool = true) -> void:
	approaches.assign([{}, {}, {}])
	primary_until = 0.0
	if reset_overlap:
		overlap_seconds = 0.0

func track_convergence(game: Node, heading: Vector2, elapsed: float,
		previous: Array[PackedVector2Array], offsets: Array[int]) -> void:
	var trailing := heading != Vector2.ZERO
	var same_lane := 0
	for cop: Vector2 in game.cops:
		var offset: Vector2 = cop - game.player
		if offset.dot(heading) < -0.1 and absf(offset.cross(heading)) < 1.1:
			same_lane += 1
	trailing = trailing and same_lane == 3
	var overlap := 0.0
	if previous.size() == 3 and offsets.size() == 3:
		for i in 3:
			for j in i:
				overlap += route_overlap(game.cops[i], previous[i].slice(offsets[i]),
					game.cops[j], previous[j].slice(offsets[j]))
	overlap_seconds = clampf(overlap_seconds + (elapsed if trailing or overlap / 3.0 >= 0.40 else -elapsed),
		0.0, 3.0)

func perimeter_side(game: Node, point: Vector2, heading: Vector2) -> int:
	var low := EDGE_BAND
	var high: float = game.SIZE - low
	if absf(heading.x) > 0.9:
		if point.y <= low:
			return 0
		if point.y >= high:
			return 2
	elif absf(heading.y) > 0.9:
		if point.x >= high:
			return 1
		if point.x <= low:
			return 3
	return -1

func perimeter_forecast(game: Node, player: Vector2, heading: Vector2, side: int) -> Array[Dictionary]:
	var clockwise := [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]
	var turn := 1 if heading.dot(clockwise[side]) > 0.0 else -1
	var forward: Vector2 = clockwise[side] * turn
	var far_edge: float = game.SIZE - EDGE_LANE
	var position := player
	var speed := velocity.length()
	var candidates: Array[Dictionary] = []
	var last_cell := Vector2i(-1, -1)
	const FORECAST_STEP := 0.30
	for sample in range(1, roundi(REPEAT_HORIZON / FORECAST_STEP) + 1):
		var budget := speed * FORECAST_STEP
		var axis := 0 if forward.x != 0.0 else 1
		var limit := far_edge if forward[axis] > 0.0 else EDGE_LANE
		var to_corner := maxf(0.0, (limit - position[axis]) * forward[axis])
		var corner: Vector2 = position + forward * minf(budget, to_corner)
		var next := corner
		if budget > to_corner:
			side = posmod(side + turn, 4)
			forward = clockwise[side] * turn
			next += forward * (budget - to_corner)
		# The corner is a hypothesis. Stop forecasting if the actual map
		# cannot support the projected lane or its transition.
		# Check both legs separately so the geometry check follows the turn.
		if not clear_leg(game, position, corner) or not clear_leg(game, corner, next):
			break
		position = next
		var cell := Vector2i(position.floor())
		if sample >= 3 and cell != last_cell and junction(cell):
			candidates.append({"point": position, "time": sample * FORECAST_STEP, "kind": "perimeter"})
			last_cell = cell
	return candidates

func assign_approaches(game: Node, player: Vector2, heading: Vector2, forecast: Array[Dictionary],
		direct: Array[PackedVector2Array], previous: Array[PackedVector2Array], offsets: Array[int]) -> void:
	var reserved: Array[Vector2] = []
	var active: Array[int] = []
	for i in 3:
		var plan := approaches[i]
		if plan.is_empty() or i == primary_officer:
			approaches[i] = {}
			continue
		var point: Vector2 = plan.point
		var age: float = trail_clock - plan.started
		var gap := player.distance_to(point)
		var route := previous[i].slice(offsets[i])
		var arrived := point.distance_to(game.cops[i]) < 0.12
		var seen := forecast.any(func(candidate: Dictionary) -> bool:
			return (point.distance_to(candidate.point) < 1.25
				and absf(trail_clock + candidate.time - float(plan.crossing)) < 1.5))
		# Keep a reachable route through short forecast changes (such as a
		# corner), but release a passed post, reversal, stalled route or expiry.
		var eta := 0.0 if arrived else route_length(game.cops[i], route) / officer_speed(game, i)
		var viable := trail_clock < float(plan.crossing) + COMMIT_LATE and gap > 0.95
		viable = viable and eta <= float(plan.crossing) - trail_clock + 0.65
		viable = viable and (seen or (age < COMMIT_MIN and heading.dot(plan.heading) > -0.5))
		if not viable:
			approaches[i] = {}
			continue
		routes[i] = PackedVector2Array() if arrived else route
		targets[i] = point
		reserved.append(point)
		active.append(i)

	# Choose the strongest opening first, then price overlap with that route
	# for the second officer. The direct pursuer never gets an approach post.
	for assignment in range(active.size(), 2):
		var best := {}
		var best_score := -INF
		for i in 3:
			if i == primary_officer or i in active:
				continue
			var from: Vector2 = game.cops[i]
			var speed := officer_speed(game, i)
			for candidate in forecast:
				var point: Vector2 = candidate.point
				var crossing: float = candidate.time
				if crossing < 0.8 or point.distance_to(player) < 1.3 or reserved.any(
						func(other: Vector2) -> bool: return other.distance_to(point) < 1.8):
					continue
				if from.distance_to(point) > (crossing + COMMIT_LATE) * speed + CONTACT_ALLOWANCE:
					continue
				var route := route_to(game, from, point)
				if route.is_empty() or not route[-1].is_equal_approx(point):
					continue
				var eta := route_length(from, route) / speed
				var lead := crossing - eta
				if lead < -COMMIT_LATE or lead > 2.6:
					continue
				var shared := route_overlap(from, route, game.cops[primary_officer], direct[primary_officer])
				var diverges := route_overlap(from, route, from, direct[i])
				if shared > 0.75 or (diverges > 0.79 and (from - player).dot(heading) < 0.0):
					continue
				for other in active:
					shared += route_overlap(from, route, game.cops[other], routes[other])
				var score := -0.16 * crossing - absf(lead - 0.55) * 0.55 - shared
				score += 0.35 if candidate.kind == "loop" else 0.0
				if score > best_score:
					best_score = score
					best = {"officer": i, "point": point, "route": route, "eta": eta,
						"time": crossing, "kind": candidate.kind}
		if best.is_empty():
			break
		var i: int = best.officer
		routes[i] = best.route
		targets[i] = best.point
		approaches[i] = {"point": best.point, "started": trail_clock,
			"crossing": trail_clock + float(best.time), "heading": heading, "kind": best.kind}
		reserved.append(best.point)
		active.append(i)
		if active.size() == 1:
			primary_until = trail_clock + COMMIT_MIN
	if not active.is_empty():
		cutoff_officer = active[0]
		var plan := approaches[cutoff_officer]
		cutoff_kind = plan.kind
		cutoff_eta = 0.0 if routes[cutoff_officer].is_empty() else route_length(
			game.cops[cutoff_officer], routes[cutoff_officer]) / officer_speed(game, cutoff_officer)
		cutoff_window = maxf(0.0, float(plan.crossing) - trail_clock)

func remember_cell(position: Vector2, delta: float) -> void:
	trail_clock += delta
	while not trail_times.is_empty() and trail_clock - trail_times[0] > TRAIL_LIFETIME:
		trail_cells.pop_front()
		trail_times.pop_front()
	if not position.is_finite():
		return
	var cell := Vector2i(position.floor())
	if grid.is_in_boundsv(cell) and (trail_cells.is_empty() or trail_cells[-1] != cell):
		trail_cells.append(cell)
		trail_times.append(trail_clock)

func junction(cell: Vector2i) -> bool:
	var open := 0
	for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var adjacent: Vector2i = cell + offset
		if grid.is_in_boundsv(adjacent) and not grid.is_point_solid(adjacent):
			open += 1
	return open >= 3

func predict_junctions(game: Node, player: Vector2, heading: Vector2) -> Array[Dictionary]:
	var points: Array[Dictionary] = []
	var seen := {}
	var speed := velocity.length()
	var cell := Vector2i(player.floor())
	# A repeat on the same heading, with a meaningful intervening circuit, gives
	# a likely next turn even when a straight projection would miss it.
	for i in range(trail_cells.size() - 6, -1, -1):
		if trail_cells[i] != cell or trail_clock - trail_times[i] < 2.0:
			continue
		if (Vector2(trail_cells[i + 1] - cell).normalized()).dot(heading) < 0.5:
			continue
		var distinct := {}
		for j in range(i, trail_cells.size()):
			distinct[trail_cells[j]] = true
		if distinct.size() < 5:
			continue
		var prev := player
		var distance := 0.0
		for j in range(i + 1, trail_cells.size() - 1):
			var next := trail_cells[j]
			var point := grid.get_point_position(next)
			distance += prev.distance_to(point)
			prev = point
			var eta := distance / speed
			if eta > REPEAT_HORIZON:
				break
			if eta >= 0.55 and junction(next):
				points.append({"point": point, "time": eta, "kind": "loop"})
				seen[next] = true
				if points.size() == 10:
					break
		break
	var predicted := player
	for step in range(1, roundi(MAX_INTERCEPT_TIME / SAMPLE_STEP) + 1):
		var next: Vector2 = game.move_actor(predicted, velocity * SAMPLE_STEP)
		if next.distance_to(predicted) < speed * SAMPLE_STEP * 0.5:
			break
		predicted = next
		var next_cell := Vector2i(predicted.floor())
		var eta := step * SAMPLE_STEP
		if eta >= 0.55 and junction(next_cell) and not seen.has(next_cell):
			points.append({"point": predicted, "time": eta, "kind": "junction"})
			seen[next_cell] = true
			if points.size() >= 14:
				break
	return points

func plan_cutoff(game: Node, player: Vector2, heading: Vector2, direct: Array[PackedVector2Array],
		predictions: Array[Dictionary], prior_officer: int, prior_point: Vector2) -> void:
	var best_score := -INF
	var best_route := PackedVector2Array()
	var best_point := Vector2.ZERO
	for candidate in predictions:
		var point: Vector2 = candidate.point
		if point.distance_to(player) < 1.25:
			continue
		var player_time: float = candidate.time
		for i in 3:
			if i == primary_officer:
				continue
			var from: Vector2 = game.cops[i]
			# Cheap lower bound before asking AStar.
			var speed := officer_speed(game, i)
			if from.distance_to(point) - CONTACT_ALLOWANCE > player_time * speed:
				continue
			var approach := route_to(game, from, point)
			if approach.is_empty() or not approach[-1].is_equal_approx(point):
				continue
			var eta := maxf(0.0, route_length(from, approach) - CONTACT_ALLOWANCE) / speed
			if eta > player_time:
				continue
			var overlap := route_overlap(from, approach, game.cops[primary_officer], direct[primary_officer])
			if overlap > 0.8 and (from - player).dot(heading) < 0.0:
				continue
			var tail := route_to(game, point, player)
			if tail.is_empty():
				continue
			var score := player_time - eta - OVERLAP_WEIGHT * overlap
			score += 0.35 if candidate.kind == "loop" else 0.0
			if i == prior_officer and point.distance_to(prior_point) < 0.85:
				score += 0.20
			# Favor an arrival near the predicted crossing time. All paths have
			# a continuation, so an early arrival never camps at an old post.
			score -= maxf(0.0, player_time - eta - 0.8)
			if score > best_score:
				best_score = score
				best_route = approach
				best_route.append_array(tail)
				best_point = point
				cutoff_officer = i
				cutoff_kind = candidate.kind
				cutoff_eta = eta
				cutoff_window = player_time
	if cutoff_officer >= 0:
		routes[cutoff_officer] = best_route
		targets[cutoff_officer] = best_point

func route_overlap(from_a: Vector2, a: PackedVector2Array, from_b: Vector2, b: PackedVector2Array) -> float:
	var prefix_a := prefix_cells(from_a, a)
	var prefix_b := prefix_cells(from_b, b)
	var shared := 0
	for cell in prefix_a:
		if prefix_b.has(cell):
			shared += 1
	return float(shared) / maxi(1, prefix_a.size() + prefix_b.size() - shared)

func prefix_cells(from: Vector2, route: PackedVector2Array) -> Dictionary:
	var result := {}
	var covered := 0.0
	for point in route:
		var length := from.distance_to(point)
		var sample := 0.5
		while sample < length and covered + sample <= 4.0:
			result[Vector2i(from.move_toward(point, sample).floor())] = true
			sample += 0.5
		covered += length
		if covered > 4.0:
			break
		result[Vector2i(point.floor())] = true
		from = point
	return result

func officer_speed(game: Node, index: int) -> float:
	return game.COP_SPEED + float(index) * 0.12

func route_length(from: Vector2, route: PackedVector2Array) -> float:
	if route.is_empty():
		return INF
	var length := 0.0
	for point in route:
		length += from.distance_to(point)
		from = point
	return length

func route_to(game: Node, from: Vector2, to: Vector2) -> PackedVector2Array:
	var route := PackedVector2Array()
	if not to.is_finite() or not from.is_finite() or game.blocked(to) or game.blocked(from):
		return route
	if minf(to.distance_to(game.SAFE), from.distance_to(game.SAFE)) < game.COP_EXCLUSION_RADIUS:
		return route
	var start := entry_cell(game, from, true)
	var goal := entry_cell(game, to, false)
	if not grid.is_in_boundsv(start) or not grid.is_in_boundsv(goal):
		return route
	# Preserve a straight walk along a clear row/column instead of drifting to
	# grid centers while closing down a clear corridor.
	if (is_equal_approx(from.x, to.x) or is_equal_approx(from.y, to.y)) and clear_leg(game, from, to):
		var lane_clear := true
		var lane := Vector2i(from.floor())
		var finish := Vector2i(to.floor())
		var step := Vector2i(signi(finish.x - lane.x), signi(finish.y - lane.y))
		while true:
			if not grid.is_in_boundsv(lane) or grid.is_point_solid(lane):
				lane_clear = false
				break
			if lane == finish:
				break
			lane += step
		if lane_clear:
			return PackedVector2Array([to])
	var cells := grid.get_id_path(start, goal)
	if cells.is_empty():
		return route
	var first := grid.get_point_position(start)
	if cells.size() > 1 and not clear_leg(game, from, grid.get_point_position(cells[1])):
		route.append(first)
	elif cells.size() == 1 and not clear_leg(game, from, to):
		route.append(first)
	for i in range(1, cells.size()):
		route.append(grid.get_point_position(cells[i]))
	if clear_leg(game, grid.get_point_position(goal), to):
		route.append(to)
	return route

func entry_cell(game: Node, position: Vector2, from_actor: bool) -> Vector2i:
	var cell := Vector2i(position.floor())
	if not grid.is_in_boundsv(cell):
		return Vector2i(-1, -1)
	if not grid.is_point_solid(cell):
		return cell
	# The continuous position can be clear even if the cell center is blocked.
	var nearest := Vector2i(-1, -1)
	var distance := INF
	for x in range(-1, 2):
		for y in range(-1, 2):
			var candidate := cell + Vector2i(x, y)
			if not grid.is_in_boundsv(candidate) or grid.is_point_solid(candidate):
				continue
			var center := grid.get_point_position(candidate)
			var gap := center.distance_squared_to(position)
			if gap < distance and (not from_actor or clear_leg(game, position, center)):
				distance = gap
				nearest = candidate
	return nearest

func clear_leg(game: Node, from: Vector2, to: Vector2) -> bool:
	return outside_sanctuary(game, from, to) and game.move_actor(from, to - from).is_equal_approx(to)

func outside_sanctuary(game: Node, from: Vector2, to: Vector2) -> bool:
	var elbow := Vector2(to.x, from.y)
	var first := Geometry2D.get_closest_point_to_segment(game.SAFE, from, elbow)
	var second := Geometry2D.get_closest_point_to_segment(game.SAFE, elbow, to)
	return minf(first.distance_to(game.SAFE), second.distance_to(game.SAFE)) >= game.COP_EXCLUSION_RADIUS

func move_officer(game: Node, index: int, delta: float) -> Vector2:
	var from: Vector2 = game.cops[index]
	var route := routes[index]
	var cursor := cursors[index]
	while cursor < route.size() and from.distance_squared_to(route[cursor]) < 0.0001:
		if assigned_slots[index] >= 0 and route[cursor].is_equal_approx(targets[index]):
			pressing[index] = true
		cursor += 1
	cursors[index] = cursor
	if cursor == route.size():
		return from
	var target := route[cursor]
	var speed := officer_speed(game, index)
	var motion := from.direction_to(target) * minf(speed * delta, from.distance_to(target))
	var next: Vector2 = game.move_actor(from, motion)
	return next if outside_sanctuary(game, from, next) else from
