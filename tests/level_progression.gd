extends SceneTree

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	change_scene_to_file("res://source/levels/level_first.tscn")
	await scene_changed
	# Idle animations can finish before the player first interacts.
	await create_timer(1.1).timeout
	var button = current_scene.get_node("Things/RedWallButton")
	var left_button = current_scene.get_node("Things/LeftWallButton")
	var sphere = current_scene.get_node("Things/SphereTable")
	var door = current_scene.get_node("Things/SpaceShipPortalDoor")
	_check(current_scene.get_node("UnrevealedRoom").visible, "Room must start without the hidden markings")
	_check(not current_scene.get_node("RoomArtwork").visible, "Letters and closed door must initially be hidden")
	_check(not left_button.visible, "Left button must initially be hidden")
	_check(not current_scene.get_node("GlassesView").visible, "Lens tint must be off before wearing the glasses")
	_check(not current_scene.glasses_toggle.visible, "Glasses icon must be hidden until the glasses are collected")
	left_button.on_mouse_clicked.emit(left_button)
	_check(current_scene.stage == current_scene.Stage.INITIAL, "Hidden left button must not advance the puzzle")
	var opening: Animation = door.animation.get_animation(door.ANIM.OPENING)
	_check(is_equal_approx(opening.length, 8.38), "Room opening must preserve the GIF's duration")
	_check(opening.loop_mode == Animation.LOOP_NONE, "Room opening must play only once")
	_check(opening.track_get_key_count(0) == 56, "Room opening must include all 56 frames")
	_check(is_equal_approx(opening.track_get_key_time(1, 0), 4.36), "Door sound must start when the door visibly opens")
	_check(is_equal_approx(opening.track_get_key_time(2, 0), opening.track_get_key_time(0, 38)), "Reaction must start on the first opening frame")
	_check(is_equal_approx(opening.track_get_key_time(2, 1), opening.track_get_key_time(0, 43)), "Reaction must stop on the first fully-open frame")

	button.on_mouse_clicked.emit(button)
	_check(button.get_animation() == button.ANIM.ON, "Button must stay on after activation")
	_check(sphere.get_animation() == sphere.ANIM.LIFTING, "First click must raise the sphere")
	await process_frame
	sphere.animation.advance(0.2)
	var lifting_position: float = sphere.animation.current_animation_position
	button.on_mouse_clicked.emit(button)
	_check(is_equal_approx(sphere.animation.current_animation_position, lifting_position), "Repeated button clicks must not restart lifting")
	sphere.on_mouse_clicked.emit(sphere)
	_check(current_scene.stage == current_scene.Stage.SPHERE_RISING, "Sphere must finish lifting before the next interaction")

	sphere.animation.advance(sphere.animation.current_animation_length)
	_check(sphere.get_animation() == sphere.ANIM.LOOP, "Lift must finish in the sphere's idle loop")
	button.on_mouse_clicked.emit(button)
	_check(sphere.get_animation() == sphere.ANIM.LOOP, "Button must not raise an already raised sphere")

	sphere.mouse_clicked = true
	sphere.player_entered = true
	sphere.complete_interaction()
	_check(not sphere.mouse_clicked, "An interaction must consume its pending click")
	_check(sphere.get_animation() == sphere.ANIM.MATERIALIZING, "Sphere click must materialize the glasses")
	_check(not door.visible and not left_button.visible, "Materializing glasses must not reveal the room early")
	sphere.animation.advance(0.2)
	var materializing_position: float = sphere.animation.current_animation_position
	sphere.on_mouse_clicked.emit(sphere)
	button.on_mouse_clicked.emit(button)
	_check(is_equal_approx(sphere.animation.current_animation_position, materializing_position), "Repeated clicks must not restart materialization")
	sphere.animation.advance(sphere.animation.current_animation_length)
	_check(current_scene.stage == current_scene.Stage.GLASSES_READY, "Finished materialization must wait for a new glasses click")
	_check(sphere.get_node("TableSprite").texture == sphere.TABLE_WITH_GLASSES, "Table must display the supplied glasses artwork")
	sphere._check_animation()
	_check(current_scene.stage == current_scene.Stage.GLASSES_READY, "The original sphere click must not also collect the glasses")

	sphere.on_mouse_clicked.emit(sphere)
	_check(current_scene.stage == current_scene.Stage.PUTTING_ON_GLASSES, "Glasses click must start the putting-on animation")
	_check(current_scene.get_node("GlassesView").visible, "Moving glasses must be visible")
	_check(current_scene.label.visible and current_scene.label.text == "Putting glasses on", "Putting-on status must use the top bar")
	var glasses_tween: Tween = current_scene._glasses_tween
	glasses_tween.pause()
	_check(is_zero_approx(current_scene.glasses_material.get_shader_parameter("wear_progress")), "Glasses must start below the screen")
	glasses_tween.custom_step(0.45)
	_check(is_equal_approx(current_scene.glasses_material.get_shader_parameter("wear_progress"), 0.5), "Glasses must rise through the screen")
	_check(left_button.visible and current_scene.get_node("RoomArtwork").visible, "Revealed artwork must render through the moving lens")
	_check(is_equal_approx(current_scene.reveal_material.get_shader_parameter("wear_progress"), 0.5), "Artwork clipping must track the lens during putting-on")
	_check(not left_button.player_detect_area.input_pickable, "Partially revealed controls must wait until the lens settles")
	_check(door.get_node("Sprite2D").material == current_scene.reveal_material, "Animated door must use the same reveal mask")
	_check(left_button.get_node("Sprite2D").material == current_scene.reveal_material, "Left button must use the same reveal mask")
	sphere.on_mouse_clicked.emit(sphere)
	left_button.on_mouse_clicked.emit(left_button)
	_check(current_scene._glasses_tween == glasses_tween, "Repeated clicks must not restart putting on the glasses")
	glasses_tween.custom_step(0.5)
	_check(current_scene.stage == current_scene.Stage.REVEALED, "Fully equipped glasses must reveal the room")
	_check(is_equal_approx(current_scene.glasses_material.get_shader_parameter("wear_progress"), 1.0), "Glasses must settle into their final position")
	_check(current_scene.get_node("RoomArtwork").visible and current_scene.get_node("UnrevealedRoom").visible, "Normal room must remain underneath the lens-masked details")
	_check(left_button.visible, "Glasses must reveal the left button")
	_check(sphere.get_node("TableSprite").texture == sphere.EMPTY_TABLE, "Collected glasses must leave an empty table")
	_check(not door.visible, "Revealing the door must not start opening it")
	button.on_mouse_clicked.emit(button)
	sphere.on_mouse_clicked.emit(sphere)
	_check(current_scene.stage == current_scene.Stage.REVEALED, "Only the left button may start the opening sequence")
	current_scene.glasses_toggle.mouse_entered.emit()
	_check(current_scene.label.text == "Take glasses off", "Icon hover must use the shared top bar")
	current_scene._on_mouse_over("Sphere")
	_check(current_scene.label.text == "Take glasses off", "World hover signals must not replace a hovered icon's action")
	current_scene.glasses_toggle.mouse_exited.emit()
	current_scene._on_mouse_over("Sphere")
	_check(current_scene.label.text == "Sphere", "World descriptions must still use the same bar")
	current_scene.glasses_toggle.mouse_entered.emit()
	_check(current_scene.glasses_toggle.tooltip_text.is_empty(), "Glasses icon must not show a differently styled popup tooltip")
	await process_frame
	_check(current_scene.glasses_toggle.visible and current_scene.glasses_owned, "Collected glasses must have a persistent icon")
	var destination: Vector2 = current_scene.player.agent.target_position
	_click_glasses_icon()
	var removing_tween: Tween = current_scene._glasses_tween
	removing_tween.pause()
	_check(current_scene.glasses_toggle.disabled, "Icon must ignore repeated clicks during an animation")
	_check(current_scene.label.text == "Taking glasses off", "Removal status must use the top bar")
	_click_glasses_icon()
	_check(current_scene._glasses_tween == removing_tween, "Double clicking the icon must not restart the animation")
	_check(current_scene.player.agent.target_position == destination, "Clicking the icon must not move the player")
	removing_tween.custom_step(0.45)
	_check(is_equal_approx(current_scene.glasses_material.get_shader_parameter("wear_progress"), 0.5), "Taking glasses off must lower the lens")
	_check(is_equal_approx(current_scene.reveal_material.get_shader_parameter("wear_progress"), 0.5), "Artwork clipping must follow the lens during removal too")
	removing_tween.custom_step(0.5)
	_check(not current_scene.glasses_worn and not current_scene.get_node("GlassesView").visible, "Removing glasses must remove the lens effect")
	_check(current_scene.glasses_toggle.visible and not current_scene.glasses_toggle.disabled, "Icon must remain available while glasses are off")
	_check(current_scene.label.text == "Put glasses on", "Hovered icon action must update when glasses come off")
	_check(not left_button.visible and not current_scene.get_node("RoomArtwork").visible, "Glasses-only details must disappear when unequipped")
	left_button.on_mouse_clicked.emit(left_button)
	_check(current_scene.stage == current_scene.Stage.REVEALED and not door.visible, "Hidden left button must not open the door without glasses")
	await _tap_glasses_icon()
	_finish_glasses_animation()
	_check(current_scene.glasses_worn and left_button.visible, "The same icon must put glasses back on using touch")
	_check(current_scene.player.agent.target_position == destination, "Putting glasses on through the icon must not move the player")
	left_button.on_mouse_clicked.emit(left_button)
	_check(door.get_animation() == door.ANIM.OPENING, "Left button must open the door")
	_check(current_scene.player.animation.current_animation != current_scene.player.ANIM.DOOR_REACTION, "Preparatory letters must not trigger the reaction")
	await process_frame
	door.animation.advance(0.2)
	var opening_position: float = door.animation.current_animation_position
	sphere.on_mouse_clicked.emit(sphere)
	button.on_mouse_clicked.emit(button)
	left_button.on_mouse_clicked.emit(left_button)
	_check(is_equal_approx(door.animation.current_animation_position, opening_position), "Repeated clicks must not restart opening")
	_check(sphere.get_animation() == sphere.ANIM.TABLE, "Button must not restart the sphere while the door opens")
	door.animation.advance(4.35 - door.animation.current_animation_position)
	_check(door.get_node("Sprite2D").frame == 37, "Last preparatory frame must remain before the motion")
	_check(current_scene.player.animation.current_animation != current_scene.player.ANIM.DOOR_REACTION, "Reaction must wait for actual door motion")
	door.animation.advance(0.02)
	_check(door.get_node("Sprite2D").frame == 38, "Door motion must begin on frame 38")
	_check(current_scene.player.animation.current_animation == current_scene.player.ANIM.DOOR_REACTION, "Door motion must trigger the wide-eyed pose")
	_click_glasses_icon()
	_finish_glasses_animation()
	_check(current_scene.stage == current_scene.Stage.DOOR_OPENING and not door.visible, "Removing glasses must hide but not reset an opening door")
	_check(current_scene.player.sprite.frame == 2, "Glasses controls must preserve the reaction during opening")
	door.animation.advance(5.10 - door.animation.current_animation_position)
	_check(current_scene.player.animation.current_animation == current_scene.player.ANIM.DOOR_REACTION, "Reaction must cover the last moving door frame")
	door.animation.advance(0.02)
	_check(door.get_node("Sprite2D").frame == 43, "Frame 43 must be fully open")
	_check(current_scene.player.animation.current_animation == current_scene.player.ANIM.DOOR_REACTION, "Reaction must continue after door movement stops")
	var reaction_hold: Tween = current_scene._door_reaction_tween
	reaction_hold.pause()
	reaction_hold.custom_step(1.9)
	_check(current_scene.player.animation.current_animation == current_scene.player.ANIM.DOOR_REACTION, "Reaction must hold for two seconds after the door opens")

	door.animation.advance(door.animation.current_animation_length)
	_check(door.get_animation() == door.ANIM.OPENED, "Door must finish opening")
	_check(current_scene.player.animation.current_animation == current_scene.player.ANIM.DOOR_REACTION, "Finishing the door animation must not cut the reaction short")
	reaction_hold.custom_step(0.11)
	_check(current_scene.player.animation.current_animation == current_scene.player.ANIM.IDLE, "Reaction must return to idle after the two-second hold")
	door.animation.advance(0)
	_check(door.get_node("Sprite2D").frame == 55, "Open door must hold the GIF's final frame")
	button.on_mouse_clicked.emit(button)
	left_button.on_mouse_clicked.emit(left_button)
	sphere.on_mouse_clicked.emit(sphere)
	door.on_mouse_clicked.emit(door)
	_check(sphere.get_animation() == sphere.ANIM.TABLE, "Completed puzzle must keep the table visible")
	_check(door.get_animation() == door.ANIM.OPENED, "Completed puzzle must keep the door open")
	_check(current_scene.stage == current_scene.Stage.COMPLETE, "Puzzle must finish only after the door animation")
	_check(not door.visible and not current_scene.glasses_worn, "Door finishing while unequipped must not reveal it")
	_click_glasses_icon()
	_finish_glasses_animation()
	_check(door.visible and door.get_animation() == door.ANIM.OPENED, "Putting glasses back on must reveal the already-open door")
	_check(current_scene.get_node("GlassesView").visible, "Lens tint must remain active after the door opens")
	current_scene._load_scene()
	_check(current_scene.stage == current_scene.Stage.INITIAL, "Reset must restore the first puzzle stage")
	_check(not sphere.visible and not left_button.visible, "Reset must hide the sphere and left button")
	_check(not current_scene.get_node("RoomArtwork").visible, "Reset must hide the revealed wall markings")
	_check(not current_scene.get_node("GlassesView").visible, "Reset must remove the lens tint")
	_check(not current_scene.glasses_owned and not current_scene.glasses_toggle.visible, "Reset must clear glasses ownership and hide the icon")
	_check(is_zero_approx(current_scene.glasses_material.get_shader_parameter("wear_progress")), "Reset must return glasses below the screen")
	current_scene.stage = current_scene.Stage.GLASSES_READY
	sphere.on_mouse_clicked.emit(sphere)
	var interrupted_tween: Tween = current_scene._glasses_tween
	interrupted_tween.pause()
	interrupted_tween.custom_step(0.3)
	current_scene._load_scene()
	_check(not interrupted_tween.is_valid(), "Reset during putting-on must cancel the animation")
	_check(current_scene.stage == current_scene.Stage.INITIAL and not left_button.visible, "Canceled animation must not reveal the room")

	for audio in current_scene.find_children("*", "AudioStreamPlayer"):
		audio.stop()
	await process_frame
	print("Level progression checks: ", failures, " failures")
	quit(1 if failures else 0)


func _click_glasses_icon() -> void:
	var position: Vector2 = current_scene.glasses_toggle.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = position
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.pressed = pressed
		root.push_input(event, true)


func _finish_glasses_animation() -> void:
	var tween: Tween = current_scene._glasses_tween
	tween.pause()
	tween.custom_step(1.0)


func _tap_glasses_icon() -> void:
	root.get_node("TouchMouse").pointer_position = current_scene.glasses_toggle.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = Vector2(20, 180)
		event.pressed = pressed
		root.push_input(event, true)
	await process_frame
	await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
