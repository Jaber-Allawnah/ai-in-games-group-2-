extends TextureButton
## The Back button (top left of a screen). Drop back_button.tscn into a screen whose
## script has a go_back() function; pressing the button (or Esc) calls it.
## (The arrow is a Polygon2D because our fonts have no arrow character.)

const MenuUtil = preload("res://scripts/ui/menu_util.gd")


func _ready() -> void:
	MenuUtil.hook(self, _on_pressed)


func _on_pressed() -> void:
	var screen := get_parent()
	if screen.has_method("go_back"):
		screen.go_back()
	else:
		push_warning("BackButton: %s has no go_back() function." % screen.name)
