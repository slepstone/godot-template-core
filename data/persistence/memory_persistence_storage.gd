class_name MemoryPersistenceStorage
extends PersistenceStorage

var _profile: Resource
var _saves: Dictionary[int, Resource] = {}


func initialize() -> Error:
	return OK


func has_profile() -> bool:
	return _profile != null


func load_profile() -> Resource:
	return _duplicate(_profile)


func save_profile(profile: ProfileData) -> Error:
	_profile = _duplicate(profile)
	return OK


func has_save(slot: int) -> bool:
	return _saves.has(slot)


func load_save(slot: int) -> Resource:
	return _duplicate(_saves.get(slot))


func save_save(slot: int, save: SaveData) -> Error:
	_saves[slot] = _duplicate(save)
	return OK


func delete_save(slot: int) -> Error:
	_saves.erase(slot)
	return OK


## Test-only setup for verifying Persistence recovery at its interface.
func seed_profile_for_testing(profile: Resource) -> void:
	_profile = _duplicate(profile)


## Test-only setup for verifying Persistence recovery at its interface.
func seed_save_for_testing(slot: int, save: Resource) -> void:
	_saves[slot] = _duplicate(save)


func _duplicate(value: Resource) -> Resource:
	if value == null:
		return null
	return value.duplicate(true)
