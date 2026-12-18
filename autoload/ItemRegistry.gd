extends Node

## Registro data-driven de items: carga los ItemData (.tres) y los indexa por id y por bloque.

const ITEM_PATHS: Array[String] = [
	"res://data/items/station_metal.tres",
	"res://data/items/asteroid_rock.tres",
	"res://data/items/iron_ore.tres",
	"res://data/items/ship_glass.tres",
]

var _items_by_id: Dictionary = {}
var _items_by_block_id: Dictionary = {}


func _ready() -> void:
	load_items()


func load_items() -> void:
	_items_by_id.clear()
	_items_by_block_id.clear()
	for path: String in ITEM_PATHS:
		if not ResourceLoader.exists(path):
			push_error("ItemRegistry: No se encontro el item %s" % path)
			continue
		var item: ItemData = load(path) as ItemData
		if item == null:
			push_error("ItemRegistry: Recurso invalido en %s" % path)
			continue
		if item.id.is_empty():
			push_error("ItemRegistry: Item sin id en %s" % path)
			continue
		_items_by_id[item.id] = item
		_items_by_block_id[item.block_id] = item


func get_item(id: String) -> ItemData:
	return _items_by_id.get(id) as ItemData


func get_item_for_block(block_id: int) -> ItemData:
	return _items_by_block_id.get(block_id) as ItemData


func get_all_items() -> Array[ItemData]:
	var items: Array[ItemData] = []
	for value: Variant in _items_by_id.values():
		var item: ItemData = value as ItemData
		if item != null:
			items.append(item)
	return items
