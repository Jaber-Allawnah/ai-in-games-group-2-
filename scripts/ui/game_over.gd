extends Node2D
## Shown when the player has no hearts left.
## Shows the level and the time, and offers: try again, pick level, main menu.
## (In the scene: "Single Player" = try again, "Multiplayer" = pick level,
##  "Exit Game" = main menu.)

const MenuUtil = preload("res://scripts/ui/menu_util.gd")


func _ready() -> void:
	$level.text = "%02d" % GameState.level_number(GameState.last_level)
	var minutes := int(GameState.last_time / 60.0)
	$time.text = "%02d:%02d" % [minutes, GameState.last_time % 60]

	MenuUtil.hook($"VBoxContainer/Single Player", _on_try_again)
	MenuUtil.hook($VBoxContainer/Multiplayer, GameState.go_to.bind(GameState.SINGLE_PLAYER_LEVEL))
	MenuUtil.hook($"VBoxContainer/Exit Game", GameState.go_to.bind(GameState.MAIN_MENU))


## Same level again, with full hearts.
func _on_try_again() -> void:
	GameState.start_level(GameState.last_level)
