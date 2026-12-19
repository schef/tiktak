class_name Player
extends CharacterBody2D

@onready var agent: NavigationAgent2D = $NavigationAgent2D
@onready var animation: AnimationPlayer = $AnimationPlayer
@onready var sprite: Sprite2D = $Sprite2D
@onready var glasses: Sprite2D = $Glasses
@onready var _base_sprite_scale: Vector2 = sprite.scale

# Back and front edges of the first room's walkable floor, measured at the feet.
@export var perspective_y_range := Vector2(136, 178)

const ANIM := {
	IDLE = "idle",
	WALK = "walk",
	DOOR_REACTION = "door_reaction",
}


const SPEED: float = 55.0
const REFERENCE_SPRITE_SCALE: float = 70.0 / 114.0
const GLASSES_IDLE = preload("res://source/player/jekic_glasses_idle.png")
const GLASSES_WALK = preload("res://source/player/jekic_glasses_walk.png")
var _door_reaction := false
	
func set_destination(destination: Vector2, stop_distance := 2.0):
	if _door_reaction:
		return
	agent.target_desired_distance = stop_distance
	agent.set_target_position(destination)

func set_door_reaction(active: bool) -> void:
	if _door_reaction == active:
		return
	_door_reaction = active
	if active:
		agent.target_position = global_position
		agent.velocity = Vector2.ZERO
		velocity = Vector2.ZERO
	_update_animation()

func _ready():
	agent.avoidance_enabled = true
	agent.velocity_computed.connect(_on_agent_velocity_computed)
	agent.navigation_finished.connect(_on_agent_navigation_finished)
	animation.play(ANIM.IDLE)
	_update_perspective()

func _process(_delta):
	_update_perspective()

func _update_perspective() -> void:
	var floor_depth := maxf(perspective_y_range.y - perspective_y_range.x, 1.0)
	var depth := clampf((global_position.y - perspective_y_range.x) / floor_depth, 0.0, 1.0)
	# Scale only the artwork: its offset keeps the ground line at the feet.
	sprite.scale = _base_sprite_scale * lerpf(0.9, 1.1, depth)
	# Keep ground covered per walk cycle proportional to the character's leg length.
	agent.max_speed = SPEED * sprite.scale.y / REFERENCE_SPRITE_SCALE
	# Match every source frame, including blinking, reaction, and mirrored walking.
	glasses.texture = GLASSES_WALK if sprite.texture.resource_path.ends_with("jekic_walk.png") else GLASSES_IDLE
	glasses.hframes = sprite.hframes
	glasses.vframes = sprite.vframes
	glasses.frame = sprite.frame
	glasses.transform = sprite.transform
	glasses.offset = sprite.offset
	glasses.flip_h = sprite.flip_h
	glasses.visible = sprite.visible

func set_glasses_progress(progress: float) -> void:
	glasses.material.set_shader_parameter("wear_progress", progress)

func _physics_process(_delta):
	if _door_reaction or agent.is_navigation_finished():
		agent.velocity = Vector2.ZERO
		return
	var next_position := agent.get_next_path_position()
	agent.velocity = global_position.direction_to(next_position) * agent.max_speed

func _on_agent_velocity_computed(safe_velocity: Vector2) -> void:
	velocity = Vector2.ZERO if _door_reaction or agent.is_navigation_finished() else safe_velocity
	move_and_slide()
	_update_animation()

func _on_agent_navigation_finished():
	velocity = Vector2.ZERO
	agent.velocity = Vector2.ZERO
	_update_animation()

func _update_animation() -> void:
	# Supplied sprites face left; mirror them for rightward travel.
	if absf(velocity.x) > 0.1:
		sprite.flip_h = velocity.x > 0.0
	var next_animation: String = ANIM.IDLE
	if _door_reaction:
		next_animation = ANIM.DOOR_REACTION
	elif velocity.length_squared() > 0.01:
		next_animation = ANIM.WALK
	if animation.current_animation != next_animation:
		sprite.frame = 0
		animation.play(next_animation)
		animation.advance(0)
