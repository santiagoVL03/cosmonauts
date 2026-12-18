class_name Inventory
extends RefCounted

## Inventario simple de ranuras con apilado. Logica pura, sin nodos ni autoloads.

signal changed

const HOTBAR_SIZE: int = 4
const DEFAULT_SLOT_COUNT: int = 8


class Slot:
	extends RefCounted

	var item_id: String = ""
	var count: int = 0

	func is_empty() -> bool:
		return item_id.is_empty() or count <= 0


var _slots: Array[Slot] = []


func _init(slot_count: int = DEFAULT_SLOT_COUNT) -> void:
	for _i: int in range(maxi(slot_count, 1)):
		_slots.append(Slot.new())


func get_slot_count() -> int:
	return _slots.size()


func get_slot(index: int) -> Slot:
	if index < 0 or index >= _slots.size():
		return null
	return _slots[index]


func add_item(item: ItemData, amount: int) -> int:
	## Agrega `amount` unidades y devuelve lo que no pudo entrar por falta de espacio.
	if item == null or amount <= 0:
		return maxi(amount, 0)
	var max_stack: int = maxi(item.max_stack, 1)
	var remaining: int = amount

	for slot: Slot in _slots:
		if remaining <= 0:
			break
		if slot.item_id == item.id and slot.count < max_stack:
			var added: int = mini(max_stack - slot.count, remaining)
			slot.count += added
			remaining -= added

	for slot: Slot in _slots:
		if remaining <= 0:
			break
		if slot.is_empty():
			var added: int = mini(max_stack, remaining)
			slot.item_id = item.id
			slot.count = added
			remaining -= added

	if remaining < amount:
		changed.emit()
	return remaining


func remove_item(item_id: String, amount: int) -> bool:
	## Quita `amount` unidades del item; devuelve false si no hay suficientes.
	if item_id.is_empty() or amount <= 0:
		return false
	if count_item(item_id) < amount:
		return false
	var remaining: int = amount
	for i: int in range(_slots.size() - 1, -1, -1):
		if remaining <= 0:
			break
		var slot: Slot = _slots[i]
		if slot.item_id != item_id or slot.count <= 0:
			continue
		var removed: int = mini(slot.count, remaining)
		slot.count -= removed
		remaining -= removed
		if slot.count <= 0:
			slot.count = 0
			slot.item_id = ""
	changed.emit()
	return true


func count_item(item_id: String) -> int:
	var total: int = 0
	for slot: Slot in _slots:
		if slot.item_id == item_id:
			total += slot.count
	return total
