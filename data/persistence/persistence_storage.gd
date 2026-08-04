@abstract
class_name PersistenceStorage
extends RefCounted


@abstract func initialize() -> Error


@abstract func has_profile() -> bool


@abstract func load_profile() -> Resource


@abstract func save_profile(profile: ProfileData) -> Error


@abstract func has_save(slot: int) -> bool


@abstract func load_save(slot: int) -> Resource


@abstract func save_save(slot: int, save: SaveData) -> Error


@abstract func delete_save(slot: int) -> Error
