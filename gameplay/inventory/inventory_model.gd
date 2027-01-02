class_name InventoryModel
extends RefCounted

signal changed
signal item_added(item_id: StringName, slot: int)
signal item_sold(item_id: StringName, slot: int)

const MAX_SLOTS := 6

var slots: Array[StringName] = []
var gold: int = 0


func _init() -> void:
	slots.resize(MAX_SLOTS)
	for index in range(MAX_SLOTS):
		slots[index] = &""


func setup(starting_gold: int) -> void:
	gold = maxi(0, starting_gold)
	changed.emit()


func add_gold(amount: int) -> void:
	if amount == 0:
		return
	gold = maxi(0, gold + amount)
	changed.emit()


func can_afford(item_id: StringName) -> bool:
	var item := ItemCatalog.get_by_id(item_id)
	if item == null:
		return false
	var plan := get_craft_plan(item_id)
	return gold >= int(plan.get("cost", item.cost))


func can_buy(item_id: StringName) -> bool:
	var item := ItemCatalog.get_by_id(item_id)
	if item == null:
		return false
	if slots.has(item_id):
		return false
	var plan := get_craft_plan(item_id)
	var price := int(plan.get("cost", item.cost))
	if gold < price:
		return false
	if not is_full():
		return true
	return not (plan.get("slots", []) as Array).is_empty()


func get_craft_plan(item_id: StringName) -> Dictionary:
	var item := ItemCatalog.get_by_id(item_id)
	if item == null:
		return {"cost": 0, "slots": [], "uses_components": false}
	if item.build_paths.is_empty():
		return {"cost": item.cost, "slots": [], "uses_components": false}
	var component_slots: Array[int] = []
	var discount := 0
	for component_id: StringName in item.build_paths:
		var slot := slots.find(component_id)
		if slot < 0:
			return {"cost": item.cost, "slots": [], "uses_components": false}
		var component := ItemCatalog.get_by_id(component_id)
		if component == null:
			return {"cost": item.cost, "slots": [], "uses_components": false}
		component_slots.append(slot)
		discount += component.cost
	return {
		"cost": maxi(0, item.cost - discount),
		"slots": component_slots,
		"uses_components": true,
	}


func is_full() -> bool:
	return not slots.has(&"")


func buy_item(item_id: StringName) -> bool:
	var item := ItemCatalog.get_by_id(item_id)
	if item == null:
		return false
	if slots.has(item_id):
		return false
	var plan := get_craft_plan(item_id)
	var price := int(plan.get("cost", item.cost))
	var component_slots: Array = plan.get("slots", [])
	if gold < price:
		return false
	var slot := slots.find(&"")
	if slot == -1:
		if component_slots.is_empty():
			return false
		slot = int(component_slots[0])
	for component_slot: Variant in component_slots:
		slots[int(component_slot)] = &""
	gold -= price
	slots[slot] = item_id
	item_added.emit(item_id, slot)
	changed.emit()
	return true


func sell_item(slot: int) -> bool:
	if slot < 0 or slot >= MAX_SLOTS or slots[slot] == &"":
		return false
	var item := ItemCatalog.get_by_id(slots[slot])
	if item == null:
		return false
	var item_id := slots[slot]
	slots[slot] = &""
	gold += int(floor(float(item.cost) * 0.7))
	item_sold.emit(item_id, slot)
	changed.emit()
	return true


func get_item_ids() -> Array[StringName]:
	return slots.duplicate()


func get_bonuses() -> Dictionary:
	var total: Dictionary = {}
	for item_id: StringName in slots:
		if item_id == &"":
			continue
		var item := ItemCatalog.get_by_id(item_id)
		if item == null:
			continue
		for key: Variant in item.bonuses:
			total[key] = float(total.get(key, 0.0)) + float(item.bonuses[key])
	return total
