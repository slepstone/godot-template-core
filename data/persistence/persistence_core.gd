class_name PersistenceCore
extends RefCounted

var _config: PersistenceConfig
var _storage: PersistenceStorage
var _slot_count: int

var _profile: ProfileData
var _active_save: SaveData
var _active_slot: int = -1
var _active_dirty: bool = false
var _slots: Array[SaveData] = []


func _init(config: PersistenceConfig, storage: PersistenceStorage, slot_count: int) -> void:
	_config = config
	_storage = storage
	_slot_count = slot_count


func initialize() -> void:
	if _config == null:
		push_error("Persistence: missing config")
		return
	var err: Error = _storage.initialize()
	if err != OK and err != ERR_ALREADY_EXISTS:
		push_error("Persistence: failed to initialize storage (%s)" % error_string(err))
		return
	_load_or_create_profile()
	_load_slots()


func has_active_save() -> bool:
	return _active_save != null and _active_slot >= 0


func get_active_slot() -> int:
	return _active_slot


func get_active_save_payload() -> Resource:
	if not has_active_save() or _active_save.payload == null:
		return null
	return _active_save.payload.duplicate(true)


func get_profile_payload() -> Resource:
	if _profile == null or _profile.payload == null:
		return null
	return _profile.payload.duplicate(true)


func is_slot_empty(slot: int) -> bool:
	_validate_slot(slot)
	return _slots[slot] == null


func get_save(slot: int) -> SaveData:
	_validate_slot(slot)
	if _slots[slot] == null:
		return null
	return _slots[slot].duplicate(true)


func get_save_slot_snapshot() -> SaveSlotSnapshot:
	var snapshot: SaveSlotSnapshot = SaveSlotSnapshot.new()
	for place_index: int in _slot_count:
		var save: SaveData = _slots[place_index]
		var is_occupied: bool = save != null
		var updated_unix: int = save.updated_unix if is_occupied else 0
		snapshot.entries.append(
			SaveSlotSnapshotEntry.new(place_index, is_occupied, updated_unix)
		)
	return snapshot


func new_game(slot: int) -> void:
	_validate_slot(slot)
	var save := SaveData.new()
	save.updated_unix = int(Time.get_unix_time_from_system())
	save.payload = _duplicate_payload(_config.new_save_payload)
	_slots[slot] = save
	_write_save(slot)
	_active_slot = slot
	_active_save = save.duplicate(true)
	_active_dirty = false


func continue_game(slot: int) -> void:
	_validate_slot(slot)
	if _slots[slot] == null:
		push_error("Persistence: cannot continue empty slot %d" % slot)
		return
	_active_slot = slot
	_active_save = _slots[slot].duplicate(true)
	_active_dirty = false


func delete_save(slot: int) -> void:
	_validate_slot(slot)
	_slots[slot] = null
	var err: Error = _storage.delete_save(slot)
	if err != OK:
		push_error("Persistence: failed to delete slot %d (%s)" % [slot, error_string(err)])
	if _active_slot == slot:
		_clear_active()


func update_active_save(mutator: Callable) -> void:
	if not has_active_save():
		push_error("Persistence: no Active Save to update")
		return
	if _active_save.payload == null:
		push_error("Persistence: Active Save has no payload")
		return
	mutator.call(_active_save.payload)
	_active_dirty = true


func update_profile(mutator: Callable) -> void:
	if _profile == null or _profile.payload == null:
		push_error("Persistence: no Profile payload to update")
		return
	mutator.call(_profile.payload)
	_write_profile()


func commit_active_save() -> void:
	if not has_active_save():
		push_error("Persistence: no Active Save to Commit")
		return
	if not _active_dirty:
		return
	_active_save.updated_unix = int(Time.get_unix_time_from_system())
	_slots[_active_slot] = _active_save.duplicate(true)
	_write_save(_active_slot)
	_active_dirty = false


## Write Active Save payload to a chosen place and make it the Active Save.
func save_to_slot(slot: int) -> void:
	if not has_active_save():
		push_error("Persistence: no Active Save to Save to Slot")
		return
	_validate_slot(slot)
	_active_save.updated_unix = int(Time.get_unix_time_from_system())
	_slots[slot] = _active_save.duplicate(true)
	_write_save(slot)
	_active_slot = slot
	_active_dirty = false


func save_and_clear_active() -> void:
	if not has_active_save():
		push_error("Persistence: no Active Save to save and clear")
		return
	commit_active_save()
	_clear_active()


func abandon_active_save() -> void:
	if not has_active_save():
		push_error("Persistence: no Active Save to Abandon")
		return
	_clear_active()


func _clear_active() -> void:
	_active_save = null
	_active_slot = -1
	_active_dirty = false


func _write_profile() -> void:
	var err: Error = _storage.save_profile(_profile)
	if err != OK:
		push_error("Persistence: failed to save Profile (%s)" % error_string(err))


func _load_or_create_profile() -> void:
	if _storage.has_profile():
		var loaded: Resource = _storage.load_profile()
		if loaded is ProfileData:
			_profile = (loaded as ProfileData).duplicate(true)
			return
		push_warning("Persistence: corrupt Profile — recreating")
	_profile = ProfileData.new()
	_profile.payload = _duplicate_payload(_config.new_profile_payload)
	_write_profile()


func _load_slots() -> void:
	_slots.clear()
	_slots.resize(_slot_count)
	for slot: int in _slot_count:
		if _storage.has_save(slot):
			var loaded: Resource = _storage.load_save(slot)
			if loaded is SaveData:
				_slots[slot] = (loaded as SaveData).duplicate(true)
				continue
			push_warning("Persistence: corrupt Save in slot %d — treating as empty" % slot)
			var err: Error = _storage.delete_save(slot)
			if err != OK:
				push_error("Persistence: failed to delete corrupt slot %d (%s)" % [slot, error_string(err)])
		_slots[slot] = null


func _write_save(slot: int) -> void:
	var err: Error = _storage.save_save(slot, _slots[slot])
	if err != OK:
		push_error("Persistence: failed to save slot %d (%s)" % [slot, error_string(err)])


func _duplicate_payload(prototype: Resource) -> Resource:
	if prototype == null:
		push_error("Persistence: payload prototype is null — set PersistenceConfig")
		return null
	return prototype.duplicate(true)


func _validate_slot(slot: int) -> void:
	assert(slot >= 0 and slot < _slot_count, "Persistence: slot out of range")
