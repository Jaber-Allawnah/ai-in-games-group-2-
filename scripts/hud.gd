extends CanvasLayer
## The in-game HUD. Each level has its own HUD, so the alien counter and the timer
## start at 0 whenever a level starts or restarts. Hearts come from GameState,
## because they must survive the restart after a death.
## The same script runs the multiplayer HUD (hud_multiplayer.tscn): it has a second
## set of hearts and a second alien counter (P2). P1 = the host, P2 = the joining player.
## multiplayer_level.gd swaps the HUD in a multiplayer game.

@onready var alien_label: Label = $"MarginContainer/TopBar/Alien Container/Label"
@onready var hearts: Array[Node] = $"MarginContainer/TopBar/Lives Container".get_children()
@onready var time_label: Label = $MarginContainer/TopBar/Timer
@onready var second_timer: Timer = $SecondTimer  # fires "timeout" every 1 second
@onready var ai_button: TextureButton = find_child("AiHelperButton")
@onready var pause_button: TextureButton = find_child("PauseButton")
# Multiplayer HUD only (null in the single-player HUD):
@onready var p2_alien_label: Label = get_node_or_null("MarginContainer/TopBar/buttons container/Alien Container/Label")
@onready var p2_hearts_box: Node = get_node_or_null("MarginContainer/TopBar/buttons container/Lives Container")

const PAUSE_MENU := preload("res://scenes/UI/pause_game.tscn")
const ASTRO_CHAT := preload("res://scenes/UI/astro_chat.tscn")
const LEVEL_COMPLETE := preload("res://scenes/UI/level_complete.tscn")

var astro_chat: Control  # created the first time the AI button is pressed, then reused

var aliens := 0
var other_aliens := 0  # multiplayer: heads the other player took in this level
var seconds := 0  # total seconds played in this level


func _ready() -> void:
	_update_aliens()
	_update_hearts()
	_update_time_label()
	second_timer.timeout.connect(_on_second_timer_timeout)
	# No keyboard focus: a clicked button keeps the focus, and then Space (jump) presses it again.
	if ai_button:
		ai_button.pressed.connect(open_astro_chat)
		ai_button.focus_mode = Control.FOCUS_NONE
	if pause_button:
		pause_button.pressed.connect(open_pause_menu)
		pause_button.focus_mode = Control.FOCUS_NONE


## Called by alien_head.gd (through the "hud" group) when a head is collected.
## `mine` = false when the other player (multiplayer) took it: it doesn't count for us.
func add_alien(mine := true) -> void:
	if mine:
		aliens += 1
	else:
		other_aliens += 1
	_update_aliens()


func _is_multiplayer_hud() -> bool:
	return p2_alien_label != null


## Single player: our count. Multiplayer: "P1 : 2" (host) and "P2 : 1" (joining player).
func _update_aliens() -> void:
	if not _is_multiplayer_hud():
		alien_label.text = str(aliens)
		return
	var host_is_me := multiplayer.is_server()
	alien_label.text = " P1 : %d" % (aliens if host_is_me else other_aliens)
	p2_alien_label.text = "P2 : %d" % (other_aliens if host_is_me else aliens)


## Full hearts for the lives left, faded hearts for the lost ones.
## (Fading instead of hiding keeps the rest of the top bar from moving.)
## Multiplayer: each player has their own hearts (GameState.lives_of()).
func _update_hearts() -> void:
	if not _is_multiplayer_hud():
		_show_hearts(hearts, GameState.lives)
		return
	_show_hearts(hearts, GameState.lives_of(1))  # P1 = host
	_show_hearts(p2_hearts_box.get_children(), GameState.lives_of(GameState.partner_id() if multiplayer.is_server() else multiplayer.get_unique_id()))


## Called by GameState when someone loses a heart in multiplayer.
func refresh_hearts() -> void:
	_update_hearts()


func _show_hearts(heart_nodes: Array, lives_left: int) -> void:
	for i in heart_nodes.size():
		heart_nodes[i].modulate.a = 1.0 if i < lives_left else 0.25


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
	if GameState.menu_open or GameState.level_finishing:
		return
	var layer := CanvasLayer.new()
	layer.name = "PauseLayer"
	layer.layer = 10  # above the HUD
	layer.process_mode = Node.PROCESS_MODE_ALWAYS

	var dim := ColorRect.new()  # darkens the frozen level behind the menu
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	layer.add_child(PAUSE_MENU.instantiate())

	get_tree().current_scene.add_child(layer)
	_freeze()


## Freezes the game and opens the Astro chat on top of the level.
## The chat is made once and then only hidden/shown, so the conversation and the
## loaded AI stay ready, and an answer that is still coming is not lost.
func open_astro_chat() -> void:
	if GameState.menu_open or GameState.level_finishing:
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
	_freeze()


func _on_astro_chat_closed() -> void:
	get_tree().paused = false
	GameState.menu_open = false


## Pauses the game, but not in multiplayer: one player can't freeze the other's game,
## so there the menu or chat just opens on top while the game keeps going.
func _freeze() -> void:
	# The astronaut ignores the keyboard while a menu is open (so typing to Astro
	# doesn't move it in multiplayer). Set back to false when the menu closes.
	GameState.menu_open = true
	if not NetworkManager.is_online():
		get_tree().paused = true


## Shows the "Level complete!" popup on top of the level and stops the timer
## (so the time saved for the results doesn't include the countdown).
## Returns the popup; GameState runs its countdown.
func show_level_complete(who_text: String) -> Control:
	second_timer.stop()
	var layer := CanvasLayer.new()
	layer.layer = 10  # above the HUD
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var popup := LEVEL_COMPLETE.instantiate()
	layer.add_child(popup)
	popup.setup(who_text)
	return popup
