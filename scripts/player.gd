
extends CharacterBody2D

@export var speed := 300.0
@export var jump_velocity := -600.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var gravity_flipped := false
var is_dead := false

const SKINS := {
	"white": {"frames": preload("res://resources/player_skins/white_frames.tres"), "offset": Vector2(0, 0), "scale": 0.8},
	"red": {"frames": preload("res://resources/player_skins/red_frames.tres"), "offset": Vector2(17, 1.5), "scale": 0.78},
	"blue": {"frames": preload("res://resources/player_skins/blue_frames.tres"), "offset": Vector2(8, 1), "scale": 0.735},
	"yellow": {"frames": preload("res://resources/player_skins/yellow_frames.tres"), "offset": Vector2(8, 1), "scale": 0.735},
}


func _ready() -> void:
	_apply_skin(GameState.player_color)

	var synchronizer: MultiplayerSynchronizer = $MultiplayerSynchronizer
	synchronizer.root_path = NodePath("..")

	var config := SceneReplicationConfig.new()

	var position_path := NodePath(":position")
	config.add_property(position_path)
	config.property_set_replication_mode(position_path, SceneReplicationConfig.REPLICATION_MODE_ALWAYS)
	config.property_set_spawn(position_path, true)

	var gravity_path := NodePath(":gravity_flipped")
	config.add_property(gravity_path)
	config.property_set_replication_mode(gravity_path, SceneReplicationConfig.REPLICATION_MODE_ALWAYS)
	config.property_set_spawn(gravity_path, true)

	var flip_path := NodePath("AnimatedSprite2D:flip_v")
	config.add_property(flip_path)
	config.property_set_replication_mode(flip_path, SceneReplicationConfig.REPLICATION_MODE_ALWAYS)
	config.property_set_spawn(flip_path, true)

	synchronizer.replication_config = config

	# كل نافذة تتبع اللاعب الذي يتحكم به صاحبها.
	$Camera2D.enabled = not multiplayer.has_multiplayer_peer() or is_multiplayer_authority()


func _apply_skin(color: String) -> void:
	var skin: Dictionary = SKINS.get(color, SKINS["white"])
	sprite.sprite_frames = skin["frames"]
	sprite.offset = skin["offset"]
	sprite.scale = Vector2.ONE * skin["scale"]
	sprite.animation = "idle"


func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
		return

	if Input.is_action_just_pressed("p1_flip") and is_on_floor():
		_flip_gravity()

	var gravity_dir := -1.0 if gravity_flipped else 1.0

	if not is_on_floor():
		velocity += get_gravity() * gravity_dir * delta

	if Input.is_action_just_pressed("p1_jump") and is_on_floor():
		velocity.y = jump_velocity * gravity_dir

	var direction := Input.get_axis("p1_left", "p1_right")

	if direction:
		velocity.x = direction * speed
	else:
		velocity.x = move_toward(velocity.x, 0, speed)

	_update_animation(direction)
	move_and_slide()


func _flip_gravity() -> void:
	gravity_flipped = not gravity_flipped
	up_direction = Vector2.DOWN if gravity_flipped else Vector2.UP
	sprite.flip_v = gravity_flipped


func _update_animation(direction: float) -> void:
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
	GameState.lose_life()
