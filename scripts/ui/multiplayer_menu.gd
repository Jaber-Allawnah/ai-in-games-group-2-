extends Node2D
## The multiplayer screen (after choosing the colour): host a room or join one with its code.
## Hosting first opens the level screen; after picking a level the host comes back here
## with the room code and waits for the other player.
## (In the scene: "Single Player" = Host, "Multiplayer" = Join, "Settings" = Copy code,
##  "Exit Game" = Back.)
## Label3 shows what is happening (status), Label4 shows the room code.

const MenuUtil = preload("res://scripts/ui/menu_util.gd")
const BUTTONS := "VBoxContainer/"

@onready var room_code_input: LineEdit = $LineEdit
@onready var room_code_label: Label = $Label4
@onready var status_label: Label = $Label3
@onready var _subtitle: String = $Label2.text  # the normal text, before "hosting level ..."


func _ready() -> void:
	MenuUtil.hook(get_node(BUTTONS + "Single Player"), _on_host_pressed)
	MenuUtil.hook(get_node(BUTTONS + "Multiplayer"), _on_join_pressed)
	MenuUtil.hook(get_node(BUTTONS + "Settings"), _on_copy_code_pressed)
	MenuUtil.hook(get_node(BUTTONS + "Exit Game"), _on_back_pressed)
	# Enter in the code box = Join.
	room_code_input.text_submitted.connect(func(_text): _on_join_pressed())

	NetworkManager.connection_failed.connect(_on_connection_failed)
	NetworkManager.join_rejected.connect(_on_join_rejected)

	room_code_label.text = "-----"
	room_code_input.max_length = NetworkManager.CODE_LENGTH
	GameState.mp_setup = true
	# A message from the last game (e.g. "Player left"), shown once.
	status_label.text = GameState.mp_message if GameState.mp_message else "Room code"
	GameState.mp_message = ""

	# Back from the level screen with a room open: show its code and wait.
	if NetworkManager.is_online() and multiplayer.is_server():
		room_code_label.text = NetworkManager.room_code
		status_label.text = "Waiting..."
		$Label2.text = "hosting level %d - share the code" % GameState.level_number(GameState.selected_level)


## Hosting: pick the level first (the level screen opens the room and comes back here).
## The game starts by itself when the other player joins (GameState._on_room_joined).
func _on_host_pressed() -> void:
	GameState.go_to(GameState.SINGLE_PLAYER_LEVEL)


func _on_join_pressed() -> void:
	var code := room_code_input.text.strip_edges().to_upper()

	if code.length() != NetworkManager.CODE_LENGTH:
		status_label.text = "Enter 5 letters"
		return

	# Joining closes a room we were hosting, so its code no longer works: stop showing it.
	room_code_label.text = "-----"
	$Label2.text = _subtitle
	status_label.text = "Connecting..."
	# If the code is right, the host sends its level and the game starts (GameState._mp_start_game).
	if GameState.join_multiplayer_game(code) != OK:
		status_label.text = "Can't connect"


## No host answered (wrong PC, or nobody is hosting).
func _on_connection_failed() -> void:
	status_label.text = "No room found"


## A host answered, but the code was not its room code.
func _on_join_rejected() -> void:
	status_label.text = "Wrong code"


func _on_copy_code_pressed() -> void:
	if NetworkManager.room_code.is_empty():
		status_label.text = "Host first"
		return

	DisplayServer.clipboard_set(NetworkManager.room_code)
	status_label.text = "Code copied!"


## Back to the colour screen. Leaving also closes a room we host (GameState.go_to).
func _on_back_pressed() -> void:
	GameState.go_to(GameState.SINGLE_PLAYER_COLOR)


## Esc goes back, like on the other screens.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()
