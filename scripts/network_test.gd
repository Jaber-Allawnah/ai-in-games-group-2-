
extends Control

const PORT = 7000
const MAX_CLIENTS = 4
const PLAYER_SCENE = preload("res://scenes/Player.tscn")

var peer = ENetMultiplayerPeer.new()

@onready var ip_input: LineEdit = $VBoxContainer/IPInput
@onready var host_button: Button = $VBoxContainer/HostButton
@onready var join_button: Button = $VBoxContainer/JoinButton
@onready var status_label: Label = $VBoxContainer/StatusLabel


func _ready():
	host_button.pressed.connect(_on_host_pressed)
	join_button.pressed.connect(_on_join_pressed)

	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func _on_host_pressed():
	peer = ENetMultiplayerPeer.new()
	var error = peer.create_server(PORT, MAX_CLIENTS)

	if error != OK:
		status_label.text = "Failed to create server"
		return

	multiplayer.multiplayer_peer = peer
	status_label.text = "Hosting on port %d" % PORT

	spawn_player(1)


func _on_join_pressed():
	var ip = ip_input.text.strip_edges()

	if ip.is_empty():
		status_label.text = "Enter Host IP"
		return

	peer = ENetMultiplayerPeer.new()
	var error = peer.create_client(ip, PORT)

	if error != OK:
		status_label.text = "Failed to connect"
		return

	multiplayer.multiplayer_peer = peer
	status_label.text = "Connecting..."


func _on_peer_connected(id):
	spawn_player.rpc(1)
	spawn_player.rpc(id)
	status_label.text = "Player connected: %d" % id


func _on_peer_disconnected(id):
	status_label.text = "Player disconnected: %d" % id


func _on_connected():
	status_label.text = "Connected to server"


func _on_connection_failed():
	status_label.text = "Connection failed"


func _on_server_disconnected():
	status_label.text = "Server disconnected"


@rpc("authority", "call_local", "reliable")
func spawn_player(peer_id: int):
	if has_node(str(peer_id)):
		return

	var player = PLAYER_SCENE.instantiate()
	player.name = str(peer_id)

	player.set_multiplayer_authority(peer_id)
	player.get_node("MultiplayerSynchronizer").set_multiplayer_authority(peer_id)

	if peer_id == 1:
		player.position = Vector2(350, 300)
	else:
		player.position = Vector2(450, 300)

	add_child(player)
