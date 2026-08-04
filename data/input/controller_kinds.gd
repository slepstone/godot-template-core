class_name ControllerKinds
extends RefCounted

## Active Controller kinds and Controller Preference values (ADR-0008).

enum Kind {
	KEYBOARD_MOUSE,
	TOUCH,
	XBOX,
	PLAYSTATION,
	NINTENDO,
	GENERIC_GAMEPAD,
}

enum Preference {
	AUTO,
	KEYBOARD_MOUSE,
	GAMEPAD,
	TOUCH,
}

enum Category {
	KEYBOARD_MOUSE,
	GAMEPAD,
	TOUCH,
}


static func is_valid_preference(preference: Preference) -> bool:
	return (
		preference == Preference.AUTO
		or preference == Preference.KEYBOARD_MOUSE
		or preference == Preference.GAMEPAD
		or preference == Preference.TOUCH
	)


static func kind_from_joy_name(joy_name: String) -> Kind:
	var lowered: String = joy_name.to_lower()
	if lowered.contains("xbox") or lowered.contains("xinput") or lowered.contains("microsoft"):
		return Kind.XBOX
	if (
		lowered.contains("playstation")
		or lowered.contains("dualshock")
		or lowered.contains("dualsense")
		or lowered.contains("sony")
		or lowered.contains("ps5")
		or lowered.contains("ps4")
		or lowered.contains("ps3")
	):
		return Kind.PLAYSTATION
	if (
		lowered.contains("nintendo")
		or lowered.contains("joy-con")
		or lowered.contains("joycon")
		or lowered.contains("pro controller")
		or lowered.contains("gamecube")
	):
		return Kind.NINTENDO
	return Kind.GENERIC_GAMEPAD


static func category_of_kind(kind: Kind) -> Category:
	match kind:
		Kind.KEYBOARD_MOUSE:
			return Category.KEYBOARD_MOUSE
		Kind.TOUCH:
			return Category.TOUCH
		_:
			return Category.GAMEPAD


static func category_of_preference(preference: Preference) -> Category:
	match preference:
		Preference.KEYBOARD_MOUSE:
			return Category.KEYBOARD_MOUSE
		Preference.TOUCH:
			return Category.TOUCH
		_:
			return Category.GAMEPAD


static func is_kind_available(kind: Kind, connected_gamepad_kinds: Array[Kind]) -> bool:
	if category_of_kind(kind) != Category.GAMEPAD:
		return true
	return connected_gamepad_kinds.has(kind)


static func is_category_available(category: Category, connected_gamepad_kinds: Array[Kind]) -> bool:
	if category != Category.GAMEPAD:
		return true
	return not connected_gamepad_kinds.is_empty()


static func resolve_active(
	preference: Preference,
	has_last_activity: bool,
	last_activity: Kind,
	connected_gamepad_kinds: Array[Kind],
	touch_primary: bool
) -> Kind:
	var use_auto: bool = preference == Preference.AUTO
	if not use_auto:
		var locked: Category = category_of_preference(preference)
		use_auto = not is_category_available(locked, connected_gamepad_kinds)

	if use_auto:
		if has_last_activity and is_kind_available(last_activity, connected_gamepad_kinds):
			return last_activity
		return _boot_kind(connected_gamepad_kinds, touch_primary)

	var category: Category = category_of_preference(preference)
	if (
		has_last_activity
		and category_of_kind(last_activity) == category
		and is_kind_available(last_activity, connected_gamepad_kinds)
	):
		return last_activity
	return _default_kind_for_category(category, connected_gamepad_kinds)


static func _boot_kind(connected_gamepad_kinds: Array[Kind], touch_primary: bool) -> Kind:
	if touch_primary:
		return Kind.TOUCH
	if not connected_gamepad_kinds.is_empty():
		return connected_gamepad_kinds[0]
	return Kind.KEYBOARD_MOUSE


static func _default_kind_for_category(
	category: Category,
	connected_gamepad_kinds: Array[Kind]
) -> Kind:
	match category:
		Category.TOUCH:
			return Kind.TOUCH
		Category.GAMEPAD:
			if connected_gamepad_kinds.is_empty():
				return Kind.GENERIC_GAMEPAD
			return connected_gamepad_kinds[0]
		_:
			return Kind.KEYBOARD_MOUSE
