extends RefCounted

const Catalog := preload("res://scripts/catalog.gd")
const WorldLayout := preload("res://scripts/world_layout.gd")
const WORKER_SPEED := 5.0
const NO_TARGET := Vector2i(-1, -1)

var age: int = 0
var tool: bool = false
var won: bool = false
var ticks: int = 0
var resources: Dictionary = {}
var buildings: Dictionary = {}
var terrain: Dictionary = {}
var deposits: Dictionary = {}
var sites: Dictionary = {}
var deposit_remaining: Dictionary = {}
var map_size: Vector2i = Vector2i.ZERO
var camp: Vector2i = Vector2i.ZERO
var gather_orders: Array[Vector2i] = []
var worker_position := Vector2.ZERO
var worker_state := "idle"
var worker_target := NO_TARGET
var worker_resource := ""
var worker_uses_tool: bool:
	get:
		return _order_tools.get(worker_target, false)
var worker_work_progress: float:
	get:
		return clampf(_worker_elapsed / _phase_duration(), 0.0, 1.0) if worker_state == "working" else 0.0

# An empty reason records a successful production cycle.
var _last_production: Dictionary = {}
var _started_producers: Dictionary = {}
var _pathfinder: AStarGrid2D
var _route_cache: Dictionary = {}
var _worker_path: Array[Vector2i] = []
var _worker_distances := PackedFloat64Array()
var _worker_elapsed := 0.0
var _repeat_target := NO_TARGET
var _repeating_order := false
var _order_amounts: Dictionary = {}
var _order_tools: Dictionary = {}
var _reserved: Dictionary = {}


func new_game() -> void:
	var layout: Dictionary = WorldLayout.generate()
	terrain = layout.terrain
	sites = layout.deposits
	deposits = sites.duplicate()
	deposit_remaining.clear()
	for cell in sites:
		deposit_remaining[cell] = Catalog.DEPOSIT_CAPACITY[sites[cell]]
	map_size = layout.map_size
	camp = layout.camp_cell
	age = 0
	tool = false
	won = false
	ticks = 0
	resources = {}
	for resource_id in Catalog.RESOURCES:
		resources[resource_id] = 0
	buildings = {camp: "camp"}
	_last_production.clear()
	_started_producers.clear()
	_pathfinder = _make_pathfinder(AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES)
	_route_cache.clear()
	gather_orders.clear()
	_repeat_target = NO_TARGET
	_repeating_order = false
	_order_amounts.clear()
	_order_tools.clear()
	_reserved.clear()
	_begin_order()


func can_afford(cost: Dictionary) -> bool:
	for resource_id in cost:
		if resources.get(resource_id, 0) < cost[resource_id]:
			return false
	return true


func count_buildings(id: String) -> int:
	var count: int = 0
	for building_id in buildings.values():
		if building_id == id:
			count += 1
	return count


func gather_reason(cell: Vector2i) -> String:
	if _order_amounts.has(cell):
		return "Cette récolte est déjà prévue."
	if not deposits.has(cell):
		if sites.has(cell):
			return "Ce gisement est épuisé."
		return "Il n'y a rien à récolter ici."
	if buildings.has(cell):
		return "Ce gisement est déjà exploité par un bâtiment."
	var resource_id: String = deposits[cell]
	var resource: Dictionary = Catalog.RESOURCES[resource_id]
	if resource.age > age:
		return "Cette ressource devient exploitable à l'époque « %s »." % Catalog.AGES[resource.age].name
	if _route_to(cell).is_empty():
		return "Le villageois ne peut pas atteindre cette case."
	if mini(_gather_yield(resource_id, tool), remaining_at(cell)) > _free_stock(resource_id):
		return "Il manque de la place pour cette récolte dans le stock de %s." % resource.name.to_lower()
	return ""


func gather_amount(cell: Vector2i) -> int:
	if not gather_reason(cell).is_empty():
		return 0
	return mini(_gather_yield(deposits[cell], tool), remaining_at(cell))


func gather(cell: Vector2i) -> bool:
	if not _queue_gather(cell):
		return false
	_repeat_target = cell
	if worker_state == "idle":
		_begin_order()
	return true


func _queue_gather(cell: Vector2i) -> bool:
	var amount := gather_amount(cell)
	if amount == 0:
		return false
	var resource_id: String = deposits[cell]
	gather_orders.append(cell)
	_order_amounts[cell] = amount
	_order_tools[cell] = resource_id == "food" and tool
	_reserved[resource_id] = _reserved.get(resource_id, 0) + amount
	return true


func update_harvest(delta: float) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	while delta > 0.0 and worker_state != "idle":
		var time_remaining := _phase_duration() - _worker_elapsed
		if delta < time_remaining:
			_worker_elapsed += delta
			_update_worker_position()
			break
		delta -= time_remaining
		_worker_elapsed = 0.0
		match worker_state:
			"outbound":
				worker_state = "working"
			"working":
				_extract(worker_target, _order_amounts[worker_target])
				events.append(_harvest_event("harvested"))
				worker_state = "returning"
			"returning":
				var amount: int = _order_amounts[worker_target]
				if amount > 0:
					_reserved[worker_resource] -= amount
					_add(worker_resource, amount)
					events.append(_harvest_event("deposited"))
				_finish_order()
		_update_worker_position()
	return events


func craft_reason() -> String:
	if tool:
		return "Le bâton de fouille est déjà fabriqué."
	return _stock_shortage(Catalog.TOOL_COST)


func craft() -> bool:
	if not craft_reason().is_empty():
		return false
	_spend(Catalog.TOOL_COST)
	tool = true
	return true


func place_reason(id: String, cell: Vector2i) -> String:
	var reason := placement_reason(id, cell)
	if not reason.is_empty():
		return reason
	return _stock_shortage(Catalog.BUILDINGS[id].cost)


# Terrain eligibility is independent of stock, so placement guides remain useful
# while the player gathers the construction cost.
func placement_reason(id: String, cell: Vector2i) -> String:
	if not Catalog.BUILDINGS.has(id) or id == "camp":
		return "Ce bâtiment ne peut pas être construit."
	var definition: Dictionary = Catalog.BUILDINGS[id]
	if definition.age > age:
		return "Ce bâtiment se débloque à l'époque « %s »." % Catalog.AGES[definition.age].name
	if buildings.has(cell):
		return "Cette case est déjà occupée."
	if _order_amounts.has(cell) and deposits.has(cell):
		if cell != worker_target or (worker_state != "returning" and not _repeating_order):
			return "Attendez que le villageois ait récolté cette ressource."
	return _terrain_reason(definition, cell, deposits)


func place(id: String, cell: Vector2i) -> bool:
	if not place_reason(id, cell).is_empty():
		return false
	_spend(Catalog.BUILDINGS[id].cost)
	buildings[cell] = id
	if cell == _repeat_target:
		_repeat_target = NO_TARGET
	if cell == worker_target and worker_state != "returning":
		_return_empty()
	return true


func demolish_reason(cell: Vector2i) -> String:
	if not buildings.has(cell):
		return "Il n'y a aucun bâtiment sur cette case."
	if cell == camp:
		return "Le campement d'origine doit rester en place."
	return ""


func demolish(cell: Vector2i) -> bool:
	if not demolish_reason(cell).is_empty():
		return false
	var cost: Dictionary = Catalog.BUILDINGS[buildings[cell]].cost
	for resource_id in cost:
		_add(resource_id, floori(cost[resource_id] * 0.5))
	buildings.erase(cell)
	_last_production.erase(cell)
	_started_producers.erase(cell)
	return true


func advance_reason() -> String:
	if won:
		return "La première mission orbitale a déjà décollé."
	var objective: Dictionary = Catalog.AGES[age]
	for building_id in objective.buildings:
		if count_buildings(building_id) < objective.buildings[building_id]:
			return "Construisez le bâtiment « %s »." % Catalog.BUILDINGS[building_id].name
	return _stock_shortage(objective.cost)


func advance() -> bool:
	if not advance_reason().is_empty():
		return false
	_spend(Catalog.AGES[age].cost)
	if age == Catalog.AGES.size() - 1:
		won = true
	else:
		age += 1
	return true


func tick() -> Array[Dictionary]:
	ticks += 1
	var events: Array[Dictionary] = []
	var cells_by_building: Dictionary = {}
	for cell in buildings:
		var id: String = buildings[cell]
		if not cells_by_building.has(id):
			cells_by_building[id] = []
		cells_by_building[id].append(cell)

	for id in Catalog.BUILDINGS:
		var definition: Dictionary = Catalog.BUILDINGS[id]
		if definition.output.is_empty() or not cells_by_building.has(id):
			continue
		for cell in cells_by_building[id]:
			var output := _produce(cell, definition)
			if not output.is_empty():
				events.append({
					"cell": cell, "output": output, "started": not _started_producers.has(cell),
				})
				_started_producers[cell] = true
	return events


func production_state(cell: Vector2i) -> String:
	if not buildings.has(cell):
		return ""
	var definition: Dictionary = Catalog.BUILDINGS[buildings[cell]]
	if definition.output.is_empty():
		return "service"
	if not definition.deposit.is_empty() and remaining_at(cell) == 0:
		return "exhausted"
	if not _last_production.has(cell):
		return "waiting"
	return "working" if _last_production[cell].is_empty() else "blocked"


func production_status(cell: Vector2i) -> String:
	match production_state(cell):
		"service":
			return "En service"
		"waiting":
			return "En attente du prochain cycle"
		"working":
			return "En production"
		"blocked":
			return _last_production[cell]
		"exhausted":
			return "Gisement épuisé · production arrêtée"
	return ""


func remaining_at(cell: Vector2i) -> int:
	return deposit_remaining.get(cell, 0)


func _extract(cell: Vector2i, amount: int) -> void:
	deposit_remaining[cell] = maxi(0, remaining_at(cell) - amount)
	if remaining_at(cell) == 0:
		deposits.erase(cell)


func _gather_yield(resource_id: String, has_tool: bool) -> int:
	match resource_id:
		"wood", "stone":
			return 4
		"food":
			return Catalog.FOOD_TOOL_YIELD if has_tool else Catalog.FOOD_HAND_YIELD
	return 2


func _make_pathfinder(diagonal_mode: AStarGrid2D.DiagonalMode) -> AStarGrid2D:
	var pathfinder := AStarGrid2D.new()
	pathfinder.region = Rect2i(Vector2i.ZERO, map_size)
	pathfinder.diagonal_mode = diagonal_mode
	pathfinder.update()
	for cell in terrain:
		if terrain[cell] == "water":
			pathfinder.set_point_solid(cell)
	return pathfinder


func _route_to(cell: Vector2i) -> Array[Vector2i]:
	if not _route_cache.has(cell):
		_route_cache[cell] = _pathfinder.get_id_path(camp, cell)
	return _route_cache[cell]


func _cumulative_distances(path: Array[Vector2i]) -> PackedFloat64Array:
	var distances := PackedFloat64Array([0.0])
	for index in range(1, path.size()):
		var segment_length := sqrt(path[index - 1].distance_squared_to(path[index]))
		distances.append(distances[-1] + segment_length)
	return distances


func _begin_order() -> void:
	worker_position = Vector2(camp)
	_worker_elapsed = 0.0
	if gather_orders.is_empty():
		worker_state = "idle"
		worker_target = NO_TARGET
		worker_resource = ""
		_worker_path = []
		_worker_distances.clear()
		return
	worker_state = "outbound"
	worker_target = gather_orders[0]
	worker_resource = sites[worker_target]
	_worker_path = _route_to(worker_target)
	_worker_distances = _cumulative_distances(_worker_path)


func _finish_order() -> void:
	_order_amounts.erase(worker_target)
	_order_tools.erase(worker_target)
	gather_orders.pop_front()
	_repeating_order = false
	if worker_target == _repeat_target:
		_repeating_order = _queue_gather(worker_target)
		if not _repeating_order:
			_repeat_target = NO_TARGET
	_begin_order()


func _return_empty() -> void:
	_reserved[worker_resource] -= _order_amounts[worker_target]
	_order_amounts[worker_target] = 0
	# Mirror the elapsed travel time to turn around at the worker's current position.
	_worker_elapsed = _phase_duration() - _worker_elapsed if worker_state == "outbound" else 0.0
	worker_resource = ""
	worker_state = "returning"


func _order_duration(phase: String, travel_distance: float, resource_id: String, uses_tool: bool) -> float:
	if phase != "working":
		return travel_distance / WORKER_SPEED
	match resource_id:
		"wood", "stone":
			return 2.0
		"food":
			return 1.1 if uses_tool else 1.8
	return 2.6


func _phase_duration() -> float:
	return _order_duration(worker_state, _worker_distances[-1], worker_resource, worker_uses_tool)


func _update_worker_position() -> void:
	if worker_state == "idle":
		worker_position = Vector2(camp)
		return
	if worker_state == "working":
		worker_position = Vector2(worker_target)
		return
	var total_distance: float = _worker_distances[-1]
	var distance := clampf(_worker_elapsed * WORKER_SPEED, 0.0, total_distance)
	if worker_state == "returning":
		distance = total_distance - distance
	var next_index := maxi(1, _worker_distances.bsearch(distance))
	var index := next_index - 1
	var segment_start: float = _worker_distances[index]
	var segment_length: float = _worker_distances[next_index] - segment_start
	var progress := (distance - segment_start) / segment_length
	worker_position = Vector2(_worker_path[index]).lerp(Vector2(_worker_path[next_index]), progress)


func _harvest_event(event_type: String) -> Dictionary:
	return {"type": event_type, "cell": worker_target, "resource": worker_resource, "amount": _order_amounts[worker_target]}


func _terrain_reason(definition: Dictionary, cell: Vector2i, live_deposits: Dictionary) -> String:
	if not Rect2i(Vector2i.ZERO, map_size).has_point(cell):
		return "Cette case est hors de la carte."
	if terrain.get(cell) == "water":
		return "Ce bâtiment doit être construit sur la terre ferme."
	if terrain.get(cell) == "bridge":
		return "Le pont doit rester libre pour le passage."
	if not definition.deposit.is_empty() and sites.get(cell) != definition.deposit:
		return "Placez le bâtiment sur un site « %s »." % Catalog.RESOURCES[definition.deposit].name
	if not definition.deposit.is_empty() and remaining_at(cell) == 0:
		return "Ce gisement est épuisé. Choisissez un autre site."
	if definition.deposit.is_empty() and live_deposits.has(cell):
		return "Choisissez un terrain libre ou épuisez le gisement de cette case."
	return ""


func _stock_shortage(cost: Dictionary) -> String:
	var missing := PackedStringArray()
	for resource_id in cost:
		var needed: int = cost[resource_id] - resources.get(resource_id, 0)
		if needed > 0:
			missing.append("%d %s" % [needed, Catalog.RESOURCES[resource_id].name.to_lower()])
	if missing.is_empty():
		return ""
	return "Ressources manquantes (%s)." % ", ".join(missing)


func _spend(cost: Dictionary) -> void:
	for resource_id in cost:
		resources[resource_id] -= cost[resource_id]


func _add(resource_id: String, amount: int) -> void:
	resources[resource_id] += mini(amount, _free_stock(resource_id))


func _free_stock(resource_id: String) -> int:
	return Catalog.STOCK_LIMIT - resources[resource_id] - _reserved.get(resource_id, 0)


func _produce(cell: Vector2i, definition: Dictionary) -> Dictionary:
	var output: Dictionary = definition.output.duplicate()
	var deposit: String = definition.deposit
	if not deposit.is_empty():
		if remaining_at(cell) == 0:
			return {}
		output[deposit] = mini(output[deposit], remaining_at(cell))
	if not can_afford(definition.input):
		_last_production[cell] = _stock_shortage(definition.input)
		return {}
	for resource_id in output:
		if output[resource_id] > _free_stock(resource_id):
			_last_production[cell] = "Stock plein"
			return {}
	_spend(definition.input)
	if not deposit.is_empty():
		_extract(cell, output[deposit])
	for resource_id in output:
		_add(resource_id, output[resource_id])
	_last_production[cell] = ""
	return output
