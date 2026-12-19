extends Node
## Главная сцена игры. Держит текущую локацию, героя, крупные планы, интерфейс и затемнение.
## Обрабатывает нажатия по миру: идти, подойти и взаимодействовать, применить предмет.

const WORLD_LAYER := 1
const CLOSEUP_LAYER := 2
const FADE_TIME := 0.35
## Флаг: заставка-пробуждение уже показана.
const INTRO_FLAG := "intro_done"
## Точки в стартовой комнате: где герой лежит и куда встаёт.
const BED_LYING_SPAWN := "bed_lying"
const BED_STANDING_SPAWN := "bed"

@export var player_scene: PackedScene
## Заставка в начале новой игры (герой просыпается).
@export var intro_scene: PackedScene
## Мысль героя, когда он встал с кровати после заставки.
@export_multiline var wake_up_text: String = ""

@export_group("Звуки")
## Открытие и закрытие крупного плана — assets/audio/sfx/<имя>.
@export var closeup_open_sound: String = "closeup_open"
@export var closeup_close_sound: String = "closeup_close"

var _location: Location = null
var _player: Player = null
var _closeup: Closeup = null
var _hovered: Interactable = null
## Объект, с которым герой провзаимодействует, когда дойдёт.
var _pending_target: Interactable = null
## Идёт смена локации — ввод игнорируется.
var _busy: bool = false
## Идёт заставка — она сама обрабатывает ввод.
var _cutscene: Node = null

@onready var _world: Node2D = $World
@onready var _closeup_layer: CanvasLayer = $CloseupLayer
@onready var _closeup_holder: Node2D = $CloseupLayer/Holder
@onready var _closeup_dim: ColorRect = $CloseupLayer/Dim
@onready var _closeup_close: Button = $CloseupLayer/CloseButton
@onready var _inventory_bar: Control = $UI/InventoryBar
@onready var _fade: ColorRect = $Fade/Rect
@onready var _cursor: VirtualCursor = $CursorLayer/Cursor


func _ready() -> void:
	GameState.location_change_requested.connect(_on_location_change_requested)
	GameState.closeup_requested.connect(_open_closeup)
	_closeup_close.pressed.connect(_close_closeup)
	_fade.color.a = 1.0
	if intro_scene != null and not GameState.has_flag(INTRO_FLAG):
		_play_intro()
	else:
		_change_location(GameState.current_location, GameState.current_spawn)


func _process(_delta: float) -> void:
	if _player != null and not _busy:
		GameState.player_position = _player.global_position
	_update_hover()


func _unhandled_input(event: InputEvent) -> void:
	if _busy or _cutscene != null:
		return
	if event.is_action_pressed("back"):
		get_viewport().set_input_as_handled()
		_on_back()
	elif event is InputEventMouseButton and event.is_action_pressed("interact"):
		# Сюда приходят и клики мышью, и касания (Godot превращает их в клики),
		# и клики виртуального курсора геймпада.
		get_viewport().set_input_as_handled()
		_on_click((event as InputEventMouseButton).position)


# --- Нажатия -------------------------------------------------------------------

func _on_click(screen_pos: Vector2) -> void:
	if _closeup != null:
		var hit := _pick(screen_pos, CLOSEUP_LAYER)
		if hit != null:
			_activate(hit)
		elif not _closeup.panel_rect.has_point(screen_pos):
			_close_closeup()
		return
	if _player == null:
		return
	var world_pos := _screen_to_world(screen_pos)
	var target := _pick(world_pos, WORLD_LAYER)
	if target != null:
		_pending_target = target
		_player.walk_to(target.get_walk_to_position())
	else:
		Inventory.deselect()
		_pending_target = null
		_player.walk_to(world_pos)


func _on_back() -> void:
	if _closeup != null:
		_close_closeup()
	elif Inventory.selected != null:
		Inventory.deselect()


func _on_player_arrived() -> void:
	# Объект мог исчезнуть, пока герой шёл (например, крупный план закрылся).
	if not is_instance_valid(_pending_target):
		_pending_target = null
		return
	var target := _pending_target
	_pending_target = null
	_activate(target)


func _activate(target: Interactable) -> void:
	if not is_instance_valid(target) or target.is_queued_for_deletion():
		return
	if _player != null and _closeup == null:
		_player.face_towards(target.global_position.x)
	if Inventory.selected != null:
		target.use_item(Inventory.selected)
	else:
		target.interact()


## Найти активный объект в точке. mask — слой (локация или крупный план).
func _pick(point: Vector2, mask: int) -> Interactable:
	var space := get_viewport().find_world_2d().direct_space_state
	var query := PhysicsPointQueryParameters2D.new()
	query.position = point
	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.collision_mask = mask
	# Объекты крупного плана лежат в отдельном CanvasLayer — физика ищет их,
	# только если указать этот слой явно.
	if mask == CLOSEUP_LAYER:
		query.canvas_instance_id = _closeup_layer.get_instance_id()
	var best: Interactable = null
	for hit: Dictionary in space.intersect_point(query, 16):
		var obj := hit.get("collider") as Interactable
		if obj == null or obj.is_queued_for_deletion() or not obj.is_visible_in_tree():
			continue
		if best == null or obj.pick_priority > best.pick_priority \
				or (obj.pick_priority == best.pick_priority and obj.global_position.y > best.global_position.y):
			best = obj
	return best


func _screen_to_world(screen_pos: Vector2) -> Vector2:
	return _world.get_canvas_transform().affine_inverse() * screen_pos


# --- Подсветка объекта под курсором ---------------------------------------------

func _update_hover() -> void:
	var target: Interactable = null
	if not _busy and not InputManager.is_touch():
		var pointer := InputManager.pointer_position
		if not _is_over_ui(pointer):
			if _closeup != null:
				target = _pick(pointer, CLOSEUP_LAYER)
			elif _player != null:
				target = _pick(_screen_to_world(pointer), WORLD_LAYER)
	if target != _hovered:
		if is_instance_valid(_hovered):
			_hovered.set_highlighted(false)
		_hovered = target
		if _hovered != null:
			_hovered.set_highlighted(true)
	_cursor.set_hover_text(_get_hover_text())


func _get_hover_text() -> String:
	if not is_instance_valid(_hovered):
		return ""
	if Inventory.selected != null:
		return "%s → %s" % [Inventory.selected.display_name, _hovered.display_name]
	return _hovered.display_name


func _is_over_ui(point: Vector2) -> bool:
	if _inventory_bar.get_global_rect().has_point(point):
		return true
	return _closeup_close.visible and _closeup_close.get_global_rect().has_point(point)


# --- Крупный план ----------------------------------------------------------------

func _open_closeup(scene: PackedScene) -> void:
	_close_closeup(false)
	var instance := scene.instantiate()
	_closeup = instance as Closeup
	if _closeup == null:
		push_error("Main: сцена крупного плана должна иметь скрипт Closeup")
		instance.queue_free()
		return
	_closeup_holder.add_child(_closeup)
	Audio.play_sfx(closeup_open_sound)
	_closeup_dim.visible = true
	_closeup_close.visible = true
	_cursor.magnet_mask = CLOSEUP_LAYER
	_pending_target = null
	if _player != null:
		_player.stop()


func _close_closeup(with_sound: bool = true) -> void:
	if _closeup == null:
		return
	if with_sound:
		Audio.play_sfx(closeup_close_sound)
	_closeup.queue_free()
	_closeup = null
	_closeup_dim.visible = false
	_closeup_close.visible = false
	_cursor.magnet_mask = WORLD_LAYER


# --- Смена локации ---------------------------------------------------------------

func _on_location_change_requested(location_path: String, spawn_id: String) -> void:
	if not _busy:
		_change_location(location_path, spawn_id)


## Заставка-пробуждение (только в новой игре), потом — комната, герой встаёт с кровати.
func _play_intro() -> void:
	var intro := intro_scene.instantiate() as IntroCutscene
	if intro == null:
		push_error("Main: сцена заставки должна иметь скрипт IntroCutscene")
		_change_location(GameState.current_location, GameState.current_spawn)
		return
	_cutscene = intro
	_inventory_bar.visible = false
	add_child(intro)
	# Заставка начинается с темноты сама — общее затемнение убираем сразу.
	_fade.color.a = 0.0
	await intro.play()
	GameState.set_flag(INTRO_FLAG)
	_busy = true
	await _fade_to(1.0)
	intro.queue_free()
	_cutscene = null
	_inventory_bar.visible = true
	_change_location(GameState.START_LOCATION, BED_STANDING_SPAWN, true)


## wake_up — герой сначала лежит на кровати и встаёт (после заставки).
func _change_location(location_path: String, spawn_id: String, wake_up: bool = false) -> void:
	var packed := load(location_path) as PackedScene
	if packed == null:
		push_error("Main: не удалось загрузить локацию %s" % location_path)
		return
	# Позицию из сохранения запоминаем сразу, пока её не перезаписал _process.
	var saved_position := GameState.player_position
	_busy = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	_pending_target = null
	await _fade_to(1.0)

	_close_closeup(false)
	if _location != null:
		_world.remove_child(_location)
		_location.queue_free()
	_hovered = null
	_location = packed.instantiate() as Location
	_world.add_child(_location)
	Audio.play_music(_location.music)
	Audio.play_ambience(_location.ambience)

	_player = player_scene.instantiate() as Player
	_player.location = _location
	_player.position = saved_position if saved_position.is_finite() else _location.get_spawn_position(spawn_id)
	_location.entities.add_child(_player)
	_player.arrived.connect(_on_player_arrived)

	GameState.current_location = location_path
	GameState.current_spawn = spawn_id
	GameState.player_position = _player.position
	if wake_up:
		_player.lie_down_at(_location.get_spawn_position(BED_LYING_SPAWN))

	await _fade_to(0.0)
	if wake_up:
		await get_tree().create_timer(0.6).timeout
		await _player.get_up(_location.get_spawn_position(spawn_id))
		GameState.show_message(wake_up_text)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false


func _fade_to(alpha: float) -> void:
	if is_equal_approx(_fade.color.a, alpha):
		return
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", alpha, FADE_TIME)
	await tween.finished
