extends SceneTree

var failures := 0
var scene_changes := 0

func _initialize() -> void:
	scene_changed.connect(func(): scene_changes += 1)
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _run() -> void:
	for keyboard in [false, true]:
		change_scene_to_file("res://source/levels/intro.tscn")
		await scene_changed
		await process_frame
		var intro = current_scene
		_check(intro.get_node("Movie").is_playing(), "Intro video must start playing")
		var before := scene_changes
		var event: InputEvent
		if keyboard:
			var key := InputEventKey.new()
			key.keycode = KEY_ENTER
			key.pressed = true
			event = key
		else:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = true
			click.position = Vector2(160, 100)
			event = click
		root.push_input(event, true)
		root.push_input(event, true)
		await root.get_node("SceneTransition").transition_finished
		_check(current_scene.scene_file_path.ends_with("level_first.tscn"), "Skip must load the first room")
		_check(scene_changes == before + 1, "Repeated skip input must cause only one scene transition")
	print("Intro checks: ", failures, " failures")
	quit(1 if failures else 0)
