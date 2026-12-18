extends Node3D

## Orquestador raiz del mundo tutorial: HUD simple con controles y bloque seleccionado.

@onready var _debug_label: Label = $HUD/DebugLabel
@onready var _player: Player = $Player


func _ready() -> void:
	EventBus.selected_block_changed.connect(_on_selected_block_changed)
	_update_debug_label(_player.selected_block_id)


func _on_selected_block_changed(block_id: int) -> void:
	_update_debug_label(block_id)


func _update_debug_label(block_id: int) -> void:
	var block_name: String = "Vacio"
	if block_id != WorldConstants.BLOCK_AIR:
		var data: BlockData = BlockRegistry.get_block(block_id)
		if data != null:
			block_name = data.display_name
	_debug_label.text = "KOSMONAUT - Mundo tutorial\nA/D o Flechas: mover | Espacio: saltar\nClick izq: minar | Click der: colocar\n1-4 o rueda: hotbar | I: inventario\nBloque seleccionado: %s" % block_name
