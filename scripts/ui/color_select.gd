extends Node2D
## Step 1 (single player and multiplayer): choose the astronaut, then press Next.
## Next opens the level screen (single player) or the room screen (multiplayer).
## Each button shows the astronaut in that colour (an AnimatedSprite2D child named
## "Astronaut"). The buttons are named exactly like the colours (white, red, blue,
## yellow), so the button's name is the colour we save in GameState.
## The chosen astronaut walks; the others stand still and are faded.

const MenuUtil = preload("res://scripts/ui/menu_util.gd")

@onready var color_buttons: Array[Node] = $HBoxContainer.get_children()


func _ready() -> void:
	for button in color_buttons:
		MenuUtil.hook(button, _on_color_pressed.bind(button))
		# The buttons have no picture of their own, so light up the astronaut on hover.
		var astronaut: AnimatedSprite2D = button.get_node("Astronaut")
		button.mouse_entered.connect(func(): astronaut.self_modulate = Color(1.2, 1.2, 1.2))
		button.mouse_exited.connect(func(): astronaut.self_modulate = Color.WHITE)
	var next_screen := GameState.MULTIPLAYER if GameState.mp_setup else GameState.SINGLE_PLAYER_LEVEL
	MenuUtil.hook($next, GameState.go_to.bind(next_screen))
	if GameState.mp_setup:
		$Label.text = "Multiplayer"
	_show_choice()


func _on_color_pressed(button: TextureButton) -> void:
	GameState.player_color = String(button.name)
	_show_choice()


## The chosen astronaut walks and is fully visible; the others stand still, faded.
func _show_choice() -> void:
	var chosen: TextureButton = $HBoxContainer.get_node(GameState.player_color)
	MenuUtil.highlight(color_buttons, chosen)
	for button in color_buttons:
		var astronaut: AnimatedSprite2D = button.get_node("Astronaut")
		if button == chosen:
			astronaut.play("walk_right")
		else:
			astronaut.animation = "idle"
			astronaut.stop()
			astronaut.frame = 0


## The Back button (top left) and Esc go back to the main menu.
func go_back() -> void:
	GameState.go_to(GameState.MAIN_MENU)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		go_back()
