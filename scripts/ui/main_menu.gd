extends Node2D
## Main menu: every button opens another screen.

const MenuUtil = preload("res://scripts/ui/menu_util.gd")

const BUTTONS := "TextureRect/VBoxContainer/"


func _ready() -> void:
	MenuUtil.hook(get_node(BUTTONS + "Single Player"), _go.bind(GameState.SINGLE_PLAYER_COLOR))
	MenuUtil.hook(get_node(BUTTONS + "Multiplayer"), _go.bind(GameState.MULTIPLAYER))
	MenuUtil.hook(get_node(BUTTONS + "How to Play"), _go.bind(GameState.HOW_TO_PLAY))
	MenuUtil.hook(get_node(BUTTONS + "Settings"), _go.bind(GameState.SETTINGS))
	MenuUtil.hook(get_node(BUTTONS + "Exit Game"), _go.bind(GameState.QUIT_CONFIRM))


func _go(screen: String) -> void:
	GameState.go_to(screen)
