class_name IntroCutscene
extends CanvasLayer
## Начало игры: герой лежит в кровати, мы видим его глазами.
## 1) Темнота, вокруг шепчут голоса (слуховые галлюцинации), герой думает, что спит.
## 2) Громкий голос — и глаза открываются: веки, размытие, моргание, потолок.
## 3) Мысли героя — сигнал finished, дальше Main показывает героя от третьего лица.
## Нажатие — ускорить текст. «back» (Esc / B) — пропустить всю заставку.
## Все тексты — в полях сцены (инспектор), их можно менять без кода.

signal finished

## Шёпоты голосов, появляются по порядку в случайных местах экрана.
@export var voices: PackedStringArray = PackedStringArray()
## Мысли героя, пока он думает, что спит (между ними звучат голоса).
@export var thoughts_asleep: PackedStringArray = PackedStringArray()
## Громкий голос, после которого открываются глаза.
@export var wake_call: String = "ОТКРОЙ ГЛАЗА."
## Мысли героя после пробуждения.
@export var thoughts_awake: PackedStringArray = PackedStringArray()

@export_group("Звуки")
## Фон в темноте (гул, сердцебиение) — assets/audio/ambience/<имя>.
@export var ambience_dark: String = "intro_dark"
## Шёпоты — assets/audio/voice/<имя>/ (папка с вариантами, каждый раз случайный).
@export var whispers_sound: String = "whispers"
## Громкий голос «открой глаза» — assets/audio/voice/<имя>.
@export var wake_call_sound: String = "wake_call"
## Моргание — assets/audio/sfx/<имя>.
@export var blink_sound: String = "blink"
## Звук, когда глаза открылись (вдох, скрип кровати) — assets/audio/sfx/<имя>.
@export var wake_sound: String = "wake_breath"

@export_group("Темп")
@export var seconds_per_char_typing: float = 0.035
@export var seconds_per_char_reading: float = 0.045
@export var pause_between_voices: float = 1.3

var _skipping: bool = false
var _advance_requested: bool = false
var _time: float = 0.0
var _eyes: ShaderMaterial = null
var _eyes_tween: Tween = null

@onready var _pov_viewport: SubViewport = $POVViewport
@onready var _figure: CanvasItem = $POVViewport/POV/Figure
@onready var _view: TextureRect = $View
@onready var _voices: Control = $Voices
@onready var _monologue: Label = $Monologue


func _ready() -> void:
	_view.texture = _pov_viewport.get_texture()
	_eyes = _view.material as ShaderMaterial
	var screen := get_viewport().get_visible_rect().size
	# Лёгкое покачивание «взгляда» — чуть увеличиваем картинку, чтобы не были видны края.
	_view.pivot_offset = screen / 2.0
	_view.scale = Vector2(1.04, 1.04)
	_monologue.text = ""
	_set_eyes(0.0, 1.0)


func _process(delta: float) -> void:
	_time += delta
	_view.rotation = sin(_time * 0.5) * 0.006
	# Голоса мелко дрожат.
	for voice in _voices.get_children():
		if voice is Label and voice.has_meta("base"):
			var base: Vector2 = voice.get_meta("base")
			(voice as Label).position = base + Vector2(randf_range(-2.0, 2.0), randf_range(-2.0, 2.0))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back"):
		get_viewport().set_input_as_handled()
		_skip()
	elif event is InputEventMouseButton and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_advance_requested = true


## Проиграть заставку целиком. Можно ждать через await.
func play() -> void:
	Audio.play_ambience(ambience_dark, 3.0)
	await _wait(1.0)
	var voice_index := 0
	for i in thoughts_asleep.size():
		var voices_before := 1 if i == 0 else 2
		for j in voices_before:
			if voice_index < voices.size():
				_spawn_voice(voices[voice_index])
				voice_index += 1
				await _wait(pause_between_voices)
		await _say(thoughts_asleep[i])
	# Оставшиеся голоса — быстрее, наперебой.
	while voice_index < voices.size():
		_spawn_voice(voices[voice_index])
		voice_index += 1
		await _wait(0.5)
	await _wait(0.8)
	_spawn_voice(wake_call, true)
	await _wait(1.8)
	_clear_voices()
	await _open_eyes()
	for thought in thoughts_awake:
		await _say(thought)
	await _wait(0.4)
	finished.emit()


func _open_eyes() -> void:
	_play_sfx(wake_sound)
	await _eyes_to(0.22, 1.0, 1.4)
	await _wait(0.9)
	_play_sfx(blink_sound)
	await _eyes_to(0.0, 1.0, 0.18)
	# Пока моргал — фигура в углу исчезла.
	_figure.visible = false
	await _wait(0.7)
	await _eyes_to(0.45, 0.6, 0.9)
	await _wait(0.4)
	_play_sfx(blink_sound)
	await _eyes_to(0.12, 0.6, 0.25)
	await _wait(0.3)
	await _eyes_to(1.4, 0.0, 2.2)


func _play_sfx(sound: String) -> void:
	if not _skipping:
		Audio.play_sfx(sound)


func _skip() -> void:
	if _eyes_tween != null:
		_eyes_tween.kill()
	_skipping = true
	_clear_voices()
	_monologue.text = ""
	_figure.visible = false
	_set_eyes(1.4, 0.0)


# --- Вспомогательное ----------------------------------------------------------

## Подождать. can_advance — нажатие игрока прерывает ожидание.
func _wait(seconds: float, can_advance: bool = false) -> void:
	_advance_requested = false
	var end_msec := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end_msec and not _skipping:
		if can_advance and _advance_requested:
			return
		await get_tree().process_frame


## Мысль героя внизу экрана: печатается по буквам, потом исчезает.
func _say(text: String) -> void:
	if _skipping:
		return
	_monologue.text = text
	_monologue.visible_ratio = 0.0
	var type_time := text.length() * seconds_per_char_typing
	var typing := create_tween()
	typing.tween_property(_monologue, "visible_ratio", 1.0, type_time)
	await _wait(type_time, true)
	typing.kill()
	_monologue.visible_ratio = 1.0
	await _wait(1.4 + text.length() * seconds_per_char_reading, true)
	_monologue.text = ""


func _spawn_voice(text: String, loud: bool = false) -> void:
	if _skipping:
		return
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 60 if loud else randi_range(28, 40))
	label.add_theme_color_override("font_color", Color(0.85, 0.25, 0.25) if loud else Color(0.8, 0.74, 0.78))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	_voices.add_child(label)
	label.reset_size()
	var screen := get_viewport().get_visible_rect().size
	var base: Vector2
	if loud:
		base = (screen - label.size) / 2.0 - Vector2(0.0, 80.0)
	else:
		base = Vector2(
			randf_range(120.0, maxf(130.0, screen.x - 120.0 - label.size.x)),
			randf_range(120.0, screen.y * 0.62))
	label.set_meta("base", base)
	label.position = base
	# Шёпот звучит с той стороны экрана, где появилась надпись.
	Audio.play_whisper(wake_call_sound if loud else whispers_sound, base + label.size / 2.0, 4.0 if loud else 0.0)
	label.modulate.a = 0.0
	var tween := label.create_tween()
	tween.tween_property(label, "modulate:a", 0.85, 0.6)
	tween.tween_interval(2.5 if loud else 1.8)
	tween.tween_property(label, "modulate:a", 0.0, 1.2)
	tween.tween_callback(label.queue_free)


func _clear_voices() -> void:
	for voice in _voices.get_children():
		voice.queue_free()


func _eyes_to(open_amount: float, blur_amount: float, seconds: float) -> void:
	if _skipping:
		_set_eyes(open_amount, blur_amount)
		return
	_eyes_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_eyes_tween.tween_property(_eyes, "shader_parameter/open_amount", open_amount, seconds)
	_eyes_tween.tween_property(_eyes, "shader_parameter/blur_amount", blur_amount, seconds)
	await _wait(seconds)


func _set_eyes(open_amount: float, blur_amount: float) -> void:
	_eyes.set_shader_parameter("open_amount", open_amount)
	_eyes.set_shader_parameter("blur_amount", blur_amount)
