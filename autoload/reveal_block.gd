class_name RevealBlock
extends RefCounted

signal released(block: RefCounted)
signal failed(block: RefCounted, failure: RefCounted)

var label: String
var _is_active: bool = true


func _init(block_label: String) -> void:
	label = block_label


func release() -> void:
	if not _is_active:
		return
	_is_active = false
	released.emit(self)


func fail(message: String, retry: Callable = Callable()) -> void:
	if not _is_active:
		return
	var failure: PreparationFailure = PreparationFailure.new(message, retry)
	failed.emit(self, failure)


func invalidate() -> void:
	_is_active = false
