extends RefCounted
## Role-specific targets on a police grid with hard sanctuary exclusion.

enum Role { DIRECT, INTERCEPTOR, FLANKER }
const ROLES := [Role.DIRECT, Role.INTERCEPTOR, Role.FLANKER]
const REPLAN_INTERVAL := 0.35
const EARLY_REPLAN_MIN := 0.12
const LEAD_SECONDS := 1.1
const FLANK_DISTANCE := 2.5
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
var flank_side := 0.0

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
	flank_side = 0.0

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
	if turned or guarding != planned_guarding:
		flank_side = 0.0
	plan_age = 0.0
	planned_heading = heading
	planned_guarding = guarding
	routes.clear()
	targets.clear()
	cursors.clear()
	for i in ROLES.size():
		var route := plan_role(game, i, heading, guarding)
		routes.append(route)
		targets.append(route[-1] if not route.is_empty() else game.cops[i])
		cursors.append(0)

func plan_role(game: Node, index: int, heading: Vector2, guarding: bool) -> PackedVector2Array:
	var from: Vector2 = game.cops[index]
	var player: Vector2 = game.player
	if not player.is_finite() or game.blocked(player):
		return PackedVector2Array()
	if guarding:
		var angle := float(index) * TAU / ROLES.size()
		for offset in [0.0, PI / 3.0, -PI / 3.0]:
			var guard_point: Vector2 = game.SAFE + Vector2.from_angle(angle + offset) * 3.2
			var route := route_to(game, from, guard_point)
			if not route.is_empty():
				return route
		return PackedVector2Array()
	var direct := route_to(game, from, player)
	if heading == Vector2.ZERO:
		return direct
	match ROLES[index]:
		Role.INTERCEPTOR:
			var route := route_to(game, from, player + velocity * LEAD_SECONDS)
			if not route.is_empty():
				return route
		Role.FLANKER:
			var first_valid := PackedVector2Array()
			var first_side := 0.0
			var sides := [1.0, -1.0] if flank_side == 0.0 else [flank_side, -flank_side]
			for side in sides:
				var approach: Vector2 = player + heading.orthogonal() * FLANK_DISTANCE * side + heading * 0.5
				var route := route_to(game, from, approach)
				if route.is_empty() or (not direct.is_empty() and route.size() > direct.size() + 5):
					continue
				if side == flank_side:
					return route
				if first_valid.is_empty():
					first_valid = route
					first_side = side
				# Prefer an early branch without forbidding a shared narrow street.
				for i in mini(3, mini(direct.size(), route.size())):
					if Vector2i(direct[i].floor()) != Vector2i(route[i].floor()):
						flank_side = side
						return route
			if not first_valid.is_empty():
				flank_side = first_side
				return first_valid
	return direct

func route_to(game: Node, from: Vector2, to: Vector2) -> PackedVector2Array:
	var route := PackedVector2Array()
	if not to.is_finite() or game.blocked(to) or to.distance_to(game.SAFE) < game.COP_EXCLUSION_RADIUS:
		return route
	var start := entry_cell(game, from, true)
	var goal := entry_cell(game, to, false)
	if not grid.is_in_boundsv(start) or not grid.is_in_boundsv(goal):
		return route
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
		cursor += 1
	cursors[index] = cursor
	if cursor == route.size():
		return from
	var target := route[cursor]
	var speed: float = game.COP_SPEED + float(index) * 0.12
	var motion := from.direction_to(target) * minf(speed * delta, from.distance_to(target))
	var next: Vector2 = game.move_actor(from, motion)
	return next if outside_sanctuary(game, from, next) else from
