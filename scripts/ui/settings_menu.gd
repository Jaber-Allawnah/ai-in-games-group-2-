extends Node2D
## Settings: music and sound volume (0 % to 100 %). Values are saved as soon as a
## slider moves, so they stay the same next time the game starts (and other open
## game windows pick them up, see GameState._check_settings_file).

const MenuUtil = preload("res://scripts/ui/menu_util.gd")

@onready var music_slider: HSlider = $HSlider
@onready var sound_slider: HSlider = $HSlider2
@onready var music_label: Label = $Label4
@onready var sound_label: Label = $Label6


func _ready() -> void:
	# Show the saved values first, then start listening, so loading doesn't re-save.
	music_slider.value = GameState.music_volume
	sound_slider.value = GameState.sfx_volume
	_update_labels()
	music_slider.value_changed.connect(_on_music_changed)
	sound_slider.value_changed.connect(_on_sound_changed)
	MenuUtil.hook($start, _back)


func _on_music_changed(value: float) -> void:
	GameState.set_volume(GameState.MUSIC_BUS, value)
	GameState.save_settings()
	_update_labels()


func _on_sound_changed(value: float) -> void:
	GameState.set_volume(GameState.SFX_BUS, value)
	GameState.save_settings()
	_update_labels()


func _update_labels() -> void:
	music_label.text = "%d %%" % roundi(music_slider.value * 100)
	sound_label.text = "%d %%" % roundi(sound_slider.value * 100)


func _back() -> void:
	GameState.save_settings()
	GameState.go_to(GameState.MAIN_MENU)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_back()
