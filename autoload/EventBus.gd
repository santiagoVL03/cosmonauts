extends Node

# Mundo y Chunks
signal chunk_updated(chunk_coords: Vector2i)
signal block_changed(world_pos: Vector2i, new_block_id: int)

# Interacción del jugador
signal block_mined(world_pos: Vector2i, block_id: int)
signal block_placed(world_pos: Vector2i, block_id: int)
signal selected_block_changed(block_id: int)
# Inventario y hotbar (el inventario vive en el Player; las senales avisan cambios)
signal inventory_changed
signal hotbar_selection_changed(slot_index: int)

# Estado del juego
signal game_state_changed(new_state: StringName)