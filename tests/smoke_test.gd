extends Node
## Автотест первой главы-прототипа: проходит всю цепочку кликами, как игрок.
## Запуск (из корня проекта):
##   "$GODOT" --headless --path . res://tests/smoke_test.tscn
## В конце печатает «SMOKE TEST: OK» или список ошибок (код выхода 1).

var _failures: Array[String] = []
var _main: Node = null


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var game_state: Node = GameState
	var inventory: Node = Inventory
	var save_system: Node = SaveSystem

	# Звуковая система находит файлы (один файл и папку с вариантами).
	_check(not Audio.call("_find_variants", "sfx/pickup").is_empty(), "звук pickup найден")
	_check(Audio.call("_find_variants", "sfx/footstep").size() >= 2, "варианты шагов найдены")
	_check(AudioServer.get_bus_index(&"Whispers") >= 0, "канал шёпотов есть")

	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(_main)
	await _wait(0.5)

	# 0. Заставка-пробуждение: прокликиваем до конца (нажатия ускоряют текст).
	_check(_main.get("_cutscene") != null, "в новой игре показывается заставка")
	var deadline := Time.get_ticks_msec() + 60000
	while _main.get("_cutscene") != null and Time.get_ticks_msec() < deadline:
		await _click_screen(Vector2(960, 540))
		await _wait(0.25)
	_check(_main.get("_cutscene") == null, "заставка закончилась")
	_check(game_state.call("has_flag", "intro_done"), "флаг заставки поставлен")
	await _wait_until(func() -> bool: return not _main.get("_busy"), 8.0)

	var location := _main.get("_location") as Location
	_check(location != null and location.name == "Room", "стартовая локация — комната")
	var player := _main.get("_player") as Player
	_check(player != null, "герой создан")
	_check(player != null and player.global_position.distance_to(location.get_spawn_position("bed")) < 2.0,
		"герой встал с кровати")

	# 1. Фонарик на столе: герой подходит и подбирает.
	await _click_object("Entities/Flashlight")
	await _wait_until(func() -> bool: return inventory.call("has_item", "flashlight"), 6.0)
	_check(inventory.call("has_item", "flashlight"), "фонарик подобран")

	# 2. Тумбочка → крупный план → батарейка.
	await _click_object("Entities/Nightstand")
	await _wait_until(func() -> bool: return _main.get("_closeup") != null, 6.0)
	var closeup := _main.get("_closeup") as Closeup
	_check(closeup != null, "крупный план тумбочки открылся")
	if closeup != null:
		await _wait(0.2)
		await _click_screen((closeup.get_node("Battery") as Interactable).get_screen_center())
		await _wait(0.2)
		_check(inventory.call("has_item", "battery"), "батарейка подобрана")
		await _click_screen(Vector2(100, 100))  # мимо панели — закрыть
		await _wait(0.2)
		_check(_main.get("_closeup") == null, "крупный план закрылся")

	# 3. Соединить фонарик и батарейку (через панель инвентаря).
	var flashlight: ItemData = inventory.call("get_item", "flashlight")
	var battery: ItemData = inventory.call("get_item", "battery")
	_check(inventory.call("try_combine", flashlight, battery), "фонарик + батарейка соединились")
	_check(inventory.call("has_item", "flashlight_on"), "есть рабочий фонарик")

	# 4. Посветить в тёмный угол → ключ.
	inventory.call("select", inventory.call("get_item", "flashlight_on"))
	await _click_object("Entities/DarkCorner")
	await _wait_until(func() -> bool: return inventory.call("has_item", "key"), 8.0)
	_check(inventory.call("has_item", "key"), "ключ найден в тёмном углу")

	# 5. Сохранение (слот 99 — тестовый).
	_check(save_system.call("save_game", 99), "сохранение записано")

	# 6. Открыть дверь ключом, потом пройти в коридор.
	inventory.call("select", inventory.call("get_item", "key"))
	await _click_object("Entities/Door")
	await _wait_until(func() -> bool: return game_state.call("has_flag", "room_door_unlocked"), 8.0)
	_check(game_state.call("has_flag", "room_door_unlocked"), "дверь открыта ключом")
	await _wait(0.3)
	await _click_object("Entities/Door")
	await _wait_until(func() -> bool:
		var loc := _main.get("_location") as Location
		return loc != null and loc.name == "Corridor", 8.0)
	await _wait(0.6)
	location = _main.get("_location") as Location
	_check(location != null and location.name == "Corridor", "перешли в коридор")

	# 7. Загрузка сохранения: снова комната, ключ в инвентаре, дверь заперта.
	_check(save_system.call("load_game", 99), "сохранение загружено")
	await _wait(1.2)
	location = _main.get("_location") as Location
	_check(location != null and location.name == "Room", "после загрузки — снова комната")
	_check(inventory.call("has_item", "key"), "после загрузки ключ в инвентаре")
	_check(not game_state.call("has_flag", "room_door_unlocked"), "после загрузки дверь снова заперта")
	_check(location != null and location.get_node_or_null("Entities/Flashlight") == null, "подобранный фонарик не появился снова")

	if _failures.is_empty():
		print("SMOKE TEST: OK")
	else:
		print("SMOKE TEST: FAILED")
		for failure in _failures:
			print("  - ", failure)
	get_tree().quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, what: String) -> void:
	print(("  [ok]   " if condition else "  [FAIL] ") + what)
	if not condition:
		_failures.append(what)


func _click_object(path: String) -> void:
	var location := _main.get("_location") as Location
	var obj := location.get_node_or_null(path) as Interactable
	if obj == null:
		_check(false, "объект %s найден" % path)
		return
	await _click_screen(obj.get_screen_center())


## Клик мышью в точке экрана — как настоящий.
func _click_screen(pos: Vector2) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = pos
		ev.global_position = pos
		get_viewport().push_input(ev, true)
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _wait_until(condition: Callable, timeout: float) -> void:
	var deadline := Time.get_ticks_msec() + int(timeout * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if condition.call():
			return
		await get_tree().process_frame
