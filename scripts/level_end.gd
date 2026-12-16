extends Area2D
## Place at the end of a level. When the player enters, the next level loads
## (for the last level, next_level is the win screen).

## The level to load next. Pick it in the Inspector.
@export_file("*.tscn") var next_level: String

var is_completed := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	# Only the player can finish the level.
	if not body.is_in_group("player"):
		return
	# In multiplayer only the game that moves this astronaut reports it (not the other game's copy).
	if not body.is_multiplayer_authority():
		return

	if GameState.level_finishing:
		return

	if is_completed:
		return

	if next_level.is_empty():
		push_warning("LevelEnd: next_level is not set in the Inspector.")
		return

	# Saves the results, then starts the next level with full hearts
	# (or shows the win screen after the last level). In multiplayer both players move on.
	is_completed = true
	GameState.player_reached_end(next_level)
