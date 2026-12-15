
extends Node2D

const MenuUtil = preload("res://scripts/ui/menu_util.gd")
const BUTTONS := "VBoxContainer/"

@onready var room_code_input: LineEdit = $LineEdit
@onready var room_code_label: Label = $Label4
@onready var room_title_label: Label = $Label3


func _ready() -> void:
	MenuUtil.hook(get_node(BUTTONS + "Single Player"), _on_host_pressed)
	MenuUtil.hook(get_node(BUTTONS + "Multiplayer"), _on_join_pressed)
	MenuUtil.hook(get_node(BUTTONS + "Settings"), _on_copy_code_pressed)
	MenuUtil.hook(get_node(BUTTONS + "Exit Game"), _on_back_pressed)

	room_title_label.text = "Room Code"
	room_code_label.text = "-----"
	room_code_input.placeholder_text = "Enter Room Code"


func _on_host_pressed() -> void:
	GameState.start_multiplayer_host()

	if NetworkManager.room_code != "":
		room_code_label.text = NetworkManager.room_code


func _on_join_pressed() -> void:
	var code := room_code_input.text.strip_edges().to_upper()

	if code.length() != 5:
		room_code_label.text = "Enter 5 characters"
		return

	GameState.join_multiplayer_game(code)


func _on_copy_code_pressed() -> void:
	if NetworkManager.room_code.is_empty():
		room_code_label.text = "No Room Code"
		return

	DisplayServer.clipboard_set(NetworkManager.room_code)
	room_code_label.text = "Code Copied!"


func _on_back_pressed() -> void:
	GameState.go_to(GameState.MAIN_MENU)
