extends Node2D
## Put on the root node of every level. Does nothing in single player.
## In multiplayer it adds the second player's astronaut:
## - The astronaut already in the level ("Player") belongs to the host (network id 1).
## - Each joining player gets a copy of player.tscn, named after their network id,
##   so the node has the same name (and path) in both games.

const PLAYER_SCENE = preload("res://scenes/Characters/player.tscn")
const MULTIPLAYER_HUD = preload("res://scenes/UI/hud_multiplayer.tscn")

## Where the second astronaut starts, measured from the host's astronaut.
const SPAWN_OFFSET := Vector2(100, 0)


func _ready() -> void:
	# Single player is not touched.
	if not NetworkManager.is_online():
		return

	# Swap the single-player HUD for the multiplayer one (both players' hearts and aliens).
	var hud := get_node_or_null("Hud")
	if hud:
		remove_child(hud)
		hud.free()
	add_child(MULTIPLAYER_HUD.instantiate())

	# The astronaut that is already in the level is the host's.
	var host_player = get_node("Player")
	host_player.name = "1"
	host_player.set_multiplayer_authority(1)

	# Both games add the second astronaut themselves, so no message about it can get lost.
	var joined_id: int = GameState.partner_id() if multiplayer.is_server() else multiplayer.get_unique_id()
	if joined_id != 0:  # 0 = the other player just left
		_add_joined_player(joined_id, host_player.position + SPAWN_OFFSET)

	# Positions are sent once both games have loaded the level.
	GameState.mp_level_loaded()


## Adds the astronaut of the joining player.
func _add_joined_player(peer_id: int, start: Vector2) -> void:
	var player = PLAYER_SCENE.instantiate()
	player.name = str(peer_id)
	player.position = start
	player.set_multiplayer_authority(peer_id)  # also sets it on its children (the synchronizer)
	add_child(player)
