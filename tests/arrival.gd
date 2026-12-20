extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _run() -> void:
	var state = root.get_node("ThingState")
	state.reset()
	state.play_arrival = true
	change_scene_to_file("res://source/levels/level_first.tscn")
	await scene_changed
	await physics_frame
	var room = current_scene
	_check(room.arrival.active and room.arrival.visible, "Intro arrival must start suspended")
	_check(room.player.sprite.modulate.a == 0.0, "Standing sprite must be hidden during suspension")
	_check(not state.play_arrival, "Arrival request must be consumed once")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(272, 98)
	root.push_input(click, true)
	_check(room._pending_thing == null and room.stage == room.Stage.INITIAL, "Arrival must block interactions")
	await create_timer(3.0).timeout
	_check(not room.arrival.active and not room.arrival.visible, "Arrival must finish")
	_check(room.player.sprite.modulate.a == 1.0 and room.player.sprite.position == Vector2.ZERO, "Arrival must restore the normal standing sprite")
	_check(room.player.global_position == Vector2(236, 170), "Arrival must retain the existing starting position")
	root.push_input(click, true)
	_check(room._pending_thing == room.button, "Controls must work after landing")
	room._load_scene()
	room.arrival.prepare(room.player)
	room.arrival.play()
	room._load_scene()
	_check(not room.arrival.active and room.player.is_physics_processing(), "Reset must cancel arrival and restore movement")
	change_scene_to_file("res://source/levels/level_first.tscn")
	await scene_changed
	_check(not current_scene.arrival.active, "Ordinary room loading must not replay arrival")
	print("Arrival checks: ", failures, " failures")
	quit(1 if failures else 0)
