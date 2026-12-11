extends RefCounted
## Small helpers shared by all menu screens.
## Use it in a menu script with:   const MenuUtil = preload("res://scripts/ui/menu_util.gd")


## Connects a button to a function and gives it a small hover effect
## (the button gets a little brighter and plays a short sound when the mouse is over it).
static func hook(button: BaseButton, action: Callable) -> void:
	button.pressed.connect(action)
	button.mouse_entered.connect(func():
		if button.disabled:
			return  # locked / disabled buttons stay quiet
		button.self_modulate = Color(1.25, 1.25, 1.25)
		Music.play_hover())
	button.mouse_exited.connect(func(): button.self_modulate = Color.WHITE)


## Shows which button of a group is chosen: the chosen one is fully visible,
## the others are faded.
static func highlight(buttons: Array, chosen: BaseButton) -> void:
	for b in buttons:
		b.modulate.a = 1.0 if b == chosen else 0.45
