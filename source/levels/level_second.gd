extends "res://source/levels/adventure_room.gd"

@onready var reveal_material: ShaderMaterial = $RoomArtwork.material

func _can_use_exit() -> bool:
	return glasses_worn and super._can_use_exit()

func _set_glasses_progress(progress: float) -> void:
	reveal_material.set_shader_parameter("wear_progress", progress)
	reveal_material.set_shader_parameter("corner_radius", glasses_material.get_shader_parameter("corner_radius"))
	super._set_glasses_progress(progress)
