extends Node2D
## Shown when the player finishes the last level.
## Shows how many alien heads they collected and the time, and offers:
## pick level, main menu.

const MenuUtil = preload("res://scripts/ui/menu_util.gd")


func _ready() -> void:
	$aliens.text = "%d/%d" % [GameState.last_aliens, GameState.last_total_aliens]
	var minutes := int(GameState.last_time / 60.0)
	$time.text = "%02d:%02d" % [minutes, GameState.last_time % 60]

	MenuUtil.hook($VBoxContainer/PickLevel, GameState.go_to.bind(GameState.SINGLE_PLAYER_LEVEL))
	MenuUtil.hook($VBoxContainer/MainMenu, GameState.go_to.bind(GameState.MAIN_MENU))
