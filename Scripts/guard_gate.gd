extends Node

@export var guard: NodePath
@export var layer: NodePath
@export var cells: Array[Vector2i] = []
@export var tile := Vector2i(2, 0)
@export var source := 0
@export var open_text := "The way is open"

const OPEN_SHAKE := 0.6

# cell -> [source, atlas]
var _saved := {}


func _ready() -> void:
	var g := get_node_or_null(guard)
	if g == null or PlayerStats.is_guard_beaten(g.guard_id):
		return
	var tiles := get_node(layer) as TileMapLayer
	for c in cells:
		_saved[c] = [tiles.get_cell_source_id(c), tiles.get_cell_atlas_coords(c)]
		tiles.set_cell(c, source, tile)
	g.defeated.connect(_open)


func _open() -> void:
	var tiles := get_node(layer) as TileMapLayer
	for c in _saved:
		tiles.set_cell(c, _saved[c][0], _saved[c][1])
	_saved.clear()
	Juice.shake(OPEN_SHAKE)
	Audio.play_sfx("buy")
	RoomBanner.show_name(open_text)
