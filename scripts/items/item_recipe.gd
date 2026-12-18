class_name ItemRecipe
extends Resource
## Рецепт: предмет A + предмет B = результат (порядок не важен).
## Оба исходных предмета пропадают из инвентаря.

@export var item_a: ItemData
@export var item_b: ItemData
@export var result: ItemData
## Текст, который увидит игрок после соединения.
@export_multiline var text: String = ""


func matches(a: ItemData, b: ItemData) -> bool:
	if item_a == null or item_b == null or a == null or b == null:
		return false
	return (a.id == item_a.id and b.id == item_b.id) or (a.id == item_b.id and b.id == item_a.id)
