extends Area2D
## A collectible alien head. When the player touches it, the HUD counter goes up by 1
## and the head disappears.

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var pickup_sound: AudioStreamPlayer = $PickupSound


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	# Blink at slightly different speeds so the heads don't all blink at the same time.
	sprite.speed_scale = randf_range(0.8, 1.2)
	# Play on the sound-effects bus, so the Settings sound slider controls it.
	pickup_sound.bus = GameState.SFX_BUS


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	# Every node in the "hud" group gets add_alien() called (the HUD of this level).
	get_tree().call_group("hud", "add_alien")

	# Hide the head and stop it from being collected again,
	# but keep the node alive until the sound has finished playing.
	sprite.hide()
	set_deferred("monitoring", false)
	pickup_sound.play()
	await pickup_sound.finished
	queue_free()
