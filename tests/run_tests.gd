extends SceneTree

## Headless tests for Bootstrap Core.
## Run via: ./tools/run_tests.sh
const LocaleCatalog = preload("res://addons/bootstrap_core/data/localization/locale_catalog.gd")
const LocaleCatalogEntry = preload("res://addons/bootstrap_core/data/localization/locale_catalog_entry.gd")
const SettingsScript = preload("res://addons/bootstrap_core/autoload/settings.gd")
const AudioSettingsScript = preload("res://addons/bootstrap_core/autoload/audio_settings.gd")
const DisplaySettingsScript = preload("res://addons/bootstrap_core/autoload/display_settings.gd")
const ControlsSettingsScript = preload("res://addons/bootstrap_core/autoload/controls_settings.gd")
const SettingsData = preload("res://addons/bootstrap_core/data/settings/settings_data.gd")
const RevealBlockCoordinator = preload("res://addons/bootstrap_core/autoload/reveal_block_coordinator.gd")
const ControllerKinds = preload("res://addons/bootstrap_core/data/input/controller_kinds.gd")
const TestPreparationFailureOverlay = preload("res://tests/test_preparation_failure_overlay.gd")

func _initialize() -> void:
	var failures: int = 0
	failures += _test_locale_catalog_normalizes_to_its_fallback()
	failures += _test_locale_catalog_detects_os_locale()
	failures += _test_settings_uses_locale_catalog()
	failures += _test_settings_delegates_audio_validation()
	failures += _test_settings_recreates_legacy_snapshot()
	failures += _test_controller_kind_from_joy_name()
	failures += _test_active_controller_resolution()
	failures += _test_settings_controller_preference()
	failures += _test_mount_order_sorts_pck_filenames()
	failures += _test_mount_order_ignores_non_pck()
	failures += _test_mount_order_empty_listing()
	failures += _test_discover_paths_orders_and_filters()
	failures += _test_discover_paths_missing_dir()
	failures += _test_mount_all_records_success_in_order()
	failures += _test_mount_all_skips_failure_and_continues()
	failures += _test_mount_all_empty_paths()
	failures += _test_persistence_lifecycle_uses_memory_storage()
	failures += _test_persistence_builds_save_slot_snapshots()
	failures += _test_persistence_recovers_from_invalid_storage_data()
	failures += _test_reveal_block_releases_once()
	failures += _test_reveal_block_reports_failure_until_invalidated()
	failures += _test_reveal_block_coordinator_reveals_after_all_blocks_release()
	failures += _test_reveal_block_coordinator_retries_the_active_failure()
	failures += _test_reveal_block_coordinator_queues_failures()
	failures += _test_reveal_block_coordinator_requests_fallback()
	if failures > 0:
		push_error("run_tests: %d failure(s)" % failures)
		quit(1)
		return
	print("run_tests: ok")
	quit(0)


func _test_locale_catalog_normalizes_to_its_fallback() -> int:
	var catalog: LocaleCatalog = load("res://data/localization/locale_catalog.tres") as LocaleCatalog
	if catalog == null:
		push_error("Locale Catalog should load")
		return 1
	if not catalog.supports(catalog.fallback_locale):
		push_error("Locale Catalog Fallback Locale should be supported")
		return 1
	if catalog.normalize("unsupported") != catalog.fallback_locale:
		push_error("Locale Catalog should normalize unsupported Locales to its Fallback Locale")
		return 1
	if catalog.normalize("ja") != "ja":
		push_error("Locale Catalog should preserve supported Locales")
		return 1
	return 0


func _test_locale_catalog_detects_os_locale() -> int:
	var catalog: LocaleCatalog = load("res://data/localization/locale_catalog.tres") as LocaleCatalog
	if catalog == null:
		push_error("Locale Catalog should load")
		return 1

	var failures: int = 0
	failures += _expect_detected_locale(catalog, "zh_CN", "zh", "zh_CN")
	failures += _expect_detected_locale(catalog, "ja_JP", "ja", "ja")
	failures += _expect_detected_locale(catalog, "en_GB", "en", "en")
	failures += _expect_detected_locale(catalog, "zh_TW", "zh", "zh_TW")
	failures += _expect_detected_locale(catalog, "zh_HK", "zh", "zh_TW")
	failures += _expect_detected_locale(catalog, "zh_MO", "zh", "zh_TW")
	failures += _expect_detected_locale(catalog, "zh_SG", "zh", "zh_CN")
	failures += _expect_detected_locale(catalog, "fr_CA", "fr", catalog.fallback_locale)
	return failures


func _expect_detected_locale(
	catalog: LocaleCatalog,
	os_locale: String,
	os_language: String,
	expected: String
) -> int:
	var detected: String = catalog.detect_from_os(os_locale, os_language)
	if detected == expected:
		return 0
	push_error(
		"Locale Catalog should detect %s for %s/%s; got %s"
		% [expected, os_locale, os_language, detected]
	)
	return 1


func _test_settings_uses_locale_catalog() -> int:
	var settings: SettingsScript = _create_settings()
	var display_settings: DisplaySettingsScript = settings.get_display_settings()
	var original: DisplaySettingsData = display_settings.get_snapshot()
	var catalog: Array[LocaleCatalogEntry] = display_settings.get_locale_catalog()
	if catalog.is_empty():
		push_error("Display Settings should expose the authored Locale Catalog")
		settings.queue_free()
		return 1

	var target_locale: String = catalog[0].code
	if target_locale == original.locale and catalog.size() > 1:
		target_locale = catalog[1].code
	var changes: PackedStringArray = PackedStringArray()
	var on_locale_changed: Callable = func(locale: String) -> void:
		changes.append(locale)
	display_settings.locale_changed.connect(on_locale_changed)

	display_settings.set_locale(target_locale)
	display_settings.set_locale(target_locale)
	display_settings.set_locale("unsupported")
	var changed_snapshot: DisplaySettingsData = display_settings.get_snapshot()
	display_settings.set_locale(original.locale)
	display_settings.locale_changed.disconnect(on_locale_changed)
	settings.queue_free()

	if changed_snapshot.locale != target_locale:
		push_error("Display Settings should accept Locales from its Locale Catalog")
		return 1
	if changes.count(target_locale) != 1:
		push_error("Display Settings should emit locale_changed once for an actual Locale change")
		return 1
	return 0


func _test_settings_delegates_audio_validation() -> int:
	var settings: SettingsScript = _create_settings()
	var audio_settings: AudioSettingsScript = settings.get_audio_settings()
	audio_settings.set_master_volume(2.0)
	var snapshot: AudioSettingsData = audio_settings.get_snapshot()
	settings.queue_free()
	if not is_equal_approx(snapshot.master_volume, 1.0):
		push_error("Audio Settings should clamp its own volume")
		return 1
	return 0


func _test_settings_recreates_legacy_snapshot() -> int:
	var legacy_file: FileAccess = FileAccess.open(SettingsScript.SETTINGS_PATH, FileAccess.WRITE)
	if legacy_file == null:
		push_error("Settings test should write a legacy Settings Snapshot")
		return 1
	legacy_file.store_string(
		"""[gd_resource type="Resource" script_class="SettingsData" load_steps=2 format=3]

[ext_resource type="Script" path="res://addons/bootstrap_core/data/settings/settings_data.gd" id="1"]

[resource]
script = ExtResource("1")
master_volume = 0.25
music_volume = 0.5
sfx_volume = 0.75
window_mode = 3
locale = "ja"
controller_preference = 2
"""
	)
	legacy_file.close()

	var settings: SettingsScript = _create_settings()
	var snapshot: SettingsData = settings.get_snapshot()
	settings.queue_free()

	if snapshot.audio == null or snapshot.display == null or snapshot.controls == null:
		push_error("Settings should recreate a legacy flat Settings Snapshot")
		return 1
	if not is_equal_approx(snapshot.audio.master_volume, 1.0):
		push_error("Settings should replace legacy values with module defaults")
		return 1
	return 0


func _create_settings() -> SettingsScript:
	var settings: SettingsScript = SettingsScript.new()
	var audio_settings: AudioSettingsScript = AudioSettingsScript.new()
	var display_settings: DisplaySettingsScript = DisplaySettingsScript.new()
	var controls_settings: ControlsSettingsScript = ControlsSettingsScript.new()
	display_settings.locale_catalog = load("res://data/localization/locale_catalog.tres") as LocaleCatalog
	settings.add_child(audio_settings)
	settings.add_child(display_settings)
	settings.add_child(controls_settings)
	settings._audio_settings = audio_settings
	settings._display_settings = display_settings
	settings._controls_settings = controls_settings
	root.add_child(settings)
	settings._ready()
	return settings


func _test_controller_kind_from_joy_name() -> int:
	var cases: Array[Dictionary] = [
		{"name": "Xbox Series Controller", "kind": ControllerKinds.Kind.XBOX},
		{"name": "Xbox One Wired Controller", "kind": ControllerKinds.Kind.XBOX},
		{"name": "DualSense Wireless Controller", "kind": ControllerKinds.Kind.PLAYSTATION},
		{"name": "PS5 Controller", "kind": ControllerKinds.Kind.PLAYSTATION},
		{"name": "PS4 Controller", "kind": ControllerKinds.Kind.PLAYSTATION},
		{"name": "Nintendo Switch Pro Controller", "kind": ControllerKinds.Kind.NINTENDO},
		{"name": "Joy-Con (L)", "kind": ControllerKinds.Kind.NINTENDO},
		{"name": "Wireless Controller", "kind": ControllerKinds.Kind.GENERIC_GAMEPAD},
		{"name": "", "kind": ControllerKinds.Kind.GENERIC_GAMEPAD},
	]
	for case: Dictionary in cases:
		var got: ControllerKinds.Kind = ControllerKinds.kind_from_joy_name(str(case["name"]))
		var expected: ControllerKinds.Kind = case["kind"] as ControllerKinds.Kind
		if got != expected:
			push_error(
				"kind_from_joy_name(%s) should be %s; got %s"
				% [str(case["name"]), str(expected), str(got)]
			)
			return 1
	return 0


func _test_active_controller_resolution() -> int:
	var no_pads: Array[ControllerKinds.Kind] = []
	var xbox_then_ps: Array[ControllerKinds.Kind] = [
		ControllerKinds.Kind.XBOX,
		ControllerKinds.Kind.PLAYSTATION,
	]
	var playstation_only: Array[ControllerKinds.Kind] = [ControllerKinds.Kind.PLAYSTATION]
	var xbox_only: Array[ControllerKinds.Kind] = [ControllerKinds.Kind.XBOX]

	# Boot / Auto, no activity
	if (
		ControllerKinds.resolve_active(
			ControllerKinds.Preference.AUTO, false, ControllerKinds.Kind.KEYBOARD_MOUSE, no_pads, false
		)
		!= ControllerKinds.Kind.KEYBOARD_MOUSE
	):
		push_error("Auto boot without pads should be Keyboard & Mouse")
		return 1
	if (
		ControllerKinds.resolve_active(
			ControllerKinds.Preference.AUTO, false, ControllerKinds.Kind.KEYBOARD_MOUSE, no_pads, true
		)
		!= ControllerKinds.Kind.TOUCH
	):
		push_error("Auto boot on touch-primary should be Touch")
		return 1
	if (
		ControllerKinds.resolve_active(
			ControllerKinds.Preference.AUTO,
			false,
			ControllerKinds.Kind.KEYBOARD_MOUSE,
			xbox_then_ps,
			false
		)
		!= ControllerKinds.Kind.XBOX
	):
		push_error("Auto boot with pads should be first connected gamepad kind")
		return 1

	# Auto follows last available activity
	if (
		ControllerKinds.resolve_active(
			ControllerKinds.Preference.AUTO,
			true,
			ControllerKinds.Kind.PLAYSTATION,
			xbox_then_ps,
			false
		)
		!= ControllerKinds.Kind.PLAYSTATION
	):
		push_error("Auto should keep last available PlayStation activity")
		return 1
	if (
		ControllerKinds.resolve_active(
			ControllerKinds.Preference.AUTO,
			true,
			ControllerKinds.Kind.PLAYSTATION,
			xbox_only,
			false
		)
		!= ControllerKinds.Kind.XBOX
	):
		push_error("Auto should drop disconnected last kind and re-resolve")
		return 1

	# Category lock
	if (
		ControllerKinds.resolve_active(
			ControllerKinds.Preference.GAMEPAD,
			true,
			ControllerKinds.Kind.KEYBOARD_MOUSE,
			playstation_only,
			false
		)
		!= ControllerKinds.Kind.PLAYSTATION
	):
		push_error("Gamepad lock should ignore Keyboard & Mouse activity when pads exist")
		return 1
	if (
		ControllerKinds.resolve_active(
			ControllerKinds.Preference.GAMEPAD,
			true,
			ControllerKinds.Kind.XBOX,
			xbox_then_ps,
			false
		)
		!= ControllerKinds.Kind.XBOX
	):
		push_error("Gamepad lock should keep last gamepad activity within category")
		return 1
	if (
		ControllerKinds.resolve_active(
			ControllerKinds.Preference.KEYBOARD_MOUSE,
			true,
			ControllerKinds.Kind.PLAYSTATION,
			playstation_only,
			false
		)
		!= ControllerKinds.Kind.KEYBOARD_MOUSE
	):
		push_error("Keyboard & Mouse lock should stay Keyboard & Mouse")
		return 1

	# Unsatisfiable lock behaves like Auto without rewriting Preference (caller keeps Preference)
	if (
		ControllerKinds.resolve_active(
			ControllerKinds.Preference.GAMEPAD,
			true,
			ControllerKinds.Kind.KEYBOARD_MOUSE,
			no_pads,
			false
		)
		!= ControllerKinds.Kind.KEYBOARD_MOUSE
	):
		push_error("Unsatisfiable Gamepad lock should follow last activity of any kind")
		return 1
	if (
		ControllerKinds.resolve_active(
			ControllerKinds.Preference.GAMEPAD,
			false,
			ControllerKinds.Kind.KEYBOARD_MOUSE,
			no_pads,
			true
		)
		!= ControllerKinds.Kind.TOUCH
	):
		push_error("Unsatisfiable Gamepad lock with no activity should use Auto boot heuristic")
		return 1
	return 0


func _test_settings_controller_preference() -> int:
	var settings: SettingsScript = _create_settings()
	var controls_settings: ControlsSettingsScript = settings.get_controls_settings()
	var original: ControlsSettingsData = controls_settings.get_snapshot()
	var target: ControllerKinds.Preference = ControllerKinds.Preference.GAMEPAD
	if original.controller_preference == target:
		target = ControllerKinds.Preference.TOUCH
	var changes: Array[int] = []
	var on_changed: Callable = func(preference: int) -> void:
		changes.append(preference)
	controls_settings.controller_preference_changed.connect(on_changed)

	controls_settings.set_controller_preference(target)
	controls_settings.set_controller_preference(target)
	controls_settings.set_controller_preference(99 as ControllerKinds.Preference)
	var changed_snapshot: ControlsSettingsData = controls_settings.get_snapshot()
	controls_settings.set_controller_preference(
		original.controller_preference as ControllerKinds.Preference
	)
	controls_settings.controller_preference_changed.disconnect(on_changed)
	settings.queue_free()

	if changed_snapshot.controller_preference != target:
		push_error("Controls Settings should persist Controller Preference")
		return 1
	if changes.count(target) != 1:
		push_error("Controls Settings should emit controller_preference_changed once for an actual change")
		return 1
	return 0


func _test_mount_order_sorts_pck_filenames() -> int:
	var ordered: PackedStringArray = BundleCatalog.mount_order_from_names(
		PackedStringArray(["z_extra.pck", "a_base.pck", "m_mid.pck"])
	)
	var expected: PackedStringArray = PackedStringArray(["a_base.pck", "m_mid.pck", "z_extra.pck"])
	if ordered != expected:
		push_error(
			"mount_order_from_names should sort by filename; got %s expected %s"
			% [str(ordered), str(expected)]
		)
		return 1
	return 0


func _test_mount_order_ignores_non_pck() -> int:
	var ordered: PackedStringArray = BundleCatalog.mount_order_from_names(
		PackedStringArray(["readme.txt", "b.pck", "notes.md", "a.pck"])
	)
	var expected: PackedStringArray = PackedStringArray(["a.pck", "b.pck"])
	if ordered != expected:
		push_error(
			"mount_order_from_names should keep only .pck; got %s expected %s"
			% [str(ordered), str(expected)]
		)
		return 1
	return 0


func _test_mount_order_empty_listing() -> int:
	var ordered: PackedStringArray = BundleCatalog.mount_order_from_names(PackedStringArray())
	if not ordered.is_empty():
		push_error("mount_order_from_names should return empty for empty listing; got %s" % str(ordered))
		return 1
	return 0


func _test_discover_paths_orders_and_filters() -> int:
	var dir_path: String = "user://bundle_catalog_test"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_path))
	var abs_dir: String = ProjectSettings.globalize_path(dir_path)
	_write_empty_file(abs_dir.path_join("z_extra.pck"))
	_write_empty_file(abs_dir.path_join("a_base.pck"))
	_write_empty_file(abs_dir.path_join("readme.txt"))
	var paths: PackedStringArray = BundleCatalog.discover_paths(abs_dir)
	var expected: PackedStringArray = PackedStringArray([
		abs_dir.path_join("a_base.pck"),
		abs_dir.path_join("z_extra.pck"),
	])
	_remove_dir_files(abs_dir)
	if paths != expected:
		push_error("discover_paths should return sorted .pck paths; got %s expected %s" % [str(paths), str(expected)])
		return 1
	return 0


func _test_discover_paths_missing_dir() -> int:
	var paths: PackedStringArray = BundleCatalog.discover_paths(
		ProjectSettings.globalize_path("user://bundle_catalog_missing_dir")
	)
	if not paths.is_empty():
		push_error("discover_paths should return empty for missing dir; got %s" % str(paths))
		return 1
	return 0


func _write_empty_file(path: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("test setup failed to write %s" % path)
		return
	file.close()


func _remove_dir_files(abs_dir: String) -> void:
	var dir: DirAccess = DirAccess.open(abs_dir)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry: String = dir.get_next()
	while entry != "":
		if not dir.current_is_dir():
			dir.remove(entry)
		entry = dir.get_next()
	dir.list_dir_end()


func _test_mount_all_records_success_in_order() -> int:
	var mounter := BundleMounter.new()
	var calls: PackedStringArray = PackedStringArray()
	var loader := func(path: String) -> bool:
		calls.append(path)
		return true
	mounter.mount_all(PackedStringArray(["a.pck", "b.pck"]), loader)
	var expected: PackedStringArray = PackedStringArray(["a.pck", "b.pck"])
	if calls != expected:
		push_error("mount_all should invoke loader in path order; got %s" % str(calls))
		return 1
	if mounter.mounted != expected:
		push_error("mount_all should record mounted paths in order; got %s" % str(mounter.mounted))
		return 1
	if not mounter.skipped.is_empty():
		push_error("mount_all should leave skipped empty when all succeed; got %s" % str(mounter.skipped))
		return 1
	return 0


func _test_mount_all_skips_failure_and_continues() -> int:
	var mounter := BundleMounter.new()
	var loader := func(path: String) -> bool:
		return path != "bad.pck"
	mounter.mount_all(PackedStringArray(["ok1.pck", "bad.pck", "ok2.pck"]), loader)
	var expected_mounted: PackedStringArray = PackedStringArray(["ok1.pck", "ok2.pck"])
	var expected_skipped: PackedStringArray = PackedStringArray(["bad.pck"])
	if mounter.mounted != expected_mounted:
		push_error("mount_all should keep mounting after failure; mounted=%s" % str(mounter.mounted))
		return 1
	if mounter.skipped != expected_skipped:
		push_error("mount_all should record skipped failures; skipped=%s" % str(mounter.skipped))
		return 1
	return 0


func _test_mount_all_empty_paths() -> int:
	var mounter := BundleMounter.new()
	mounter.mount_all(PackedStringArray(), func(_path: String) -> bool: return true)
	if not mounter.mounted.is_empty() or not mounter.skipped.is_empty():
		push_error("mount_all should no-op on empty paths")
		return 1
	return 0


func _test_persistence_lifecycle_uses_memory_storage() -> int:
	var storage := MemoryPersistenceStorage.new()
	var persistence: PersistenceCore = _new_persistence(storage)
	persistence.initialize()
	if persistence.get_profile_payload() == null:
		push_error("Persistence should create a missing Profile")
		return 1

	persistence.update_profile(func(payload: Resource) -> void: payload.resource_name = "profile-updated")
	persistence.new_game(0)
	persistence.update_active_save(func(payload: Resource) -> void: payload.resource_name = "committed")
	persistence.commit_active_save()

	var reloaded: PersistenceCore = _new_persistence(storage)
	reloaded.initialize()
	if reloaded.get_profile_payload().resource_name != "profile-updated":
		push_error("Persistence should write Profile updates immediately")
		return 1
	reloaded.continue_game(0)
	if reloaded.get_active_save_payload().resource_name != "committed":
		push_error("Persistence should load the Committed Active Save")
		return 1

	reloaded.update_active_save(func(payload: Resource) -> void: payload.resource_name = "abandoned")
	reloaded.abandon_active_save()
	var after_abandon: PersistenceCore = _new_persistence(storage)
	after_abandon.initialize()
	after_abandon.continue_game(0)
	if after_abandon.get_active_save_payload().resource_name != "committed":
		push_error("Abandon should discard uncommitted Active Save changes")
		return 1
	after_abandon.delete_save(0)
	if not after_abandon.is_slot_empty(0):
		push_error("Persistence should delete the selected Save")
		return 1
	return 0


func _test_persistence_builds_save_slot_snapshots() -> int:
	var persistence: PersistenceCore = _new_persistence(MemoryPersistenceStorage.new())
	persistence.initialize()
	var initial: SaveSlotSnapshot = persistence.get_save_slot_snapshot()
	if initial.entries.size() != 3:
		push_error("Save Slot Snapshot should include every configured place")
		return 1
	for place_index: int in initial.entries.size():
		var entry: SaveSlotSnapshotEntry = initial.entry_for_place(place_index)
		if entry.place_index != place_index or entry.is_occupied or entry.updated_unix != 0:
			push_error("New Save Slot Snapshot places should be empty and ordered")
			return 1
	persistence.new_game(1)
	var after_new_game: SaveSlotSnapshot = persistence.get_save_slot_snapshot()
	var occupied: SaveSlotSnapshotEntry = after_new_game.entry_for_place(1)
	if not occupied.is_occupied or occupied.updated_unix <= 0:
		push_error("Save Slot Snapshot should expose an occupied Save's update timestamp")
		return 1
	return 0


func _test_persistence_recovers_from_invalid_storage_data() -> int:
	var storage := MemoryPersistenceStorage.new()
	storage.seed_profile_for_testing(Resource.new())
	storage.seed_save_for_testing(1, Resource.new())
	var persistence: PersistenceCore = _new_persistence(storage)
	persistence.initialize()
	if persistence.get_profile_payload() == null:
		push_error("Persistence should recreate a corrupt Profile")
		return 1
	if not persistence.is_slot_empty(1):
		push_error("Persistence should treat a corrupt Save as empty")
		return 1
	if storage.has_save(1):
		push_error("Persistence should remove a corrupt Save")
		return 1
	return 0


func _test_reveal_block_releases_once() -> int:
	var releases: Array[int] = [0]
	var release_callback: Callable = func(_block: RevealBlock) -> void: releases[0] += 1
	var block: RevealBlock = RevealBlock.new("test")
	block.released.connect(release_callback)
	block.release()
	block.release()
	if releases[0] != 1:
		push_error("Reveal Block should release exactly once; got %d releases" % releases[0])
		return 1
	return 0


func _test_reveal_block_reports_failure_until_invalidated() -> int:
	var failures: Array[int] = [0]
	var messages: PackedStringArray = PackedStringArray()
	var failure_callback: Callable = func(
		_block: RevealBlock,
		failure: PreparationFailure
	) -> void:
		failures[0] += 1
		messages.append(failure.message)
	var block: RevealBlock = RevealBlock.new(
		"test"
	)
	block.failed.connect(failure_callback)
	block.fail("first")
	block.invalidate()
	block.fail("ignored")
	if failures[0] != 1 or messages != PackedStringArray(["first"]):
		push_error("Reveal Block should stop reporting failures after invalidation")
		return 1
	return 0


func _test_reveal_block_coordinator_reveals_after_all_blocks_release() -> int:
	var coordinator: RevealBlockCoordinator = _new_reveal_block_coordinator()
	coordinator.begin_session()
	var first: RevealBlock = coordinator.block_reveal(root, "first")
	var second: RevealBlock = coordinator.block_reveal(root, "second")
	first.release()
	coordinator.close_reveal_window()
	second.release()
	var resolution: int = coordinator.resolution()
	var waiting_for_resolution: bool = coordinator.is_waiting_for_resolution()
	_dispose_reveal_block_coordinator(coordinator)
	if waiting_for_resolution or resolution != RevealBlockCoordinator.Resolution.READY_TO_REVEAL:
		push_error("Reveal Block coordinator should reveal after every Reveal Block releases")
		return 1
	return 0


func _test_reveal_block_coordinator_retries_the_active_failure() -> int:
	var coordinator: RevealBlockCoordinator = _new_reveal_block_coordinator()
	coordinator.begin_session()
	var block: RevealBlock = coordinator.block_reveal(root, "retry")
	var retries: Array[int] = [0]
	var retry: Callable = func() -> void:
		retries[0] += 1
		block.release()
	block.fail("retry message", retry)
	var overlay: TestPreparationFailureOverlay = _find_test_preparation_failure_overlay("retry message")
	if overlay == null:
		push_error("Reveal Block coordinator should present the active Preparation Failure")
		_dispose_reveal_block_coordinator(coordinator)
		return 1
	overlay.retry_requested.emit()
	coordinator.close_reveal_window()
	var resolution: int = coordinator.resolution()
	var waiting_for_resolution: bool = coordinator.is_waiting_for_resolution()
	_dispose_reveal_block_coordinator(coordinator)
	if (
		retries[0] != 1
		or waiting_for_resolution
		or resolution != RevealBlockCoordinator.Resolution.READY_TO_REVEAL
	):
		push_error("Preparation Retry should retry only the active operation")
		return 1
	return 0


func _test_reveal_block_coordinator_queues_failures() -> int:
	var coordinator: RevealBlockCoordinator = _new_reveal_block_coordinator()
	coordinator.begin_session()
	var first: RevealBlock = coordinator.block_reveal(root, "first")
	var second: RevealBlock = coordinator.block_reveal(root, "second")
	first.fail("first failure")
	second.fail("second failure")
	first.release()
	var overlay: TestPreparationFailureOverlay = _find_test_preparation_failure_overlay("second failure")
	if overlay == null:
		push_error("Reveal Block coordinator should present queued failures after active failures release")
		_dispose_reveal_block_coordinator(coordinator)
		return 1
	second.release()
	coordinator.close_reveal_window()
	var resolution: int = coordinator.resolution()
	var waiting_for_resolution: bool = coordinator.is_waiting_for_resolution()
	_dispose_reveal_block_coordinator(coordinator)
	if waiting_for_resolution or resolution != RevealBlockCoordinator.Resolution.READY_TO_REVEAL:
		push_error("Releasing every failed block should clear queued Preparation Failures")
		return 1
	return 0


func _test_reveal_block_coordinator_requests_fallback() -> int:
	var coordinator: RevealBlockCoordinator = _new_reveal_block_coordinator()
	coordinator.begin_session()
	var block: RevealBlock = coordinator.block_reveal(root, "fallback")
	block.fail("fallback message")
	var overlay: TestPreparationFailureOverlay = _find_test_preparation_failure_overlay("fallback message")
	if overlay == null:
		push_error("Reveal Block coordinator should use the test failure-overlay adapter")
		_dispose_reveal_block_coordinator(coordinator)
		return 1
	overlay.fallback_requested.emit()
	var resolution: int = coordinator.resolution()
	coordinator.clear_session()
	_dispose_reveal_block_coordinator(coordinator)
	if resolution != RevealBlockCoordinator.Resolution.FALLBACK_REQUESTED:
		push_error("Preparation Fallback should resolve the preparation session without release")
		return 1
	return 0


func _new_reveal_block_coordinator() -> RevealBlockCoordinator:
	var coordinator: RevealBlockCoordinator = RevealBlockCoordinator.new()
	coordinator.failure_overlay_scene = load(
		"res://tests/test_preparation_failure_overlay.tscn"
	) as PackedScene
	coordinator.reveal_block_warning_seconds = 0.0
	root.add_child(coordinator)
	return coordinator


func _find_test_preparation_failure_overlay(message: String) -> TestPreparationFailureOverlay:
	for child: Node in root.get_children():
		if (
			child is TestPreparationFailureOverlay
			and (child as TestPreparationFailureOverlay).presented_failure != null
			and (child as TestPreparationFailureOverlay).presented_failure.message == message
		):
			return child as TestPreparationFailureOverlay
	return null


func _dispose_reveal_block_coordinator(coordinator: RevealBlockCoordinator) -> void:
	coordinator.clear_session()
	coordinator.queue_free()


func _new_persistence(storage: PersistenceStorage) -> PersistenceCore:
	var config := PersistenceConfig.new()
	config.new_profile_payload = Resource.new()
	config.new_save_payload = Resource.new()
	return PersistenceCore.new(config, storage, 3)

