class_name PreparationFailureOverlay
extends CanvasLayer

signal retry_requested
signal fallback_requested

@export var message_label: Label
@export var retry_button: Button
@export var fallback_button: Button


func _ready() -> void:
	layer = 101
	retry_button.pressed.connect(_on_retry_pressed)
	fallback_button.pressed.connect(_on_fallback_pressed)


func present(failure: PreparationFailure) -> void:
	message_label.text = failure.message
	retry_button.disabled = not failure.can_retry()
	show()


func dismiss() -> void:
	hide()


func _on_retry_pressed() -> void:
	retry_requested.emit()


func _on_fallback_pressed() -> void:
	fallback_requested.emit()
