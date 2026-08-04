class_name LocaleCatalogEntry
extends Resource

@export var code: String
@export var display_key: String


func _init(locale_code: String = "", locale_display_key: String = "") -> void:
	code = locale_code
	display_key = locale_display_key
