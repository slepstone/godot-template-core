extends Node

const ControllerKinds = preload("res://addons/bootstrap_core/data/input/controller_kinds.gd")
const JOY_MOTION_DEADZONE: float = 0.5

signal active_controller_changed(kind: int)

var _kind: ControllerKinds.Kind = ControllerKinds.Kind.KEYBOARD_MOUSE
var _preference: ControllerKinds.Preference = ControllerKinds.Preference.AUTO
var _has_last_activity: bool = false
var _last_activity: ControllerKinds.Kind = ControllerKinds.Kind.KEYBOARD_MOUSE


func _ready() -> void:
	var controls_settings: ControlsSettings = Settings.get_controls_settings()
	_preference = (
		controls_settings.get_snapshot().controller_preference as ControllerKinds.Preference
	)
	controls_settings.controller_preference_changed.connect(_on_controller_preference_changed)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	_resolve()


func get_active_controller() -> ControllerKinds.Kind:
	return _kind


func _input(event: InputEvent) -> void:
	# null means "not meaningful activity" (motion noise, key release, etc.).
	var detected: Variant = _kind_from_event(event)
	if detected == null:
		return
	var kind: ControllerKinds.Kind = detected as ControllerKinds.Kind
	if _should_record_activity(kind):
		_has_last_activity = true
		_last_activity = kind
	_resolve()


func _on_controller_preference_changed(preference: int) -> void:
	_preference = preference as ControllerKinds.Preference
	_resolve()


func _on_joy_connection_changed(_device: int, _connected: bool) -> void:
	_resolve()


func _resolve() -> void:
	var next: ControllerKinds.Kind = ControllerKinds.resolve_active(
		_preference,
		_has_last_activity,
		_last_activity,
		_connected_gamepad_kinds(),
		_is_touch_primary()
	)
	if next == _kind:
		return
	_kind = next
	active_controller_changed.emit(_kind)


func _should_record_activity(kind: ControllerKinds.Kind) -> bool:
	if _preference == ControllerKinds.Preference.AUTO:
		return true
	var connected: Array[ControllerKinds.Kind] = _connected_gamepad_kinds()
	var locked: ControllerKinds.Category = ControllerKinds.category_of_preference(_preference)
	if not ControllerKinds.is_category_available(locked, connected):
		return true
	return ControllerKinds.category_of_kind(kind) == locked


func _connected_gamepad_kinds() -> Array[ControllerKinds.Kind]:
	var kinds: Array[ControllerKinds.Kind] = []
	for device_id: int in Input.get_connected_joypads():
		var kind: ControllerKinds.Kind = ControllerKinds.kind_from_joy_name(
			Input.get_joy_name(device_id)
		)
		if not kinds.has(kind):
			kinds.append(kind)
	return kinds


func _is_touch_primary() -> bool:
	return OS.has_feature("mobile")


## Returns a ControllerKinds.Kind, or null when the event is not meaningful activity.
func _kind_from_event(event: InputEvent) -> Variant:
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.pressed and not key_event.echo:
			return ControllerKinds.Kind.KEYBOARD_MOUSE
		return null
	if event is InputEventMouseButton:
		var mouse_button: InputEventMouseButton = event as InputEventMouseButton
		if mouse_button.pressed:
			return ControllerKinds.Kind.KEYBOARD_MOUSE
		return null
	if event is InputEventJoypadButton:
		var joy_button: InputEventJoypadButton = event as InputEventJoypadButton
		if joy_button.pressed:
			return ControllerKinds.kind_from_joy_name(Input.get_joy_name(joy_button.device))
		return null
	if event is InputEventJoypadMotion:
		var joy_motion: InputEventJoypadMotion = event as InputEventJoypadMotion
		if absf(joy_motion.axis_value) >= JOY_MOTION_DEADZONE:
			return ControllerKinds.kind_from_joy_name(Input.get_joy_name(joy_motion.device))
		return null
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			return ControllerKinds.Kind.TOUCH
		return null
	if event is InputEventScreenDrag:
		return ControllerKinds.Kind.TOUCH
	return null
