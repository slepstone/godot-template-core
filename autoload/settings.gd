extends Node

const SETTINGS_PATH: String = "user://settings.tres"
const AudioSettings = preload("res://addons/bootstrap_core/autoload/audio_settings.gd")
const DisplaySettings = preload("res://addons/bootstrap_core/autoload/display_settings.gd")
const ControlsSettings = preload("res://addons/bootstrap_core/autoload/controls_settings.gd")
const AudioSettingsData = preload("res://addons/bootstrap_core/data/settings/audio_settings_data.gd")
const DisplaySettingsData = preload("res://addons/bootstrap_core/data/settings/display_settings_data.gd")
const ControlsSettingsData = preload("res://addons/bootstrap_core/data/settings/controls_settings_data.gd")

@export var _audio_settings: AudioSettings
@export var _display_settings: DisplaySettings
@export var _controls_settings: ControlsSettings

var _data: SettingsData


func _ready() -> void:
	_load_or_create()
	if not _audio_settings.data_changed.is_connected(save):
		_audio_settings.data_changed.connect(save)
	if not _display_settings.data_changed.is_connected(save):
		_display_settings.data_changed.connect(save)
	if not _display_settings.locale_changed.is_connected(_on_locale_changed):
		_display_settings.locale_changed.connect(_on_locale_changed)
	if not _controls_settings.data_changed.is_connected(save):
		_controls_settings.data_changed.connect(save)
	_configure_modules()


func get_snapshot() -> SettingsData:
	return _data.duplicate(true) as SettingsData


func get_audio_settings() -> AudioSettings:
	return _audio_settings


func get_display_settings() -> DisplaySettings:
	return _display_settings


func get_controls_settings() -> ControlsSettings:
	return _controls_settings


func _load_or_create() -> void:
	if ResourceLoader.exists(SETTINGS_PATH):
		var loaded: Resource = ResourceLoader.load(SETTINGS_PATH, "", ResourceLoader.CACHE_MODE_IGNORE)
		if loaded is SettingsData and _has_valid_modules(loaded as SettingsData):
			_data = (loaded as SettingsData).duplicate(true)
			return
		push_warning("Settings: corrupt file at %s — recreating" % SETTINGS_PATH)
	_data = _create_default_data()
	save()


func _has_valid_modules(data: SettingsData) -> bool:
	return data.audio != null and data.display != null and data.controls != null


func _create_default_data() -> SettingsData:
	var data: SettingsData = SettingsData.new()
	data.audio = AudioSettingsData.new()
	data.display = DisplaySettingsData.new()
	data.display.locale = _display_settings.detect_locale_from_os()
	data.controls = ControlsSettingsData.new()
	return data


func _configure_modules() -> void:
	_audio_settings.configure(_data.audio)
	_display_settings.configure(_data.display)
	_controls_settings.configure(_data.controls)


func save() -> void:
	var err: Error = ResourceSaver.save(_data, SETTINGS_PATH)
	if err != OK:
		push_error("Settings: failed to save (%s)" % error_string(err))


func _on_locale_changed(_locale: String) -> void:
	if is_inside_tree():
		get_tree().root.propagate_notification(NOTIFICATION_TRANSLATION_CHANGED)
