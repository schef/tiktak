extends Thing

var _animation_time := 0.0

func _ready() -> void:
	super._ready()
	description = "Keith"

func _process(delta: float) -> void:
	_animation_time = fmod(_animation_time + delta, 6.0)
	$Sprite2D.frame = int(_animation_time * 20.0) % 120
