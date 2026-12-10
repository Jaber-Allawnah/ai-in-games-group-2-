extends Area2D


func _ready() -> void:
	# Run _on_body_entered whenever something enters this area.
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	# Only things with a die() function react (the player).
	if body.has_method("die"):
		body.die()
