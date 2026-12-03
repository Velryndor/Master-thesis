extends SceneTree

const Main = preload("res://scripts/main.gd")
const Catalog = preload("res://scripts/catalog.gd")
var checks := 0
var failures := 0
var game
var world_draws := 0

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func settle() -> void:
	for frame in range(8):
		await process_frame

func capture(label: String) -> void:
	var directory := OS.get_environment("AUBE_TEST_CAPTURE_DIR")
	if directory.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	check(picture.save_png(directory.path_join(label + ".png")) == OK, "Capture " + label)

func point_to(position: Vector2) -> void:
	if DisplayServer.get_name() != "headless":
		Input.warp_mouse(position)
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.global_position = position
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	await settle()

func screen_position(cell: Vector2i) -> Vector2:
	var logical_position: Vector2 = game.world.get_global_transform_with_canvas() * game.world.cell_center(cell)
	return root.get_stretch_transform() * logical_position

func pointer(cell: Vector2i) -> void:
	await point_to(screen_position(cell))

func click(cell: Vector2i) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = screen_position(cell)
		event.global_position = event.position
		Input.parse_input_event(event)
	Input.flush_buffered_events()
	await settle()

func _run() -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1440, 900)
	game = Main.new()
	root.add_child(game)
	game._paused = true
	game.world.draw.connect(func(): world_draws += 1)
	for resource in game.sim.resources:
		game.sim.resources[resource] = 1000
	game.hud.refresh(game.sim)
	await settle()

	# Normal free-plot construction, with actual viewport input and click.
	game._choose_building("shelter")
	var plot := Vector2i(25, 19)
	await pointer(plot)
	check(game.world._cursor == plot and game.world._cursor_valid, "Free plot preview follows the mouse")
	check(game.world._placement_id.is_empty(), "Free plot construction leaves other plots unmarked")
	check(game.hud._context_body.text.contains("Cliquez pour construire"), "Valid placement has an explicit action")
	check(game._pointer_cell(game.world.cell_center(plot)) == plot, "Preview targets the clicked tile")
	await capture("placement-libre")
	await click(plot)
	check(game.sim.buildings.get(plot) == "shelter", "Viewport click builds on the previewed tile")

	game._choose_building("quarry")
	var quarry := Vector2i(28, 17)
	game._camera_position = game.world.cell_center(quarry) + Vector2(55, 11)
	game._apply_camera()
	await pointer(quarry)
	check(game.world._cursor == quarry and game.world._cursor_valid, "Quarry resource preview follows the mouse")
	check(game.world._placement_id == "quarry", "Quarry placement marks compatible deposits")
	check(game.hud._context_body.text.contains("Réserve : 120"), "Placement displays remaining reserve")
	await capture("placement-carriere")
	await click(quarry)
	check(game.sim.buildings.get(quarry) == "quarry", "Viewport click places the quarry on the indicated gisement")
	await pointer(plot)
	check(game.world._cursor == plot and not game.world._cursor_valid, "Occupied plot preview is invalid")
	check(game.hud._context_body.text.contains("occupée"), "Invalid placement explains why")
	await capture("placement-bloque")
	await point_to(Vector2(15, 15))
	check(game.world._cursor == Main.INVALID_CELL, "HUD hover hides the placement cursor")
	var previous_draws := world_draws
	game._move_camera(Vector2(48, 0))
	await settle()
	check(game.world._cursor == Main.INVALID_CELL and world_draws > previous_draws, "Camera pan redraws placement guides while the cursor is hidden")

	# Consistent reserve/status presentation before and after the final cycle.
	game._set_mode("gather")
	check(game.hud.inspected_cell() != quarry, "The quarry is unselected")
	for cycle in range(2):
		var previous_flashes: int = game.world._flashes.size()
		game._run_production_cycle()
		var flashes: Array = game.world._flashes
		check(flashes.size() == previous_flashes + 1 and flashes.back().cell == quarry and flashes.back().resource == "stone",
			"Cycle %d shows a stone gain above the unselected quarry" % (cycle + 1))
	game.hud.select_cell(quarry)
	check(game.hud._inspection_body.text.contains("114 / 120"), "Inspection shows remaining/maximum")
	game.sim.deposit_remaining[quarry] = 1
	game._run_production_cycle()
	game.hud.refresh(game.sim)
	game.world.queue_redraw()
	await settle()
	check(game.sim.production_state(quarry) == "exhausted", "Final cycle enters exhausted state immediately")
	check(game.hud._inspection_body.text.contains("Gisement épuisé") and game.hud._inspection_body.text.contains("0 / 120"), "Inspection explains stopped production")
	check(game.hud._inspection_body.get_theme_color("font_color") == game.hud.RED, "Exhausted status is highlighted")
	await capture("carriere-epuisee")

	# Same on-map badge for every extractor, including oil and late-game mines.
	game.sim.age = 6
	var placed := 1
	for id in Catalog.BUILDINGS:
		var definition: Dictionary = Catalog.BUILDINGS[id]
		if definition.deposit.is_empty() or id == "quarry":
			continue
		for cell in game.sim.deposits:
			if game.sim.deposits[cell] == definition.deposit and game.sim.place(id, cell):
				game.sim.deposit_remaining[cell] = 1
				placed += 1
				break
	game._run_production_cycle()
	game.hud.refresh(game.sim)
	await settle()
	var exhausted := 0
	for cell in game.sim.buildings:
		if game.sim.production_state(cell) == "exhausted":
			exhausted += 1
	check(exhausted == placed and exhausted == 9, "All extractors use the common exhausted state")

	# A large group of producers can all display their gains in the same cycle.
	var farm_count := 0
	for y in range(5):
		for x in range(game.sim.map_size.x):
			if farm_count < 41 and game.sim.place("farm", Vector2i(x, y)):
				farm_count += 1
	game.hud.clear_selection()
	var flashes_before: int = game.world._flashes.size()
	game._run_production_cycle()
	check(farm_count == 41 and game.world._flashes.size() == flashes_before + farm_count, "All 41 unselected farms show a gain in the same cycle")

	# Guides exclude spent sites and remain available without construction stocks.
	game._choose_building("quarry")
	check(not game.sim.placement_reason("quarry", quarry).is_empty(), "Exhausted quarry is excluded from guides")
	var active_site: Vector2i = game.sim.deposits.find_key("stone")
	game.sim.resources.wood = 0
	check(game.sim.placement_reason("quarry", active_site).is_empty(), "Guide eligibility does not depend on cost")
	game._describe_action(active_site)
	game._update_world_cursor(active_site)
	check(not game.world._cursor_valid and game.hud._context_body.text.contains("manquantes"), "Missing cost has a red cursor and an explanation")

	# Hover reserve, large and small numbers, and placement cancellation.
	game._set_mode("gather")
	await pointer(quarry)
	game.set_process(false)
	game.hud.set_yield_preview("stone", 4, 120)
	await settle()
	check(game.hud._yield_remaining.text.contains("120"), "Manual harvest preview shows reserve")
	check(game.hud._yield_badge.get_global_rect().encloses(game.hud._yield_remaining.get_global_rect()), "Reserve text fits the hover badge")
	game.hud.set_yield_preview("stone", 1, 1)
	await settle()
	check(game.hud._yield_badge.get_global_rect().encloses(game.hud._yield_remaining.get_global_rect()), "Hover badge fits a partial harvest")
	check(game.world._placement_id.is_empty(), "Cancel clears placement guides")

	# Pause and speed keep reserve consumption tied to actual simulation time.
	game._production_time = 0.0
	var ticks: int = game.sim.ticks
	game._process(2.4)
	check(game.sim.ticks == ticks, "Pause prevents extraction cycles")
	game._paused = false
	game._speed = 4
	game._process(0.6)
	check(game.sim.ticks == ticks + 1, "4x speed produces exactly one cycle in 0.6 seconds")
	game._restart()
	check(game.sim.resources.wood == 0 and game.sim.buildings.size() == 1, "Restart still creates a fresh game")
	game.sim.deposit_remaining[quarry] = 6
	game._use_tool(quarry)
	game._update_villager(30.0)
	check(game.sim.resources.stone == 6 and game.world._flashes.size() == 2, "One gather action delivers two loads to the camp")
	game.set_process(true)
	await settle()
	print("PLACEMENT_UI: %d checks, %d failures; renderer=%s" % [checks, failures, DisplayServer.get_name()])
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)
