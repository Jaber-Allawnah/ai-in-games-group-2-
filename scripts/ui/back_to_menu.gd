extends Node2D
## For simple screens with only a Back button (How to Play, Multiplayer).
## Pick the Back button in the Inspector. Esc also goes back.

const MenuUtil = preload("res://scripts/ui/menu_util.gd")

@export var back_button: BaseButton


func _ready() -> void:
	MenuUtil.hook(back_button, GameState.go_to.bind(GameState.MAIN_MENU))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		GameState.go_to(GameState.MAIN_MENU)
