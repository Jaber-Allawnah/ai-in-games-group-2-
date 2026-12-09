extends CanvasLayer
## The in-game HUD. Each level has its own HUD, so the alien counter and the timer
## start at 0 whenever a level starts or restarts. Hearts come from GameState,
## because they must survive the restart after a death.

@onready var alien_label: Label = $"MarginContainer/TopBar/Alien Container/Label"
@onready var hearts: Array[Node] = $"MarginContainer/TopBar/Lives Container".get_children()
@onready var time_label: Label = $MarginContainer/TopBar/Timer
@onready var second_timer: Timer = $SecondTimer  # fires "timeout" every 1 second

var aliens := 0
var seconds := 0  # total seconds played in this level


func _ready() -> void:
	alien_label.text = str(aliens)
	_update_hearts()
	_update_time_label()
	second_timer.timeout.connect(_on_second_timer_timeout)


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
