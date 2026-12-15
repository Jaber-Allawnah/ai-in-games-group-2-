extends Node
## Multiplayer connection (autoload "NetworkManager").
## One game hosts a room and shows a 5-letter room code; the other game joins with that code.
## Godot's ENet networking does the sending; this script only opens and closes the connection
## and checks the room code.
##
## Note: the joining game connects to this computer (LOCAL_IP), so for now both games
## must run on the same PC. To play on two PCs, LOCAL_IP must become the host's IP address.

signal player_connected(peer_id: int)
signal connection_succeeded  # (joining game) the host accepted our room code
signal connection_failed     # (joining game) no host answered
signal join_rejected         # (joining game) a host answered, but the room code was wrong
signal server_disconnected   # (joining game) the host closed the game
signal room_joined(peer_id: int)  # (host) a player joined with the right code

const PORT := 7000
# Only one other player: a third game can't join a game that is already running.
const MAX_CLIENTS := 1
const LOCAL_IP := "127.0.0.1"
# No 0/O or 1/I, so the code is easy to read out loud.
const CODE_CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const CODE_LENGTH := 5
# How long a join waits for a host before giving up (ENet's default is about 30 s).
const JOIN_TIMEOUT_MS := 5000

var peer: ENetMultiplayerPeer
var room_code := ""          # (host) the code of the room we host
var pending_room_code := ""  # (joining game) the code we typed, sent once connected
var _closing := false        # disconnect_soon() was called: counts as offline already


func _ready() -> void:
	randomize()

	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


## true while hosting or joined. false in single player
## (then Godot uses an "offline" peer; null is checked too, just in case).
func is_online() -> bool:
	var current := multiplayer.multiplayer_peer
	return current != null and not current is OfflineMultiplayerPeer and not _closing


func _generate_room_code() -> String:
	var code := ""

	for i in range(CODE_LENGTH):
		code += CODE_CHARS[randi() % CODE_CHARS.length()]

	return code


## Opens a room. Returns OK, or an error if the port is already used.
func host_game() -> Error:
	# Pressing Host twice keeps the same room.
	if is_online() and multiplayer.is_server():
		return OK
	disconnect_from_game()

	peer = ENetMultiplayerPeer.new()
	var error := peer.create_server(PORT, MAX_CLIENTS)

	if error != OK:
		push_error("Failed to create server: %s" % error)
		return error

	room_code = _generate_room_code()
	multiplayer.multiplayer_peer = peer

	print("Hosting room: ", room_code)
	return OK


## Connects to the host. The room code is checked by the host after connecting.
func join_game(code: String) -> Error:
	if code.length() != CODE_LENGTH:
		push_warning("Room code must contain 5 characters.")
		return ERR_INVALID_PARAMETER
	disconnect_from_game()

	pending_room_code = code.to_upper()

	peer = ENetMultiplayerPeer.new()
	var error := peer.create_client(LOCAL_IP, PORT)

	if error != OK:
		push_error("Failed to connect: %s" % error)
		return error

	# Give up after JOIN_TIMEOUT_MS instead of ENet's 30 seconds.
	peer.get_peer(1).set_timeout(0, JOIN_TIMEOUT_MS, JOIN_TIMEOUT_MS)
	multiplayer.multiplayer_peer = peer
	print("Connecting to room: ", pending_room_code)
	return OK


func _on_peer_connected(peer_id: int) -> void:
	print("Player connected: ", peer_id)
	player_connected.emit(peer_id)


## (joining game) Connected: now ask the host to check our room code.
func _on_connected_to_server() -> void:
	print("Connected to host")
	_verify_room_code.rpc_id(1, pending_room_code)


## (host) Runs on the host when a joining game sends its code.
@rpc("any_peer", "reliable")
func _verify_room_code(code: String) -> void:
	if not multiplayer.is_server():
		return

	var sender_id := multiplayer.get_remote_sender_id()

	if code != room_code:
		print("Wrong room code from player: ", sender_id)
		_reject_client.rpc_id(sender_id)
		return

	print("Room code accepted for player: ", sender_id)
	room_joined.emit(sender_id)
	_accept_client.rpc_id(sender_id)


@rpc("authority", "reliable")
func _accept_client() -> void:
	connection_succeeded.emit()


@rpc("authority", "reliable")
func _reject_client() -> void:
	print("Wrong room code")
	# Deferred: closing the connection while it is still handling this message causes errors.
	disconnect_from_game.call_deferred()
	join_rejected.emit()


func _on_connection_failed() -> void:
	print("Connection failed")
	# Clear the failed connection, otherwise single player thinks it is still online
	# and the astronaut cannot move. (Deferred, as in _reject_client.)
	disconnect_from_game.call_deferred()
	connection_failed.emit()


func _on_server_disconnected() -> void:
	print("Server disconnected")
	disconnect_from_game.call_deferred()
	server_disconnected.emit()


## Like disconnect_from_game(), but keeps the connection open for half a second, so the
## last message (e.g. "level 3 is done, show the win screen") still reaches the other game.
## The game counts as offline straight away (is_online() is false).
func disconnect_soon() -> void:
	if not is_online():
		return
	_closing = true
	var old_peer := peer
	await get_tree().create_timer(0.5, true).timeout
	# Only if no new room was opened or joined in the meantime.
	if peer == old_peer:
		disconnect_from_game()


## Closes the room or leaves it. Safe to call when not connected.
func disconnect_from_game() -> void:
	_closing = false
	if peer:
		peer.close()
	# Back to offline (single player). Not null: with no peer at all Godot can't tell
	# whose astronaut is whose, and the player can't move.
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	peer = null
	pending_room_code = ""
	room_code = ""
