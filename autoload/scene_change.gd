extends Node

const RevealBlockCoordinator = preload("res://addons/bootstrap_core/autoload/reveal_block_coordinator.gd")

signal change_started(path: String)
signal change_finished(path: String)

@export var default_transition_scene: PackedScene
@export_file("*.tscn") var preparation_fallback_scene: String
@export var reveal_block_coordinator: RevealBlockCoordinator

var _busy: bool = false


func is_busy() -> bool:
	return _busy


func block_reveal(owner: Node, label: String = "") -> RevealBlock:
	return reveal_block_coordinator.block_reveal(owner, label, _busy)


func change_to(scene_path: String, override_transition_scene: PackedScene = null) -> void:
	var transition_scene: PackedScene = default_transition_scene
	if override_transition_scene != null:
		transition_scene = override_transition_scene
	_change_to(scene_path, transition_scene)


func change_to_instant(scene_path: String) -> void:
	_change_to(scene_path, null)


func _change_to(scene_path: String, transition_scene: PackedScene) -> void:
	if _busy:
		push_warning("SceneChange: ignored request while busy (%s)" % scene_path)
		return
	_busy = true
	change_started.emit(scene_path)

	var transition: Transition = null
	if transition_scene != null:
		var instance: Node = transition_scene.instantiate()
		if instance is Transition:
			transition = instance as Transition
			get_tree().root.add_child(transition)
			await transition.play_out()
		else:
			push_error("SceneChange: transition scene root must extend Transition")
			instance.queue_free()

	var final_scene_path: String = scene_path
	while true:
		var changed: bool = await _activate_scene(final_scene_path, transition != null)
		if not changed:
			_finish_change(transition, final_scene_path)
			return

		var resolution: int = await reveal_block_coordinator.await_resolution()
		if resolution == RevealBlockCoordinator.Resolution.READY_TO_REVEAL:
			break
		reveal_block_coordinator.clear_session()
		final_scene_path = preparation_fallback_scene

	if transition != null:
		await transition.play_in()
	_finish_change(transition, final_scene_path)


func _activate_scene(scene_path: String, allow_reveal_blocks: bool) -> bool:
	if allow_reveal_blocks:
		reveal_block_coordinator.begin_session()
	var err: Error = get_tree().change_scene_to_file(scene_path)
	if err != OK:
		push_error("SceneChange: failed to change to %s (%s)" % [scene_path, error_string(err)])
		reveal_block_coordinator.clear_session()
		return false

	# Give destination nodes their initial _ready and deferred setup opportunity.
	await get_tree().process_frame
	await get_tree().process_frame
	reveal_block_coordinator.close_reveal_window()
	return true


func _finish_change(transition: Transition, final_scene_path: String = "") -> void:
	reveal_block_coordinator.clear_session()
	if transition != null:
		transition.queue_free()
	_busy = false
	change_finished.emit(final_scene_path)
