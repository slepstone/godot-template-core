class_name PreparationFailure
extends RefCounted

var message: String
var retry: Callable
var source: RefCounted


func _init(failure_message: String, retry_operation: Callable = Callable()) -> void:
	message = failure_message
	retry = retry_operation


func can_retry() -> bool:
	return not retry.is_null()
