extends Control
## The popup shown when a level is finished: "Level complete!", who reached the goal,
## and a 3-2-1 countdown before the next level opens. (Not after the last level:
## the win screen opens straight away.)
## The HUD creates it (hud.gd show_level_complete), GameState runs the countdown.

@onready var who: Label = $Panel/Who
@onready var count: Label = $Panel/Count


## Fills in who reached the goal.
func setup(who_text: String) -> void:
	who.text = who_text


## Counts down (3, 2, 1), one number per second. Use with await.
func count_down(seconds: int) -> void:
	for i in range(seconds, 0, -1):
		count.text = str(i)
		# Each number pops in: starts big, shrinks back to normal size.
		count.scale = Vector2.ONE * 1.4
		create_tween().tween_property(count, "scale", Vector2.ONE, 0.25)
		Music.play_hover()  # a small tick
		# true = keeps counting even if the game is paused.
		await get_tree().create_timer(1.0, true).timeout
