extends SceneTree

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _wait_for_animation(player: Player, name: String) -> void:
	var deadline := Time.get_ticks_msec() + 5000
	while player.animation.current_animation != name:
		if Time.get_ticks_msec() > deadline:
			_check(false, "Timed out waiting for player animation: " + name)
			return
		await physics_frame


func _run() -> void:
	change_scene_to_file("res://source/levels/level_first.tscn")
	await scene_changed
	await physics_frame
	await physics_frame
	var player: Player = current_scene.get_node("Player")
	_check(player.global_scale == Vector2.ONE, "Prepared character sprites must render without additional scaling")
	_check(player.sprite.get_rect().size == Vector2(80, 128), "Idle and walk frames must retain full source detail")
	_check(is_equal_approx(player._base_sprite_scale.y * 114.0, 70.0), "Character must retain a 70-pixel base height")
	_check(is_equal_approx(player.sprite.scale.x, player.sprite.scale.y), "Character must retain the source artwork's aspect ratio")
	_check(player.animation.current_animation == player.ANIM.IDLE, "Character must start standing idle")
	_check(player.sprite.offset == Vector2(-40, -123) and player.sprite.position.is_zero_approx(), "Sprite ground line must align with the navigation position at every render scale")
	var walk: Animation = player.animation.get_animation(player.ANIM.WALK)
	var idle: Animation = player.animation.get_animation(player.ANIM.IDLE)
	for index in range(idle.track_get_key_count(4)):
		_check(idle.track_get_key_value(4, index) != 2, "Normal idle must not use the dedicated wide-eyed reaction pose")
	_check(walk.track_get_key_count(3) == 20 and is_equal_approx(walk.length, 1.0), "Walk must preserve all 20 frames at 20 FPS")
	var original_position := player.global_position
	for sample in [Vector2(100, 63), Vector2(136, 63), Vector2(157, 70), Vector2(178, 77), Vector2(200, 77)]:
		player.global_position.y = sample.x
		player._update_perspective()
		_check(is_equal_approx(player.sprite.scale.y * 114.0, sample.y), "Character height must follow floor depth and clamp at the edges")
		_check(is_equal_approx(player.agent.max_speed, player.SPEED * sample.y / 70.0), "Walking speed must follow perspective scale")
		_check(is_equal_approx(player.sprite.scale.x, player.sprite.scale.y), "Perspective must preserve character proportions")
		var ground_line := player.sprite.get_rect().position + Vector2(40, 123)
		_check(player.sprite.to_global(ground_line).is_equal_approx(player.global_position), "Perspective scaling must keep the feet on the floor")
	player.global_position = original_position
	player._update_perspective()

	var start := player.global_position
	player.set_destination(start + Vector2(25, 0))
	await _wait_for_animation(player, player.ANIM.WALK)
	_check(player.sprite.flip_h, "Walking right must mirror the left-facing sprites")
	_check(player.sprite.hframes == 5 and player.sprite.vframes == 4, "Walking must use the supplied 5x4 sheet")
	await _wait_for_animation(player, player.ANIM.IDLE)
	_check(player.global_position.x > start.x + 15.0, "Character must actually move toward its destination")
	_check(player.sprite.hframes == 3 and player.sprite.vframes == 1, "Stopping must switch back to standing frames")
	var stopped := player.global_position
	await create_timer(0.2).timeout
	_check(player.global_position.is_equal_approx(stopped), "Idle character must not drift after navigation finishes")
	_check(player.velocity.is_zero_approx(), "Stopping must clear velocity")

	player.set_destination(stopped - Vector2(40, 0))
	await _wait_for_animation(player, player.ANIM.WALK)
	_check(not player.sprite.flip_h, "Walking left must use the original facing")
	await _wait_for_animation(player, player.ANIM.IDLE)
	_check(player.global_position.x < stopped.x - 25.0, "Character must support moving back to the left")
	player.set_destination(Vector2(198, 137))
	await _wait_for_animation(player, player.ANIM.WALK)
	await _wait_for_animation(player, player.ANIM.IDLE)
	await process_frame
	await process_frame
	_check(player.sprite.scale.y * 114.0 < 70.0, "Walking toward the back must automatically make the character smaller")
	player.set_destination(player.global_position + Vector2(30, 10))
	await _wait_for_animation(player, player.ANIM.WALK)
	player.set_door_reaction(true)
	var reaction_position := player.global_position
	_check(player.animation.current_animation == player.ANIM.DOOR_REACTION and player.sprite.frame == 2, "Door reaction must use jekic_03")
	_check(player.sprite.hframes == 3 and player.sprite.vframes == 1, "Reaction must use the standing sprite sheet")
	player.set_destination(reaction_position + Vector2(50, 0))
	player._on_agent_velocity_computed(Vector2(50, 0))
	await create_timer(0.2).timeout
	_check(player.global_position.is_equal_approx(reaction_position), "Reaction pose must not slide or accept walking commands")
	_check(player.animation.current_animation == player.ANIM.DOOR_REACTION, "Navigation callbacks must not replace the reaction pose")
	player.set_door_reaction(false)
	_check(player.animation.current_animation == player.ANIM.IDLE, "Reaction must return to normal idle")
	player.set_destination(reaction_position + Vector2(20, 0))
	await _wait_for_animation(player, player.ANIM.WALK)
	await _wait_for_animation(player, player.ANIM.IDLE)
	_check(player.global_position.x > reaction_position.x + 5.0, "Walking must resume after the reaction")
	current_scene.get_node("AudioStreamPlayer").stop()
	await process_frame
	print("Player animation checks: ", failures, " failures")
	quit(1 if failures else 0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
