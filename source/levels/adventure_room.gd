extends Node2D

@export_file("*.tscn") var next_room := ""
@export var exit_rect := Rect2()
@export var exit_position := Vector2.ZERO
@export var next_spawn := Vector2.ZERO
@export var exit_description := "Go through door"

@onready var player: Player = %Player
@onready var label: Label = $CanvasLayer/Label
@onready var background_player: AudioStreamPlayer = $AudioStreamPlayer
@onready var glasses_material: ShaderMaterial = $GlassesView/Tint.material
@onready var glasses_toggle: Button = $GlassesControls/Inventory/GlassesToggle

var glasses_owned := false
var glasses_worn := false
var _glasses_tween: Tween
var _glasses_icon_hovered := false
var _exit_hovered := false
var _pending_exit := false
var _changing_room := false
var _pending_thing: Thing
var _hovered_thing: Thing

func _ready() -> void:
	SceneTransition.transition_finished.connect(_on_transition_finished)
	glasses_toggle.pressed.connect(_on_glasses_toggle_pressed)
	glasses_toggle.mouse_entered.connect(_on_glasses_icon_mouse_entered)
	glasses_toggle.mouse_exited.connect(_on_glasses_icon_mouse_exited)
	for thing in $Things.get_children():
		if thing is Thing:
			thing.on_interaction_requested.connect(_on_interaction_requested)
			thing.on_mouse_over.connect(_on_mouse_over)
			thing.on_mouse_clicked.connect(_on_mouse_clicked)
			thing.on_animation_finished.connect(_on_animation_finished)
	_load_scene()
	background_player.play()

func _process(_delta: float) -> void:
	if is_instance_valid(_hovered_thing):
		if not _hovered_thing.is_visible_in_tree() or not _hovered_thing.player_detect_area.input_pickable:
			_set_hover_target(null, false)
	elif _exit_hovered and not _can_use_exit():
		_set_hover_target(null, false)
	if not is_instance_valid(_pending_thing):
		_pending_thing = null
	elif (
		not _pending_thing.is_visible_in_tree()
		or not _pending_thing.player_detect_area.input_pickable
		or not _pending_thing.mouse_clicked
	):
		_cancel_pending_interaction()
	elif player.agent.is_navigation_finished():
		var thing := _pending_thing
		_pending_thing = null
		if player.global_position.distance_to(thing.get_interaction_position()) <= 2.0:
			thing.complete_interaction()
		else:
			thing.mouse_clicked = false
	if _pending_exit and player.agent.is_navigation_finished():
		if player.global_position.distance_to(exit_position) <= 3.0 and _can_use_exit():
			_pending_exit = false
			_change_room()

func _unhandled_input(event: InputEvent) -> void:
	if _changing_room or SceneTransition.is_changing:
		return
	if event is InputEventMouseMotion:
		var point: Vector2 = get_canvas_transform().affine_inverse() * event.position
		if _can_use_exit() and exit_rect.has_point(point):
			_set_hover_target(null, true)
		else:
			var hovered: Thing
			var things := $Things.get_children()
			things.reverse()
			# Use the same coordinates, hit areas and priority as object clicks.
			for thing in things:
				if thing is Thing and thing._pointer_hits_area(event):
					hovered = thing
					break
			_set_hover_target(hovered, false)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_cancel_pending_interaction()
		var point: Vector2 = get_canvas_transform().affine_inverse() * event.position
		_pending_exit = _can_use_exit() and exit_rect.has_point(point)
		player.set_destination(exit_position if _pending_exit else point)

func _set_hover_target(thing: Thing, exit_hovered: bool) -> void:
	if _hovered_thing == thing and _exit_hovered == exit_hovered:
		return
	if is_instance_valid(_hovered_thing):
		_hovered_thing.set_pointer_hovered(false)
	_hovered_thing = thing
	_exit_hovered = exit_hovered
	if is_instance_valid(thing):
		thing.set_pointer_hovered(true)
	else:
		_refresh_hover_description()

func _refresh_hover_description() -> void:
	if _exit_hovered:
		_on_mouse_over(exit_description)
	elif is_instance_valid(_hovered_thing):
		_on_mouse_over(_hovered_thing.description)
	else:
		_on_mouse_over()

func _on_interaction_requested(thing: Thing) -> void:
	_cancel_pending_interaction()
	_pending_exit = false
	if _changing_room or SceneTransition.is_changing:
		thing.mouse_clicked = false
		return
	_pending_thing = thing
	thing.mouse_clicked = true
	player.set_destination(thing.get_interaction_position(), 1.0)

func _cancel_pending_interaction() -> void:
	if is_instance_valid(_pending_thing):
		_pending_thing.mouse_clicked = false
	_pending_thing = null

func _can_use_exit() -> bool:
	return not next_room.is_empty() and not glasses_toggle.disabled and not _changing_room and not SceneTransition.is_changing

func _change_room() -> void:
	_changing_room = true
	_save_room_state()
	SceneTransition.change_scene_to_file(next_room, next_spawn)

func _on_transition_finished(_success: bool) -> void:
	_changing_room = false

func _save_room_state() -> void:
	ThingState.glasses_owned = glasses_owned
	ThingState.glasses_worn = glasses_worn

func _load_scene() -> void:
	_reset_glasses()
	_restore_glasses(ThingState.glasses_owned, ThingState.glasses_worn)

func _reset_glasses() -> void:
	_set_hover_target(null, false)
	_cancel_pending_interaction()
	if _glasses_tween:
		_glasses_tween.kill()
	_pending_exit = false
	glasses_owned = false
	glasses_worn = false
	_glasses_icon_hovered = false
	glasses_toggle.hide()
	glasses_toggle.disabled = false
	glasses_toggle.set_pressed_no_signal(false)
	$GlassesView.hide()
	_set_glasses_progress(0.0)
	_on_mouse_over()

func _restore_glasses(owned: bool, worn: bool) -> void:
	glasses_owned = owned
	glasses_worn = owned and worn
	glasses_toggle.visible = owned
	glasses_toggle.set_pressed_no_signal(glasses_worn)
	$GlassesView.visible = glasses_worn
	_set_glasses_progress(1.0 if glasses_worn else 0.0)

func _on_mouse_over(description = "") -> void:
	if glasses_toggle.disabled:
		description = "Putting glasses on" if glasses_toggle.button_pressed else "Taking glasses off"
	elif _glasses_icon_hovered:
		description = "Take glasses off" if glasses_worn else "Put glasses on"
	label.text = description
	label.visible = not description.is_empty()

func _on_glasses_icon_mouse_entered() -> void:
	_glasses_icon_hovered = true
	_set_hover_target(null, false)
	_on_mouse_over()

func _on_glasses_icon_mouse_exited() -> void:
	_glasses_icon_hovered = false
	_on_mouse_over()

func _on_glasses_toggle_pressed() -> void:
	if not glasses_owned or glasses_toggle.disabled or _changing_room or SceneTransition.is_changing:
		return
	_animate_glasses(not glasses_worn)

func _animate_glasses(wearing: bool) -> void:
	_cancel_pending_interaction()
	_pending_exit = false
	$GlassesView.show()
	glasses_toggle.disabled = true
	glasses_toggle.set_pressed_no_signal(wearing)
	for thing in $Things.get_children():
		if thing is Thing:
			thing.mouse_clicked = false
	_on_mouse_over()
	_glasses_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var start: float = glasses_material.get_shader_parameter("wear_progress")
	_glasses_tween.tween_method(_set_glasses_progress, start, 1.0 if wearing else 0.0, 0.9)
	_glasses_tween.tween_callback(_finish_glasses_change.bind(wearing))
	_update_world_visibility()

func _set_glasses_progress(progress: float) -> void:
	glasses_material.set_shader_parameter("wear_progress", progress)
	player.set_glasses_progress(progress)
	_update_world_visibility()

func _finish_glasses_change(wearing: bool) -> void:
	if not glasses_owned:
		return
	glasses_worn = wearing
	$GlassesView.visible = wearing
	glasses_toggle.disabled = false
	_on_glasses_changed()
	_update_world_visibility()
	_refresh_hover_description()

func _on_glasses_changed() -> void:
	pass

func _update_world_visibility() -> void:
	pass

func _on_mouse_clicked(_thing) -> void:
	pass

func _on_animation_finished(_thing, _animation_name) -> void:
	pass
