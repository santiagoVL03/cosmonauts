class_name Hotbar
extends Control

## Hotbar HUD: muestra las primeras ranuras del inventario y resalta la ranura seleccionada.

@onready var _slots_box: HBoxContainer = $Slots

var _player: Player = null
var _panels: Array[PanelContainer] = []
var _swatches: Array[ColorRect] = []
var _name_labels: Array[Label] = []
var _count_labels: Array[Label] = []
var _normal_style: StyleBoxFlat = null
var _selected_style: StyleBoxFlat = null


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	_create_styles()
	_build_slots()
	EventBus.inventory_changed.connect(_refresh)
	EventBus.hotbar_selection_changed.connect(_on_hotbar_selection_changed)
	_refresh()


func _create_styles() -> void:
	_normal_style = StyleBoxFlat.new()
	_normal_style.bg_color = Color(0.05, 0.07, 0.12, 0.82)
	_normal_style.border_color = Color(0.35, 0.45, 0.6, 0.9)
	_normal_style.set_border_width_all(2)
	_normal_style.set_corner_radius_all(6)
	_normal_style.set_content_margin_all(6.0)

	_selected_style = _normal_style.duplicate() as StyleBoxFlat
	_selected_style.bg_color = Color(0.1, 0.16, 0.24, 0.92)
	_selected_style.border_color = Color(0.4, 0.95, 1.0, 1.0)
	_selected_style.set_border_width_all(3)


func _build_slots() -> void:
	for i: int in range(Inventory.HOTBAR_SIZE):
		var panel: PanelContainer = PanelContainer.new()
		panel.custom_minimum_size = Vector2(118.0, 92.0)
		panel.add_theme_stylebox_override("panel", _normal_style)

		var content: VBoxContainer = VBoxContainer.new()
		content.add_theme_constant_override("separation", 2)
		panel.add_child(content)

		var key_label: Label = Label.new()
		key_label.text = "%d" % (i + 1)
		key_label.add_theme_font_size_override("font_size", 11)
		key_label.add_theme_color_override("font_color", Color(0.65, 0.78, 0.9, 1.0))
		content.add_child(key_label)

		var swatch: ColorRect = ColorRect.new()
		swatch.custom_minimum_size = Vector2(0.0, 18.0)
		content.add_child(swatch)

		var name_label: Label = Label.new()
		name_label.add_theme_font_size_override("font_size", 12)
		name_label.clip_text = true
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		content.add_child(name_label)

		var count_label: Label = Label.new()
		count_label.add_theme_font_size_override("font_size", 12)
		count_label.add_theme_color_override("font_color", Color(0.9, 0.97, 1.0, 1.0))
		content.add_child(count_label)

		_slots_box.add_child(panel)
		_panels.append(panel)
		_swatches.append(swatch)
		_name_labels.append(name_label)
		_count_labels.append(count_label)


func _on_hotbar_selection_changed(_slot_index: int) -> void:
	_refresh()


func _refresh() -> void:
	var inventory: Inventory = null
	if _player != null:
		inventory = _player.inventory
	for i: int in range(_panels.size()):
		var slot: Inventory.Slot = null
		if inventory != null:
			slot = inventory.get_slot(i)
		var item: ItemData = null
		if slot != null and not slot.is_empty():
			item = ItemRegistry.get_item(slot.item_id)
		if item != null and slot != null:
			var block: BlockData = BlockRegistry.get_block(item.block_id)
			_swatches[i].color = block.color if block != null else Color.WHITE
			_name_labels[i].text = item.display_name
			_count_labels[i].text = "x%d" % slot.count
		else:
			_swatches[i].color = Color(0.16, 0.19, 0.24, 0.7)
			_name_labels[i].text = "Vacio"
			_count_labels[i].text = ""
		var selected_index: int = -1
		if _player != null:
			selected_index = _player.selected_hotbar_index
		var style: StyleBoxFlat = _selected_style if i == selected_index else _normal_style
		_panels[i].add_theme_stylebox_override("panel", style)
