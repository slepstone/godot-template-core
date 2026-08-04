class_name TestPreparationFailureOverlay
extends "res://addons/bootstrap_core/scenes/loading/preparation_failure_overlay.gd"

var presented_failure: PreparationFailure


func _ready() -> void:
	layer = 101


func present(failure: PreparationFailure) -> void:
	presented_failure = failure
