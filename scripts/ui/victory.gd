extends Node2D
## Shown when the player finishes the last level.
## Shows how many alien heads they collected and the time, and offers:
## pick level, main menu.
## After a multiplayer race each player sees their own result instead:
## You win / You lose / Draw, their own alien heads, and the rounds they won.

const MenuUtil = preload("res://scripts/ui/menu_util.gd")


func _ready() -> void:
	if GameState.was_multiplayer:
		_show_race_result()
	else:
		$aliens.text = "%d/%d" % [GameState.last_aliens, GameState.last_total_aliens]
		var minutes := int(GameState.last_time / 60.0)
		$time.text = "%02d:%02d" % [minutes, GameState.last_time % 60]

	# After a multiplayer game: back to the multiplayer screen (host or join again).
	var pick_screen := GameState.MULTIPLAYER if GameState.was_multiplayer else GameState.SINGLE_PLAYER_LEVEL
	MenuUtil.hook($VBoxContainer/PickLevel, GameState.go_to.bind(pick_screen))
	MenuUtil.hook($VBoxContainer/MainMenu, GameState.go_to.bind(GameState.MAIN_MENU))


## Multiplayer: whoever won more rounds wins the race.
func _show_race_result() -> void:
	var won := GameState.mp_rounds_won
	var lost := GameState.mp_partner_rounds
	if won > lost:
		$Title.text = "You win!"  # green, as in the scene
		$Subtitle.text = "you won the race"
	elif won < lost:
		$Title.text = "You lose"
		$Title.add_theme_color_override("font_color", Color(0.95, 0.3, 0.3))
		$Subtitle.text = "the %s astronaut won" % GameState.mp_partner_color
	else:
		$Title.text = "Draw!"
		$Title.add_theme_color_override("font_color", Color(1, 0.8, 0.15))
		$Subtitle.text = "you both won %d round%s" % [won, "" if won == 1 else "s"]

	$aliens.text = "%d/%d" % [GameState.mp_aliens, GameState.mp_total_aliens]
	# The time is the same for both players (rounds end together), so show rounds won instead.
	$TimeTitle.text = "Rounds"
	$time.text = "%d/%d" % [won, won + lost]
