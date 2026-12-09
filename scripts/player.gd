
extends CharacterBody2D

@export var speed: float = 300.0


func _ready():
	var config = SceneReplicationConfig.new()
	var position_path = NodePath(":position")

	config.add_property(position_path)

	config.property_set_replication_mode(
		position_path,
		SceneReplicationConfig.REPLICATION_MODE_ALWAYS
	)

	config.property_set_spawn(position_path, true)

	$MultiplayerSynchronizer.replication_config = config


func _physics_process(_delta):
	if not is_multiplayer_authority():
		return

	var direction = Input.get_vector(
		"ui_left",
		"ui_right",
		"ui_up",
		"ui_down"
	)

	velocity = direction * speed
	move_and_slide()
