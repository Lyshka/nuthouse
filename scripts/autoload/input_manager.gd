extends Node
## Определяет, чем сейчас играют: мышь, тач или геймпад — и переключается на лету
## по последнему использованному устройству.
## Хранит позицию указателя (мышь или виртуальный курсор геймпада).

enum Device { MOUSE, TOUCH, GAMEPAD }

signal device_changed(device: Device)

## Метка для «искусственных» событий мыши, которые создаёт виртуальный курсор геймпада.
const VIRTUAL_DEVICE_ID := 4242
## Так Godot помечает события мыши, созданные из касаний экрана.
const EMULATED_DEVICE_ID := -1
const STICK_THRESHOLD := 0.5
const MOUSE_MOVE_THRESHOLD := 3.0

var device: Device = Device.MOUSE
## Позиция указателя на экране (для подсветки объектов под курсором).
var pointer_position: Vector2 = Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if Platform.is_mobile():
		device = Device.TOUCH


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_set_device(Device.TOUCH)
	elif event is InputEventMouse:
		if event.device == VIRTUAL_DEVICE_ID or event.device == EMULATED_DEVICE_ID:
			return
		var motion := event as InputEventMouseMotion
		if motion != null and motion.relative.length() < MOUSE_MOVE_THRESHOLD:
			return
		_set_device(Device.MOUSE)
	elif event is InputEventJoypadButton:
		if (event as InputEventJoypadButton).pressed:
			_set_device(Device.GAMEPAD)
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) > STICK_THRESHOLD:
			_set_device(Device.GAMEPAD)


func is_gamepad() -> bool:
	return device == Device.GAMEPAD


func is_touch() -> bool:
	return device == Device.TOUCH


func _set_device(new_device: Device) -> void:
	if device == new_device:
		return
	device = new_device
	# С геймпадом системный курсор прячем — рисуем свой виртуальный.
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if device == Device.GAMEPAD else Input.MOUSE_MODE_VISIBLE
	device_changed.emit(device)
