extends CharacterBody2D


@export var speed := 300.0
@export var jump_velocity := -600.0
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

# true = gravity pulls the player up to the ceiling.
var gravity_flipped := false

# true after die() runs, so touching two kill zones at once only restarts once.
var is_dead := false

# Where this astronaut starts. Multiplayer sends it back here after a death (respawn()).
var spawn_position := Vector2.ZERO

# How each colour is drawn. Only the look changes: movement, collision and death are the same.
# The sprite sheets have different frame sizes, so offset and scale line every
# astronaut up with the same collision box (white is the reference).
const SKINS := {
	"white": {"frames": preload("res://resources/player_skins/white_frames.tres"), "offset": Vector2(0, 0), "scale": 0.8},
	"red": {"frames": preload("res://resources/player_skins/red_frames.tres"), "offset": Vector2(17, 1.5), "scale": 0.78},
	"blue": {"frames": preload("res://resources/player_skins/blue_frames.tres"), "offset": Vector2(8, 1), "scale": 0.735},
	"yellow": {"frames": preload("res://resources/player_skins/yellow_frames.tres"), "offset": Vector2(8, 1), "scale": 0.735},
}

# ---- multiplayer
# In multiplayer each game moves only its own astronaut (its "authority").
# The MultiplayerSynchronizer sends the properties below to the other game,
# which just shows them. In single player this game is the authority of the only astronaut.

# The colour this astronaut's owner picked. Sent to the other game, so each
# player is shown in their own colour there too.
var skin_color := "white":
	set(value):
		if value == skin_color:
			return
		skin_color = value
		if is_node_ready():
			_apply_skin(value)

# The animation to show ("walk_right", "walk_left", "idle" or "air"). Sent to the other game,
# so the other astronaut walks there too instead of sliding.
var anim := "idle":
	set(value):
		if value == anim:
			return
		anim = value
		if is_node_ready() and not is_multiplayer_authority():
			_play_anim(value)


func _ready() -> void:
	spawn_position = position
	# Use the colour chosen in the main menu (in multiplayer: only for our own astronaut;
	# the other one gets its colour from the network).
	if is_multiplayer_authority():
		skin_color = GameState.player_color
	_apply_skin(skin_color)
	_setup_sync()

	# Each game's camera follows its own astronaut.
	$Camera2D.enabled = is_multiplayer_authority()


## Tells the MultiplayerSynchronizer which properties to send to the other game.
## (Does nothing in single player: there is nobody to send to.)
func _setup_sync() -> void:
	var synchronizer: MultiplayerSynchronizer = $MultiplayerSynchronizer
	synchronizer.root_path = NodePath("..")

	var config := SceneReplicationConfig.new()
	# ALWAYS = sent all the time. (ON_CHANGE would send only when a value changes, but a value
	# sent while the other game is still loading the level is lost, e.g. the colour.)
	for path in [":position", ":gravity_flipped", "AnimatedSprite2D:flip_v", ":skin_color", ":anim"]:
		_sync_property(config, path, SceneReplicationConfig.REPLICATION_MODE_ALWAYS)
	synchronizer.replication_config = config
	# Send to nobody until the other game has loaded the level (start_sync).
	synchronizer.public_visibility = false


## Multiplayer: both games have loaded the level, start sending to the other one
## (called by GameState).
func start_sync(peer_id: int) -> void:
	if is_multiplayer_authority():
		$MultiplayerSynchronizer.set_visibility_for(peer_id, true)


## Multiplayer: the round is over, stop sending.
func stop_sync(peer_id: int) -> void:
	if is_multiplayer_authority():
		$MultiplayerSynchronizer.set_visibility_for(peer_id, false)


func _sync_property(config: SceneReplicationConfig, path: String, mode: int) -> void:
	var property := NodePath(path)
	config.add_property(property)
	config.property_set_replication_mode(property, mode)
	config.property_set_spawn(property, true)


func _apply_skin(color: String) -> void:
	var skin: Dictionary = SKINS.get(color, SKINS["white"])
	sprite.sprite_frames = skin["frames"]
	sprite.offset = skin["offset"]
	sprite.scale = Vector2.ONE * skin["scale"]
	sprite.animation = "idle"


func _physics_process(delta: float) -> void:
	# The other player's astronaut: its game moves it, we only show it.
	if not is_multiplayer_authority():
		# Nothing is sent during the countdown: stand still instead of walking on the spot.
		if GameState.level_finishing:
			_play_anim("idle")
		return

	# "Level complete!" countdown, or just died (waiting to restart): stand still.
	if GameState.level_finishing or is_dead:
		velocity = Vector2.ZERO
		_update_animation(0)
		return

	# While the pause menu or the Astro chat is open, the keys are for the menu
	# (e.g. typing a question), not for moving. Gravity still works.
	var controls := not GameState.menu_open

	# Flip gravity. Only allowed while standing, so the player can't float forever.
	if controls and Input.is_action_just_pressed("p1_flip") and is_on_floor():
		_flip_gravity()

	# 1 = normal (down), -1 = flipped (up).
	var gravity_dir := -1.0 if gravity_flipped else 1.0

	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * gravity_dir * delta

	# Handle jump (away from whatever we're standing on).
	if controls and Input.is_action_just_pressed("p1_jump") and is_on_floor():
		velocity.y = jump_velocity * gravity_dir

	# Get the input direction (-1, 0 or 1) and handle the movement/deceleration.
	var direction := Input.get_axis("p1_left", "p1_right") if controls else 0.0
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
		anim = "air"
	elif direction > 0:
		anim = "walk_right"
	elif direction < 0:
		anim = "walk_left"
	else:
		anim = "idle"
	_play_anim(anim)


func _play_anim(anim_name: String) -> void:
	match anim_name:
		"air":
			sprite.pause()
		"walk_right", "walk_left":
			sprite.play(anim_name)
		_:
			sprite.stop()
			sprite.animation = "idle"


## Multiplayer: after a death, back to the start (single player reloads the level instead).
func respawn() -> void:
	position = spawn_position
	velocity = Vector2.ZERO
	if gravity_flipped:
		_flip_gravity()
	is_dead = false


func die() -> void:
	# In multiplayer the other player's astronaut also touches our kill zones;
	# only its own game reports its death.
	if is_dead or not is_multiplayer_authority():
		return
	is_dead = true
	# GameState removes a heart and restarts the level (or shows game over at 0 hearts).
	# In multiplayer it tells the host, which restarts the level for both players.
	GameState.player_died()
