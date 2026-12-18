class_name InventoryPanel
extends PanelContainer

## Panel simple de inventario: lista todas las ranuras. Se abre/cierra con la accion toggle_inventory.

@onready var _content: VBoxContainer = $Content

var _player: Player = null
var _slot_labels: Array[Label] = []


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	_build_rows()
	EventBus.inventory_changed.connect(_refresh)
	_refresh()


func _build_rows() -> void:
	var title: Label = Label.new()
	title.text = "INVENTARIO (I)"
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color(0.55, 0.9, 1.0, 1.0))
	_content.add_child(title)

	for _i: int in range(Inventory.DEFAULT_SLOT_COUNT):
		var label: Label = Label.new()
		label.add_theme_font_size_override("font_size", 12)
		_content.add_child(label)
		_slot_labels.append(label)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_inventory"):
		visible = not visible
		get_viewport().set_input_as_handled()


func _refresh() -> void:
	var inventory: Inventory = null
	if _player != null:
		inventory = _player.inventory
	for i: int in range(_slot_labels.size()):
		var slot: Inventory.Slot = null
		if inventory != null:
			slot = inventory.get_slot(i)
		var item: ItemData = null
		if slot != null and not slot.is_empty():
			item = ItemRegistry.get_item(slot.item_id)
		if item != null and slot != null:
			_slot_labels[i].text = "%d. %s x%d" % [i + 1, item.display_name, slot.count]
		else:
			_slot_labels[i].text = "%d. Vacio" % (i + 1)
