extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	change_scene_to_file("res://source/levels/level_first.tscn")
	await process_frame
	await physics_frame
	await physics_frame
	var button = current_scene.get_node("Things/RedWallButton")
	# A quick touch tap may arrive before physics has delivered mouse_entered.
	button.mouse_entered = false
	var click := InputEventMouseButton.new()
	click.device = 1000
	click.position = button.global_position
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click, true)
	if not button.mouse_clicked:
		push_error("Clicking the red button must work before the hover signal arrives")
		quit(1)
		return
	click.position = button.global_position + Vector2(8, 2)
	if not button._pointer_hits_area(click):
		push_error("A touch near the small button must have a forgiving hit area")
		quit(1)
		return
	click.device = 0
	if button._pointer_hits_area(click):
		push_error("Desktop mouse clicks must remain precise")
		quit(1)
		return
	await create_timer(1.0).timeout
	var sphere = current_scene.get_node("Things/SphereTable")
	var activated: bool = sphere.visible
	for audio in current_scene.find_children("*", "AudioStreamPlayer"):
		audio.stop()
	await process_frame
	if not activated:
		push_error("Clicking the button must activate the sphere after the player approaches")
		quit(1)
		return
	print("Button click checks passed")
	quit()
