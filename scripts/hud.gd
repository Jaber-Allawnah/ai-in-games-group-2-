extends CanvasLayer
## The in-game HUD. Each level has its own HUD, so the alien counter and the timer
## start at 0 whenever a level starts or restarts. Hearts come from GameState,
## because they must survive the restart after a death.

@onready var alien_label: Label = $"MarginContainer/TopBar/Alien Container/Label"
@onready var hearts: Array[Node] = $"MarginContainer/TopBar/Lives Container".get_children()
@onready var time_label: Label = $MarginContainer/TopBar/Timer
@onready var second_timer: Timer = $SecondTimer  # fires "timeout" every 1 second
@onready var pause_button: TextureButton = $"MarginContainer/TopBar/buttons container/PauseButton"
@onready var ai_button: TextureButton = $"MarginContainer/TopBar/buttons container/AiHelperButton"

const PAUSE_MENU := preload("res://scenes/UI/pause_game.tscn")
const ASTRO_CHAT := preload("res://scenes/UI/astro_chat.tscn")

var astro_chat: Control  # created the first time the AI button is pressed, then reused

var aliens := 0
var seconds := 0  # total seconds played in this level


func _ready() -> void:
	alien_label.text = str(aliens)
	_update_hearts()
	_update_time_label()
	second_timer.timeout.connect(_on_second_timer_timeout)
	pause_button.pressed.connect(open_pause_menu)
	ai_button.pressed.connect(open_astro_chat)


## Called by alien_head.gd (through the "hud" group) when the player collects a head.
func add_alien() -> void:
	aliens += 1
	alien_label.text = str(aliens)


## Full hearts for the lives left, faded hearts for the lost ones.
## (Fading instead of hiding keeps the rest of the top bar from moving.)
func _update_hearts() -> void:
	for i in hearts.size():
		hearts[i].modulate.a = 1.0 if i < GameState.lives else 0.25


## Runs once every second.
func _on_second_timer_timeout() -> void:
	seconds += 1
	_update_time_label()


## Turns the total seconds into "MM:SS".
## Example: 125 seconds -> 125 / 60 = 2 minutes, 125 % 60 = 5 seconds -> "02:05".
func _update_time_label() -> void:
	var minutes := int(seconds / 60.0)  # whole minutes
	var secs := seconds % 60            # what is left after the whole minutes
	time_label.text = "%02d:%02d" % [minutes, secs]  # %02d = at least 2 digits, padded with 0


## Esc also opens the pause menu.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()  # so the same key press doesn't close it again
		open_pause_menu()


## Freezes the game and shows the pause menu on top of the level.
## The menu goes on its own CanvasLayer, so it stays on screen (not moved by the camera),
## and that layer keeps running while the game is paused (PROCESS_MODE_ALWAYS).
func open_pause_menu() -> void:
	if get_tree().paused:
		return
	var layer := CanvasLayer.new()
	layer.layer = 10  # above the HUD
	layer.process_mode = Node.PROCESS_MODE_ALWAYS

	var dim := ColorRect.new()  # darkens the frozen level behind the menu
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	layer.add_child(PAUSE_MENU.instantiate())

	get_tree().current_scene.add_child(layer)
	get_tree().paused = true


## Freezes the game and opens the Astro chat on top of the level.
## The chat is made once and then only hidden/shown, so the conversation and the
## loaded AI stay ready, and an answer that is still coming is not lost.
func open_astro_chat() -> void:
	if get_tree().paused:
		return
	if astro_chat == null:
		var layer := CanvasLayer.new()
		layer.layer = 10  # above the HUD
		layer.process_mode = Node.PROCESS_MODE_ALWAYS  # keeps working while the game is paused
		add_child(layer)
		astro_chat = ASTRO_CHAT.instantiate()
		astro_chat.closed.connect(_on_astro_chat_closed)
		layer.add_child(astro_chat)
	astro_chat.open()
	get_tree().paused = true


func _on_astro_chat_closed() -> void:
	get_tree().paused = false
