extends Button

const Catalog := preload("res://scripts/catalog.gd")
const WorldView := preload("res://scripts/world_view.gd")
const LIGHT := Color("f4e6cb")
const MUTED := Color("b6b99e")
const GREEN := Color("b7ce8e")
const RED := Color("e59e88")
const PANEL := Color("202920")
const BORDER := Color("54604b")
const CONTENT_WIDTH := 402.0
const HEADING_WIDTH := 147.0
const ROW_GAP := 7

var building: Dictionary = {}
var available_resources: Dictionary = {}

var _cost_labels: Array[Dictionary] = []


func refresh_costs(resources: Dictionary) -> void:
	available_resources = resources
	for entry in _cost_labels:
		if is_instance_valid(entry.label):
			var color := GREEN if available_resources.get(entry.resource, 0) >= entry.amount else RED
			entry.label.add_theme_color_override("font_color", color)


func _make_custom_tooltip(_for_text: String) -> Object:
	_cost_labels.clear()
	var panel := PanelContainer.new()
	panel.name = "BuildingTooltip"
	panel.custom_minimum_size.x = 430
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.theme = theme
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = BORDER
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", style)

	var content := VBoxContainer.new()
	content.name = "Content"
	content.custom_minimum_size.x = CONTENT_WIDTH
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 9)
	panel.add_child(content)

	content.add_child(_label(building.get("name", ""), 15, LIGHT, true))
	content.add_child(_label(building.get("description", ""), 13, MUTED, true))
	content.add_child(_resource_row("Cost", "Coût", building.get("cost", {}), LIGHT, "Gratuit"))

	var output: Dictionary = building.get("output", {})
	if output.is_empty():
		var benefit := _row("Benefit", "Utilité")
		benefit.add_child(_label(_building_benefit(), 13, GREEN, true, CONTENT_WIDTH - HEADING_WIDTH - ROW_GAP))
		content.add_child(benefit)
	else:
		content.add_child(_resource_row("Benefit", "Production / cycle", output, GREEN, ""))

	content.add_child(_resource_row(
		"Consumption", "Consommation / cycle", building.get("input", {}), LIGHT, "Aucune"
	))
	content.add_child(_placement())
	var deposit: String = building.get("deposit", "")
	if not deposit.is_empty():
		content.add_child(_label("Réserve limitée : jusqu’à %d unités par site. Partagée avec la récolte manuelle." % Catalog.DEPOSIT_CAPACITY[deposit], 13, MUTED, true))
	refresh_costs(available_resources)
	return panel


func _building_benefit() -> String:
	match String(building.get("name", "")):
		Catalog.BUILDINGS.shelter.name:
			return "Permet de passer au Néolithique."
		Catalog.BUILDINGS.launchpad.name:
			return "Permet de lancer la première mission orbitale."
		_:
			return "Accueille les ressources rapportées au campement."


func _resource_row(node_name: String, title: String, resources: Dictionary, color: Color, empty_text: String) -> HBoxContainer:
	var row := _row(node_name, title)
	if resources.is_empty():
		row.add_child(_label(empty_text, 13, MUTED))
		return row
	for resource in resources:
		var value := "+%d" % resources[resource] if node_name == "Benefit" else str(resources[resource])
		var quantity := _label(value, 14, color)
		row.add_child(quantity)
		if node_name == "Cost":
			_cost_labels.append({"label": quantity, "resource": resource, "amount": resources[resource]})
		row.add_child(_icon(resource))
	return row


func _placement() -> HBoxContainer:
	var row := _row("Placement", "Emplacement")
	var deposit: String = building.get("deposit", "")
	if deposit.is_empty():
		row.add_child(_label("Parcelle libre", 13, MUTED))
	else:
		row.add_child(_label("Sur un site de", 13, MUTED))
		row.add_child(_icon(deposit))
		row.add_child(_label(Catalog.RESOURCES[deposit].name.to_lower(), 13, LIGHT))
	return row


func _row(node_name: String, title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = node_name
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", ROW_GAP)
	var heading := _label(title, 13, MUTED)
	heading.custom_minimum_size.x = HEADING_WIDTH
	row.add_child(heading)
	return row


func _label(value: String, font_size: int, color: Color, wrap := false, wrap_width := CONTENT_WIDTH) -> Label:
	var label := Label.new()
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = wrap_width
		label.size.x = wrap_width
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


func _icon(resource: String) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = WorldView.resource_icon(resource)
	icon.custom_minimum_size = Vector2(24, 22)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.tooltip_text = Catalog.RESOURCES[resource].name
	return icon
