extends CanvasLayer

const VIRTUAL_MOUSE_DEVICE := 1000
const TAP_DISTANCE := 12.0

var pointer_position := Vector2.ZERO
var _finger := -1
var _travel := 0.0
var _pending_motion := Vector2.ZERO
var _can_tap := false
var _cursor := Node2D.new()
var _cursor_fade: Tween


func _ready() -> void:
	layer = 110
	pointer_position = get_viewport().get_visible_rect().size / 2.0
	add_child(_cursor)
	_cursor.position = pointer_position
	_cursor.scale = Vector2(2, 2)
	_cursor.visible = false
	_cursor.draw.connect(_draw_cursor)
	_cursor.queue_redraw()
	if OS.has_feature("web"):
		# Godot's web pointermove listener also converts touch pointers to mouse
		# motion. Stop that duplicate before it updates the engine's hover position;
		# the separate touch events still drive our relative cursor normally.
		JavaScriptBridge.eval("""
			const canvas = document.getElementById("canvas");
			window.addEventListener("pointermove", (event) => {
				if (event.pointerType === "touch" && event.target === canvas) {
					event.stopImmediatePropagation();
				}
			}, {capture: true});
		""")


func _input(event: InputEvent) -> void:
	# Browsers may also send absolute mouse motion while a finger is dragging.
	if event is InputEventMouse and event.device != VIRTUAL_MOUSE_DEVICE and _finger != -1:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		get_viewport().set_input_as_handled()
		if event.pressed:
			if _finger != -1:
				_can_tap = false
				return
			_finger = event.index
			_travel = 0.0
			_pending_motion = Vector2.ZERO
			_can_tap = true
			if _cursor_fade:
				_cursor_fade.kill()
			_cursor.visible = true
			_cursor.modulate.a = 1.0
			_move_pointer(Vector2.ZERO)
		elif event.index == _finger:
			_finger = -1
			if _can_tap and not event.canceled:
				_click()
			_can_tap = false
			_cursor_fade = create_tween()
			_cursor_fade.tween_interval(1.5)
			_cursor_fade.tween_property(_cursor, "modulate:a", 0.0, 0.4)
	elif event is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
		if event.index == _finger:
			_travel += event.screen_relative.length()
			_pending_motion += event.relative
			_can_tap = _can_tap and _travel <= TAP_DISTANCE
			if not _can_tap:
				_move_pointer(_pending_motion)
				_pending_motion = Vector2.ZERO
	elif event is InputEventMouseMotion and event.device != VIRTUAL_MOUSE_DEVICE:
		_cursor.visible = false
		pointer_position = event.position


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_finger = -1
		_can_tap = false
		_cursor.visible = false


func _move_pointer(relative: Vector2) -> void:
	var bounds := get_viewport().get_visible_rect()
	var previous := pointer_position
	pointer_position = (pointer_position + relative).clamp(bounds.position, bounds.end - Vector2.ONE)
	_cursor.position = pointer_position.floor()
	var motion := InputEventMouseMotion.new()
	motion.device = VIRTUAL_MOUSE_DEVICE
	motion.position = pointer_position
	motion.global_position = pointer_position
	motion.relative = pointer_position - previous
	# Dispatch after the touch event, so GUI and physics picking receive a normal mouse event.
	get_viewport().push_input.call_deferred(motion, true)


func _click() -> void:
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.device = VIRTUAL_MOUSE_DEVICE
		click.position = pointer_position
		click.global_position = pointer_position
		click.button_index = MOUSE_BUTTON_LEFT
		click.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		click.pressed = pressed
		get_viewport().push_input.call_deferred(click, true)


func _draw_cursor() -> void:
	# A three-pixel crosshair with a one-pixel shadow, centered on the click point.
	_cursor.draw_rect(Rect2(0, 1, 3, 1), Color.BLACK)
	_cursor.draw_rect(Rect2(1, 0, 1, 3), Color.BLACK)
	_cursor.draw_rect(Rect2(-1, 0, 3, 1), Color.WHITE)
	_cursor.draw_rect(Rect2(0, -1, 1, 3), Color.WHITE)
