extends Area2D
## A trap: when the player enters this area, the platform tiles listed in `cells`
## disappear, so the player falls. Jumping over the area keeps the platform.
## The tiles come back by themselves when the level restarts.

## The tile layer the platform is painted on (e.g. Foreground).
@export var tile_layer: TileMapLayer
## The tile coordinates of the platform (column, row) in that layer.
@export var cells: Array[Vector2i] = []


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	for cell in cells:
		tile_layer.erase_cell(cell)
	# The trap only fires once; stop checking.
	set_deferred("monitoring", false)
