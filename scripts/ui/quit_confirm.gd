extends Node2D
## "Are you sure you want to quit?"  Yes closes the game, Cancel goes back.
## (In the scene, the Yes button is the node "Single Player" and Cancel is "Exit Game".)

const MenuUtil = preload("res://scripts/ui/menu_util.gd")


func _ready() -> void:
	MenuUtil.hook($"VBoxContainer/Single Player", _on_yes)
	MenuUtil.hook($"VBoxContainer/Exit Game", GameState.go_to.bind(GameState.MAIN_MENU))


func _on_yes() -> void:
	get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		GameState.go_to(GameState.MAIN_MENU)
