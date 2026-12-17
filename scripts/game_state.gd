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

## true while choosing the colour and level for a multiplayer game (Main menu → Multiplayer),
## false for single player. The colour and level screens are shared and check this.
var mp_setup := false

## Progress: how many levels can be played. A new player has only level 1.
## Finishing a level unlocks the next one, and this is saved to a file,
## so finished levels stay open and can be played again.
var unlocked_levels := 1


## In multiplayer every level is open (the host can pick any level).
func is_level_unlocked(path: String) -> bool:
	return mp_setup or level_number(path) <= unlocked_levels


## Opens another screen. Also unfreezes the game, in case we leave from the pause menu.
func go_to(path: String) -> void:
	get_tree().paused = false
	menu_open = false
	level_finishing = false
	# Leaving a multiplayer game (main menu, win screen...): close the connection,
	# so single player is offline again.
	if NetworkManager.is_online() and path not in LEVELS and path != MULTIPLAYER:
		if path == VICTORY:
			NetworkManager.disconnect_soon()  # "soon": our last message must still reach the other game
		else:
			NetworkManager.disconnect_from_game.call_deferred()
	# Deferred: changing scene in the middle of a physics step or a button signal causes errors.
	get_tree().change_scene_to_file.call_deferred(path)


## "res://scenes/Levels/level2.tscn" -> 2   (0 if the path is not a level)
func level_number(path: String) -> int:
	return LEVELS.find(path) + 1


# ---------------------------------------------------------------- hearts and game over

## true while the pause menu or the Astro chat is open: the astronaut ignores the keyboard
## (in multiplayer the game keeps running, so typing to Astro would move it).
var menu_open := false

## true during the "Level complete!" countdown: the astronauts stand still,
## and deaths and other level ends are ignored.
var level_finishing := false

## Seconds counted down in the "Level complete!" popup.
const LEVEL_END_COUNTDOWN := 3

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
	mp_lives = {}
	was_multiplayer = NetworkManager.is_online()
	go_to(path)


## Called when the player dies: removes one heart, then restarts the level,
## or opens the game-over screen when no hearts are left.
func lose_life() -> void:
	if level_finishing:
		return
	lives -= 1
	if lives > 0:
		get_tree().reload_current_scene.call_deferred()
		return

	_show_game_over()


## No hearts left: remember the level and the time for the game-over screen, then open it.
func _show_game_over() -> void:
	last_level = get_tree().current_scene.scene_file_path
	var hud := get_tree().get_first_node_in_group("hud")
	last_time = hud.seconds if hud else 0
	lives = MAX_LIVES
	go_to(GAME_OVER)


## Shows the "Level complete!" popup with a countdown, then calls finish_level().
## After the last level there is no popup: the win screen opens straight away.
## `reporter_id` = network id of the player who reached the goal (0 in single player).
func _celebrate(next: String, reporter_id: int, color: String, by_hearts := false) -> void:
	if level_finishing:
		return
	level_finishing = true
	var scene := get_tree().current_scene

	# Astro automatic voice feedback.
	if next == VICTORY:
		if reporter_id == 0:
			AIVoiceFeedback.on_game_won()
		elif mp_rounds_won > mp_partner_rounds:
			AIVoiceFeedback.on_game_won()
	elif next in LEVELS:
		if reporter_id == 0 or reporter_id == multiplayer.get_unique_id():
			AIVoiceFeedback.on_level_completed()

	if next not in LEVELS:
		finish_level(next)
		return

	var who := "Well done, astronaut!"
	if reporter_id != 0:
		var i_won := reporter_id == multiplayer.get_unique_id()
		if by_hearts and i_won:
			who = "Opponent out of hearts - round won!"
		elif by_hearts:
			who = "Out of hearts! %s wins the round." % color.capitalize()
		elif i_won:
			who = "You won this round!"
		else:
			who = "The %s astronaut won this round!" % color

	var hud := get_tree().get_first_node_in_group("hud")
	if hud:
		var popup: Control = hud.show_level_complete(who)
		await popup.count_down(LEVEL_END_COUNTDOWN)

	# Left the level during the countdown (e.g. the other player quit): do nothing.
	if get_tree().current_scene != scene:
		return
	finish_level(next)


## Remembers the results, then opens the next level, or the win screen after the last level.
func finish_level(next: String) -> void:
	var scene := get_tree().current_scene
	last_level = scene.scene_file_path
	var hud := get_tree().get_first_node_in_group("hud")
	last_time = hud.seconds if hud else 0
	last_aliens = hud.aliens if hud else 0
	# Total = collected (by us and, in multiplayer, the other player) + heads still visible.
	last_total_aliens = last_aliens + (hud.other_aliens if hud else 0)
	var heads := scene.get_node_or_null("AlienHeads")
	if heads:
		for head in heads.get_children():
			if head.get_node("AnimatedSprite2D").visible:
				last_total_aliens += 1

	# Multiplayer: add this round to the race results.
	if was_multiplayer:
		mp_aliens += last_aliens
		mp_total_aliens += last_total_aliens

	# Unlock the next level (only if this was the newest level reached) and save it.
	# Multiplayer games don't count: there every level is open anyway.
	var finished := level_number(last_level)
	if not was_multiplayer and finished >= unlocked_levels and finished < LEVELS.size():
		unlocked_levels = finished + 1
		save_settings()

	if next in LEVELS:
		start_level(next)
	else:
		go_to(next)


# ---------------------------------------------------------------- multiplayer
## How a multiplayer game works:
## - The host presses Host and gets a room code; the other player joins with it (NetworkManager).
## - Both games then load the host's level. multiplayer_level.gd adds the second astronaut and the
##   multiplayer HUD; each game controls only its own astronaut (player.gd), positions are sent.
## - It is a race: each level is a round, won by the first player at the level end.
## - Each player has their own hearts. Dying costs a heart and sends you back to the start;
##   losing all hearts gives the round to the other player.
## - The host decides what happens when someone dies or reaches the level end, and tells
##   both games, so both always show the same thing.

## true if the last level started was a multiplayer game (used by the game-over and win screens).
var was_multiplayer := false

## Multiplayer hearts: network id -> hearts left in this level. A missing id = full hearts.
var mp_lives := {}

## Counts the levels loaded in this multiplayer game, the same on both games.
## A death or level end is sent with this number; if the level has already changed
## by the time it arrives (e.g. both players died at once), it is ignored.
var _mp_load_id := 0

## The last level (its _mp_load_id) that this game / the other game has finished loading (-1 = none).
## Positions are only sent once both are the same, see mp_level_loaded().
var _mp_my_loaded := -1
var _mp_partner_loaded := -1

## true once the game is ending on purpose (win screen, game over),
## so the other game closing the connection is not treated as "the other player left".
var _mp_ending := false

## Shown on the multiplayer screen when we get sent back there (e.g. "Player left").
var mp_message := ""

## The race results (multiplayer is a race: each level is a round, won by the player
## who reaches the goal first). Shown on the win screen, different for each player.
var mp_rounds_won := 0       # rounds we won
var mp_partner_rounds := 0   # rounds the other player won
var mp_partner_color := ""   # the other player's colour (for "the blue astronaut won")
var mp_aliens := 0           # heads we collected in all rounds
var mp_total_aliens := 0     # heads there were in all rounds


## Opens a room for selected_level. The host then waits on the room screen
## until the other player joins (see _on_room_joined).
func start_multiplayer_host() -> void:
	var error: int = NetworkManager.host_game()

	if error != OK:
		push_warning("Could not start multiplayer host.")
		mp_message = "Can't host"


## Returns OK if the connection was started (not yet connected), or an error.
func join_multiplayer_game(room_code: String) -> Error:
	var error: Error = NetworkManager.join_game(room_code)

	if error != OK:
		push_warning("Could not connect to multiplayer host.")
	return error


## (host) The other player joined: both games start the level the host picked.
func _on_room_joined(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	_mp_start_game.rpc_id(peer_id, selected_level)  # the other player
	_mp_start_game(selected_level)                  # and us


## Sent by the host to the joining player (and run on the host too): start the game.
@rpc("authority", "reliable")
func _mp_start_game(level: String) -> void:
	_mp_load_id = 0
	_mp_my_loaded = -1
	_mp_partner_loaded = -1
	_mp_ending = false
	mp_message = ""
	mp_rounds_won = 0
	mp_partner_rounds = 0
	mp_partner_color = ""
	mp_aliens = 0
	mp_total_aliens = 0
	start_level(level)


## Called by multiplayer_level.gd when this game has loaded the level.
## The two games never load a level at exactly the same time. Godot sends each astronaut's
## "address" in the level only once, so if the other game is not there yet, that message is
## lost and the astronaut stays frozen on its screen for the whole level.
## So each game says when it is ready, and the sending starts when both are.
func mp_level_loaded() -> void:
	_mp_my_loaded = _mp_load_id
	_mp_partner_level_loaded.rpc(_mp_load_id)
	_mp_start_sync_if_ready()


## The other game has loaded level number `load_id` (maybe before us: then we remember it).
@rpc("any_peer", "reliable")
func _mp_partner_level_loaded(load_id: int) -> void:
	_mp_partner_loaded = load_id
	_mp_start_sync_if_ready()


func _mp_start_sync_if_ready() -> void:
	if _mp_my_loaded != -1 and _mp_my_loaded == _mp_partner_loaded:
		get_tree().call_group("player", "start_sync", partner_id())


## Called by player.gd when this game's own astronaut dies.
func player_died() -> void:
	if level_finishing:
		return
	if not NetworkManager.is_online():
		lose_life()
	elif multiplayer.is_server():
		_mp_died(_mp_load_id)
	else:
		_mp_died.rpc_id(1, _mp_load_id)  # 1 = the host


## Called by level_end.gd when this game's own astronaut reaches the level end.
func player_reached_end(next: String) -> void:
	if level_finishing:
		return
	if not NetworkManager.is_online():
		_celebrate(next, 0, player_color)
	elif multiplayer.is_server():
		_mp_finish(_mp_load_id, next, player_color)
	else:
		_mp_finish.rpc_id(1, _mp_load_id, next, player_color)


## Hearts left of a player in multiplayer (by network id; 1 = host).
func lives_of(peer_id: int) -> int:
	return mp_lives.get(peer_id, MAX_LIVES)


## The other player's network id (0 if nobody is connected).
func partner_id() -> int:
	var peers := multiplayer.get_peers()
	return peers[0] if peers.size() > 0 else 0


## (host) Someone died: they lose a heart and go back to the start.
## With no hearts left, the other player wins the round.
@rpc("any_peer", "reliable")
func _mp_died(load_id: int) -> void:
	if not multiplayer.is_server() or load_id != _mp_load_id:
		return
	var dead := multiplayer.get_remote_sender_id()
	if dead == 0:
		dead = 1  # the host called this itself
	var left := lives_of(dead) - 1
	if left > 0:
		_mp_lost_heart.rpc(dead, left)
		return

	# Out of hearts: show 0 hearts, and the round goes to the other player.
	_mp_lost_heart.rpc(dead, 0)
	var winner := partner_id() if dead == 1 else 1
	var scene := get_tree().current_scene
	var winner_node := scene.get_node_or_null(str(winner))
	var winner_color: String = winner_node.skin_color if winner_node else ""
	var next := ""
	for area in scene.find_children("*", "Area2D", true, false):
		if area.get_script() and area.get_script().resource_path.ends_with("level_end.gd"):
			next = area.next_level
	_mp_next_level.rpc(next, winner, winner_color, true)


## (host) Someone reached the level end: both games show "Level complete!" and the countdown,
## then go to the next level (or the win screen).
@rpc("any_peer", "reliable")
func _mp_finish(load_id: int, next: String, color: String) -> void:
	if not multiplayer.is_server() or load_id != _mp_load_id:
		return
	# The sender's id (0 when the host calls this itself, so use 1 = host).
	var reporter := multiplayer.get_remote_sender_id()
	_mp_next_level.rpc(next, reporter if reporter != 0 else 1, color, false)


# The two functions below are sent by the host and run on both games ("call_local").

## `peer_id` lost a heart: update both HUDs; that player's own game puts its astronaut
## back at the start. Traps come back too, so the level can still be crossed.
@rpc("authority", "call_local", "reliable")
func _mp_lost_heart(peer_id: int, lives_left: int) -> void:
	mp_lives[peer_id] = lives_left
	if peer_id == multiplayer.get_unique_id():
		lives = lives_left
		for player in get_tree().get_nodes_in_group("player"):
			if player.is_multiplayer_authority():
				player.respawn()
	get_tree().call_group("traps", "reset")
	get_tree().call_group("hud", "refresh_hearts")


## A round is over. `winner_id` won it (reached the end, or `by_hearts` = the other player
## ran out of hearts). Both games show the popup and the countdown, then the next level.
@rpc("authority", "call_local", "reliable")
func _mp_next_level(next: String, reporter_id: int, color: String, by_hearts: bool) -> void:
	_mp_load_id += 1
	# The round is over: stop sending positions, the other game may leave this level before us.
	get_tree().call_group("player", "stop_sync", partner_id())
	if next not in LEVELS:
		_mp_ending = true  # the win screen ends the multiplayer game
	# Score the round.
	if reporter_id == multiplayer.get_unique_id():
		mp_rounds_won += 1
	else:
		mp_partner_rounds += 1
		mp_partner_color = color
	_celebrate(next, reporter_id, color, by_hearts)


## The other player closed their game or went to the menu: go back to the multiplayer screen.
func _on_partner_left(_peer_id := 0) -> void:
	if _mp_ending:
		return
	if get_tree().current_scene and get_tree().current_scene.scene_file_path in LEVELS:
		mp_message = "Player left"
		NetworkManager.disconnect_from_game.call_deferred()
		go_to(MULTIPLAYER)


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
	NetworkManager.room_joined.connect(_on_room_joined)
	NetworkManager.server_disconnected.connect(_on_partner_left)  # we joined, the host left
	multiplayer.peer_disconnected.connect(_on_partner_left)       # we host, the other player left

	_create_bus(MUSIC_BUS)
	_create_bus(SFX_BUS)
	_load_settings()
	set_volume(MUSIC_BUS, music_volume)
	set_volume(SFX_BUS, sfx_volume)

	# Check every second whether another game window changed the volume.
	var file_check := Timer.new()
	file_check.wait_time = 1.0
	file_check.autostart = true
	file_check.process_mode = Node.PROCESS_MODE_ALWAYS  # also while paused
	file_check.timeout.connect(_check_settings_file)
	add_child(file_check)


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
	# Another game window may have unlocked more levels since we started: keep the highest,
	# otherwise changing the volume here would lock them again.
	if config.load(SETTINGS_FILE) == OK:
		var saved: int = config.get_value("progress", "unlocked_levels", 1)
		unlocked_levels = clampi(maxi(unlocked_levels, saved), 1, LEVELS.size())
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


## Runs every second. If another game window (e.g. the second window when testing
## multiplayer) saved different volumes, this window uses them too.
## (The volumes themselves are compared, not the file's "last changed" time: that time
## only counts whole seconds, so several saves in one second looked like no change.)
func _check_settings_file() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_FILE) != OK:
		return
	var music: float = config.get_value("audio", "music", music_volume)
	var sfx: float = config.get_value("audio", "sfx", sfx_volume)
	if music != music_volume:
		set_volume(MUSIC_BUS, music)
	if sfx != sfx_volume:
		set_volume(SFX_BUS, sfx)


func _create_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	var index := AudioServer.bus_count
	AudioServer.add_bus(index)
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, "Master")
