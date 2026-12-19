extends "res://source/levels/adventure_room.gd"

@onready var lift_door = $LiftDoor
@onready var lift: Thing = $Things/Turbolift
var _arriving := true
var _left_arrival_position := false

func _ready() -> void:
	super._ready()
	lift.description = "Return to the lift station"
	lift_door.set_progress(1.0)
	lift_door.target_open = true
	lift.player_detect_area.input_pickable = false
	if not SceneTransition.is_changing:
		_close_after_arrival.call_deferred()

func _on_transition_finished(success: bool) -> void:
	super._on_transition_finished(success)
	if success and _arriving:
		_close_after_arrival()

func _close_after_arrival() -> void:
	await get_tree().create_timer(0.4).timeout
	lift_door.set_open(false)
	await lift_door.motion_finished
	_arriving = false
	lift.player_detect_area.input_pickable = true

func _unhandled_input(event: InputEvent) -> void:
	if not _arriving:
		super._unhandled_input(event)

func _on_interaction_requested(thing: Thing) -> void:
	if _arriving:
		thing.mouse_clicked = false
		return
	super._on_interaction_requested(thing)

func _process(delta: float) -> void:
	super._process(delta)
	if not _arriving and not _changing_room:
		var near_door := player.global_position.distance_to(lift.get_interaction_position()) < 26.0
		# The reference pose stands near the door. Keep it closed after arrival
		# until he walks away or explicitly clicks the doorway again.
		if not near_door:
			_left_arrival_position = true
		lift_door.set_open(near_door and (_left_arrival_position or _pending_thing == lift))

func _on_mouse_clicked(thing) -> void:
	if thing != lift or _arriving or _changing_room or SceneTransition.is_changing:
		return
	_changing_room = true
	lift_door.set_open(true)
	if not lift_door.is_fully_open():
		await lift_door.motion_finished
	_save_room_state()
	await SceneTransition.change_scene_to_file("res://source/levels/level_second.tscn", Vector2(160, 84))
	_changing_room = false
