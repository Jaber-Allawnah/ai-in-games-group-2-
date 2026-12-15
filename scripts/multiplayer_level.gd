
extends Node2D

const PLAYER_SCENE = preload("res://scenes/Characters/player.tscn")

const SPAWN_POSITIONS := {
	1: Vector2(350, 300),
	2: Vector2(450, 300),
}


func _ready() -> void:
	# لا يتدخل السكربت في Single Player.
	if multiplayer.multiplayer_peer == null:
		return

	# اللاعب الموجود أصلًا في المرحلة هو لاعب الـ Host.
	var host_player = get_node("Player")
	host_player.name = "1"
	host_player.set_multiplayer_authority(1)

	var host_sync = host_player.get_node("MultiplayerSynchronizer")
	host_sync.set_multiplayer_authority(1)

	# العميل يطلب إنشاء شخصيته من السيرفر.
	if not multiplayer.is_server():
		request_player_spawn.rpc_id(1)


@rpc("any_peer", "reliable")
func request_player_spawn() -> void:
	if not multiplayer.is_server():
		return

	var peer_id := multiplayer.get_remote_sender_id()

	if peer_id == 1:
		return

	spawn_player.rpc(peer_id)


@rpc("authority", "call_local", "reliable")
func spawn_player(peer_id: int) -> void:
	var player_name := str(peer_id)

	if has_node(player_name):
		return

	var player = PLAYER_SCENE.instantiate()
	player.name = player_name
	player.set_multiplayer_authority(peer_id)

	var synchronizer = player.get_node("MultiplayerSynchronizer")
	synchronizer.set_multiplayer_authority(peer_id)

	player.position = SPAWN_POSITIONS.get(peer_id, Vector2(500, 300))

	add_child(player)
