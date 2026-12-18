extends Node
## Состояние игры: флаги сюжета, текущая локация, позиция героя.
## Также работает как «шина событий»: объекты просят показать текст,
## открыть крупный план или сменить локацию, а главная сцена (Main) это выполняет.

## Флаг изменился (например, «дверь открыта»).
signal flag_changed(flag: String, value: bool)
## Показать текст игроку.
signal message_requested(text: String)
## Открыть крупный план.
signal closeup_requested(scene: PackedScene)
## Перейти в другую локацию (spawn_id — имя точки появления в локации).
signal location_change_requested(location_path: String, spawn_id: String)

const START_LOCATION := "res://scenes/locations/room.tscn"
const START_SPAWN := "start"

var flags: Dictionary[String, bool] = {}
var current_location: String = START_LOCATION
var current_spawn: String = START_SPAWN
## Где стоит герой. Vector2.INF — «не задано», тогда героя ставим на точку появления.
var player_position: Vector2 = Vector2.INF


func set_flag(flag: String, value: bool = true) -> void:
	if has_flag(flag) == value:
		return
	flags[flag] = value
	flag_changed.emit(flag, value)


func has_flag(flag: String) -> bool:
	return flags.get(flag, false)


func show_message(text: String) -> void:
	if not text.is_empty():
		message_requested.emit(text)


func open_closeup(scene: PackedScene) -> void:
	if scene != null:
		closeup_requested.emit(scene)


func change_location(location_path: String, spawn_id: String) -> void:
	player_position = Vector2.INF
	location_change_requested.emit(location_path, spawn_id)


## Перезагрузить текущую локацию с сохранённой позицией героя (после загрузки сохранения).
func reload_location() -> void:
	location_change_requested.emit(current_location, current_spawn)


func reset() -> void:
	flags.clear()
	current_location = START_LOCATION
	current_spawn = START_SPAWN
	player_position = Vector2.INF


func to_dict() -> Dictionary:
	return {
		"flags": flags.duplicate(),
		"location": current_location,
		"spawn": current_spawn,
		"player_position": player_position,
	}


func from_dict(data: Dictionary) -> void:
	reset()
	var saved_flags: Dictionary = data.get("flags", {})
	for key: Variant in saved_flags:
		flags[str(key)] = saved_flags[key] == true
	current_location = str(data.get("location", START_LOCATION))
	current_spawn = str(data.get("spawn", START_SPAWN))
	var saved_position: Variant = data.get("player_position", Vector2.INF)
	if saved_position is Vector2:
		player_position = saved_position
