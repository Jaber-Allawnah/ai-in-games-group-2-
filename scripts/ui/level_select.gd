extends Node2D
## Single player, step 2: choose a level, then press Start.
## Only unlocked levels can be chosen (GameState.unlocked_levels): a new player
## has Level 1, and finishing a level unlocks the next one.
## Multiplayer (the host, after pressing Hosting): every level is open, and the
## button says Host: it opens the room for the chosen level.
## Locked levels are darkened, show a padlock, and cannot be clicked.

const MenuUtil = preload("res://scripts/ui/menu_util.gd")

@onready var level_buttons: Array[Node] = $HBoxContainer.get_children()  # Level 1, Level 2, Level 3


func _ready() -> void:
	# If the remembered level is locked (for example a new save), start from Level 1.
	if not GameState.is_level_unlocked(GameState.selected_level):
		GameState.selected_level = GameState.LEVELS[0]

	for i in level_buttons.size():
		var button: TextureButton = level_buttons[i]
		var locked := not GameState.is_level_unlocked(GameState.LEVELS[i])
		button.disabled = locked
		button.get_node("LockShade").visible = locked
		button.get_node("LockIcon").visible = locked
		MenuUtil.hook(button, _on_level_pressed.bind(i))
	MenuUtil.hook($start, _on_start_pressed)
	if GameState.mp_setup:
		$Label.text = "Multiplayer"
		$Label2.text = "pick a level to host !"
		$start/Label.text = "Host"
	_show_choice()


## i = 0 for Level 1, 1 for Level 2, 2 for Level 3.
func _on_level_pressed(i: int) -> void:
	GameState.selected_level = GameState.LEVELS[i]
	_show_choice()


func _on_start_pressed() -> void:
	if GameState.mp_setup:
		# Open the room, then wait for the other player on the room screen.
		GameState.start_multiplayer_host()
		GameState.go_to(GameState.MULTIPLAYER)
	else:
		GameState.start_level(GameState.selected_level)


## Fades the levels that are not chosen.
func _show_choice() -> void:
	var i := GameState.LEVELS.find(GameState.selected_level)
	MenuUtil.highlight(level_buttons, level_buttons[i])


## The Back button (top left) and Esc go back to the colour screen
## (multiplayer: to the room screen).
func go_back() -> void:
	GameState.go_to(GameState.MULTIPLAYER if GameState.mp_setup else GameState.SINGLE_PLAYER_COLOR)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		go_back()
