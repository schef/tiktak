extends SceneTree

const FIRST := "res://source/levels/level_first.tscn"
const SECOND := "res://source/levels/level_second.tscn"
var failures := 0
var scene_changes := 0
var state: Node
var transition: CanvasLayer

func _initialize() -> void:
	scene_changed.connect(_count_scene_change)
	_run.call_deferred()

func _count_scene_change() -> void:
	scene_changes += 1

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _wait_until(predicate: Callable, message: String) -> void:
	var deadline := Time.get_ticks_msec() + 15000
	while not predicate.call():
		if Time.get_ticks_msec() > deadline:
			_check(false, message)
			quit(1)
			return
		await process_frame

func _click(position: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = position
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.pressed = pressed
		root.push_input(event, true)

func _at_room(path: String) -> bool:
	return current_scene != null and current_scene.scene_file_path == path and not transition.is_changing

func _run() -> void:
	await process_frame
	state = root.get_node("ThingState")
	transition = root.get_node("SceneTransition")
	state.reset()
	change_scene_to_file(FIRST)
	await scene_changed
	await physics_frame
	await physics_frame
	_click(Vector2(160, 94))
	await create_timer(0.2).timeout
	_check(_at_room(FIRST) and not current_scene._pending_exit, "Closed portal must not allow room travel")
	var room = current_scene
	room.button.on_mouse_clicked.emit(room.button)
	room.sphere_table.animation.advance(4.0)
	room.sphere_table.on_mouse_clicked.emit(room.sphere_table)
	room.sphere_table.animation.advance(2.0)
	room.sphere_table.on_mouse_clicked.emit(room.sphere_table)
	room._glasses_tween.pause()
	room._glasses_tween.custom_step(1.0)
	room.left_button.on_mouse_clicked.emit(room.left_button)
	room.door.animation.advance(9.0)
	room._door_reaction_tween.custom_step(2.1)
	_check(room.stage == room.Stage.COMPLETE, "Travel setup must solve the first room")
	_check(state.first_level["door_opened"], "Completed puzzle must be remembered")

	var start: Vector2 = room.player.global_position
	_click(Vector2(160, 94))
	_click(Vector2(230, 170))
	_check(not room._pending_exit, "A different floor click must cancel pending door travel")
	_click(Vector2(160, 94))
	_check(not transition.is_changing and current_scene == room, "Clicking a distant door must walk first, not immediately change rooms")
	_check(room.player.agent.target_position == room.exit_position, "Door click must navigate to its floor entrance")
	await _wait_until(func(): return transition.is_changing, "Character never reached the first doorway")
	_check(room.player.global_position.distance_to(room.exit_position) <= 3.0, "Transition must start only at the doorway")
	_check(room.player.global_position.distance_to(start) > 10.0, "Character must visibly walk to the door")
	_click(Vector2(160, 94))
	_click(Vector2(160, 94))
	await _wait_until(func(): return _at_room(SECOND), "Lift station failed to load")
	_check(scene_changes == 2, "Repeated door clicks must produce only one transition")
	_check(current_scene.player.global_position.distance_to(Vector2(233, 86)) < 0.1, "Character must arrive beside the lift-station portal")
	_check(current_scene.glasses_owned and current_scene.glasses_worn, "Glasses must carry across rooms")
	var second_player: Player = current_scene.player
	var arrival_position := second_player.global_position
	var second_base_height := 0.5116959 * 0.8 * 114.0
	_check(is_equal_approx(second_player._base_sprite_scale.y * 114.0, second_base_height), "Second-room character must be 20% smaller")
	for sample in [Vector2(80, 0.9), Vector2(89.5, 1.0), Vector2(99, 1.1)]:
		second_player.global_position.y = sample.x
		second_player._update_perspective()
		_check(is_equal_approx(second_player.sprite.scale.y * 114.0, second_base_height * sample.y), "Second room must retain its plus/minus ten percent perspective")
		_check(is_equal_approx(second_player.agent.max_speed, second_player.SPEED * second_base_height * sample.y / 70.0), "Smaller second-room character must walk proportionally slower")
	second_player.global_position = arrival_position
	second_player._update_perspective()

	_click(current_scene.glasses_toggle.get_global_rect().get_center())
	await _wait_until(func(): return not current_scene.glasses_toggle.disabled, "Glasses toggle failed in the second room")
	_check(not current_scene.glasses_worn, "Glasses must remain usable in the second room")
	_check(is_zero_approx(current_scene.reveal_material.get_shader_parameter("wear_progress")), "Removing glasses must hide lift-station details")
	_click(Vector2(233, 52))
	_check(not current_scene._pending_exit, "Hidden return portal must not allow travel")
	_click(current_scene.glasses_toggle.get_global_rect().get_center())
	await _wait_until(func(): return not current_scene.glasses_toggle.disabled, "Glasses must reveal the return portal again")
	_check(is_equal_approx(current_scene.reveal_material.get_shader_parameter("wear_progress"), 1.0), "Wearing glasses must reveal lift-station details")
	current_scene.player.set_destination(Vector2(190, 92))
	await _wait_until(func(): return current_scene.player.agent.is_navigation_finished(), "Second-room navigation failed")
	room = current_scene
	_click(Vector2(233, 55))
	_check(not transition.is_changing, "Returning must also walk to the doorway first")
	await _wait_until(func(): return transition.is_changing, "Character never reached the return doorway")
	_check(room.player.global_position.distance_to(room.exit_position) <= 3.0, "Return transition must start at the doorway")
	await _wait_until(func(): return _at_room(FIRST), "Return to the first room failed")
	_check(current_scene.player.global_position.distance_to(Vector2(160, 139)) < 0.1, "Return must place the character outside the original door")
	_check(current_scene.stage == current_scene.Stage.COMPLETE, "Returning must preserve the solved puzzle")
	_check(is_equal_approx(current_scene.player._base_sprite_scale.y * 114.0, 70.0), "Returning must restore the first room's character scale")
	_check(current_scene.sphere_table.get_node("TableSprite").texture == current_scene.sphere_table.EMPTY_TABLE, "Collected glasses must stay collected")
	_check(current_scene.glasses_owned and current_scene.glasses_worn, "Returning must preserve the latest glasses state")
	await create_timer(0.3).timeout
	_check(scene_changes == 3, "Arriving near a doorway must not immediately trigger another transition")
	_check(current_scene.door.visible and current_scene.door.get_node("Sprite2D").frame == 55, "Open door must be restored without replaying its animation")

	var changed: bool = await transition.change_scene_to_file("res://missing-room.tscn")
	_check(not changed and not transition.is_changing and _at_room(FIRST), "Failed scene requests must leave the current room usable")
	change_scene_to_file("res://source/levels/title_screen.tscn")
	await scene_changed
	await create_timer(0.1).timeout
	current_scene.get_node("CanvasLayer/VBoxContainer/Button").pressed.emit()
	await _wait_until(func(): return _at_room(FIRST), "New Game failed after room travel")
	_check(current_scene.stage == current_scene.Stage.INITIAL and not current_scene.glasses_owned, "New Game must reset puzzle and inventory")
	for audio in current_scene.find_children("*", "AudioStreamPlayer"):
		audio.stop()
	await process_frame
	print("Room travel checks: ", failures, " failures")
	quit(1 if failures else 0)
