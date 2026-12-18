extends Node

const BLOCKS_JSON_PATH: String = "res://data/blocks/blocks.json"

var _blocks_by_id: Dictionary = {}
var _blocks_by_key: Dictionary = {}


func _ready() -> void:
	load_blocks_from_json(BLOCKS_JSON_PATH)


func load_blocks_from_json(path: String) -> void:
	_blocks_by_id.clear()
	_blocks_by_key.clear()

	if not FileAccess.file_exists(path):
		push_error("BlockRegistry: No se encontró el archivo %s" % path)
		return

	var file := FileAccess.open(path, FileAccess.READ)
	var content: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(content)
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("blocks"):
		push_error("BlockRegistry: Formato JSON inválido en %s" % path)
		return

	for entry: Dictionary in parsed["blocks"]:
		var data := BlockData.new()
		data.id = int(entry.get("id", 0))
		data.display_name = String(entry.get("display_name", "Unknown"))
		data.color = Color.html(String(entry.get("color", "#FF00FF")))
		data.hardness = float(entry.get("hardness", 1.0))
		data.is_solid = bool(entry.get("is_solid", true))
		data.is_breakable = bool(entry.get("is_breakable", true))

		_blocks_by_id[data.id] = data
		if entry.has("key"):
			_blocks_by_key[String(entry["key"])] = data


func get_block(id: int) -> BlockData:
	return _blocks_by_id.get(id, _blocks_by_id.get(0))


func get_block_by_key(key: String) -> BlockData:
	return _blocks_by_key.get(key, _blocks_by_id.get(0))


func is_solid(id: int) -> bool:
	var data: BlockData = get_block(id)
	return data != null and data.is_solid