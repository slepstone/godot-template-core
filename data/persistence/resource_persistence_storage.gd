class_name ResourcePersistenceStorage
extends PersistenceStorage

const PROFILE_PATH: String = "user://profile.tres"
const SAVE_PATH_FORMAT: String = "user://saves/slot_%d.tres"


func initialize() -> Error:
	return DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))


func has_profile() -> bool:
	return ResourceLoader.exists(PROFILE_PATH)


func load_profile() -> Resource:
	return ResourceLoader.load(PROFILE_PATH, "", ResourceLoader.CACHE_MODE_IGNORE)


func save_profile(profile: ProfileData) -> Error:
	return ResourceSaver.save(profile, PROFILE_PATH)


func has_save(slot: int) -> bool:
	return ResourceLoader.exists(_save_path(slot))


func load_save(slot: int) -> Resource:
	return ResourceLoader.load(_save_path(slot), "", ResourceLoader.CACHE_MODE_IGNORE)


func save_save(slot: int, save: SaveData) -> Error:
	return ResourceSaver.save(save, _save_path(slot))


func delete_save(slot: int) -> Error:
	var path: String = _save_path(slot)
	if not FileAccess.file_exists(path):
		return OK
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _save_path(slot: int) -> String:
	return SAVE_PATH_FORMAT % slot
