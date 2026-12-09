extends Area2D
## Place at the end of a level. When the player enters, the next level loads.

## The level to load next. Pick it in the Inspector.
@export_file("*.tscn") var next_level: String


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	# Only the player can finish the level.
	if not body.is_in_group("player"):
		return

	if next_level.is_empty():
		push_warning("LevelEnd: next_level is not set in the Inspector.")
		return

	# Starts the next level with full hearts.
	GameState.start_level(next_level)
