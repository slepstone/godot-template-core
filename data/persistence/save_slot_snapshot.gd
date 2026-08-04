class_name SaveSlotSnapshot
extends Resource

@export var entries: Array[SaveSlotSnapshotEntry] = []


func entry_for_place(place_index: int) -> SaveSlotSnapshotEntry:
	assert(
		place_index >= 0 and place_index < entries.size(),
		"Save Slot Snapshot place index is out of range"
	)
	return entries[place_index]
