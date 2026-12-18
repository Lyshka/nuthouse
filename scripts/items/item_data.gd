class_name ItemData
extends Resource
## Описание предмета инвентаря.
## Каждый предмет — отдельный файл .tres в assets/items/.
## ВАЖНО: имя файла должно совпадать с id (по нему предмет грузится из сохранения).

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Картинка предмета. Пока её нет — рисуется квадрат цвета placeholder_color.
@export var icon: Texture2D
@export var placeholder_color: Color = Color(0.7, 0.7, 0.7)
