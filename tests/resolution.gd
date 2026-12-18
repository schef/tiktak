extends SceneTree

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	change_scene_to_file("res://source/levels/title_screen.tscn")
	await scene_changed
	await create_timer(0.1).timeout
	_check(root.get_visible_rect().size == Vector2(320, 200), "Game viewport must be 320x200")
	_check(root.content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS, "Game must render its logical layout at window resolution")
	var original_window_size := root.size
	root.size = Vector2i(1280, 720)
	await process_frame
	_check(root.get_screen_transform().get_scale().is_equal_approx(Vector2(3, 3)), "Widescreen must use equal integer scaling")
	_check(root.get_visible_rect().size == Vector2(320, 200), "Letterboxing must preserve the complete game viewport")
	root.size = original_window_size
	var background = current_scene.get_node("TextureRect")
	_check(background.get_global_rect() == Rect2(0, 10, 320, 180), "Title artwork must be centered at exact 2x scale")
	var menu = current_scene.get_node("CanvasLayer/VBoxContainer")
	_check(is_equal_approx(menu.get_global_rect().get_center().x, 160), "Menu must remain centered")
	for button in menu.get_children():
		_check(root.get_visible_rect().encloses(button.get_global_rect()), "Menu buttons must fit inside the viewport")
	for audio in current_scene.find_children("*", "AudioStreamPlayer"):
		audio.stop()
	current_scene.get_node("AnimationPlayer").stop()

	change_scene_to_file("res://source/levels/level_first.tscn")
	await scene_changed
	await physics_frame
	await physics_frame
	var room = current_scene.get_node("RoomArtwork")
	var door = current_scene.get_node("Things/SpaceShipPortalDoor")
	var status_bar: Label = current_scene.label
	_check(status_bar.get_parent().layer > current_scene.get_node("GlassesView").layer, "Status bar must render above the lens tint")
	_check(status_bar.theme == load("res://source/levels/text_layer.tres"), "Object and glasses actions must share the existing text theme")
	_check(not status_bar.get_global_rect().intersects(current_scene.glasses_toggle.get_global_rect()), "Status bar must leave room for the glasses icon")
	_check(is_equal_approx(status_bar.get_global_rect().get_center().x, 160), "Status text must be centered on the screen, not beside the icon")
	var status_background: StyleBoxFlat = status_bar.get_theme_stylebox("normal")
	_check(status_background.bg_color.a > 0.0 and status_background.bg_color.a < 1.0, "Status bar must have its own translucent background")
	_check(current_scene.get_node("UnrevealedRoom").get_rect() == Rect2(0, 0, 320, 200), "Unrevealed room must also use native resolution")
	_check(room.get_rect() == Rect2(0, 0, 320, 200), "Background must show a full native-resolution frame")
	_check(room.global_scale == Vector2.ONE, "Background must not downsample the artwork")
	_check(door.global_scale == Vector2.ONE, "Opening animation must use native pixels too")
	_check(current_scene.get_canvas_transform().is_equal_approx(Transform2D.IDENTITY), "Camera must show the full room without an offset or zoom")
	_check(current_scene.get_node("NavigationRegion2D").global_scale == Vector2.ONE, "Navigation must match native room coordinates")
	_check(current_scene.get_node("Things/RedWallButton").global_position == Vector2(272, 98), "Button hotspot must match the artwork")
	_check(current_scene.get_node("Things/LeftWallButton").global_position == Vector2(48, 98), "Revealed left button must be symmetric to the right button")
	var sphere = current_scene.get_node("Things/SphereTable")
	for sprite_name in ["Sprite2D", "TableSprite"]:
		var sprite: Sprite2D = sphere.get_node(sprite_name)
		var base_corner := sprite.get_rect().position + Vector2(0, 38)
		_check(sprite.to_global(base_corner) == Vector2(51, 152), "Sphere and table bases must align with the room's floor opening")
	_check(current_scene.get_node("Player").global_scale == Vector2.ONE, "Prepared Jekic sprites must render without additional scaling")
	current_scene.get_node("AudioStreamPlayer").stop()
	await process_frame
	print("Resolution checks: ", failures, " failures")
	quit(1 if failures else 0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
