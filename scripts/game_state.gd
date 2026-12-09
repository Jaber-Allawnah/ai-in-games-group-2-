extends Node
## Global game state (autoload "GameState").
## Keeps choices that must survive scene changes, like the colour picked in the main menu.

## Colours the player can pick. The colour picker should offer exactly these.
const PLAYER_COLORS: Array[String] = ["white", "blue", "red", "yellow"]

## The astronaut colour used in every level.
## Set it from the main menu, before loading a level:
##     GameState.player_color = "blue"
var player_color: String = "red":
	set(value):
		if value in PLAYER_COLORS:
			player_color = value
		else:
			push_warning("GameState: unknown player colour '%s'. Use one of %s." % [value, PLAYER_COLORS])


## Hearts the player gets at the start of every level.
const MAX_LIVES := 3

## Where to go when the player has no hearts left (for now; a restart screen comes later).
const MAIN_MENU := "res://scenes/UI/main_menu_part1.tscn"

## Hearts left in the current level. Stored here, not in the HUD,
## because the level (and its HUD) is reloaded every time the player dies.
var lives := MAX_LIVES


## Load a level with full hearts. Use this whenever a new level starts
## (level end, and later the main menu's Start button).
func start_level(path: String) -> void:
	lives = MAX_LIVES
	# Deferred: changing scene during a physics callback causes errors.
	get_tree().change_scene_to_file.call_deferred(path)


## Called when the player dies: removes one heart, then restarts the level,
## or goes to the main menu when no hearts are left.
func lose_life() -> void:
	lives -= 1
	if lives > 0:
		get_tree().reload_current_scene.call_deferred()
	else:
		lives = MAX_LIVES
		get_tree().change_scene_to_file.call_deferred(MAIN_MENU)
