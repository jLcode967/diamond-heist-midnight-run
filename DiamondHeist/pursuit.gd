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
	reset_formation()

func record_displacement(displacement: Vector2, delta: float) -> void:
	velocity = displacement / delta if delta > 0.0 else Vector2.ZERO

func update_routes(game: Node, delta: float) -> void:
	plan_age += delta
	var heading := velocity.normalized() if velocity.length() > STOP_SPEED else Vector2.ZERO
	var guarding: bool = game.player.distance_to(game.SAFE) <= game.COP_EXCLUSION_RADIUS
	var turned := heading.is_zero_approx() != planned_heading.is_zero_approx()
	if heading != Vector2.ZERO and planned_heading != Vector2.ZERO:
		turned = heading.dot(planned_heading) < 0.6
	if routes.size() == ROLES.size() and plan_age < REPLAN_INTERVAL and guarding == planned_guarding:
		if not turned or plan_age < EARLY_REPLAN_MIN:
			return
	var elapsed := plan_age
	plan_age = 0.0
	planned_heading = heading
	planned_guarding = guarding
	if guarding:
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

	routes.assign(direct)
	targets.clear()
	for i in ROLES.size():
		targets.append(direct[i][-1] if not direct[i].is_empty() else game.cops[i])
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
			if lengths[i] <= limit and not pressing[i] and slots[slot].is_finite():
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
				if i == Role.DIRECT:
					score += 0.15 * route_length(slots[slot], tails[slot])
				if i == Role.FLANKER and slot != 0:
					score -= 0.15
				if assigned_slots[i] == slot:
					score -= 0.25
				for j in i:
					score += approach_overlap(candidate, chosen[j])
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

func approach_overlap(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var penalty := 0.0
	for i in mini(3, a.size()):
		for j in mini(3, b.size()):
			if Vector2i(a[i].floor()) == Vector2i(b[j].floor()):
				penalty += 0.15
				break
	return penalty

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
	var speed: float = game.COP_SPEED + float(index) * 0.12
	var motion := from.direction_to(target) * minf(speed * delta, from.distance_to(target))
	var next: Vector2 = game.move_actor(from, motion)
	return next if outside_sanctuary(game, from, next) else from
