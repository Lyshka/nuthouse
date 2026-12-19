class_name Interactable
extends Area2D
## Активный объект: на него можно навести курсор, нажать, применить предмет.
## Один скрипт на все случаи — поведение задаётся полями в инспекторе:
## - только осмотр (examine_text);
## - подобрать предмет (pickup_item);
## - открыть крупный план (closeup_scene);
## - переход в другую локацию (target_location);
## - «замок»: нужен предмет (required_item), после этого ставится флаг solved_flag
##   и открываются крупный план / переход, если они заданы.
## Для особой логики можно унаследовать скрипт и переопределить interact() / use_item().
##
## Дочерние узлы:
## - Shape (CollisionShape2D) — область нажатия, обязательно;
## - WalkTo (Marker2D) — куда подходит герой (для объектов на крупном плане не нужен).
## Объекты крупного плана должны быть на слое столкновений 2 (closeup), объекты локации — на слое 1.

signal interacted
signal solved

const PICKED_FLAG_PREFIX := "picked:"

@export var display_name: String = ""
@export_multiline var examine_text: String = ""
## Чем больше, тем «главнее» объект, если области перекрываются (мелкие вещи на столе и т.п.).
@export var pick_priority: int = 0

@export_group("Подобрать")
@export var pickup_item: ItemData
@export_multiline var pickup_text: String = ""

@export_group("Применить предмет")
@export var required_item: ItemData
@export var consume_required_item: bool = true
## Флаг, который ставится, когда нужный предмет применён. Обязателен вместе с required_item.
@export var solved_flag: String = ""
@export_multiline var use_success_text: String = ""
@export_multiline var wrong_item_text: String = "Это здесь не поможет."
## Предмет-награда за применение нужного предмета.
@export var reward_item: ItemData
## Текст осмотра после решения (если пусто — обычный examine_text).
@export_multiline var solved_examine_text: String = ""

@export_group("Крупный план")
@export var closeup_scene: PackedScene

@export_group("Переход")
@export_file("*.tscn") var target_location: String = ""
@export var target_spawn: String = ""

@export_group("Звуки")
## Имена звуков из assets/audio/sfx/. Пусто — без звука.
@export var pickup_sound: String = "pickup"
@export var solve_sound: String = "solve"
@export var wrong_sound: String = "wrong"
@export var transition_sound: String = "door_open"
## Звук при осмотре (например, скрип половицы). Обычно пусто.
@export var examine_sound: String = ""

@onready var _shape: CollisionShape2D = get_node_or_null("Shape") as CollisionShape2D
@onready var _walk_to: Marker2D = get_node_or_null("WalkTo") as Marker2D


func _ready() -> void:
	add_to_group(VirtualCursor.MAGNET_GROUP)
	if _shape == null:
		push_warning("%s: нет дочернего узла Shape — на объект нельзя будет нажать" % name)
	if required_item != null and solved_flag.is_empty():
		push_warning("%s: задан required_item, но не задан solved_flag" % name)
	# Уже подобранные предметы больше не появляются.
	if pickup_item != null and GameState.has_flag(_picked_flag()):
		queue_free()


## Куда должен подойти герой, чтобы взаимодействовать.
func get_walk_to_position() -> Vector2:
	return _walk_to.global_position if _walk_to != null else global_position


## Центр области нажатия в координатах экрана (для примагничивания курсора).
func get_screen_center() -> Vector2:
	var local_center := _shape.position if _shape != null else Vector2.ZERO
	return get_global_transform_with_canvas() * local_center


func set_highlighted(value: bool) -> void:
	modulate = Color(1.35, 1.35, 1.35) if value else Color.WHITE


func is_solved() -> bool:
	return not solved_flag.is_empty() and GameState.has_flag(solved_flag)


## Открыт ли объект (нет требования или оно уже выполнено).
func is_open() -> bool:
	return required_item == null or is_solved()


## Нажатие без выбранного предмета.
func interact() -> void:
	interacted.emit()
	if pickup_item != null:
		_pick_up()
	elif closeup_scene != null and is_open():
		GameState.open_closeup(closeup_scene)
	elif not target_location.is_empty() and is_open():
		_play(transition_sound)
		GameState.change_location(target_location, target_spawn)
	else:
		_play(examine_sound)
		GameState.show_message(get_examine_text())


## Нажатие с выбранным в инвентаре предметом.
func use_item(item: ItemData) -> void:
	if required_item != null and not is_solved() and item.id == required_item.id:
		_solve(item)
	else:
		_play(wrong_sound)
		GameState.show_message(wrong_item_text)
	Inventory.deselect()


func get_examine_text() -> String:
	if is_solved() and not solved_examine_text.is_empty():
		return solved_examine_text
	return examine_text


func _play(sound: String) -> void:
	if not sound.is_empty():
		Audio.play_sfx(sound, 0.0, 0.05)


func _pick_up() -> void:
	_play(pickup_sound)
	Inventory.add_item(pickup_item)
	GameState.set_flag(_picked_flag())
	var text := pickup_text if not pickup_text.is_empty() else "Взято: %s." % pickup_item.display_name
	GameState.show_message(text)
	queue_free()


func _solve(item: ItemData) -> void:
	_play(solve_sound)
	if consume_required_item:
		Inventory.remove_item(item.id)
	GameState.set_flag(solved_flag)
	if reward_item != null:
		Inventory.add_item(reward_item)
	GameState.show_message(use_success_text)
	solved.emit()


func _picked_flag() -> String:
	return PICKED_FLAG_PREFIX + pickup_item.id
