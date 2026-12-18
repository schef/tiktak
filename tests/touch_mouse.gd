extends SceneTree

var failures := 0
var mouse_events: Array[InputEvent] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var touch_mouse = root.get_node("TouchMouse")
	var receiver := InputReceiver.new()
	receiver.events = mouse_events
	root.add_child(receiver)
	var start: Vector2 = touch_mouse.pointer_position

	_touch(0, true, Vector2(10, 10))
	await process_frame
	_check(touch_mouse.pointer_position == start, "Touch down must not jump to the finger")
	_drag(Vector2(15, 5), Vector2(90, 30))
	await process_frame
	_check(touch_mouse.pointer_position.is_equal_approx(start + Vector2(15, 5)), "Dragging must move the cursor relatively")
	var absolute_motion := InputEventMouseMotion.new()
	absolute_motion.position = Vector2(5, 5)
	root.push_input(absolute_motion, true)
	_check(touch_mouse.pointer_position.is_equal_approx(start + Vector2(15, 5)), "Touch-generated mouse motion must not reset the cursor")
	_touch(0, false, Vector2(25, 15))
	await process_frame
	_check(_click_count() == 0, "Releasing a drag must not click")

	_touch(0, true, Vector2(5, 80))
	_touch(0, false, Vector2(5, 80))
	await process_frame
	_check(_click_count() == 1, "A tap must create exactly one left click")
	for event in mouse_events:
		if event is InputEventMouseButton:
			_check(event.position.is_equal_approx(touch_mouse.pointer_position), "Click must use the cursor position, not the finger position")

	_touch(0, true, Vector2(5, 80))
	_touch(1, true, Vector2(10, 80))
	_touch(0, false, Vector2(5, 80))
	_touch(1, false, Vector2(10, 80))
	await process_frame
	_check(_click_count() == 1, "Multi-touch must not create an accidental click")

	_touch(0, true, Vector2(5, 80))
	_touch(0, false, Vector2(5, 80), true)
	await process_frame
	_check(_click_count() == 1, "A canceled touch must not click")

	_touch(0, true, Vector2(5, 80))
	await create_timer(0.4).timeout
	var before_tap: Vector2 = touch_mouse.pointer_position
	_drag(Vector2(1, 0), Vector2(6, 0))
	_check(touch_mouse.pointer_position == before_tap, "Small finger movement during a tap must not move the cursor")
	_touch(0, false, Vector2(5, 80))
	await process_frame
	_check(_click_count() == 2, "A deliberate stationary press must click on release")

	_touch(0, true, Vector2(5, 80))
	touch_mouse.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_touch(0, false, Vector2(5, 80))
	await process_frame
	_check(_click_count() == 2, "Losing focus must cancel the touch")

	_touch(0, true, Vector2(5, 80))
	_drag(Vector2(1000, -1000), Vector2(1000, -1000))
	_touch(0, false, Vector2(5, 80))
	await process_frame
	_check(touch_mouse.pointer_position == Vector2(319, 0), "Cursor must remain inside the viewport")

	await create_timer(2.0).timeout
	_check(is_zero_approx(touch_mouse._cursor.modulate.a), "Idle cursor must fade away")
	_touch(0, true, Vector2(5, 80))
	_check(touch_mouse._cursor.modulate.a == 1.0, "Touching must immediately restore the cursor")
	_check(touch_mouse.pointer_position == Vector2(319, 0), "Restoring the cursor must preserve its position")
	await create_timer(2.0).timeout
	_check(touch_mouse._cursor.modulate.a == 1.0, "Cursor must remain visible while touching")
	_touch(0, false, Vector2(5, 80))

	absolute_motion.position = Vector2(40, 30)
	root.push_input(absolute_motion, true)
	_check(touch_mouse.pointer_position == Vector2(40, 30), "Physical mouse input must still work after touching")
	print("Touch mouse checks: ", failures, " failures")
	quit(1 if failures else 0)


func _touch(index: int, pressed: bool, position: Vector2, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = pressed
	event.position = position
	event.canceled = canceled
	root.push_input(event, true)


func _drag(relative: Vector2, screen_relative: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = 0
	event.relative = relative
	event.screen_relative = screen_relative
	root.push_input(event, true)


func _click_count() -> int:
	var count := 0
	for event in mouse_events:
		if event is InputEventMouseButton and event.pressed:
			count += 1
	return count


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


class InputReceiver extends Node:
	var events: Array[InputEvent]

	func _input(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			events.append(event)
