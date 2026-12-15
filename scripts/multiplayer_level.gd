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

## Where the host's astronaut started (it may have moved by the time a spawn arrives).
var _start_position := Vector2.ZERO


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
	_start_position = host_player.position
	host_player.name = "1"
	host_player.set_multiplayer_authority(1)

	var host_sync = host_player.get_node("MultiplayerSynchronizer")
	host_sync.set_multiplayer_authority(1)

	# The two games load the level at slightly different times, and a message for a level
	# that is not loaded yet is lost. So both sides ask; whichever is loaded second succeeds.
	if multiplayer.is_server():
		# Host: add the astronauts of the players that are already connected.
		for peer_id in multiplayer.get_peers():
			spawn_player.rpc(peer_id)
	else:
		# Joining player: ask the host to add our astronaut.
		request_player_spawn.rpc_id(1)


## (host) A joining player asks for its astronaut.
@rpc("any_peer", "reliable")
func request_player_spawn() -> void:
	if not multiplayer.is_server():
		return

	var peer_id := multiplayer.get_remote_sender_id()

	if peer_id == 1:
		return

	spawn_player.rpc(peer_id)


## Sent by the host, runs on both games ("call_local"): adds the astronaut of `peer_id`.
@rpc("authority", "call_local", "reliable")
func spawn_player(peer_id: int) -> void:
	var player_name := str(peer_id)

	# Already added (both sides asked).
	if has_node(player_name):
		return

	var player = PLAYER_SCENE.instantiate()
	player.name = player_name
	player.set_multiplayer_authority(peer_id)

	var synchronizer = player.get_node("MultiplayerSynchronizer")
	synchronizer.set_multiplayer_authority(peer_id)

	player.position = _start_position + SPAWN_OFFSET

	add_child(player)
