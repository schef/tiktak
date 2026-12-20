extends "res://source/levels/adventure_room.gd"

@onready var door: Thing = $Things/SpaceShipPortalDoor
@onready var button: Thing = $Things/RedWallButton
@onready var left_button: Thing = $Things/LeftWallButton
@onready var sphere_table: SphereTable = $Things/SphereTable
@onready var reveal_material: ShaderMaterial = $RoomArtwork.material
@onready var arrival = $Player/ArrivalPose

enum Stage {
	INITIAL,
	SPHERE_RISING,
	SPHERE_READY,
	GLASSES_APPEARING,
	GLASSES_READY,
	PUTTING_ON_GLASSES,
	REVEALED,
	DOOR_OPENING,
	COMPLETE,
}

var stage := Stage.INITIAL
var _door_reaction_tween: Tween

func _ready() -> void:
	door.opening_motion_changed.connect(_on_door_motion_changed)
	door.get_node("Sprite2D").material = reveal_material
	left_button.get_node("Sprite2D").material = reveal_material
	super._ready()
	if ThingState.first_level["door_opened"]:
		_restore_completed_room()
	elif ThingState.play_arrival:
		arrival.prepare(player)
		if not SceneTransition.is_changing:
			arrival.play()
	ThingState.play_arrival = false

func _input(_event: InputEvent) -> void:
	if arrival.active:
		get_viewport().set_input_as_handled()

func _on_transition_finished(success: bool) -> void:
	super._on_transition_finished(success)
	if success and arrival.active:
		arrival.play()

func _on_door_motion_changed(active: bool) -> void:
	if _door_reaction_tween:
		_door_reaction_tween.kill()
	if active:
		player.set_door_reaction(true)
	else:
		_door_reaction_tween = create_tween()
		_door_reaction_tween.tween_interval(2.0)
		_door_reaction_tween.tween_callback(player.set_door_reaction.bind(false))

func _can_use_exit() -> bool:
	return stage == Stage.COMPLETE and glasses_worn and super._can_use_exit()

func _save_room_state() -> void:
	super._save_room_state()
	ThingState.first_level["door_opened"] = stage == Stage.COMPLETE

func _restore_completed_room() -> void:
	stage = Stage.COMPLETE
	button.ton()
	left_button.ton()
	sphere_table.show()
	sphere_table.materialize_glasses()
	sphere_table.show_glasses()
	sphere_table.collect_glasses()
	sphere_table.animation.advance(0)
	door.topened()
	door.description = exit_description
	door.animation.advance(0)
	_restore_glasses(true, ThingState.glasses_worn)

func _load_scene() -> void:
	arrival.cancel()
	if _door_reaction_tween:
		_door_reaction_tween.kill()
	player.set_door_reaction(false)
	stage = Stage.INITIAL
	button.toff()
	left_button.toff()
	left_button.hide()
	door.thidden()
	sphere_table.thidden()
	_reset_glasses()

func _on_mouse_clicked(thing) -> void:
	if arrival.active:
		return
	match stage:
		Stage.INITIAL:
			if thing == button:
				stage = Stage.SPHERE_RISING
				button.ton()
				sphere_table.tlifting()
		Stage.SPHERE_READY:
			if thing == sphere_table:
				stage = Stage.GLASSES_APPEARING
				sphere_table.materialize_glasses()
		Stage.GLASSES_READY:
			if thing == sphere_table:
				stage = Stage.PUTTING_ON_GLASSES
				sphere_table.collect_glasses()
				glasses_owned = true
				glasses_toggle.show()
				_animate_glasses(true)
		Stage.REVEALED:
			if thing == left_button and glasses_worn and not glasses_toggle.disabled:
				stage = Stage.DOOR_OPENING
				left_button.ton()
				door.topening()
	if thing != null and thing.is_visible_in_tree() and thing.mouse_entered:
		_on_mouse_over(thing.description)

func _set_glasses_progress(progress: float) -> void:
	reveal_material.set_shader_parameter("wear_progress", progress)
	reveal_material.set_shader_parameter("corner_radius", glasses_material.get_shader_parameter("corner_radius"))
	super._set_glasses_progress(progress)

func _on_glasses_changed() -> void:
	if stage == Stage.PUTTING_ON_GLASSES:
		stage = Stage.REVEALED

func _update_world_visibility() -> void:
	var lens_visible: bool = glasses_owned and glasses_material.get_shader_parameter("wear_progress") > 0.0
	# The normal room stays underneath the lens-masked artwork throughout the motion.
	$UnrevealedRoom.show()
	$RoomArtwork.visible = lens_visible
	left_button.visible = lens_visible
	door.visible = lens_visible and stage in [Stage.DOOR_OPENING, Stage.COMPLETE]
	var can_interact := glasses_worn and not glasses_toggle.disabled
	left_button.player_detect_area.input_pickable = can_interact
	door.player_detect_area.input_pickable = can_interact

func _on_animation_finished(thing, anim_name) -> void:
	if thing == sphere_table:
		if anim_name == sphere_table.ANIM.LIFTING and stage == Stage.SPHERE_RISING:
			stage = Stage.SPHERE_READY
			sphere_table.tloop()
		elif anim_name == sphere_table.ANIM.MATERIALIZING and stage == Stage.GLASSES_APPEARING:
			stage = Stage.GLASSES_READY
			sphere_table.show_glasses()
	elif thing == door:
		if anim_name == door.ANIM.OPENING and stage == Stage.DOOR_OPENING:
			stage = Stage.COMPLETE
			door.topened()
			door.description = exit_description
			_update_world_visibility()
			_save_room_state()
	if thing.is_visible_in_tree() and thing.mouse_entered:
		_on_mouse_over(thing.description)
