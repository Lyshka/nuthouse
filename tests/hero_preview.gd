extends Node2D
## Витрина героя: комната и герой в разных позах — стоит, ходит туда-сюда, лежит.
## Открыть сцену tests/hero_preview.tscn и нажать F6 (запустить текущую сцену).

@export var location_scene: PackedScene
@export var player_scene: PackedScene

var _walker: Player = null
var _walk_points: Array[Vector2] = [Vector2(700, 800), Vector2(1500, 800)]
var _walk_index: int = 0


func _ready() -> void:
	var location := location_scene.instantiate() as Location
	add_child(location)
	_add_player(location, Vector2(420, 880))
	var lying := _add_player(location, Vector2(1650, 640))
	lying.lie_down_at(Vector2(1650, 640))
	_walker = _add_player(location, _walk_points[0])
	_walker.arrived.connect(_walk_next)
	_walk_next.call_deferred()


func _add_player(location: Location, pos: Vector2) -> Player:
	var player := player_scene.instantiate() as Player
	player.location = location
	player.position = pos
	location.entities.add_child(player)
	return player


func _walk_next() -> void:
	_walk_index = (_walk_index + 1) % _walk_points.size()
	_walker.walk_to(_walk_points[_walk_index])
