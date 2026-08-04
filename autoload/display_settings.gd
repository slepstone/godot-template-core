class_name DisplaySettings
extends Node

const LocaleCatalog = preload("res://addons/bootstrap_core/data/localization/locale_catalog.gd")
const LocaleCatalogEntry = preload("res://addons/bootstrap_core/data/localization/locale_catalog_entry.gd")
const LOCALE_CATALOG: LocaleCatalog = preload("res://data/localization/locale_catalog.tres")
const DisplaySettingsData = preload("res://addons/bootstrap_core/data/settings/display_settings_data.gd")

signal data_changed
signal locale_changed(locale: String)

var _data: DisplaySettingsData


func configure(data: DisplaySettingsData) -> void:
	_data = data
	_normalize_locale()
	apply()


func get_snapshot() -> DisplaySettingsData:
	return _data.duplicate(true) as DisplaySettingsData


func get_locale_catalog() -> Array[LocaleCatalogEntry]:
	return LOCALE_CATALOG.get_entries()


func detect_locale_from_os() -> String:
	return LOCALE_CATALOG.detect_from_os(OS.get_locale(), OS.get_locale_language())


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
	if not LOCALE_CATALOG.supports(locale):
		push_warning("Settings: unsupported locale '%s'" % locale)
		return
	if _data.locale == locale:
		return
	_data.locale = locale
	TranslationServer.set_locale(locale)
	data_changed.emit()
	locale_changed.emit(locale)


func _normalize_locale() -> void:
	_data.locale = LOCALE_CATALOG.normalize(_data.locale)
