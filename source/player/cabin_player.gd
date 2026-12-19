extends Player

const REAR_POSE = preload("res://source/player/jekic_cabin_rear.png")

func _update_animation() -> void:
	# This supplied pose has no walk frames; keep its rear-facing perspective
	# throughout cabin navigation instead of switching to the side-view sheet.
	animation.stop()
	sprite.frame = 0
	sprite.hframes = 1
	sprite.vframes = 1
	sprite.texture = REAR_POSE
	sprite.flip_h = false

func _update_perspective() -> void:
	var depth := clampf((global_position.y - perspective_y_range.x) / (perspective_y_range.y - perspective_y_range.x), 0.0, 1.0)
	sprite.scale = _base_sprite_scale * lerpf(0.9, 1.1, depth)
	agent.max_speed = SPEED * 725.0 * sprite.scale.y / 70.0
	# His eyes are facing away from the cabin camera.
	glasses.hide()
