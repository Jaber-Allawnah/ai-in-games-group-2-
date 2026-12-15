extends Node2D
## Main menu: every button opens another screen.

const MenuUtil = preload("res://scripts/ui/menu_util.gd")

const BUTTONS := "TextureRect/VBoxContainer/"


func _ready() -> void:
	# Both start on the colour screen; GameState.mp_setup tells the next screens which mode it is.
	MenuUtil.hook(get_node(BUTTONS + "Single Player"), _choose_color.bind(false))
	MenuUtil.hook(get_node(BUTTONS + "Multiplayer"), _choose_color.bind(true))
	MenuUtil.hook(get_node(BUTTONS + "How to Play"), _go.bind(GameState.HOW_TO_PLAY))
	MenuUtil.hook(get_node(BUTTONS + "Settings"), _go.bind(GameState.SETTINGS))
	MenuUtil.hook(get_node(BUTTONS + "Exit Game"), _go.bind(GameState.QUIT_CONFIRM))


func _go(screen: String) -> void:
	GameState.go_to(screen)


func _choose_color(multiplayer_game: bool) -> void:
	GameState.mp_setup = multiplayer_game
	GameState.go_to(GameState.SINGLE_PLAYER_COLOR)
