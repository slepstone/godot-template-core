class_name ControlsSettings
extends Node

const ControllerKinds = preload("res://addons/bootstrap_core/data/input/controller_kinds.gd")
const ControlsSettingsData = preload("res://addons/bootstrap_core/data/settings/controls_settings_data.gd")

signal data_changed
signal controller_preference_changed(preference: ControllerKinds.Preference)

var _data: ControlsSettingsData


func configure(data: ControlsSettingsData) -> void:
	_data = data
	_normalize_controller_preference()


func get_snapshot() -> ControlsSettingsData:
	return _data.duplicate(true) as ControlsSettingsData


func set_controller_preference(preference: ControllerKinds.Preference) -> void:
	if not ControllerKinds.is_valid_preference(preference):
		push_warning("Settings: unsupported Controller Preference '%s'" % preference)
		return
	if _data.controller_preference == preference:
		return
	_data.controller_preference = preference
	data_changed.emit()
	controller_preference_changed.emit(preference)


func _normalize_controller_preference() -> void:
	if not ControllerKinds.is_valid_preference(
		_data.controller_preference as ControllerKinds.Preference
	):
		_data.controller_preference = ControllerKinds.Preference.AUTO
