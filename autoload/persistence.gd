extends Node

enum StorageKind {
	RESOURCE,
	MEMORY,
}

@export var config: PersistenceConfig
@export var storage_kind: StorageKind = StorageKind.RESOURCE
@export var slot_count: int = 3

var _persistence: PersistenceCore


func _ready() -> void:
	if config == null:
		push_error("Persistence: config is not assigned")
		return
	var storage: PersistenceStorage = _make_storage()
	_persistence = PersistenceCore.new(config, storage, slot_count)
	_persistence.initialize()


func _make_storage() -> PersistenceStorage:
	match storage_kind:
		StorageKind.MEMORY:
			return MemoryPersistenceStorage.new()
		_:
			return ResourcePersistenceStorage.new()


func has_active_save() -> bool:
	return _persistence.has_active_save()


func get_active_slot() -> int:
	return _persistence.get_active_slot()


func get_active_save_payload() -> Resource:
	return _persistence.get_active_save_payload()


func get_profile_payload() -> Resource:
	return _persistence.get_profile_payload()


func is_slot_empty(slot: int) -> bool:
	return _persistence.is_slot_empty(slot)


func get_save(slot: int) -> SaveData:
	return _persistence.get_save(slot)


func get_save_slot_snapshot() -> SaveSlotSnapshot:
	return _persistence.get_save_slot_snapshot()


func new_game(slot: int) -> void:
	_persistence.new_game(slot)


func continue_game(slot: int) -> void:
	_persistence.continue_game(slot)


func delete_save(slot: int) -> void:
	_persistence.delete_save(slot)


func update_active_save(mutator: Callable) -> void:
	_persistence.update_active_save(mutator)


func update_profile(mutator: Callable) -> void:
	_persistence.update_profile(mutator)


func commit_active_save() -> void:
	_persistence.commit_active_save()


func save_to_slot(slot: int) -> void:
	_persistence.save_to_slot(slot)


func save_and_clear_active() -> void:
	_persistence.save_and_clear_active()


func abandon_active_save() -> void:
	_persistence.abandon_active_save()
