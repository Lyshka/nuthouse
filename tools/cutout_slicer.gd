extends SceneTree
## Нарезка листа с частями персонажа на отдельные картинки с прозрачным фоном.
##
## Лист — картинка, где части тела нарисованы отдельно друг от друга на ровном фоне.
## Фон определяется по углам и «заливкой» от краёв убирается (с мягким краем).
## Каждый оставшийся «остров» сохраняется в свой PNG, слева направо: part_1.png, part_2.png...
##
## Запуск (из корня проекта):
##   "$GODOT" --headless --path . --script res://tools/cutout_slicer.gd -- <лист.png> <папка_вывода> [масштаб]
## Масштаб — во сколько раз уменьшить части (например 0.35). По умолчанию 1.

## Цвет ближе этого к фону — точно фон (полностью прозрачный).
const TOL_LOW := 0.06
## Дальше этого — точно рисунок. Между порогами — полупрозрачный край.
const TOL_HIGH := 0.16
## Острова меньше этой доли от площади листа — мусор, пропускаем.
const MIN_AREA_FRACTION := 0.002
const PADDING := 6


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("Нужно: <лист.png> <папка_вывода> [масштаб]")
		quit(1)
		return
	var scale_factor := float(args[2]) if args.size() > 2 else 1.0
	var image := Image.load_from_file(args[0])
	if image == null:
		push_error("Не удалось открыть " + args[0])
		quit(1)
		return
	image.convert(Image.FORMAT_RGBA8)
	_remove_background(image)
	var count := _save_islands(image, args[1], scale_factor)
	print("Нарезано частей: %d" % count)
	quit(0)


## Средний цвет четырёх углов (квадраты 16×16).
func _background_color(image: Image) -> Color:
	var w := image.get_width()
	var h := image.get_height()
	var sum := Color(0, 0, 0, 0)
	var n := 0
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(w - 16, 0), Vector2i(0, h - 16), Vector2i(w - 16, h - 16)]:
		for y in 16:
			for x in 16:
				sum += image.get_pixel(corner.x + x, corner.y + y)
				n += 1
	return sum / float(n)


## Заливка от краёв: всё похожее на фон становится прозрачным.
func _remove_background(image: Image) -> void:
	var w := image.get_width()
	var h := image.get_height()
	var bg := _background_color(image)
	var data := image.get_data()
	var visited := PackedByteArray()
	visited.resize(w * h)
	var queue := PackedInt32Array()
	for x in w:
		queue.append(x)
		queue.append((h - 1) * w + x)
	for y in h:
		queue.append(y * w)
		queue.append(y * w + w - 1)
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		if visited[i] != 0:
			continue
		visited[i] = 1
		var p := i * 4
		var dist := maxf(maxf(absf(data[p] / 255.0 - bg.r), absf(data[p + 1] / 255.0 - bg.g)), absf(data[p + 2] / 255.0 - bg.b))
		if dist >= TOL_HIGH:
			continue
		var alpha := clampf((dist - TOL_LOW) / (TOL_HIGH - TOL_LOW), 0.0, 1.0)
		data[p + 3] = int(alpha * 255.0)
		var x := i % w
		var y := i / w
		if x > 0: queue.append(i - 1)
		if x < w - 1: queue.append(i + 1)
		if y > 0: queue.append(i - w)
		if y < h - 1: queue.append(i + w)
		# Очередь чистим кусками, чтобы не разрасталась.
		if head > 1_000_000:
			queue = queue.slice(head)
			head = 0
	image.set_data(w, h, false, Image.FORMAT_RGBA8, data)


## Найти острова непрозрачных пикселей и сохранить каждый в отдельный файл.
func _save_islands(image: Image, out_dir: String, scale_factor: float) -> int:
	var w := image.get_width()
	var h := image.get_height()
	var data := image.get_data()
	var label := PackedInt32Array()
	label.resize(w * h)
	var boxes: Array[Rect2i] = []
	var areas: Array[int] = []
	for start in w * h:
		if label[start] != 0 or data[start * 4 + 3] < 128:
			continue
		var id := boxes.size() + 1
		var box := Rect2i(start % w, start / w, 1, 1)
		var area := 0
		var stack := PackedInt32Array([start])
		label[start] = id
		while not stack.is_empty():
			var i := stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			area += 1
			var x := i % w
			var y := i / w
			box = box.expand(Vector2i(x, y))
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					var nx: int = x + dx
					var ny: int = y + dy
					if nx < 0 or ny < 0 or nx >= w or ny >= h:
						continue
					var j := ny * w + nx
					if label[j] == 0 and data[j * 4 + 3] >= 128:
						label[j] = id
						stack.append(j)
		boxes.append(box)
		areas.append(area)
	var keep: Array[Rect2i] = []
	for k in boxes.size():
		if areas[k] >= int(w * h * MIN_AREA_FRACTION):
			var b := boxes[k]
			keep.append(Rect2i(b.position, b.size + Vector2i.ONE).grow(PADDING).intersection(Rect2i(0, 0, w, h)))
	keep.sort_custom(func(a: Rect2i, b: Rect2i) -> bool: return a.position.x < b.position.x)
	DirAccess.make_dir_recursive_absolute(out_dir)
	for k in keep.size():
		var part := image.get_region(keep[k])
		if not is_equal_approx(scale_factor, 1.0):
			part.resize(maxi(1, int(part.get_width() * scale_factor)), maxi(1, int(part.get_height() * scale_factor)), Image.INTERPOLATE_LANCZOS)
		var path := out_dir.path_join("part_%d.png" % (k + 1))
		part.save_png(path)
		print("%s  %dx%d (на листе: %s)" % [path, part.get_width(), part.get_height(), keep[k]])
	return keep.size()
