class_name SettingsData
extends Resource

const AudioSettingsData = preload("res://addons/bootstrap_core/data/settings/audio_settings_data.gd")
const DisplaySettingsData = preload("res://addons/bootstrap_core/data/settings/display_settings_data.gd")
const ControlsSettingsData = preload("res://addons/bootstrap_core/data/settings/controls_settings_data.gd")

@export var audio: AudioSettingsData
@export var display: DisplaySettingsData
@export var controls: ControlsSettingsData
