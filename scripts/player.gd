extends CharacterBody2D


@export var speed := 300.0
@export var jump_velocity := -600.0
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

# true = gravity pulls the player up to the ceiling.
var gravity_flipped := false

# true after die() runs, so touching two kill zones at once only restarts once.
var is_dead := false

# How each colour is drawn. Only the look changes: movement, collision and death are the same.
# The sprite sheets have different frame sizes, so offset and scale line every
# astronaut up with the same collision box (white is the reference).
const SKINS := {
	"white": {"frames": preload("res://resources/player_skins/white_frames.tres"), "offset": Vector2(0, 0), "scale": 0.8},
	"red": {"frames": preload("res://resources/player_skins/red_frames.tres"), "offset": Vector2(17, 1.5), "scale": 0.78},
	"blue": {"frames": preload("res://resources/player_skins/blue_frames.tres"), "offset": Vector2(8, 1), "scale": 0.735},
	"yellow": {"frames": preload("res://resources/player_skins/yellow_frames.tres"), "offset": Vector2(8, 1), "scale": 0.735},
}


func _ready() -> void:
	# Use the colour chosen in the main menu.
	_apply_skin(GameState.player_color)


func _apply_skin(color: String) -> void:
	var skin: Dictionary = SKINS.get(color, SKINS["white"])
	sprite.sprite_frames = skin["frames"]
	sprite.offset = skin["offset"]
	sprite.scale = Vector2.ONE * skin["scale"]
	sprite.animation = "idle"


func _physics_process(delta: float) -> void:
	# Flip gravity. Only allowed while standing, so the player can't float forever.
	if Input.is_action_just_pressed("p1_flip") and is_on_floor():
		_flip_gravity()

	# 1 = normal (down), -1 = flipped (up).
	var gravity_dir := -1.0 if gravity_flipped else 1.0

	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * gravity_dir * delta

	# Handle jump (away from whatever we're standing on).
	if Input.is_action_just_pressed("p1_jump") and is_on_floor():
		velocity.y = jump_velocity * gravity_dir

	# Get the input direction (-1, 0 or 1) and handle the movement/deceleration.
	var direction := Input.get_axis("p1_left", "p1_right")
	if direction:
		velocity.x = direction * speed
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
	_update_animation(direction)
	move_and_slide()


func _flip_gravity() -> void:
	gravity_flipped = not gravity_flipped
	# Tells move_and_slide() which side is the "floor", so is_on_floor() works on the ceiling.
	up_direction = Vector2.DOWN if gravity_flipped else Vector2.UP
	# Turn the astronaut upside down.
	sprite.flip_v = gravity_flipped


func _update_animation(direction: float) -> void:
	# In the air: freeze the current frame (we have no jump animation).
	if not is_on_floor():
		sprite.pause()
		return

	if direction > 0:
		sprite.play("walk_right")
	elif direction < 0:
		sprite.play("walk_left")
	else:
		sprite.stop()
		sprite.animation = "idle"


func die() -> void:
	if is_dead:
		return
	is_dead = true
	# GameState removes a heart and restarts the level (or goes to the menu at 0 hearts).
	GameState.lose_life()
