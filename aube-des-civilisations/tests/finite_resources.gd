extends SceneTree

const Sim = preload("res://scripts/sim.gd")
const Catalog = preload("res://scripts/catalog.gd")
const Layout = preload("res://scripts/world_layout.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	_density()
	_manual()
	_tool_orders()
	_queued_orders()
	_handoff()
	_extractors()
	_blocked_cycles()
	_progression()
	print("FINITE_RESOURCES: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func fresh(funded := false):
	var sim = Sim.new()
	sim.new_game()
	if funded:
		sim.age = 6
		for resource in sim.resources:
			sim.resources[resource] = 1000
	return sim

func site(sim, resource: String) -> Vector2i:
	var best := Sim.NO_TARGET
	var distance := INF
	for cell in sim.deposits:
		if sim.deposits[cell] == resource and not sim.buildings.has(cell) and not sim._order_amounts.has(cell):
			var candidate := Vector2(cell).distance_to(Vector2(sim.camp))
			if candidate < distance:
				best = cell
				distance = candidate
	return best

func free_cell(sim, id: String) -> Vector2i:
	for y in range(sim.map_size.y):
		for x in range(sim.map_size.x):
			var cell := Vector2i(x, y)
			if sim.placement_reason(id, cell).is_empty():
				return cell
	return Sim.NO_TARGET

func advance_worker_to(sim, state: String) -> void:
	for step in range(600):
		if sim.worker_state == state:
			return
		sim.update_harvest(0.05)

func next_delivery(sim) -> Dictionary:
	for step in range(600):
		for event in sim.update_harvest(0.05):
			if event.type == "deposited":
				return event
	return {}

func _density() -> void:
	var original := {}
	for row in Layout.DEPOSITS:
		for code in row:
			if Layout.RESOURCE_TYPES.has(code):
				var id: String = Layout.RESOURCE_TYPES[code]
				original[id] = original.get(id, 0) + 1
	var generated: Dictionary = Layout.generate()
	check(generated == Layout.generate(), "The reduced map must be deterministic")
	check(generated.deposits.size() == 395, "Expected 395 sites instead of 523")
	for id in original:
		var count: int = generated.deposits.values().count(id)
		check(count == original[id] - int(original[id] / 4), "Density for " + id)
	for cell in generated.deposits:
		check(generated.terrain.get(cell) not in ["water", "bridge"], "Site cannot block water/bridge")
	var sim = fresh()
	for cell in sim.sites:
		check(sim.remaining_at(cell) == Catalog.DEPOSIT_CAPACITY[sim.sites[cell]], "Initial finite reserve")

func _manual() -> void:
	var sim = fresh()
	var cell := site(sim, "stone")
	check(sim.gather_amount(cell) == 4 and sim.gather(cell), "First stone order yields four")
	check(not sim.gather(cell), "Duplicate order rejected")
	check(not sim.placement_reason("quarry", cell).is_empty(), "Reserved site cannot be built on")
	advance_worker_to(sim, "returning")
	check(sim.worker_state == "returning", "Stone order returns within 30 seconds")
	check(sim.remaining_at(cell) == 116 and sim.deposits.has(cell), "Harvest consumes four and keeps nonempty rock")
	check(sim.resources.stone == 0, "Stock remains unchanged before delivery")
	check(next_delivery(sim).get("amount") == 4 and sim.resources.stone == 4, "Delivery credits exactly four")
	check(sim.worker_state == "outbound" and sim.worker_target == cell, "Worker leaves for the same site after delivering")
	sim.update_harvest(1000.0)
	check(sim.remaining_at(cell) == 0 and not sim.deposits.has(cell), "Rock disappears only at zero")
	check(sim.resources.stone == 120 and sim.gather_amount(cell) == 0, "Whole rock yields exactly its capacity")
	check(sim.worker_state == "idle" and sim.gather_orders.is_empty(), "Depleted site ends the repeat")
	check(not sim.placement_reason("quarry", cell).is_empty(), "Spent site rejects an extractor")
	check(sim.placement_reason("shelter", cell).is_empty(), "Spent site permits a regular building")
	sim.new_game()
	check(sim.remaining_at(cell) == 120 and sim.deposits.has(cell), "New game resets reserve")
	sim.deposit_remaining[cell] = 6
	check(sim.gather(cell), "Partial scenario first order")
	check(next_delivery(sim).get("amount") == 4, "First trip loads the full yield")
	check(next_delivery(sim).get("amount") == 2, "Last automatic load is capped at two")
	check(sim.resources.stone == 6 and sim.remaining_at(cell) == 0, "No extra units on final manual load")

func _tool_orders() -> void:
	var sim = fresh()
	var cell := site(sim, "food")
	sim.deposit_remaining[cell] = 3
	check(sim.gather(cell), "Food order without tool")
	sim.resources.wood = 2
	check(sim.craft() and not sim.worker_uses_tool, "Crafting does not change existing orders")
	check(next_delivery(sim).get("amount") == 2 and sim.resources.food == 2, "Queued hand harvest keeps its original yield")
	check(sim.worker_uses_tool, "Tool remains visible for a partial load")
	advance_worker_to(sim, "working")
	check(sim.worker_state == "working" and is_equal_approx(sim._phase_duration(), 1.1), "Partial load keeps tool speed")
	check(next_delivery(sim).get("amount") == 1, "Final food load is capped")
	check(sim.resources.food == 3 and not sim.worker_uses_tool, "Partial delivery and tool state cleanup")

func _queued_orders() -> void:
	var sim = fresh()
	var wood := site(sim, "wood")
	var food := site(sim, "food")
	var stone := site(sim, "stone")
	check(sim.gather(wood), "Start the first harvest")
	check(next_delivery(sim).get("cell") == wood, "Finish first trip before changing the repeat target")
	check(sim.gather(food) and sim.gather(stone), "Queue two additional manual orders")
	check(next_delivery(sim).get("cell") == wood, "Finish the automatic trip already underway")
	check(next_delivery(sim).get("cell") == food, "First queued order is delivered next")
	check(next_delivery(sim).get("cell") == stone, "Second queued order follows")
	check(sim.worker_target == stone and sim.worker_state == "outbound", "Only the latest requested site repeats")

func _handoff() -> void:
	var sim = fresh(true)
	var cell := site(sim, "stone")
	check(sim.gather(cell), "Order the first quarry harvest")
	advance_worker_to(sim, "returning")
	check(sim.place("quarry", cell), "A quarry can take over after the worker has mined the load")
	var stock: int = sim.resources.stone
	check(next_delivery(sim).get("amount") == 4 and sim.resources.stone == stock + 4, "Worker deposits the load after the quarry takes over")
	check(sim.worker_state == "idle", "Quarry ends automatic trips")

	sim = fresh(true)
	check(sim.gather(cell) and next_delivery(sim).get("cell") == cell, "Start a repeat before quarry construction")
	sim.update_harvest(0.2)
	var turnaround: Vector2 = sim.worker_position
	check(sim.place("quarry", cell), "Quarry can take over during an automatic outbound trip")
	check(sim.worker_state == "returning" and sim.worker_resource.is_empty(), "Interrupted worker heads back empty")
	check(sim.worker_position.is_equal_approx(turnaround), "Turnaround starts at the worker's current position")
	stock = sim.resources.stone
	check(sim.update_harvest(100.0).is_empty() and sim.worker_state == "idle", "Empty return creates no delivery and stops the repeat")
	check(sim.resources.stone == stock and sim.remaining_at(cell) == 116, "Interrupted trip changes neither stock nor reserve")
	check(sim._reserved.get("stone", 0) == 0, "Interrupted trip releases its reserved stock space")

func _extractors() -> void:
	var tested := 0
	for id in Catalog.BUILDINGS:
		var definition: Dictionary = Catalog.BUILDINGS[id]
		if definition.deposit.is_empty():
			continue
		tested += 1
		var sim = fresh(true)
		var cell := site(sim, definition.deposit)
		check(sim.gather(cell), "Manual harvest before " + id)
		next_delivery(sim)
		var remaining: int = sim.remaining_at(cell)
		check(remaining < Catalog.DEPOSIT_CAPACITY[definition.deposit], "Shared reserve for " + id)
		check(sim.place(id, cell), "Place " + id + " on harvested but unspent site")
		var before: int = sim.resources[definition.deposit]
		var total := 0
		for cycle in range(remaining):
			if sim.remaining_at(cell) == 0:
				break
			var events: Array = sim.tick()
			check(events.size() == 1, "Exactly one production event for " + id)
			if events.is_empty():
				break
			total += int(events[0].output[definition.deposit])
		check(total == remaining and sim.resources[definition.deposit] == before + remaining, "Finite extraction total for " + id)
		check(sim.production_state(cell) == "exhausted", "Common exhausted state for " + id)
		check(sim.production_status(cell).contains("épuisé"), "Common exhausted explanation for " + id)
		check(sim.tick().is_empty(), "No production after depletion for " + id)
		check(sim.demolish(cell) and sim.remaining_at(cell) == 0, "Demolition preserves depletion for " + id)
		check(not sim.place(id, cell), "Rebuilding cannot reset " + id)
		# A final incomplete cycle must report the actual output, not the recipe.
		cell = site(sim, definition.deposit)
		sim.deposit_remaining[cell] = 4
		check(sim.place(id, cell), "Place partial-cycle " + id)
		var first: Array = sim.tick()
		var last: Array = sim.tick()
		check(first.size() == 1 and last.size() == 1 and first[0].output[definition.deposit] == 3 and last[0].output[definition.deposit] == 1, "Final cycle is 3 then 1 for " + id)
	check(tested == 9, "Cover all nine extraction buildings")

func _blocked_cycles() -> void:
	var sim = fresh(true)
	var cell := site(sim, "wood")
	check(sim.place("lumber_camp", cell), "Place stock-limit lumber camp")
	var harvest := site(sim, "wood")
	sim.resources.wood = Catalog.STOCK_LIMIT - 4
	check(sim.gather(harvest), "Reserve room for worker delivery")
	var reserve: int = sim.remaining_at(cell)
	check(sim.tick().is_empty() and sim.remaining_at(cell) == reserve, "Stock-reserved cycle does not consume a site")
	sim.update_harvest(100.0)
	check(sim.resources.wood == Catalog.STOCK_LIMIT, "Worker reserved delivery remains intact")
	check(sim.worker_state == "idle" and sim.remaining_at(harvest) == Catalog.DEPOSIT_CAPACITY.wood - 4, "Full stock prevents another trip")
	sim.resources.wood -= 3
	check(sim.tick().size() == 1 and sim.remaining_at(cell) == reserve - 3, "Extraction resumes after freeing stock")
	var kiln := free_cell(sim, "clay_kiln")
	check(sim.place("clay_kiln", kiln), "Place refining building")
	sim.resources.stone = 0
	var before: int = sim.resources.ceramic
	sim.tick()
	check(sim.resources.ceramic == before and sim.production_state(kiln) == "blocked", "Missing inputs still block refining")

# Build and advance using only normal actions, from genuinely empty stocks.
# Replace extractors only once their finite site has run out.
func _progression() -> void:
	var sim = fresh()
	for step in range(2000):
		for id in Catalog.BUILDINGS:
			var definition: Dictionary = Catalog.BUILDINGS[id]
			if id == "camp" or definition.age > sim.age:
				continue
			var active := false
			for cell in sim.buildings:
				if sim.buildings[cell] == id and sim.production_state(cell) != "exhausted":
					active = true
			if active or not sim.can_afford(definition.cost):
				continue
			var cell := free_cell(sim, id)
			if cell != Sim.NO_TARGET:
				sim.place(id, cell)
		# Bootstrap each early resource manually, then rely on producers.
		for resource in ["wood", "stone", "food"]:
			if sim.resources[resource] < 30:
				var cell := site(sim, resource)
				if cell != Sim.NO_TARGET and sim.gather(cell):
					sim.update_harvest(100.0)
		sim.tick()
		if sim.advance_reason().is_empty():
			check(sim.advance(), "Advance from age " + str(sim.age))
		if sim.won:
			print("Progression reached orbit after %d production cycles" % (step + 1))
			break
	check(sim.won and sim.age == 6, "Finite-resource economy can reach orbit from zero stock")
