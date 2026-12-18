extends Node
## Прослойка платформы: всё, что зависит от того, где запущена игра
## (ПК, браузер, Яндекс Игры, Steam).
## Сейчас данные хранятся в локальных файлах (в браузере — в хранилище браузера).
## Позже сюда подключим Yandex Games SDK (облачные сохранения, реклама) —
## остальной код игры при этом менять не придётся.

const SAVE_DIR := "user://"
const SAVE_EXTENSION := ".sav"


## Игра запущена в браузере?
func is_web() -> bool:
	return OS.has_feature("web")


## Игра запущена на телефоне/планшете (в том числе в мобильном браузере)?
func is_mobile() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


## Сохранить текст под ключом. Возвращает true, если получилось.
func save_text(key: String, text: String) -> bool:
	var file := FileAccess.open(_path(key), FileAccess.WRITE)
	if file == null:
		push_error("Platform: не удалось записать «%s»: %s" % [key, error_string(FileAccess.get_open_error())])
		return false
	file.store_string(text)
	file.close()
	return true


## Прочитать текст по ключу. Пустая строка — если ничего нет.
func load_text(key: String) -> String:
	if not has_key(key):
		return ""
	return FileAccess.get_file_as_string(_path(key))


func has_key(key: String) -> bool:
	return FileAccess.file_exists(_path(key))


func _path(key: String) -> String:
	return SAVE_DIR + key + SAVE_EXTENSION
