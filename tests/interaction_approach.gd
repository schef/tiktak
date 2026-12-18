extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _click(position: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = position
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.pressed = pressed
		root.push_input(event, true)

func _wait_stage(expected: int) -> void:
	var deadline := Time.get_ticks_msec() + 15000
	while current_scene.stage != expected:
		if Time.get_ticks_msec() > deadline:
			_check(false, "Interaction did not reach stage %s" % expected)
			quit(1)
			return
		await process_frame

func _run() -> void:
	await process_frame
	root.get_node("ThingState").reset()
	change_scene_to_file("res://source/levels/level_first.tscn")
	await scene_changed
	await physics_frame
	await physics_frame
	var room = current_scene
	var player: Player = room.player
	_click(Vector2(272, 98))
	_check(player.agent.target_position == Vector2(272, 145), "Wall button must use a close standing point instead of the cursor height")
	_check(not room.sphere_table.visible, "Button must not activate from far away")
	_click(Vector2(236, 170))
	_check(room._pending_thing == null and not room.button.mouse_clicked, "Clicking elsewhere must cancel the queued interaction")
	_click(Vector2(272, 98))
	await _wait_stage(room.Stage.SPHERE_RISING)
	_check(player.agent.is_navigation_finished(), "Button must wait until the character stops at its standing point")
	_check(player.global_position.distance_to(Vector2(272, 145)) <= 2.0, "Character must stand close to the right button")
	await _wait_stage(room.Stage.SPHERE_READY)
	_click(Vector2(63, 126))
	_check(player.agent.target_position == Vector2(63, 147), "Table must use the standing point directly behind its floor opening")
	await _wait_stage(room.Stage.GLASSES_APPEARING)
	_check(player.agent.is_navigation_finished(), "Table interaction must wait for arrival")
	_check(player.global_position.distance_to(Vector2(63, 147)) <= 2.0, "Character must be aligned closely behind the table")
	_check(not room.sphere_table.mouse_clicked, "Arriving must consume the interaction exactly once")
	await _wait_stage(room.Stage.GLASSES_READY)
	_click(Vector2(63, 124))
	await _wait_stage(room.Stage.REVEALED)
	_check(player.global_position.distance_to(Vector2(63, 147)) <= 2.0, "Collecting glasses must retain the close table position")
	_click(Vector2(48, 98))
	_check(player.agent.target_position == Vector2(48, 145), "Left button must also use a close standing point")
	_click(room.glasses_toggle.get_global_rect().get_center())
	_check(room._pending_thing == null, "Using the glasses control must cancel a queued object interaction")
	await create_timer(1.0).timeout
	_check(room.stage == room.Stage.REVEALED and not room.glasses_worn, "Canceled button interaction must not open the door while glasses are off")
	_click(room.glasses_toggle.get_global_rect().get_center())
	await create_timer(1.0).timeout
	_click(Vector2(48, 98))
	await _wait_stage(room.Stage.DOOR_OPENING)
	_check(player.global_position.distance_to(Vector2(48, 145)) <= 2.0, "Door opening must wait until the character reaches the left button")
	for audio in room.find_children("*", "AudioStreamPlayer"):
		audio.stop()
	await process_frame
	print("Interaction approach checks: ", failures, " failures")
	quit(1 if failures else 0)
