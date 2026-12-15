
extends Node

signal player_connected(peer_id: int)
signal connection_succeeded
signal connection_failed
signal server_disconnected
signal room_joined

const PORT := 7000
const MAX_CLIENTS := 4
const LOCAL_IP := "127.0.0.1"
const CODE_CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const CODE_LENGTH := 5

var peer: ENetMultiplayerPeer
var room_code := ""
var pending_room_code := ""


func _ready() -> void:
	randomize()

	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func _generate_room_code() -> String:
	var code := ""

	for i in range(CODE_LENGTH):
		code += CODE_CHARS[randi() % CODE_CHARS.length()]

	return code


func host_game() -> Error:
	peer = ENetMultiplayerPeer.new()
	var error := peer.create_server(PORT, MAX_CLIENTS)

	if error != OK:
		push_error("Failed to create server: %s" % error)
		return error

	room_code = _generate_room_code()
	multiplayer.multiplayer_peer = peer

	print("Hosting room: ", room_code)
	return OK


func join_game(code: String) -> Error:
	if code.length() != CODE_LENGTH:
		push_warning("Room code must contain 5 characters.")
		return ERR_INVALID_PARAMETER

	pending_room_code = code.to_upper()

	peer = ENetMultiplayerPeer.new()
	var error := peer.create_client(LOCAL_IP, PORT)

	if error != OK:
		push_error("Failed to connect: %s" % error)
		return error

	multiplayer.multiplayer_peer = peer
	print("Connecting to room: ", pending_room_code)
	return OK


func _on_peer_connected(peer_id: int) -> void:
	print("Player connected: ", peer_id)
	player_connected.emit(peer_id)


func _on_connected_to_server() -> void:
	print("Connected to host")
	_verify_room_code.rpc_id(1, pending_room_code)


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
	room_joined.emit()
	_accept_client.rpc_id(sender_id)


@rpc("authority", "reliable")
func _accept_client() -> void:
	connection_succeeded.emit()


@rpc("authority", "reliable")
func _reject_client() -> void:
	print("Wrong room code")
	disconnect_from_game()
	connection_failed.emit()


func _on_connection_failed() -> void:
	print("Connection failed")
	connection_failed.emit()


func _on_server_disconnected() -> void:
	print("Server disconnected")
	server_disconnected.emit()


func disconnect_from_game() -> void:
	multiplayer.multiplayer_peer = null
	peer = null
	pending_room_code = ""
	room_code = ""
	print("Disconnected from multiplayer")
