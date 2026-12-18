extends PanelContainer
## Строка с текстом вверху экрана (осмотр предметов, реплики героя).
## Сама прячется через время, зависящее от длины текста.

const MIN_TIME := 2.5
const MAX_TIME := 8.0
const SECONDS_PER_CHAR := 0.06

var _hide_at_msec: int = 0

@onready var _label: Label = $Label


func _ready() -> void:
	visible = false
	GameState.message_requested.connect(show_message)


func show_message(text: String) -> void:
	_label.text = text
	visible = true
	reset_size()
	var seconds := clampf(1.5 + text.length() * SECONDS_PER_CHAR, MIN_TIME, MAX_TIME)
	_hide_at_msec = Time.get_ticks_msec() + int(seconds * 1000.0)


func _process(_delta: float) -> void:
	if visible and Time.get_ticks_msec() >= _hide_at_msec:
		visible = false
