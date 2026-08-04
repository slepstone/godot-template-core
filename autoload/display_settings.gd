class_name DisplaySettings
extends Node

const LocaleCatalog = preload("res://addons/bootstrap_core/data/localization/locale_catalog.gd")
const LocaleCatalogEntry = preload("res://addons/bootstrap_core/data/localization/locale_catalog_entry.gd")
const DisplaySettingsData = preload("res://addons/bootstrap_core/data/settings/display_settings_data.gd")

signal data_changed
signal locale_changed(locale: String)

@export var locale_catalog: LocaleCatalog

var _data: DisplaySettingsData


func configure(data: DisplaySettingsData) -> void:
	_data = data
	_normalize_locale()
	apply()


func get_snapshot() -> DisplaySettingsData:
	return _data.duplicate(true) as DisplaySettingsData


func get_locale_catalog() -> Array[LocaleCatalogEntry]:
	var catalog: LocaleCatalog = _require_locale_catalog()
	if catalog == null:
		return []
	return catalog.get_entries()


func detect_locale_from_os() -> String:
	var catalog: LocaleCatalog = _require_locale_catalog()
	if catalog == null:
		return "en"
	return catalog.detect_from_os(OS.get_locale(), OS.get_locale_language())


func apply() -> void:
	DisplayServer.window_set_mode(_data.window_mode)
	TranslationServer.set_locale(_data.locale)


func set_window_mode(mode: DisplayServer.WindowMode) -> void:
	if _data.window_mode == mode:
		return
	_data.window_mode = mode
	DisplayServer.window_set_mode(mode)
	data_changed.emit()


func set_locale(locale: String) -> void:
	var catalog: LocaleCatalog = _require_locale_catalog()
	if catalog == null:
		return
	if not catalog.supports(locale):
		push_warning("Settings: unsupported locale '%s'" % locale)
		return
	if _data.locale == locale:
		return
	_data.locale = locale
	TranslationServer.set_locale(locale)
	data_changed.emit()
	locale_changed.emit(locale)


func _normalize_locale() -> void:
	var catalog: LocaleCatalog = _require_locale_catalog()
	if catalog == null:
		return
	_data.locale = catalog.normalize(_data.locale)


func _require_locale_catalog() -> LocaleCatalog:
	if locale_catalog == null:
		push_error("DisplaySettings: locale_catalog is not assigned")
	return locale_catalog
