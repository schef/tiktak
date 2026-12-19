extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _run() -> void:
	change_scene_to_file("res://source/levels/level_first.tscn")
	await scene_changed
	var room = current_scene
	var player: Player = room.player
	for progress in [0.0, 0.4, 0.9, 1.0, 0.9, 0.4, 0.0]:
		room._set_glasses_progress(progress)
		_check(is_equal_approx(player.glasses.material.get_shader_parameter("wear_progress"), progress),
			"Character glasses must follow the lens in both directions")
	for animation_name in ["idle", "walk", "door_reaction"]:
		player.animation.play(animation_name)
		player.animation.advance(0)
		for frame in range(player.sprite.hframes * player.sprite.vframes):
			player.sprite.frame = frame
			for flipped in [false, true]:
				player.sprite.flip_h = flipped
				player._update_perspective()
				_check(player.glasses.frame == frame and player.glasses.flip_h == flipped,
					"Glasses must track every frame and facing direction")
				_check(player.glasses.transform == player.sprite.transform and player.glasses.offset == player.sprite.offset,
					"Glasses must follow perspective scaling and sprite alignment")
	room._restore_glasses(true, true)
	_check(is_equal_approx(player.glasses.material.get_shader_parameter("wear_progress"), 1.0),
		"Restoring worn glasses must restore character glasses")
	room._reset_glasses()
	_check(is_zero_approx(player.glasses.material.get_shader_parameter("wear_progress")),
		"Reset must remove character glasses")
	print("Character glasses checks: ", failures, " failures")
	quit(1 if failures else 0)
