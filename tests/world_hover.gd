extends SceneTree

var failures := 0
var hover_events: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _move_pointer(position: Vector2, device: int) -> void:
	var event := InputEventMouseMotion.new()
	event.position = position
	event.global_position = position
	event.device = device
	root.push_input(event, true)

func _record_hover(description: String) -> void:
	hover_events.append(description)

func _run() -> void:
	change_scene_to_file("res://source/levels/level_first.tscn")
	await scene_changed
	await physics_frame
	await physics_frame
	var room = current_scene
	var button: Thing = room.button
	button.on_mouse_over.connect(_record_hover)
	_move_pointer(Vector2(272, 98), 1000)
	_check(button.mouse_entered and room.label.visible, "Virtual cursor must hover the room button")
	_check(room.label.text == button.description, "Hover must use the cursor's actual target")
	for i in range(20):
		_move_pointer(Vector2(272 + i % 2, 98), 1000)
		# Physics picking may report a different hardware mouse position.
		button.player_detect_area.mouse_exited.emit()
		button.player_detect_area.mouse_entered.emit()
		await physics_frame
		_check(room.label.visible and room.label.text == button.description, "Room hover must not flicker or be cleared by physics picking")
	_check(hover_events.size() == 1, "Moving within one object must enter hover only once")
	_check(room.stage == room.Stage.INITIAL and room._pending_thing == null, "Hovering must not activate the button")
	_move_pointer(Vector2(220, 100), 1000)
	_check(not button.mouse_entered and not room.label.visible, "Leaving the object must clear its description")
	_check(hover_events.size() == 2 and hover_events.back().is_empty(), "Leaving must emit one hover exit")
	_move_pointer(Vector2(272, 98), 0)
	_check(button.mouse_entered and room.label.text == button.description, "Desktop mouse must use the same stable hover")
	button.hide()
	await process_frame
	await process_frame
	_check(not room.label.visible and not button.mouse_entered, "Hiding an object must clear its hover")
	room.background_player.stop()
	await process_frame
	print("World hover checks: ", failures, " failures")
	quit(1 if failures else 0)
