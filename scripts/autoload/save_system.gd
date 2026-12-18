extends Node
## Ручные сохранения по слотам.
## Само хранение идёт через Platform (сейчас файлы, на Яндекс Играх будет облако).

signal game_saved(slot: int)
signal game_loaded(slot: int)

const SAVE_VERSION := 1
const SLOT_COUNT := 3


func save_game(slot: int) -> bool:
	var data := {
		"version": SAVE_VERSION,
		"time": Time.get_datetime_string_from_system(),
		"state": GameState.to_dict(),
		"inventory": Inventory.to_ids(),
	}
	var ok := Platform.save_text(_key(slot), var_to_str(data))
	if ok:
		game_saved.emit(slot)
	return ok


func load_game(slot: int) -> bool:
	var text := Platform.load_text(_key(slot))
	if text.is_empty():
		return false
	var parsed: Variant = str_to_var(text)
	if not (parsed is Dictionary):
		push_error("SaveSystem: слот %d повреждён" % slot)
		return false
	var data: Dictionary = parsed
	GameState.from_dict(data.get("state", {}))
	Inventory.load_ids(data.get("inventory", []))
	game_loaded.emit(slot)
	GameState.reload_location()
	return true


func has_save(slot: int) -> bool:
	return Platform.has_key(_key(slot))


func _key(slot: int) -> String:
	return "save_slot_%d" % slot
