extends Node2D
@onready var player: Player = %Player
@onready var label: Label = $CanvasLayer/Label

@onready var door: Thing = $Things/SpaceShipPortalDoor
@onready var button: Thing = $Things/RedWallButton
@onready var left_button: Thing = $Things/LeftWallButton
@onready var sphere_table: SphereTable = $Things/SphereTable
@onready var background_player = $AudioStreamPlayer
@onready var glasses_material: ShaderMaterial = $GlassesView/Tint.material
@onready var reveal_material: ShaderMaterial = $RoomArtwork.material
@onready var glasses_toggle: Button = $GlassesControls/GlassesToggle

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
var glasses_owned := false
var glasses_worn := false
var _glasses_tween: Tween
var _glasses_icon_hovered := false

func _ready():
	door.get_node("Sprite2D").material = reveal_material
	left_button.get_node("Sprite2D").material = reveal_material
	glasses_toggle.pressed.connect(_on_glasses_toggle_pressed)
	glasses_toggle.mouse_entered.connect(_on_glasses_icon_mouse_entered)
	glasses_toggle.mouse_exited.connect(_on_glasses_icon_mouse_exited)
	var things = $Things.get_children()
	for thing in things:
		if thing is Thing:
			thing.on_mouse_over.connect(_on_mouse_over)
			thing.on_mouse_clicked.connect(_on_mouse_clicked)
			thing.on_animation_finished.connect(_on_animation_finished)
	_load_scene()
	background_player.play()

func _process(_delta):
	pass

func _unhandled_input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		player.set_destination(get_canvas_transform().affine_inverse() * event.position)

func _on_mouse_over(description = ""):
	if glasses_toggle.disabled:
		description = "Putting glasses on" if glasses_toggle.button_pressed else "Taking glasses off"
	elif _glasses_icon_hovered:
		description = "Take glasses off" if glasses_worn else "Put glasses on"
	label.text = description
	label.visible = not description.is_empty()

func _on_glasses_icon_mouse_entered() -> void:
	_glasses_icon_hovered = true
	_on_mouse_over()

func _on_glasses_icon_mouse_exited() -> void:
	_glasses_icon_hovered = false
	_on_mouse_over()

func _load_scene():
	if _glasses_tween:
		_glasses_tween.kill()
	glasses_owned = false
	glasses_worn = false
	_glasses_icon_hovered = false
	glasses_toggle.hide()
	glasses_toggle.disabled = false
	glasses_toggle.set_pressed_no_signal(false)
	stage = Stage.INITIAL
	button.toff()
	left_button.toff()
	left_button.hide()
	door.thidden()
	sphere_table.thidden()
	$RoomArtwork.hide()
	$UnrevealedRoom.show()
	$GlassesView.hide()
	_set_glasses_progress(0.0)
	_on_mouse_over()

func _on_mouse_clicked(thing):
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

func _on_glasses_toggle_pressed() -> void:
	if not glasses_owned or glasses_toggle.disabled:
		return
	_animate_glasses(not glasses_worn)

func _animate_glasses(wearing: bool) -> void:
	$GlassesView.show()
	glasses_toggle.disabled = true
	glasses_toggle.set_pressed_no_signal(wearing)
	left_button.mouse_clicked = false
	_on_mouse_over()
	_glasses_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var start: float = glasses_material.get_shader_parameter("wear_progress")
	_glasses_tween.tween_method(_set_glasses_progress, start, 1.0 if wearing else 0.0, 0.9)
	_glasses_tween.tween_callback(_finish_glasses_change.bind(wearing))
	_update_world_visibility()

func _set_glasses_progress(progress: float) -> void:
	glasses_material.set_shader_parameter("wear_progress", progress)
	reveal_material.set_shader_parameter("wear_progress", progress)
	reveal_material.set_shader_parameter("corner_radius", glasses_material.get_shader_parameter("corner_radius"))
	_update_world_visibility()

func _finish_glasses_change(wearing: bool) -> void:
	if not glasses_owned:
		return
	glasses_worn = wearing
	if stage == Stage.PUTTING_ON_GLASSES:
		stage = Stage.REVEALED
	$GlassesView.visible = wearing
	glasses_toggle.disabled = false
	_update_world_visibility()
	_on_mouse_over()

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

func _on_animation_finished(thing, anim_name):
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
			_update_world_visibility()
	if thing.is_visible_in_tree() and thing.mouse_entered:
		_on_mouse_over(thing.description)
