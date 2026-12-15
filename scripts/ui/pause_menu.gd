extends Node2D
## The pause menu. The HUD opens it on top of the level (see hud.gd).
## While it is open the game is frozen (get_tree().paused = true);
## this menu keeps working because its layer uses PROCESS_MODE_ALWAYS.
## (In the scene: "Single Player" = resume, "Exit Game" = quit to the main menu.)

const MenuUtil = preload("res://scripts/ui/menu_util.gd")


func _ready() -> void:
	MenuUtil.hook($"VBoxContainer/Single Player", resume)
	MenuUtil.hook($"VBoxContainer/Exit Game", GameState.go_to.bind(GameState.MAIN_MENU))


## Unfreezes the game and removes the pause menu (and its layer).
func resume() -> void:
	get_tree().paused = false
	GameState.menu_open = false
	get_parent().queue_free()


## Esc closes the pause menu.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		resume()
