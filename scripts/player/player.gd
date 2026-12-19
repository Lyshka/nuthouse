class_name Player
extends Node2D
## Герой. Ходит по полу локации (поиск пути через NavigationServer2D),
## уменьшается, когда уходит вглубь экрана.
## Анимация — «перекладка»: тело из частей (ноги, торс, руки, голова), которые поворачиваются.
## Сейчас движения задаются в коде; когда появится настоящий рисунок героя,
## заменим части на картинки, а движения можно будет перенести в AnimationPlayer.
## Точка (0, 0) героя — у него под ногами.

## Герой дошёл до цели (или идти было некуда).
signal arrived

@export var walk_speed: float = 420.0
@export var step_frequency: float = 9.0
@export var arrive_distance: float = 4.0
## Звук шага — assets/audio/sfx/<имя> (лучше папка с несколькими вариантами).
@export var footstep_sound: String = "footstep"

@export_group("Внешний вид")
## Толщина тёмного контура вокруг частей тела (части с метаданными outline = true).
@export var outline_width: float = 4.0
@export var outline_color: Color = Color(0.07, 0.05, 0.08)
@export var blink_interval_min: float = 2.5
@export var blink_interval_max: float = 6.0

## Локация, в которой стоит герой (нужна для масштаба по глубине). Ставит Main.
var location: Location = null

var _path: PackedVector2Array = PackedVector2Array()
var _path_index: int = 0
var _anim_time: float = 0.0
var _walk_blend: float = 0.0
var _torso_base_y: float = 0.0
var _step_sign: float = 1.0
var _blink_timer: float = 3.0

@onready var _shadow: Node2D = $Shadow
@onready var _eye: Node2D = get_node_or_null("Parts/Torso/Head/Eye") as Node2D
@onready var _parts: Node2D = $Parts
@onready var _torso: Node2D = $Parts/Torso
@onready var _leg_back: Node2D = $Parts/LegBack
@onready var _leg_front: Node2D = $Parts/LegFront
@onready var _arm_back: Node2D = $Parts/Torso/ArmBack
@onready var _arm_front: Node2D = $Parts/Torso/ArmFront


func _ready() -> void:
	_torso_base_y = _torso.position.y
	_add_outlines(_parts)


## Добавить тёмный контур частям тела (Polygon2D с метаданными outline = true).
## Когда части станут картинками, контур будет нарисован прямо в них.
func _add_outlines(node: Node) -> void:
	for child in node.get_children():
		_add_outlines(child)
		var part := child as Polygon2D
		if part == null or not part.has_meta("outline"):
			continue
		var grown := Geometry2D.offset_polygon(part.polygon, outline_width, Geometry2D.JOIN_ROUND)
		if grown.is_empty():
			continue
		var outline := Polygon2D.new()
		outline.name = "Outline"
		outline.polygon = grown[0]
		outline.color = outline_color
		outline.show_behind_parent = true
		part.add_child(outline)
		part.move_child(outline, 0)


func is_walking() -> bool:
	return _path_index < _path.size()


## Идти к точке. Если точка вне пола — идём к ближайшей точке пола.
func walk_to(target: Vector2) -> void:
	var map: RID = get_world_2d().navigation_map
	if NavigationServer2D.map_get_iteration_id(map) > 0:
		var destination := NavigationServer2D.map_get_closest_point(map, target)
		_path = NavigationServer2D.map_get_path(map, global_position, destination, true)
	else:
		# Навигация ещё не готова (первый кадр) — идём по прямой.
		_path = PackedVector2Array([target])
	_path_index = 0
	# Пропускаем точки пути, на которых уже стоим.
	while is_walking() and global_position.distance_to(_path[_path_index]) <= arrive_distance:
		_path_index += 1
	if not is_walking():
		arrived.emit.call_deferred()


## Уложить героя (например, на кровать): тело горизонтально, голова влево.
## pos — точка, где будут ступни.
func lie_down_at(pos: Vector2) -> void:
	stop()
	global_position = pos
	_parts.scale.x = 1.0
	_parts.rotation = -PI / 2.0
	# Лежащий герой должен рисоваться поверх кровати, а не за ней. Тень под ногами не нужна.
	z_index = 1
	_shadow.visible = false


## Встать и сделать шаг к точке standing_pos. Можно ждать через await.
func get_up(standing_pos: Vector2, seconds: float = 1.4) -> void:
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_parts, "rotation", 0.0, seconds)
	tween.tween_property(self, "global_position", standing_pos, seconds)
	_shadow.visible = true
	await tween.finished
	z_index = 0


func stop() -> void:
	_path = PackedVector2Array()
	_path_index = 0


## Повернуться лицом к точке по горизонтали.
func face_towards(x: float) -> void:
	var dx := x - global_position.x
	if absf(dx) > 5.0:
		_parts.scale.x = signf(dx)


func _process(delta: float) -> void:
	var depth := location.get_depth_scale(global_position.y) if location != null else 1.0
	scale = Vector2(depth, depth)
	if is_walking():
		_move_along_path(delta, depth)
	_animate(delta)


func _move_along_path(delta: float, depth: float) -> void:
	var target := _path[_path_index]
	var step := walk_speed * depth * delta
	var to_target := target - global_position
	face_towards(target.x)
	if to_target.length() <= step:
		global_position = target
		_path_index += 1
		if not is_walking():
			arrived.emit()
	else:
		global_position += to_target.normalized() * step


## Процедурная анимация: ноги и руки качаются при ходьбе, в покое — лёгкое дыхание.
func _animate(delta: float) -> void:
	var walking := is_walking()
	_walk_blend = move_toward(_walk_blend, 1.0 if walking else 0.0, delta * 6.0)
	_anim_time += delta * (step_frequency if walking else 2.0)
	var swing := sin(_anim_time) * 0.5 * _walk_blend
	_leg_front.rotation = swing
	_leg_back.rotation = -swing
	_arm_front.rotation = -swing * 0.8
	_arm_back.rotation = swing * 0.8
	var bob := absf(sin(_anim_time)) * 8.0 * _walk_blend
	var breath := sin(_anim_time) * 2.0 * (1.0 - _walk_blend)
	_torso.position.y = _torso_base_y - bob - breath
	# Шаг — когда нога проходит нижнюю точку.
	var step_sign := signf(sin(_anim_time))
	if walking and step_sign != _step_sign:
		Audio.play_sfx(footstep_sound, -4.0, 0.08)
	_step_sign = step_sign
	_update_blink(delta)


func _update_blink(delta: float) -> void:
	if _eye == null:
		return
	_blink_timer -= delta
	if _blink_timer > 0.0:
		return
	_blink_timer = randf_range(blink_interval_min, blink_interval_max)
	var tween := create_tween()
	tween.tween_property(_eye, "scale:y", 0.1, 0.06)
	tween.tween_property(_eye, "scale:y", 1.0, 0.09)
