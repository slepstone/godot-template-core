class_name AudioSettings
extends Node

const AudioSettingsData = preload("res://addons/bootstrap_core/data/settings/audio_settings_data.gd")

signal data_changed

var _data: AudioSettingsData


func configure(data: AudioSettingsData) -> void:
	_data = data
	apply()


func get_snapshot() -> AudioSettingsData:
	return _data.duplicate(true) as AudioSettingsData


func apply() -> void:
	_set_bus_linear("Master", _data.master_volume)
	_set_bus_linear("Music", _data.music_volume)
	_set_bus_linear("SFX", _data.sfx_volume)


func set_master_volume(value: float) -> void:
	_data.master_volume = clampf(value, 0.0, 1.0)
	apply()
	data_changed.emit()


func set_music_volume(value: float) -> void:
	_data.music_volume = clampf(value, 0.0, 1.0)
	apply()
	data_changed.emit()


func set_sfx_volume(value: float) -> void:
	_data.sfx_volume = clampf(value, 0.0, 1.0)
	apply()
	data_changed.emit()


func _set_bus_linear(bus_name: StringName, linear: float) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index < 0:
		push_warning("Settings: missing audio bus '%s'" % bus_name)
		return
	var volume: float = linear_to_db(clampf(linear, 0.0, 1.0))
	if is_zero_approx(linear):
		volume = -80.0
	AudioServer.set_bus_volume_db(index, volume)
