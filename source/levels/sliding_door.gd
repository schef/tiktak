extends Sprite2D

signal motion_finished

var open_progress := 0.0
var target_open := false
var _motion: Tween

func set_progress(progress: float) -> void:
	open_progress = progress
	material.set_shader_parameter("open_progress", progress)

func set_open(open: bool) -> void:
	if target_open == open:
		return
	target_open = open
	if _motion:
		_motion.kill()
	_motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var target := 1.0 if open else 0.0
	_motion.tween_method(set_progress, open_progress, target, 0.9 * absf(target - open_progress))
	_motion.tween_callback(motion_finished.emit)

func is_fully_open() -> bool:
	return open_progress >= 0.999
