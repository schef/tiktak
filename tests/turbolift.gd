extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _wait_until(predicate: Callable, message: String) -> void:
	var deadline := Time.get_ticks_msec() + 15000
	while not predicate.call():
		if Time.get_ticks_msec() > deadline:
			push_error(message)
			quit(1)
			return
		await process_frame

func _click(point: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event, true)

func _run() -> void:
	var state = root.get_node("ThingState")
	state.reset()
	state.glasses_owned = true
	state.glasses_worn = false
	change_scene_to_file("res://source/levels/level_second.tscn")
	await scene_changed
	await physics_frame
	await physics_frame
	var station = current_scene
	_check(is_zero_approx(station.lift_door.open_progress), "Lift starts closed when the character is far away")
	station.player.set_destination(Vector2(160, 90))
	await _wait_until(func(): return station.lift_door.is_fully_open(), "Approaching must open the station lift")
	_check(current_scene == station, "Proximity alone must not change rooms")
	station.player.set_destination(Vector2(230, 90))
	await _wait_until(func(): return is_zero_approx(station.lift_door.open_progress), "Walking away must close the station lift")
	_click(Vector2(160, 60))
	_check(station._pending_thing == station.lift, "Lift click must queue an approach")
	_check(not root.get_node("SceneTransition").is_changing, "Distant lift clicks must walk before entering")
	await scene_changed
	var cabin = current_scene
	_check(cabin.scene_file_path.ends_with("level_third.tscn"), "Entering the lift must load level three")
	_check(cabin.lift_door.is_fully_open() and cabin._arriving, "Interior doors must start open")
	_check(cabin.player.sprite.texture.resource_path.ends_with("jekic_cabin_rear.png"), "Interior must use the supplied rear-view character")
	_check(is_equal_approx(cabin.player.sprite.scale.y * cabin.player.POSE_HEIGHT, 725.0 * 0.18416206), "Updated interior character must preserve the reference image size")
	_check(cabin.player.global_position == Vector2(119, 183), "Interior character must match the reference floor position")
	_check(cabin.glasses_owned and not cabin.glasses_worn, "Inventory and glasses state must carry into the lift")
	var keith: Thing = cabin.get_node("Things/Keith")
	_check(keith.description == "Keith", "The cabin technician must be named Keith")
	keith.set_process(false)
	keith._animation_time = 0.0
	keith._process(0.5)
	_check(keith.get_node("Sprite2D").frame == 10, "Keith's animation must run at the source 20 FPS")
	keith._process(5.5)
	_check(keith.get_node("Sprite2D").frame == 0, "Keith's six-second animation must loop")
	keith.set_process(true)
	cabin.player.set_process(false)
	cabin.player._pose_time = 0.0
	cabin.player._process(0.5)
	_check(cabin.player.sprite.frame == 10, "Jekic's cabin animation must run at 20 FPS")
	cabin.player._update_animation()
	_check(cabin.player.sprite.frame == 10, "Navigation updates must not restart Jekic's animation")
	cabin.player._process(5.5)
	_check(cabin.player.sprite.frame == 0, "Jekic's six-second animation must loop")
	cabin.player.set_process(true)
	_click(Vector2(164, 120))
	_check(cabin._pending_thing == null, "Keith interactions must wait for the arrival doors to close")
	await _wait_until(func(): return not cabin._arriving, "Interior doors must close after arrival")
	_check(is_zero_approx(cabin.lift_door.open_progress), "Arrival must finish with closed doors")
	await create_timer(0.3).timeout
	_check(is_zero_approx(cabin.lift_door.open_progress), "Reference position must not immediately reopen the arrival doors")
	var hover := InputEventMouseMotion.new()
	hover.position = Vector2(164, 120)
	root.push_input(hover, true)
	_check(cabin.label.text == "Keith", "Hovering the technician must show his name")
	_click(Vector2(100, 100))
	await scene_changed
	await _wait_until(func(): return not root.get_node("SceneTransition").is_changing, "Return transition must finish")
	_check(current_scene.scene_file_path.ends_with("level_second.tscn"), "Interior door must return to the station")
	_check(current_scene.player.global_position.distance_to(Vector2(160, 84)) < 0.1, "Return must arrive outside the lift")
	_check(current_scene.glasses_owned and not current_scene.glasses_worn, "Returning must preserve glasses state")
	print("Turbolift checks: ", failures, " failures")
	quit(1 if failures else 0)
