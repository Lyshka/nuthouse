class_name VirtualCursor
extends Node2D
## Курсор игры.
## - Мышь: следует за системным курсором, рядом рисует выбранный предмет.
## - Геймпад: стик двигает виртуальный курсор, курсор примагничивается к активным
##   объектам (группа cursor_magnet), а «interact» (кнопка A) превращается в обычный
##   клик мышью в этой точке — поэтому кнопки интерфейса и мир работают одинаково.
## - Тач: курсор скрыт.

const MAGNET_GROUP := "cursor_magnet"

@export var speed: float = 1300.0
@export var magnet_radius: float = 150.0
@export var magnet_snap_speed: float = 12.0
## Во сколько раз курсор замедляется над объектом (легче попасть).
@export_range(0.1, 1.0) var slowdown_over_target: float = 0.5
@export var ring_color: Color = Color(1.0, 1.0, 1.0, 0.9)

## Какие слои объектов притягивают курсор (1 — локация, 2 — крупный план). Ставит Main.
var magnet_mask: int = 1

var _virtual_pos: Vector2 = Vector2.ZERO
var _held_item: ItemData = null

@onready var _hover_label: Label = $HoverLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_virtual_pos = get_viewport_rect().size / 2.0
	Inventory.selection_changed.connect(_on_selection_changed)
	InputManager.device_changed.connect(_on_device_changed)
	set_hover_text("")


## Подпись рядом с курсором (имя объекта под ним).
func set_hover_text(text: String) -> void:
	if _hover_label.text != text:
		_hover_label.text = text
		_hover_label.reset_size()
	_hover_label.visible = not text.is_empty() and not InputManager.is_touch()


func _process(delta: float) -> void:
	match InputManager.device:
		InputManager.Device.GAMEPAD:
			_update_gamepad(delta)
			position = _virtual_pos
		InputManager.Device.MOUSE:
			position = get_viewport().get_mouse_position()
			_virtual_pos = position
		InputManager.Device.TOUCH:
			pass
	if not InputManager.is_touch():
		InputManager.pointer_position = position
	# Подпись не должна уезжать за правый край экрана.
	var near_right_edge := position.x > get_viewport_rect().size.x - 420.0
	_hover_label.position.x = -_hover_label.size.x - 30.0 if near_right_edge else 30.0
	queue_redraw()


func _input(event: InputEvent) -> void:
	# Клики мышью и касания обрабатывает сама игра. Здесь — только «interact» с геймпада.
	if event is InputEventMouse or event is InputEventScreenTouch:
		return
	if event.is_action_pressed("interact"):
		_push_mouse_button.call_deferred(true)
	elif event.is_action_released("interact"):
		_push_mouse_button.call_deferred(false)


func _update_gamepad(delta: float) -> void:
	var stick := Input.get_vector("cursor_left", "cursor_right", "cursor_up", "cursor_down")
	var target := _find_magnet_target()
	var has_target := target.is_finite()
	var move_speed := speed
	if has_target and _virtual_pos.distance_to(target) < magnet_radius * 0.5:
		move_speed *= slowdown_over_target
	var old_pos := _virtual_pos
	if stick.length_squared() > 0.0:
		_virtual_pos += stick * move_speed * delta
	elif has_target:
		# Стик отпущен — курсор плавно «доезжает» до ближайшего объекта.
		_virtual_pos = _virtual_pos.lerp(target, 1.0 - exp(-magnet_snap_speed * delta))
	var rect := get_viewport_rect()
	_virtual_pos = _virtual_pos.clamp(rect.position, rect.end)
	if not _virtual_pos.is_equal_approx(old_pos):
		_push_mouse_motion()


## Ближайший к курсору активный объект в радиусе magnet_radius (Vector2.INF — нет такого).
func _find_magnet_target() -> Vector2:
	var best := Vector2.INF
	var best_distance := magnet_radius
	for node: Node in get_tree().get_nodes_in_group(MAGNET_GROUP):
		if node.is_queued_for_deletion():
			continue
		var point := Vector2.INF
		if node is Interactable:
			var obj := node as Interactable
			if obj.is_visible_in_tree() and (obj.collision_layer & magnet_mask) != 0:
				point = obj.get_screen_center()
		elif node is Control:
			var control := node as Control
			if control.is_visible_in_tree():
				point = control.get_global_rect().get_center()
		if not point.is_finite():
			continue
		var distance := _virtual_pos.distance_to(point)
		if distance < best_distance:
			best_distance = distance
			best = point
	return best


func _push_mouse_button(pressed: bool) -> void:
	var click := InputEventMouseButton.new()
	click.device = InputManager.VIRTUAL_DEVICE_ID
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = pressed
	click.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	click.position = _virtual_pos
	click.global_position = _virtual_pos
	get_viewport().push_input(click, true)


func _push_mouse_motion() -> void:
	var motion := InputEventMouseMotion.new()
	motion.device = InputManager.VIRTUAL_DEVICE_ID
	motion.position = _virtual_pos
	motion.global_position = _virtual_pos
	get_viewport().push_input(motion, true)


func _draw() -> void:
	if InputManager.is_touch():
		return
	if InputManager.is_gamepad():
		draw_arc(Vector2.ZERO, 22.0, 0.0, TAU, 32, ring_color, 4.0, true)
		draw_arc(Vector2.ZERO, 4.0, 0.0, TAU, 12, ring_color, 4.0, true)
	if _held_item != null:
		var rect := Rect2(Vector2(26.0, 18.0), Vector2(56.0, 56.0))
		if _held_item.icon != null:
			draw_texture_rect(_held_item.icon, rect, false)
		else:
			draw_rect(rect, _held_item.placeholder_color)
			draw_rect(rect, Color.BLACK, false, 3.0)


func _on_selection_changed(item: ItemData) -> void:
	_held_item = item


func _on_device_changed(_device: InputManager.Device) -> void:
	# Переключились на геймпад — виртуальный курсор начинает там, где была мышь.
	_virtual_pos = position
	set_hover_text(_hover_label.text)
