class_name SaveSlotSnapshotEntry
extends Resource

var place_index: int
var is_occupied: bool
var updated_unix: int


func _init(
	value_place_index: int = 0,
	value_is_occupied: bool = false,
	value_updated_unix: int = 0
) -> void:
	place_index = value_place_index
	is_occupied = value_is_occupied
	updated_unix = value_updated_unix
