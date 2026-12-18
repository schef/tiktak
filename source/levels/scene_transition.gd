extends CanvasLayer

signal transition_finished(success: bool)

var is_changing := false

func _input(_event: InputEvent) -> void:
	if is_changing:
		get_viewport().set_input_as_handled()

func change_scene_to_file(target: String, spawn_position := Vector2.INF) -> bool:
	if is_changing:
		return false
	if not ResourceLoader.exists(target):
		transition_finished.emit(false)
		return false
	var destination := load(target) as PackedScene
	if destination == null:
		transition_finished.emit(false)
		return false
	is_changing = true
	$AnimationPlayer.play("dissolve")
	await $AnimationPlayer.animation_finished
	var playing_audio: Array[Dictionary] = []
	for audio in get_tree().current_scene.find_children("*", "AudioStreamPlayer"):
		if audio.playing:
			playing_audio.append({"player": audio, "position": audio.get_playback_position()})
			audio.stop()
	var error := get_tree().change_scene_to_packed(destination)
	if error == OK:
		await get_tree().scene_changed
		if spawn_position != Vector2.INF:
			var player: Player = get_tree().current_scene.get_node("Player")
			player.global_position = spawn_position
	else:
		for audio in playing_audio:
			audio.player.play(audio.position)
	$AnimationPlayer.play_backwards("dissolve")
	await $AnimationPlayer.animation_finished
	is_changing = false
	transition_finished.emit(error == OK)
	return error == OK
