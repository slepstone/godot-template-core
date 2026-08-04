class_name LocaleCatalog
extends Resource

const LocaleCatalogEntry = preload("res://addons/bootstrap_core/data/localization/locale_catalog_entry.gd")

@export var entries: Array[LocaleCatalogEntry] = []
@export var fallback_locale: String = "en"


func get_entries() -> Array[LocaleCatalogEntry]:
	var copied_entries: Array[LocaleCatalogEntry] = []
	for entry: LocaleCatalogEntry in entries:
		copied_entries.append(entry.duplicate(true) as LocaleCatalogEntry)
	return copied_entries


func supports(locale: String) -> bool:
	for entry: LocaleCatalogEntry in entries:
		if entry.code == locale:
			return true
	return false


func normalize(locale: String) -> String:
	if supports(locale):
		return locale
	assert(supports(fallback_locale), "Locale Catalog fallback Locale must be supported")
	return fallback_locale


func detect_from_os(os_locale: String, os_language: String) -> String:
	if supports(os_locale):
		return os_locale
	if os_language == "ja" or os_language == "en":
		return os_language
	if os_language == "zh":
		if os_locale.begins_with("zh_TW") or os_locale.begins_with("zh_HK") or os_locale.begins_with("zh_MO"):
			return "zh_TW"
		return "zh_CN"
	return normalize(os_locale)
