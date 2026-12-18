class_name WorldManager
extends Node3D

## Traduce el WorldGrid 2D a bloques 3D (MultiMeshInstance3D) y colisiones 3D alineadas al grid.

@export var seed_value: int = 12345

@onready var _block_multimesh: MultiMeshInstance3D = $BlockMultimesh
@onready var _terrain_body: StaticBody3D = $TerrainBody

var _grid: WorldGrid = WorldGrid.new()
var _generator: ShipWorldGenerator = ShipWorldGenerator.new()


func _enter_tree() -> void:
	add_to_group("world_manager")


func _ready() -> void:
	EventBus.block_changed.connect(_on_block_changed)
	_generate_world()


func _generate_world() -> void:
	_generator.seed_value = seed_value
	_generator.generate(_grid)
	_refresh_visuals()
	_rebuild_collision()


func get_grid() -> WorldGrid:
	return _grid


func is_inside(pos: Vector2i) -> bool:
	return _grid.is_inside(pos)


func get_block(pos: Vector2i) -> int:
	return _grid.get_block(pos)


func set_block(pos: Vector2i, block_id: int) -> void:
	if not _grid.is_inside(pos):
		return
	if _grid.get_block(pos) == block_id:
		return
	_grid.set_block(pos, block_id)
	EventBus.block_changed.emit(pos, block_id)


func get_spawn_position() -> Vector3:
	var spawn_cell: Vector2i = _generator.spawn_cell
	# Centro de la celda inferior del interior + medio cuerpo del jugador (0.9 + margen).
	var spawn_y: float = (-float(spawn_cell.y) - 0.5 + 0.95) * WorldConstants.BLOCK_SIZE
	return Vector3(float(spawn_cell.x) * WorldConstants.BLOCK_SIZE, spawn_y, WorldConstants.Z_PLANE)


func get_world_bottom_y() -> float:
	return (-float(_grid.height) + 0.5) * WorldConstants.BLOCK_SIZE


func grid_to_world(cell: Vector2i) -> Vector3:
	return Vector3(
		float(cell.x) * WorldConstants.BLOCK_SIZE,
		-float(cell.y) * WorldConstants.BLOCK_SIZE,
		WorldConstants.Z_PLANE
	)


func _on_block_changed(_world_pos: Vector2i, _new_block_id: int) -> void:
	_refresh_visuals()
	_rebuild_collision()


func _refresh_visuals() -> void:
	var multimesh: MultiMesh = _block_multimesh.multimesh
	if multimesh == null:
		return
	var cells: Array[Vector2i] = _grid.get_all_solid_cells()
	if multimesh.instance_count != cells.size():
		multimesh.instance_count = cells.size()
	for i: int in range(cells.size()):
		var cell: Vector2i = cells[i]
		var block_data: BlockData = BlockRegistry.get_block(_grid.get_block(cell))
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, grid_to_world(cell)))
		if block_data != null:
			multimesh.set_instance_color(i, block_data.color)


func _rebuild_collision() -> void:
	for child: Node in _terrain_body.get_children():
		_terrain_body.remove_child(child)
		child.queue_free()

	# Fusiona bloques solidos consecutivos de cada fila en una sola caja.
	for y: int in range(_grid.height):
		var run_start: int = -1
		for x: int in range(_grid.width + 1):
			var solid: bool = x < _grid.width and _grid.is_solid(Vector2i(x, y))
			if solid and run_start == -1:
				run_start = x
			elif not solid and run_start != -1:
				_add_collision_box(run_start, y, x - run_start)
				run_start = -1


func _add_collision_box(start_x: int, row_y: int, run_length: int) -> void:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(
		float(run_length) * WorldConstants.BLOCK_SIZE,
		WorldConstants.BLOCK_SIZE,
		WorldConstants.BLOCK_SIZE
	)
	var collision_shape: CollisionShape3D = CollisionShape3D.new()
	collision_shape.shape = shape
	collision_shape.position = Vector3(
		(float(start_x) + float(run_length - 1) * 0.5) * WorldConstants.BLOCK_SIZE,
		-float(row_y) * WorldConstants.BLOCK_SIZE,
		WorldConstants.Z_PLANE
	)
	_terrain_body.add_child(collision_shape)
