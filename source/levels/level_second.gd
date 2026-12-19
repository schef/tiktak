extends "res://source/levels/adventure_room.gd"

@onready var reveal_material: ShaderMaterial = $RoomArtwork.material
@onready var lift_door = $LiftDoor
@onready var lift: Thing = $Things/Turbolift

func _ready() -> void:
	super._ready()
	lift.description = "Enter the turbolift"

func _process(delta: float) -> void:
	super._process(delta)
	if not _changing_room:
		lift_door.set_open(player.global_position.distance_to(lift.get_interaction_position()) < 28.0)

func _on_mouse_clicked(thing) -> void:
	if thing != lift or _changing_room or SceneTransition.is_changing:
		return
	_changing_room = true
	lift_door.set_open(true)
	if not lift_door.is_fully_open():
		await lift_door.motion_finished
	_save_room_state()
	await SceneTransition.change_scene_to_file("res://source/levels/level_third.tscn")
	_changing_room = false

func _can_use_exit() -> bool:
	return glasses_worn and super._can_use_exit()

func _set_glasses_progress(progress: float) -> void:
	reveal_material.set_shader_parameter("wear_progress", progress)
	reveal_material.set_shader_parameter("corner_radius", glasses_material.get_shader_parameter("corner_radius"))
	super._set_glasses_progress(progress)
