class_name Thing
extends Node2D

@onready var player_detect_area: Area2D = $PlayerDetectArea
@onready var animation: AnimationPlayer = $AnimationPlayer
@onready var sound: AudioStreamPlayer = $AudioStreamPlayer

signal on_mouse_over
signal on_mouse_clicked
signal on_animation_finished
signal on_interaction_requested(thing: Thing)

@export var use_approach_point := false
@export var approach_offset := Vector2.ZERO

var description = "Description"
var mouse_clicked = false
var mouse_entered = false
var player_entered = false

func _ready():
	player_detect_area.mouse_entered.connect(_on_area2d_mouse_entered)
	player_detect_area.mouse_exited.connect(_on_area2d_mouse_exited)
	player_detect_area.area_entered.connect(_on_area2d_body_entered)
	player_detect_area.area_exited.connect(_on_area2d_body_exited)
	animation.animation_finished.connect(_on_animation_player_animation_finished)
	
func _process(_delta):
	pass

func _unhandled_input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
		mouse_clicked = _pointer_hits_area(event)
		if mouse_clicked and use_approach_point:
			on_interaction_requested.emit(self)
			get_viewport().set_input_as_handled()
		else:
			_check_animation()

func get_interaction_position() -> Vector2:
	return to_global(approach_offset)

func _pointer_hits_area(event: InputEventMouseButton) -> bool:
	if not player_detect_area.input_pickable or not player_detect_area.is_visible_in_tree():
		return false
	var shape := CircleShape2D.new()
	# Touch needs a small forgiving margin around the low-resolution artwork.
	shape.radius = 6.0 if event.device == TouchMouse.VIRTUAL_MOUSE_DEVICE else 0.01
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform.origin = get_canvas_transform().affine_inverse() * event.position
	query.collision_mask = player_detect_area.collision_layer
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for hit in get_world_2d().direct_space_state.intersect_shape(query):
		if hit.collider == player_detect_area:
			return true
	return false

func _on_area2d_mouse_entered():
	mouse_entered = true
	self.emit_signal("on_mouse_over", description)

func _on_area2d_mouse_exited():
	mouse_entered = false
	self.emit_signal("on_mouse_over")

func _on_area2d_body_entered(area2d: Area2D):
	if area2d.name == "player_area":
		player_entered = true
		_check_animation()

func _on_area2d_body_exited(area2d: Area2D):
	if area2d.name == "player_area":
		player_entered = false

func _check_animation():
	if mouse_clicked and player_entered and not use_approach_point:
		complete_interaction()

func complete_interaction() -> void:
	if mouse_clicked:
		mouse_clicked = false
		self.emit_signal("on_mouse_clicked", self)

func _on_animation_player_animation_finished(anim_name: String):
	self.emit_signal("on_animation_finished", self, anim_name)

func get_animation() -> String:
	return animation.current_animation
