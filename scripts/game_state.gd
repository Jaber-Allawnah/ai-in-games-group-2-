
extends Node
## Global game state (autoload "GameState").

const PLAYER_COLORS: Array[String] = ["white", "blue", "red", "yellow"]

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

var selected_level: String = LEVELS[0]
var unlocked_levels := 1


# ---------------------------------------------------------------- multiplayer

func start_multiplayer_host() -> void:
	var error := NetworkManager.host_game()

	if error != OK:
		push_warning("Could not start multiplayer host.")
		return

	# يبقى المضيف في شاشة الغرفة حتى ينضم العميل.


func join_multiplayer_game(room_code: String) -> void:
	var error := NetworkManager.join_game(room_code)

	if error != OK:
		push_warning("Could not connect to multiplayer host.")


func _on_multiplayer_connected() -> void:
	start_level(LEVELS[0])


func _on_room_joined() -> void:
	if multiplayer.is_server():
		start_level(LEVELS[0])


# ---------------------------------------------------------------- progress

func is_level_unlocked(path: String) -> bool:
	return level_number(path) <= unlocked_levels


func go_to(path: String) -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred(path)


func level_number(path: String) -> int:
	return LEVELS.find(path) + 1


# ---------------------------------------------------------------- hearts and game over

const MAX_LIVES := 3

var lives := MAX_LIVES

var last_level: String = LEVELS[0]
var last_time := 0
var last_aliens := 0
var last_total_aliens := 0


func start_level(path: String) -> void:
	lives = MAX_LIVES
	go_to(path)


func lose_life() -> void:
	lives -= 1
	if lives > 0:
		get_tree().reload_current_scene.call_deferred()
		return

	last_level = get_tree().current_scene.scene_file_path
	var hud := get_tree().get_first_node_in_group("hud")
	last_time = hud.seconds if hud else 0
	lives = MAX_LIVES
	go_to(GAME_OVER)


func finish_level(next: String) -> void:
	var scene := get_tree().current_scene
	last_level = scene.scene_file_path
	var hud := get_tree().get_first_node_in_group("hud")
	last_time = hud.seconds if hud else 0
	last_aliens = hud.aliens if hud else 0

	last_total_aliens = last_aliens
	var heads := scene.get_node_or_null("AlienHeads")
	if heads:
		for head in heads.get_children():
			if head.get_node("AnimatedSprite2D").visible:
				last_total_aliens += 1

	var finished := level_number(last_level)
	if finished >= unlocked_levels and finished < LEVELS.size():
		unlocked_levels = finished + 1
		save_settings()

	if next in LEVELS:
		start_level(next)
	else:
		go_to(next)


# ---------------------------------------------------------------- volume (settings screen)

const MUSIC_BUS := "Music"
const SFX_BUS := "SFX"
const SETTINGS_FILE := "user://settings.cfg"

var music_volume := 1.0
var sfx_volume := 1.0


func _ready() -> void:
	NetworkManager.connection_succeeded.connect(_on_multiplayer_connected)
	NetworkManager.room_joined.connect(_on_room_joined)

	_create_bus(MUSIC_BUS)
	_create_bus(SFX_BUS)
	_load_settings()
	set_volume(MUSIC_BUS, music_volume)
	set_volume(SFX_BUS, sfx_volume)


func set_volume(bus: String, value: float) -> void:
	if bus == MUSIC_BUS:
		music_volume = value
	else:
		sfx_volume = value

	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, 0.0001)))
	AudioServer.set_bus_mute(index, value <= 0.0)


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
