class_name WorldGrid
extends RefCounted

## Estructura de datos 2D pura: Vector2i(x, y) -> block_id.
## La fila y crece hacia abajo (como en pantalla).

var width: int = 0
var height: int = 0
var _blocks: Dictionary = {}


func resize(new_width: int, new_height: int) -> void:
	width = maxi(new_width, 0)
	height = maxi(new_height, 0)
	_blocks.clear()


func clear() -> void:
	_blocks.clear()


func is_inside(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < width and pos.y >= 0 and pos.y < height


func get_block(pos: Vector2i) -> int:
	if not is_inside(pos):
		return WorldConstants.BLOCK_AIR
	return int(_blocks.get(pos, WorldConstants.BLOCK_AIR))


func set_block(pos: Vector2i, block_id: int) -> void:
	if not is_inside(pos):
		return
	if block_id == WorldConstants.BLOCK_AIR:
		_blocks.erase(pos)
	else:
		_blocks[pos] = block_id


func is_solid(pos: Vector2i) -> bool:
	if not is_inside(pos):
		return false
	return BlockRegistry.is_solid(get_block(pos))


func get_all_solid_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y: int in range(height):
		for x: int in range(width):
			var cell: Vector2i = Vector2i(x, y)
			if is_solid(cell):
				cells.append(cell)
	return cells
