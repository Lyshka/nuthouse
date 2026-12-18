extends Node
## Инвентарь героя: какие предметы есть, какой выбран, комбинирование предметов.

## Список предметов изменился.
signal changed
## Выбран другой предмет (null — выбор снят).
signal selection_changed(item: ItemData)
## Два предмета соединились в новый.
signal combined(result: ItemData)

## Папка с предметами. Файл предмета называется так же, как его id.
const ITEMS_DIR := "res://assets/items/"
## Список рецептов «предмет + предмет = новый предмет».
const RECIPE_BOOK_PATH := "res://assets/items/recipes.tres"

var items: Array[ItemData] = []
var selected: ItemData = null

var _recipes: Array[ItemRecipe] = []


func _ready() -> void:
	var book := load(RECIPE_BOOK_PATH) as RecipeBook
	if book != null:
		_recipes = book.recipes
	else:
		push_warning("Inventory: не найден список рецептов %s" % RECIPE_BOOK_PATH)


func add_item(item: ItemData) -> void:
	if item == null or has_item(item.id):
		return
	items.append(item)
	changed.emit()


func remove_item(item_id: String) -> void:
	for i in items.size():
		if items[i].id == item_id:
			if selected == items[i]:
				deselect()
			items.remove_at(i)
			changed.emit()
			return


func has_item(item_id: String) -> bool:
	return items.any(func(item: ItemData) -> bool: return item.id == item_id)


func get_item(item_id: String) -> ItemData:
	for item in items:
		if item.id == item_id:
			return item
	return null


func select(item: ItemData) -> void:
	if selected == item:
		return
	selected = item
	selection_changed.emit(item)


func deselect() -> void:
	if selected == null:
		return
	selected = null
	selection_changed.emit(null)


func find_recipe(a: ItemData, b: ItemData) -> ItemRecipe:
	for recipe in _recipes:
		if recipe.matches(a, b):
			return recipe
	return null


## Попробовать соединить два предмета. true — если получилось.
func try_combine(a: ItemData, b: ItemData) -> bool:
	var recipe := find_recipe(a, b)
	if recipe == null:
		return false
	deselect()
	remove_item(a.id)
	remove_item(b.id)
	add_item(recipe.result)
	GameState.show_message(recipe.text)
	combined.emit(recipe.result)
	return true


## Для сохранений: список id предметов.
func to_ids() -> Array[String]:
	var ids: Array[String] = []
	for item in items:
		ids.append(item.id)
	return ids


## Для загрузки: восстановить предметы по списку id.
func load_ids(ids: Array) -> void:
	selected = null
	items.clear()
	for id: Variant in ids:
		var item := load(ITEMS_DIR + str(id) + ".tres") as ItemData
		if item != null:
			items.append(item)
		else:
			push_warning("Inventory: предмет «%s» не найден" % str(id))
	changed.emit()
	selection_changed.emit(null)
