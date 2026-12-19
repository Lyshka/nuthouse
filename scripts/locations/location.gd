class_name Location
extends Node2D
## Локация (комната, коридор, улица...).
## Обязательные дочерние узлы:
## - Navigation (NavigationRegion2D) — область пола, по которой ходит герой;
## - Entities (Node2D с включённой сортировкой по Y) — объекты и герой;
## - Spawns (Node2D) — точки появления героя (Marker2D), имя точки = её id.

@export var location_name: String = ""

@export_group("Звук")
## Музыка локации — assets/audio/music/<имя>. Пусто — без музыки.
@export var music: String = ""
## Фоновый звук (гул, тиканье, ветер) — assets/audio/ambience/<имя>.
@export var ambience: String = ""

@export_group("Глубина")
## Линия «далеко» (верх пола): здесь герой самый маленький.
@export var far_y: float = 670.0
## Линия «близко» (низ пола): здесь герой самый большой.
@export var near_y: float = 920.0
@export var far_scale: float = 0.62
@export var near_scale: float = 0.85

@onready var entities: Node2D = $Entities
@onready var spawns: Node2D = $Spawns


## Масштаб героя в зависимости от того, насколько он «далеко» (по высоте на экране).
func get_depth_scale(y: float) -> float:
	var t := clampf(inverse_lerp(far_y, near_y, y), 0.0, 1.0)
	return lerpf(far_scale, near_scale, t)


func get_spawn_position(spawn_id: String) -> Vector2:
	var marker := spawns.get_node_or_null(spawn_id) as Node2D
	if marker != null:
		return marker.global_position
	if spawns.get_child_count() > 0:
		push_warning("%s: нет точки появления «%s», беру первую" % [name, spawn_id])
		return (spawns.get_child(0) as Node2D).global_position
	return Vector2(960.0, 800.0)
