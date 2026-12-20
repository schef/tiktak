extends Player

const REAR_POSE = preload("res://source/player/jekic_cabin_rear.png")
const POSE_HEIGHT := 728.0
var _pose_time := 0.0

func _update_animation() -> void:
	# Keep the cabin's rear-view animation instead of the side-view walk sheet.
	animation.stop()
	sprite.hframes = 15
	sprite.vframes = 8
	sprite.texture = REAR_POSE
	sprite.flip_h = false

func _process(delta: float) -> void:
	super._process(delta)
	_pose_time = fmod(_pose_time + delta, 6.0)
	sprite.frame = int(_pose_time * 20.0) % 120

func _update_perspective() -> void:
	var depth := clampf((global_position.y - perspective_y_range.x) / (perspective_y_range.y - perspective_y_range.x), 0.0, 1.0)
	sprite.scale = _base_sprite_scale * lerpf(0.9, 1.1, depth)
	agent.max_speed = SPEED * POSE_HEIGHT * sprite.scale.y / 70.0
	# His eyes are facing away from the cabin camera.
	glasses.hide()
