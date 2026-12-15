extends Area2D
## A trap: when the player enters this area, the platform tiles listed in `cells`
## disappear, so the player falls. Jumping over the area keeps the platform.
## The tiles come back by themselves when the level restarts
## (and in multiplayer when a player respawns, see reset()).

## The tile layer the platform is painted on (e.g. Foreground).
@export var tile_layer: TileMapLayer
## The tile coordinates of the platform (column, row) in that layer.
@export var cells: Array[Vector2i] = []


# The erased tiles (cell -> [source id, atlas coords]), so reset() can put them back.
var _saved := {}


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	add_to_group("traps")
	for cell in cells:
		_saved[cell] = [tile_layer.get_cell_source_id(cell), tile_layer.get_cell_atlas_coords(cell)]


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	for cell in cells:
		tile_layer.erase_cell(cell)
	# The trap only fires once; stop checking.
	set_deferred("monitoring", false)


## Puts the platform back and arms the trap again.
func reset() -> void:
	for cell in _saved:
		tile_layer.set_cell(cell, _saved[cell][0], _saved[cell][1])
	set_deferred("monitoring", true)
