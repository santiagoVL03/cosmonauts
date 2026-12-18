class_name ItemData
extends Resource

## Definicion data-driven de un item. Los items colocables referencian un bloque por block_id.

@export var id: String = ""
@export var display_name: String = "Item"
@export var block_id: int = 0
@export var max_stack: int = 99
