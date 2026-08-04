extends Node

enum Resolution {
	READY_TO_REVEAL,
	FALLBACK_REQUESTED,
}

signal resolution_changed

@export var failure_overlay_scene: PackedScene
@export_range(0.0, 300.0, 0.1, "or_greater") var reveal_block_warning_seconds: float = 15.0
@export var reveal_block_warning_timer: Timer

var _reveal_window_open: bool = false
var _reveal_blocks: Array[RevealBlock] = []
var _active_failure: PreparationFailure
var _pending_failures: Array[PreparationFailure] = []
var _failure_overlay: PreparationFailureOverlay
var _fallback_requested: bool = false


func _ready() -> void:
	if reveal_block_warning_timer != null:
		reveal_block_warning_timer.timeout.connect(_on_reveal_block_warning_timeout)


func begin_session() -> void:
	clear_session()
	_reveal_window_open = true


func close_reveal_window() -> void:
	_reveal_window_open = false


func is_waiting_for_resolution() -> bool:
	return not _reveal_blocks.is_empty() or _active_failure != null


func resolution() -> Resolution:
	return Resolution.FALLBACK_REQUESTED if _fallback_requested else Resolution.READY_TO_REVEAL


func block_reveal(owner: Node, label: String = "", report_late: bool = true) -> RevealBlock:
	var block_label: String = label
	if block_label.is_empty():
		block_label = str(owner.get_path()) if owner.is_inside_tree() else owner.name
	if not _reveal_window_open:
		if report_late:
			push_warning("RevealBlockCoordinator: rejected late Reveal Block (%s)" % block_label)
		var inert_block: RevealBlock = RevealBlock.new(block_label)
		inert_block.failed.connect(_report_standalone_failure)
		return inert_block

	var block: RevealBlock = RevealBlock.new(block_label)
	block.released.connect(_on_reveal_block_released)
	block.failed.connect(_on_reveal_block_failed)
	_reveal_blocks.append(block)
	_start_reveal_block_warning_timer()
	resolution_changed.emit()
	return block


func await_resolution() -> Resolution:
	while is_waiting_for_resolution():
		await resolution_changed
		if _fallback_requested:
			return Resolution.FALLBACK_REQUESTED
	return resolution()


func clear_session() -> void:
	_reveal_window_open = false
	for block: RevealBlock in _reveal_blocks:
		block.invalidate()
	_reveal_blocks.clear()
	_pending_failures.clear()
	_active_failure = null
	_fallback_requested = false
	if reveal_block_warning_timer != null:
		reveal_block_warning_timer.stop()
	_dismiss_failure_overlay()


func _on_reveal_block_released(block: RevealBlock) -> void:
	_reveal_blocks.erase(block)
	_remove_failures_for(block)
	if _reveal_blocks.is_empty() and reveal_block_warning_timer != null:
		reveal_block_warning_timer.stop()
	resolution_changed.emit()


func _on_reveal_block_failed(block: RevealBlock, failure: PreparationFailure) -> void:
	failure.source = block
	if _active_failure != null:
		_pending_failures.append(failure)
		return
	_present_failure(failure)


func _present_failure(failure: PreparationFailure) -> void:
	_active_failure = failure
	if not _ensure_failure_overlay():
		push_error("RevealBlockCoordinator: no valid Preparation Failure overlay configured")
		_fallback_requested = true
		resolution_changed.emit()
		return
	_failure_overlay.present(failure)
	resolution_changed.emit()


func _on_failure_retry_requested() -> void:
	if _active_failure == null:
		return
	var failure: PreparationFailure = _active_failure
	_active_failure = null
	_dismiss_failure_overlay()
	if not failure.retry.is_null():
		failure.retry.call()
	if _active_failure == null:
		_present_next_failure()
	resolution_changed.emit()


func _on_failure_fallback_requested() -> void:
	_fallback_requested = true
	resolution_changed.emit()


func _present_next_failure() -> void:
	while not _pending_failures.is_empty():
		var failure: PreparationFailure = _pending_failures.pop_front()
		if _reveal_blocks.has(failure.source):
			_present_failure(failure)
			return


func _remove_failures_for(block: RevealBlock) -> void:
	if _active_failure != null and _active_failure.source == block:
		_active_failure = null
		_dismiss_failure_overlay()
	var remaining_failures: Array[PreparationFailure] = []
	for failure: PreparationFailure in _pending_failures:
		if failure.source != block:
			remaining_failures.append(failure)
	_pending_failures = remaining_failures
	if _active_failure == null:
		_present_next_failure()


func _ensure_failure_overlay() -> bool:
	if _failure_overlay != null:
		return true
	if failure_overlay_scene == null:
		return false
	var instance: Node = failure_overlay_scene.instantiate()
	if not (instance is PreparationFailureOverlay):
		push_error("RevealBlockCoordinator: failure overlay scene root must extend PreparationFailureOverlay")
		instance.queue_free()
		return false
	var scene_tree: SceneTree = Engine.get_main_loop() as SceneTree
	if scene_tree == null:
		instance.queue_free()
		return false
	_failure_overlay = instance as PreparationFailureOverlay
	scene_tree.root.add_child(_failure_overlay)
	_failure_overlay.retry_requested.connect(_on_failure_retry_requested)
	_failure_overlay.fallback_requested.connect(_on_failure_fallback_requested)
	return true


func _dismiss_failure_overlay() -> void:
	if _failure_overlay != null:
		_failure_overlay.queue_free()
		_failure_overlay = null


func _start_reveal_block_warning_timer() -> void:
	if reveal_block_warning_timer == null or reveal_block_warning_seconds <= 0.0:
		return
	if reveal_block_warning_timer.is_stopped():
		reveal_block_warning_timer.wait_time = reveal_block_warning_seconds
		reveal_block_warning_timer.start()


func _on_reveal_block_warning_timeout() -> void:
	if _reveal_blocks.is_empty():
		return
	var labels: PackedStringArray = PackedStringArray()
	for block: RevealBlock in _reveal_blocks:
		labels.append(block.label)
	push_warning("RevealBlockCoordinator: Reveal Blocks still held: %s" % ", ".join(labels))
	_start_reveal_block_warning_timer()


func _report_standalone_failure(_block: RevealBlock, failure: PreparationFailure) -> void:
	push_error("RevealBlockCoordinator: Scene Preparation failed outside an active Scene Change: %s" % failure.message)
