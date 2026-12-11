extends Node
## Global game state (autoload "GameState").
## Keeps choices that must survive scene changes, like the colour picked in the main menu.

## Colours the player can pick. The colour picker should offer exactly these.
const PLAYER_COLORS: Array[String] = ["white", "blue", "red", "yellow"]

## The astronaut colour used in every level.
## Set it from the main menu, before loading a level:
##     GameState.player_color = "blue"
var player_color: String = "white":
	set(value):
		if value in PLAYER_COLORS:
			player_color = value
		else:
			push_warning("GameState: unknown player colour '%s'. Use one of %s." % [value, PLAYER_COLORS])


# ---------------------------------------------------------------- screens and levels

const MAIN_MENU := "res://scenes/UI/main_menu_part1.tscn"
const SINGLE_PLAYER_COLOR := "res://scenes/UI/single_player_p1.tscn"
const SINGLE_PLAYER_LEVEL := "res://scenes/UI/single_player_p2.tscn"
const MULTIPLAYER := "res://scenes/UI/multiplayer.tscn"
const HOW_TO_PLAY := "res://scenes/UI/how_to_play.tscn"
const SETTINGS := "res://scenes/UI/settings.tscn"
const QUIT_CONFIRM := "res://scenes/UI/are_you_sure_quit.tscn"
const GAME_OVER := "res://scenes/UI/game_over.tscn"
const VICTORY := "res://scenes/UI/victory.tscn"

const LEVELS: Array[String] = [
	"res://scenes/Levels/level1.tscn",
	"res://scenes/Levels/level2.tscn",
	"res://scenes/Levels/level3.tscn",
]

## The level chosen on the level screen (Level 1 until the player picks another).
var selected_level: String = LEVELS[0]

## Progress: how many levels can be played. A new player has only level 1.
## Finishing a level unlocks the next one, and this is saved to a file,
## so finished levels stay open and can be played again.
var unlocked_levels := 1


func is_level_unlocked(path: String) -> bool:
	return level_number(path) <= unlocked_levels


## Opens another screen. Also unfreezes the game, in case we leave from the pause menu.
func go_to(path: String) -> void:
	get_tree().paused = false
	# Deferred: changing scene in the middle of a physics step or a button signal causes errors.
	get_tree().change_scene_to_file.call_deferred(path)


## "res://scenes/Levels/level2.tscn" -> 2   (0 if the path is not a level)
func level_number(path: String) -> int:
	return LEVELS.find(path) + 1


# ---------------------------------------------------------------- hearts and game over

## Hearts the player gets at the start of every level.
const MAX_LIVES := 3

## Hearts left in the current level. Stored here, not in the HUD,
## because the level (and its HUD) is reloaded every time the player dies.
var lives := MAX_LIVES

## Remembered for the game-over and win screens: which level, after how many seconds,
## and how many alien heads were collected (out of how many).
var last_level: String = LEVELS[0]
var last_time := 0
var last_aliens := 0
var last_total_aliens := 0


## Load a level with full hearts. Use this whenever a new level starts
## (level end, the Start button, "try again").
func start_level(path: String) -> void:
	lives = MAX_LIVES
	go_to(path)


## Called when the player dies: removes one heart, then restarts the level,
## or opens the game-over screen when no hearts are left.
func lose_life() -> void:
	lives -= 1
	if lives > 0:
		get_tree().reload_current_scene.call_deferred()
		return

	# No hearts left: remember the level and the time for the game-over screen.
	last_level = get_tree().current_scene.scene_file_path
	var hud := get_tree().get_first_node_in_group("hud")
	last_time = hud.seconds if hud else 0
	lives = MAX_LIVES
	go_to(GAME_OVER)


## Called by the level end: remembers the results, then opens the next level,
## or the win screen after the last level.
func finish_level(next: String) -> void:
	var scene := get_tree().current_scene
	last_level = scene.scene_file_path
	var hud := get_tree().get_first_node_in_group("hud")
	last_time = hud.seconds if hud else 0
	last_aliens = hud.aliens if hud else 0
	# Total = collected + heads still visible in the level.
	last_total_aliens = last_aliens
	var heads := scene.get_node_or_null("AlienHeads")
	if heads:
		for head in heads.get_children():
			if head.get_node("AnimatedSprite2D").visible:
				last_total_aliens += 1

	# Unlock the next level (only if this was the newest level reached) and save it.
	var finished := level_number(last_level)
	if finished >= unlocked_levels and finished < LEVELS.size():
		unlocked_levels = finished + 1
		save_settings()

	if next in LEVELS:
		start_level(next)
	else:
		go_to(next)


# ---------------------------------------------------------------- volume (settings screen)

## Audio buses (like volume channels). The music plays on MUSIC_BUS,
## sound effects (alien pickup...) on SFX_BUS. Both are created when the game starts.
const MUSIC_BUS := "Music"
const SFX_BUS := "SFX"
const SETTINGS_FILE := "user://settings.cfg"

## 0.0 = silent, 1.0 = full volume.
var music_volume := 1.0
var sfx_volume := 1.0


func _ready() -> void:
	_create_bus(MUSIC_BUS)
	_create_bus(SFX_BUS)
	_load_settings()
	set_volume(MUSIC_BUS, music_volume)
	set_volume(SFX_BUS, sfx_volume)


## Sets a bus volume from a slider value (0.0 to 1.0).
func set_volume(bus: String, value: float) -> void:
	if bus == MUSIC_BUS:
		music_volume = value
	else:
		sfx_volume = value
	var index := AudioServer.get_bus_index(bus)
	# Sliders are linear (0..1), but volume in Godot is in decibels, so convert.
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, 0.0001)))
	AudioServer.set_bus_mute(index, value <= 0.0)


## Saves the volumes and the level progress to a file, so they are the same
## next time the game starts.
func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "music", music_volume)
	config.set_value("audio", "sfx", sfx_volume)
	config.set_value("progress", "unlocked_levels", unlocked_levels)
	config.save(SETTINGS_FILE)


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_FILE) == OK:
		music_volume = config.get_value("audio", "music", 1.0)
		sfx_volume = config.get_value("audio", "sfx", 1.0)
		unlocked_levels = clampi(config.get_value("progress", "unlocked_levels", 1), 1, LEVELS.size())


func _create_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	var index := AudioServer.bus_count
	AudioServer.add_bus(index)
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, "Master")
