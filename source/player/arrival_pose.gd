extends Sprite2D

var active := false
var _player: Player
var _motion: Tween

func prepare(player: Player) -> void:
	_player = player
	active = true
	position = Vector2(0, -65)
	rotation = 0.0
	modulate.a = 1.0
	show()
	_player.agent.target_position = _player.global_position
	_player.agent.velocity = Vector2.ZERO
	_player.velocity = Vector2.ZERO
	_player.set_physics_process(false)
	_player.sprite.modulate.a = 0.0

func play() -> void:
	if not active or (_motion and _motion.is_running()):
		return
	_motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_motion.tween_interval(0.6)
	_motion.tween_property(self, "position:y", -68.0, 0.35)
	_motion.tween_property(self, "rotation", PI / 2.0, 1.1)
	_motion.parallel().tween_property(self, "position", Vector2(0, -30), 1.1)
	_motion.tween_callback(func(): _player.sprite.position.y = -6.0)
	_motion.tween_property(self, "modulate:a", 0.0, 0.4)
	_motion.parallel().tween_property(_player.sprite, "modulate:a", 1.0, 0.4)
	_motion.parallel().tween_property(_player.sprite, "position:y", 0.0, 0.4)
	_motion.tween_callback(cancel)

func cancel() -> void:
	if _motion:
		_motion.kill()
	active = false
	hide()
	if is_instance_valid(_player):
		_player.sprite.modulate.a = 1.0
		_player.sprite.position = Vector2.ZERO
		_player.set_physics_process(true)
