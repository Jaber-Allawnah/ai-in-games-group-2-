extends Node
## Background music and menu sounds (autoload "Music").
## Autoloads are never removed when scenes change, so the music keeps playing
## smoothly through deaths, restarts and screen changes.
##
## Menus play MENU_TRACK, levels play GAME_TRACK. When we go from a menu to a level
## (or back), the old track fades out while the new one fades in (a crossfade).
## Moving between menus, or restarting a level, never restarts the music.
##
## The music is also turned down while the player speaks to Astro or Astro talks.

const GAME_TRACK: AudioStream = preload("res://assets/audio/space_quest_intro.mp3")
const MENU_TRACK: AudioStream = preload("res://assets/audio/gravity_turn_calm.mp3")
const HOVER_SOUND: AudioStream = preload("res://assets/audio/menu_hover.wav")

const BASE_DB := -10.0     # normal music volume (quieter than sound effects)
const FADE_TIME := 1.5     # seconds for one crossfade
const DUCK_TALK_DB := -10.0    # how much quieter while Astro talks
const DUCK_LISTEN_DB := -18.0  # even quieter while the microphone records, so it hears the voice
const DUCK_SPEED := 30.0   # dB per second when going down/up

## Two players so one track can fade out while the other fades in.
var current := AudioStreamPlayer.new()  # the track we want (fading in or playing)
var old := AudioStreamPlayer.new()      # the previous track (fading out)
var current_fade := 0.0  # 0 = silent, 1 = full
var old_fade := 0.0
var duck_db := 0.0       # 0 normally, negative while someone is talking

var hover_player := AudioStreamPlayer.new()


func _ready() -> void:
	# Keep playing while the game is paused (pause menu, Astro chat).
	process_mode = Node.PROCESS_MODE_ALWAYS
	for track in [GAME_TRACK, MENU_TRACK]:
		track.loop = true  # start again from the beginning when the track ends
	for player in [current, old]:
		player.bus = GameState.MUSIC_BUS  # so the Settings music slider controls it
		add_child(player)

	hover_player.stream = HOVER_SOUND
	hover_player.bus = GameState.SFX_BUS  # the Settings sound slider controls it
	hover_player.volume_db = -8.0
	add_child(hover_player)

	# scene_changed fires every time a new scene (menu or level) is shown.
	get_tree().scene_changed.connect(_pick_track)
	_pick_track.call_deferred()  # the first scene isn't loaded yet when autoloads start


## Chooses the menu or the game track for the scene now on screen.
func _pick_track() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var track := GAME_TRACK if scene.scene_file_path in GameState.LEVELS else MENU_TRACK
	if current.stream == track:
		return  # already playing (or fading in): let it continue

	# Swap the players: the playing track becomes "old" and fades out,
	# the new track starts silent and fades in.
	var previous := current
	current = old
	old = previous
	old_fade = current_fade
	current_fade = 0.0
	current.stream = track
	current.play()


## Runs every frame: moves the fades and the ducking a little, then sets the volumes.
func _process(delta: float) -> void:
	current_fade = move_toward(current_fade, 1.0, delta / FADE_TIME)
	old_fade = move_toward(old_fade, 0.0, delta / FADE_TIME)
	if old.playing and old_fade == 0.0:
		old.stop()

	duck_db = move_toward(duck_db, _duck_target(), DUCK_SPEED * delta)

	current.volume_db = _volume(current_fade)
	old.volume_db = _volume(old_fade)


## Fade (0..1) -> decibels, plus the ducking.
func _volume(fade: float) -> float:
	return BASE_DB + linear_to_db(maxf(fade, 0.001)) + duck_db


## How much to turn the music down right now.
func _duck_target() -> float:
	if SpeechToText.is_recording:
		return DUCK_LISTEN_DB
	if DisplayServer.tts_is_speaking():
		return DUCK_TALK_DB
	return 0.0


## Short sound when the mouse moves over a menu button (called by menu_util.gd).
func play_hover() -> void:
	hover_player.play()
