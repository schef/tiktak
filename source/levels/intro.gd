extends Control

var _leaving := false

func _ready() -> void:
	$Movie.finished.connect(_continue_to_game)
	SceneTransition.transition_finished.connect(_on_transition_finished)
	if not SceneTransition.is_changing:
		$Movie.play()

func _on_transition_finished(success: bool) -> void:
	if success and not _leaving:
		$Movie.play()

func _unhandled_input(event: InputEvent) -> void:
	if SceneTransition.is_changing or _leaving:
		return
	var clicked: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	var confirmed := event.is_action_pressed("ui_accept") and not event.is_echo()
	if clicked or confirmed:
		get_viewport().set_input_as_handled()
		_continue_to_game()

func _continue_to_game() -> void:
	if _leaving or SceneTransition.is_changing:
		return
	_leaving = true
	$Movie.paused = true
	ThingState.play_arrival = true
	var changed: bool = await SceneTransition.change_scene_to_file("res://source/levels/level_first.tscn")
	if not changed:
		ThingState.play_arrival = false
		_leaving = false
		$Prompt.text = "Click or tap to retry"
