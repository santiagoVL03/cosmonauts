class_name Player
extends CharacterBody3D

## Personaje 2.5D: movimiento en XY con Z bloqueada en 0, mineria y colocacion estilo Terraria.

const MOVE_SPEED: float = 6.5
const GROUND_ACCELERATION: float = 50.0
const AIR_ACCELERATION: float = 28.0
const JUMP_VELOCITY: float = 8.5
const GRAVITY: float = 15.0
const MAX_FALL_SPEED: float = 18.0

const CAMERA_HEIGHT_OFFSET: float = 1.0
const CAMERA_Z: float = 20.0
const CAMERA_FOLLOW_SPEED: float = 8.0

const INTERACTION_RANGE: float = 5.5
const PLAYER_HALF_WIDTH: float = 0.35
const PLAYER_HALF_HEIGHT: float = 0.9
const RESPAWN_DISTANCE: float = 12.0

const CURSOR_COLOR_MINE: Color = Color(0.35, 0.95, 1.0, 0.28)
const CURSOR_COLOR_PLACE: Color = Color(0.35, 1.0, 0.55, 0.28)
const CURSOR_COLOR_BLOCKED: Color = Color(1.0, 0.35, 0.3, 0.28)

@onready var _camera: Camera3D = $Camera3D
@onready var _cursor: MeshInstance3D = $CursorHighlight

var world_manager: WorldManager = null
var inventory: Inventory = Inventory.new()
var selected_hotbar_index: int = 0
var selected_block_id: int = WorldConstants.BLOCK_AIR

var _cursor_material: StandardMaterial3D = null
var _target_cell: Vector2i = Vector2i.ZERO
var _has_valid_target: bool = false


func _enter_tree() -> void:
	add_to_group("player")


func _ready() -> void:
	axis_lock_linear_z = true
	_camera.top_level = true
	_cursor.top_level = true
	_cursor.visible = false
	_cursor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_setup_cursor_material()
	inventory.changed.connect(_on_inventory_changed)

	world_manager = get_tree().get_first_node_in_group("world_manager") as WorldManager
	if world_manager != null:
		global_position = world_manager.get_spawn_position()
	_snap_camera()

	_select_hotbar_slot(0)


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY
	if not is_on_floor():
		velocity.y = maxf(velocity.y - GRAVITY * delta, -MAX_FALL_SPEED)

	var direction: float = Input.get_axis("move_left", "move_right")
	var target_speed: float = direction * MOVE_SPEED
	var acceleration: float = GROUND_ACCELERATION if is_on_floor() else AIR_ACCELERATION
	velocity.x = move_toward(velocity.x, target_speed, acceleration * delta)
	velocity.z = 0.0

	move_and_slide()
	global_position.z = WorldConstants.Z_PLANE

	_check_respawn()


func _process(delta: float) -> void:
	_update_camera(delta)
	_update_cursor_target()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton
		if not mouse_event.pressed:
			return
		match mouse_event.button_index:
			MOUSE_BUTTON_LEFT:
				_try_mine()
			MOUSE_BUTTON_RIGHT:
				_try_place()
			MOUSE_BUTTON_WHEEL_UP:
				_select_hotbar_slot(selected_hotbar_index - 1)
			MOUSE_BUTTON_WHEEL_DOWN:
				_select_hotbar_slot(selected_hotbar_index + 1)
	elif event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if not key_event.pressed or key_event.echo:
			return
		var index: int = _hotbar_index_from_key(key_event.physical_keycode)
		if index >= 0:
			_select_hotbar_slot(index)


func _setup_cursor_material() -> void:
	_cursor_material = StandardMaterial3D.new()
	_cursor_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cursor_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cursor_material.albedo_color = CURSOR_COLOR_MINE
	_cursor.material_override = _cursor_material


func _hotbar_index_from_key(physical_keycode: Key) -> int:
	match physical_keycode:
		KEY_1:
			return 0
		KEY_2:
			return 1
		KEY_3:
			return 2
		KEY_4:
			return 3
	return -1


func _select_hotbar_slot(index: int) -> void:
	selected_hotbar_index = posmod(index, Inventory.HOTBAR_SIZE)
	EventBus.hotbar_selection_changed.emit(selected_hotbar_index)
	_refresh_selected_block()


func _on_inventory_changed() -> void:
	_refresh_selected_block()


func _refresh_selected_block() -> void:
	var new_block_id: int = WorldConstants.BLOCK_AIR
	var slot: Inventory.Slot = inventory.get_slot(selected_hotbar_index)
	if slot != null and not slot.is_empty():
		var item: ItemData = ItemRegistry.get_item(slot.item_id)
		if item != null and BlockRegistry.is_solid(item.block_id):
			new_block_id = item.block_id
	if new_block_id == selected_block_id:
		return
	selected_block_id = new_block_id
	EventBus.selected_block_changed.emit(selected_block_id)


func _update_camera(delta: float) -> void:
	var target_position: Vector3 = _get_camera_target()
	var weight: float = 1.0 - exp(-CAMERA_FOLLOW_SPEED * delta)
	_camera.global_position = _camera.global_position.lerp(target_position, weight)


func _snap_camera() -> void:
	_camera.global_position = _get_camera_target()


func _get_camera_target() -> Vector3:
	return Vector3(global_position.x, global_position.y + CAMERA_HEIGHT_OFFSET, CAMERA_Z)


func _update_cursor_target() -> void:
	_has_valid_target = false
	var cell: Vector2i = _get_cell_under_mouse()
	if world_manager == null or not world_manager.is_inside(cell):
		_cursor.visible = false
		return
	if not _is_cell_in_reach(cell):
		_cursor.visible = false
		return
	_has_valid_target = true
	_target_cell = cell
	_cursor.visible = true
	_cursor.global_position = _cell_center(cell)
	if _cursor_material != null:
		_cursor_material.albedo_color = _get_cursor_color(world_manager.get_block(cell))


func _get_cell_under_mouse() -> Vector2i:
	var mouse_position: Vector2 = get_viewport().get_mouse_position()
	var ray_origin: Vector3 = _camera.project_ray_origin(mouse_position)
	var ray_direction: Vector3 = _camera.project_ray_normal(mouse_position)
	if absf(ray_direction.z) < 0.0001:
		return Vector2i(-1, -1)
	var distance: float = -ray_origin.z / ray_direction.z
	if distance < 0.0:
		return Vector2i(-1, -1)
	var hit_point: Vector3 = ray_origin + ray_direction * distance
	return Vector2i(roundi(hit_point.x), roundi(-hit_point.y))


func _get_cursor_color(block_id: int) -> Color:
	if block_id == WorldConstants.BLOCK_AIR:
		if selected_block_id == WorldConstants.BLOCK_AIR:
			return CURSOR_COLOR_BLOCKED
		return CURSOR_COLOR_PLACE
	var data: BlockData = BlockRegistry.get_block(block_id)
	if data != null and data.is_breakable:
		return CURSOR_COLOR_MINE
	return CURSOR_COLOR_BLOCKED


func _cell_center(cell: Vector2i) -> Vector3:
	return Vector3(
		float(cell.x) * WorldConstants.BLOCK_SIZE,
		-float(cell.y) * WorldConstants.BLOCK_SIZE,
		WorldConstants.Z_PLANE
	)


func _is_cell_in_reach(cell: Vector2i) -> bool:
	return global_position.distance_to(_cell_center(cell)) <= INTERACTION_RANGE


func _try_mine() -> void:
	if not _has_valid_target or world_manager == null:
		return
	var block_id: int = world_manager.get_block(_target_cell)
	if block_id == WorldConstants.BLOCK_AIR:
		return
	var data: BlockData = BlockRegistry.get_block(block_id)
	if data == null or not data.is_breakable:
		return
	world_manager.set_block(_target_cell, WorldConstants.BLOCK_AIR)
	var item: ItemData = ItemRegistry.get_item_for_block(block_id)
	if item != null:
		var leftover: int = inventory.add_item(item, 1)
		if leftover == 0:
			EventBus.inventory_changed.emit()
	EventBus.block_mined.emit(_target_cell, block_id)


func _try_place() -> void:
	if not _has_valid_target or world_manager == null:
		return
	if world_manager.get_block(_target_cell) != WorldConstants.BLOCK_AIR:
		return
	var slot: Inventory.Slot = inventory.get_slot(selected_hotbar_index)
	if slot == null or slot.is_empty():
		return
	var item: ItemData = ItemRegistry.get_item(slot.item_id)
	if item == null:
		return
	var block_id: int = item.block_id
	var data: BlockData = BlockRegistry.get_block(block_id)
	if data == null or not data.is_solid:
		return
	if _cell_overlaps_player(_target_cell):
		return
	if not inventory.remove_item(item.id, 1):
		return
	EventBus.inventory_changed.emit()
	world_manager.set_block(_target_cell, block_id)
	EventBus.block_placed.emit(_target_cell, block_id)


func _cell_overlaps_player(cell: Vector2i) -> bool:
	var half_size: float = WorldConstants.BLOCK_SIZE * 0.5
	var cell_center: Vector3 = _cell_center(cell)
	var cell_min_x: float = cell_center.x - half_size
	var cell_max_x: float = cell_center.x + half_size
	var cell_min_y: float = cell_center.y - half_size
	var cell_max_y: float = cell_center.y + half_size
	var player_min_x: float = global_position.x - PLAYER_HALF_WIDTH
	var player_max_x: float = global_position.x + PLAYER_HALF_WIDTH
	var player_min_y: float = global_position.y - PLAYER_HALF_HEIGHT
	var player_max_y: float = global_position.y + PLAYER_HALF_HEIGHT
	return (
		player_max_x > cell_min_x
		and player_min_x < cell_max_x
		and player_max_y > cell_min_y
		and player_min_y < cell_max_y
	)


func _check_respawn() -> void:
	if world_manager == null:
		return
	if global_position.y < world_manager.get_world_bottom_y() - RESPAWN_DISTANCE:
		_respawn()


func _respawn() -> void:
	if world_manager == null:
		return
	global_position = world_manager.get_spawn_position()
	velocity = Vector3.ZERO
	_snap_camera()
