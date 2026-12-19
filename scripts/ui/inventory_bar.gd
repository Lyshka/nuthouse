extends PanelContainer
## Панель инвентаря внизу экрана. Крупные ячейки — удобно нажимать пальцем.
## Нажатие на ячейку:
## - ничего не выбрано → выбрать предмет (и показать его описание);
## - выбран этот же предмет → снять выбор;
## - выбран другой предмет → попробовать соединить их.

const MIN_SLOTS := 8
const SLOT_SIZE := Vector2(112.0, 112.0)
const SELECTED_TINT := Color(1.0, 0.82, 0.4)

@onready var _slots: HBoxContainer = $Slots


func _ready() -> void:
	# Перестраиваем ячейки отложенно: нажатая кнопка не должна удалять сама себя посреди нажатия.
	Inventory.changed.connect(_rebuild, CONNECT_DEFERRED)
	Inventory.selection_changed.connect(_on_selection_changed)
	_rebuild()


func _rebuild() -> void:
	for child in _slots.get_children():
		_slots.remove_child(child)
		child.queue_free()
	var count := maxi(MIN_SLOTS, Inventory.items.size())
	for i in count:
		var item: ItemData = Inventory.items[i] if i < Inventory.items.size() else null
		_slots.add_child(_make_slot(item))
	_on_selection_changed(Inventory.selected)


func _make_slot(item: ItemData) -> Button:
	var slot := Button.new()
	slot.custom_minimum_size = SLOT_SIZE
	slot.focus_mode = Control.FOCUS_NONE
	if item == null:
		slot.disabled = true
		return slot
	slot.set_meta("item", item)
	slot.add_to_group(VirtualCursor.MAGNET_GROUP)
	slot.pressed.connect(_on_slot_pressed.bind(item))

	var icon: Control
	if item.icon != null:
		var texture_rect := TextureRect.new()
		texture_rect.texture = item.icon
		texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon = texture_rect
	else:
		var color_rect := ColorRect.new()
		color_rect.color = item.placeholder_color
		icon = color_rect
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(icon)
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 20.0
	icon.offset_top = 12.0
	icon.offset_right = -20.0
	icon.offset_bottom = -36.0

	var label := Label.new()
	label.text = item.display_name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_font_size_override("font_size", 17)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(label)
	label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	label.offset_left = 4.0
	label.offset_top = -34.0
	label.offset_right = -4.0
	label.offset_bottom = -6.0
	return slot


func _on_slot_pressed(item: ItemData) -> void:
	var selected := Inventory.selected
	if selected == null:
		Audio.play_sfx("item_select")
		Inventory.select(item)
		GameState.show_message(item.description)
	elif selected == item:
		Audio.play_sfx("item_deselect")
		Inventory.deselect()
	elif Inventory.try_combine(selected, item):
		Audio.play_sfx("combine")
	else:
		Audio.play_sfx("wrong")
		GameState.show_message("Это не сочетается.")
		Inventory.deselect()


func _on_selection_changed(selected: ItemData) -> void:
	for slot in _slots.get_children():
		var is_selected: bool = selected != null and slot.has_meta("item") and slot.get_meta("item") == selected
		(slot as Button).modulate = SELECTED_TINT if is_selected else Color.WHITE
