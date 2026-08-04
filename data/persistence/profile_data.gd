class_name ProfileData
extends Resource

## Game-defined meta-progress. Duplicate on write; never mutate the on-disk Resource in place across sessions without saving.
@export var payload: Resource
