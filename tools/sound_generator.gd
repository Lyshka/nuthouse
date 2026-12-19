extends SceneTree
## Генератор звуков Nuthouse: все звуки синтезируются программно, без чужих записей
## (никаких лицензий). Запуск из корня проекта:
##   "$GODOT" --headless --path . --script res://tools/sound_generator.gd
## Перезаписывает файлы в assets/audio/ (только .wav, которые создаёт сам).
## Хотите заменить звук настоящей записью — удалите .wav и положите свой файл с тем же именем.

const RATE := 44100
const OUT := "res://assets/audio/"

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 20261219
	_make_footsteps()
	_make_ui()
	_make_world()
	_make_intro()
	_make_ambience()
	_make_whispers()
	print("Звуки сгенерированы.")
	quit()


# ===================================================================== шаги и мир

func _make_footsteps() -> void:
	for i in 4:
		var n := _buf(0.32)
		# Глухой удар пятки + короткий скрип доски.
		_add(n, _filtered_noise(0.12, 260.0 + i * 40.0, 0.9, 38.0), 0.0)
		_add(n, _filtered_noise(0.08, 1400.0 + i * 200.0, 0.25, 55.0), 0.045)
		_add(n, _sine_sweep(95.0 - i * 6.0, 60.0, 0.12, 0.35, 30.0), 0.0)
		if i % 2 == 0:
			_add(n, _creak(0.14, 380.0 + i * 50.0, 0.06), 0.06)
		_save("sfx/footstep/step_%d" % (i + 1), _normalize(n, 0.55))


func _make_world() -> void:
	# Скрип открывающейся двери + щелчок замка.
	var door := _buf(1.4)
	_add(door, _click(0.35), 0.0)
	_add(door, _creak(1.1, 210.0, 0.6, 0.6), 0.12)
	_add(door, _filtered_noise(0.5, 400.0, 0.3, 4.0), 0.2)
	_save("sfx/door_open", _normalize(door, 0.7))

	# Решено (щелчок механизма + тихий «звон» облегчения).
	var solve := _buf(1.4)
	_add(solve, _click(0.9), 0.0)
	_add(solve, _click(0.6), 0.09)
	_add(solve, _bell(392.0, 1.2, 0.18), 0.18)
	_add(solve, _bell(587.0, 1.0, 0.12), 0.3)
	_save("sfx/solve", _normalize(solve, 0.6))

	# Подобрал предмет: шорох ткани/руки.
	var pickup := _buf(0.35)
	_add(pickup, _filtered_noise(0.25, 3000.0, 0.5, 14.0, 0.04), 0.0)
	_add(pickup, _click(0.25), 0.05)
	_save("sfx/pickup", _normalize(pickup, 0.5))

	# Не подходит: глухой стук.
	var wrong := _buf(0.4)
	_add(wrong, _sine_sweep(120.0, 70.0, 0.25, 0.8, 16.0), 0.0)
	_add(wrong, _filtered_noise(0.12, 300.0, 0.5, 30.0), 0.0)
	_save("sfx/wrong", _normalize(wrong, 0.5))

	# Крупный план: выдвинуть ящик / задвинуть.
	var open := _buf(0.7)
	_add(open, _filtered_noise(0.55, 900.0, 0.5, 5.0, 0.08), 0.0)
	_add(open, _creak(0.3, 520.0, 0.07), 0.1)
	_add(open, _click(0.4), 0.52)
	_save("sfx/closeup_open", _normalize(open, 0.5))
	var close := _buf(0.5)
	_add(close, _filtered_noise(0.3, 900.0, 0.5, 9.0, 0.03), 0.0)
	_add(close, _sine_sweep(140.0, 90.0, 0.1, 0.6, 30.0), 0.28)
	_add(close, _click(0.6), 0.28)
	_save("sfx/closeup_close", _normalize(close, 0.5))


func _make_ui() -> void:
	# Инвентарь: мягкие деревянные щелчки, соединение — «щёлк-щёлк» + отзвук.
	var select := _buf(0.2)
	_add(select, _bell(880.0, 0.15, 0.25), 0.0)
	_add(select, _click(0.3), 0.0)
	_save("sfx/item_select", _normalize(select, 0.35))
	var deselect := _buf(0.2)
	_add(deselect, _bell(660.0, 0.12, 0.2), 0.0)
	_save("sfx/item_deselect", _normalize(deselect, 0.3))
	var combine := _buf(0.9)
	_add(combine, _click(0.7), 0.0)
	_add(combine, _click(0.7), 0.12)
	_add(combine, _bell(523.0, 0.7, 0.2), 0.14)
	_add(combine, _bell(784.0, 0.6, 0.12), 0.2)
	_save("sfx/combine", _normalize(combine, 0.5))


func _make_intro() -> void:
	# Моргание: влажный короткий звук.
	var blink := _buf(0.12)
	_add(blink, _filtered_noise(0.08, 2200.0, 0.4, 50.0), 0.0)
	_save("sfx/blink", _normalize(blink, 0.25))
	# Резкий вдох при пробуждении + скрип кровати.
	var breath := _buf(1.6)
	var inhale := _filtered_noise(0.7, 1800.0, 0.7, 0.0, 0.25)
	_apply_envelope(inhale, 0.45, 0.25)
	_add(breath, inhale, 0.0)
	_add(breath, _creak(0.6, 170.0, 0.18, 0.4), 0.5)
	_save("sfx/wake_breath", _normalize(breath, 0.6))


# ===================================================================== фоновые звуки

func _make_ambience() -> void:
	# Темнота заставки: низкий гул + медленное сердцебиение + звон в ушах.
	var dark := _buf(12.0)
	_add(dark, _drone(12.0, 41.0, 0.22), 0.0)
	_add(dark, _tinnitus(12.0, 6200.0, 0.025), 0.0)
	var beat := 0.4
	while beat < 11.4:
		_add(dark, _heartbeat(), beat)
		beat += 1.05
	_save_loop("ambience/intro_dark", dark, 0.7)

	# Комната ночью: тихий «шум комнаты», тиканье часов, редкий скрип.
	var room := _buf(12.0)
	_add(room, _filtered_noise(12.0, 350.0, 0.12, 0.0), 0.0)
	var tick := 0.25
	var even := true
	while tick < 11.8:
		_add(room, _tick(even), tick)
		even = not even
		tick += 1.0
	_add(room, _creak(0.8, 160.0, 0.05, 0.3), 6.3)
	_save_loop("ambience/room_night", room, 0.5)

	# Коридор: гудение лампы дневного света (50 Гц и гармоники) + далёкий гул.
	var corridor := _buf(12.0)
	_add(corridor, _hum(12.0, 50.0, 0.18), 0.0)
	_add(corridor, _filtered_noise(12.0, 250.0, 0.2, 0.0), 0.0)
	_add(corridor, _tinnitus(12.0, 8000.0, 0.012), 0.0)
	_save_loop("ambience/corridor_hum", corridor, 0.5)


# ===================================================================== шёпоты

## Неразборчивое бормотание: «слоги» из шума с формантами, дыхание, придыхания.
func _make_whispers() -> void:
	for v in 8:
		var length := _rng.randf_range(1.4, 2.6)
		var n := _buf(length + 0.4)
		var t := 0.1
		while t < length:
			var syllable := _rng.randf_range(0.09, 0.22)
			_add(n, _whisper_syllable(syllable), t)
			t += syllable * 0.85 + _rng.randf_range(0.0, 0.04)
			if _rng.randf() < 0.08:
				t += _rng.randf_range(0.12, 0.25)
		_save("voice/whispers/whisper_%d" % (v + 1), _normalize(n, 0.6))
	# «Открой глаза»: три тяжёлых ударных слога, громче и ниже.
	var call := _buf(2.2)
	var at := 0.1
	for s in [0.28, 0.22, 0.45]:
		_add(call, _whisper_syllable(s, 0.75), at)
		_add(call, _sine_sweep(110.0, 80.0, s, 0.25, 2.0), at)
		at += s + 0.12
	_save("voice/wake_call", _normalize(call, 0.85))


func _whisper_syllable(dur: float, pitch: float = 1.0) -> PackedFloat32Array:
	# Шум через два «форманта» (полосовые фильтры) — так звучат гласные шёпотом.
	var vowels := [[700.0, 1200.0], [400.0, 2100.0], [550.0, 1700.0], [300.0, 900.0], [500.0, 2500.0]]
	var vowel: Array = vowels[_rng.randi() % vowels.size()]
	var f1: float = vowel[0] * pitch
	var f2: float = vowel[1] * pitch
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var b1 := _Bandpass.new(f1, 6.0)
	var b2 := _Bandpass.new(f2, 8.0)
	var hiss := _Bandpass.new(_rng.randf_range(4000.0, 6500.0), 2.0)
	var consonant := _rng.randf() < 0.6
	for i in n:
		var x := float(i) / n
		var white := _rng.randf_range(-1.0, 1.0)
		var env := sin(PI * x)
		var s := b1.process(white) * 0.9 + b2.process(white) * 0.6
		# Согласный звук (с, ш, т) в начале слога.
		if consonant and x < 0.3:
			s += hiss.process(white) * (1.0 - x / 0.3) * 1.2
		out[i] = s * env
	return out


# ===================================================================== кирпичики

func _buf(seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	return out


func _add(target: PackedFloat32Array, part: PackedFloat32Array, at_seconds: float) -> void:
	var offset := int(at_seconds * RATE)
	for i in part.size():
		var j := offset + i
		if j >= target.size():
			break
		target[j] += part[i]


## Шум через фильтр низких частот с затуханием (decay) и плавной атакой.
func _filtered_noise(dur: float, cutoff: float, vol: float, decay: float, attack: float = 0.002) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var a := clampf(TAU * cutoff / RATE, 0.0, 1.0)
	var y1 := 0.0
	var y2 := 0.0
	for i in n:
		var t := float(i) / RATE
		y1 += a * (_rng.randf_range(-1.0, 1.0) - y1)
		y2 += a * (y1 - y2)
		out[i] = y2 * vol * 4.0 * minf(1.0, t / attack) * exp(-decay * t)
	return out


func _sine_sweep(f0: float, f1: float, dur: float, vol: float, decay: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += TAU * lerpf(f0, f1, t / dur) / RATE
		out[i] = sin(phase) * vol * minf(1.0, t / 0.003) * exp(-decay * t)
	return out


## Скрип дерева: «рваная» пила с дрожащей частотой через резонанс.
func _creak(dur: float, freq: float, vol: float, wobble: float = 0.25) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var band := _Bandpass.new(freq * 3.0, 4.0)
	var jitter := 0.0
	for i in n:
		var x := float(i) / n
		jitter += 0.002 * (_rng.randf_range(-1.0, 1.0) - jitter)
		var f := freq * (1.0 + sin(x * 9.0) * wobble * 0.3 + jitter * 20.0)
		phase += f / RATE
		var saw := fmod(phase, 1.0) * 2.0 - 1.0
		# Скрип «рвётся»: то есть, то нет.
		var stick := 1.0 if fmod(phase * 0.13, 1.0) < 0.75 else 0.2
		out[i] = band.process(saw) * stick * vol * 3.0 * sin(PI * x)
	return out


func _click(vol: float) -> PackedFloat32Array:
	var out := _filtered_noise(0.03, 4000.0, vol, 160.0, 0.0005)
	_add(out, _sine_sweep(1800.0, 900.0, 0.02, vol * 0.3, 200.0), 0.0)
	return out


func _bell(freq: float, dur: float, vol: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var s := sin(TAU * freq * t) + sin(TAU * freq * 2.76 * t) * 0.3 + sin(TAU * freq * 5.4 * t) * 0.1
		out[i] = s * vol * minf(1.0, t / 0.004) * exp(-5.0 * t / dur)
	return out


func _heartbeat() -> PackedFloat32Array:
	var out := _buf(0.6)
	_add(out, _sine_sweep(62.0, 40.0, 0.18, 0.9, 14.0), 0.0)
	_add(out, _filtered_noise(0.1, 150.0, 0.5, 30.0), 0.0)
	_add(out, _sine_sweep(55.0, 38.0, 0.16, 0.6, 16.0), 0.26)
	return out


func _tick(even: bool) -> PackedFloat32Array:
	var out := _filtered_noise(0.03, 5000.0 if even else 4200.0, 0.12, 180.0, 0.0005)
	_add(out, _bell(2400.0 if even else 2100.0, 0.05, 0.03), 0.0)
	return out


func _drone(dur: float, freq: float, vol: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var y := 0.0
	for i in n:
		var t := float(i) / RATE
		y += 0.004 * (_rng.randf_range(-1.0, 1.0) - y)
		var swell := 0.75 + 0.25 * sin(TAU * t / 6.0)
		var s := sin(TAU * freq * t) * 0.6 + sin(TAU * freq * 1.5 * t + sin(t)) * 0.25 + sin(TAU * freq * 0.5 * t) * 0.3
		out[i] = (s + y * 6.0) * vol * swell
	return out


func _hum(dur: float, freq: float, vol: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var flicker := 1.0 + 0.15 * sin(TAU * 0.7 * t) * sin(TAU * 0.23 * t)
		var s := 0.0
		for h in range(1, 8):
			s += sin(TAU * freq * 2.0 * h * t) / (h * 1.3)
		out[i] = s * vol * 0.4 * flicker
	return out


func _tinnitus(dur: float, freq: float, vol: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		out[i] = sin(TAU * freq * t + 3.0 * sin(TAU * 0.2 * t)) * vol * (0.6 + 0.4 * sin(TAU * t / 5.0))
	return out


func _apply_envelope(samples: PackedFloat32Array, attack: float, release: float) -> void:
	var n := samples.size()
	for i in n:
		var t := float(i) / RATE
		var left := float(n - i) / RATE
		samples[i] *= minf(1.0, t / attack) * minf(1.0, left / release)


func _normalize(samples: PackedFloat32Array, peak: float) -> PackedFloat32Array:
	var m := 0.0
	for s in samples:
		m = maxf(m, absf(s))
	if m > 0.0:
		for i in samples.size():
			samples[i] = samples[i] / m * peak
	return samples


func _save(path: String, samples: PackedFloat32Array) -> void:
	_write(path, samples, false)


## Фоновый звук, который повторяется по кругу без щелчка на стыке.
func _save_loop(path: String, samples: PackedFloat32Array, peak: float) -> void:
	var fade := int(0.6 * RATE)
	var n := samples.size()
	# Конец плавно перетекает в начало.
	for i in fade:
		var k := float(i) / fade
		samples[i] = samples[i] * k + samples[n - fade + i] * (1.0 - k)
	samples.resize(n - fade)
	_write(path, _normalize(samples, peak), true)


func _write(path: String, samples: PackedFloat32Array, loop: bool) -> void:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = samples.size()
	var file := OUT + path + ".wav"
	DirAccess.make_dir_recursive_absolute(file.get_base_dir())
	var err := wav.save_to_wav(file)
	if err != OK:
		print("ОШИБКА сохранения ", path, ": ", error_string(err))


## Полосовой фильтр (резонанс на частоте) — для формант шёпота и скрипа.
class _Bandpass:
	var _b0: float
	var _a1: float
	var _a2: float
	var _x1 := 0.0
	var _x2 := 0.0
	var _y1 := 0.0
	var _y2 := 0.0

	func _init(freq: float, q: float) -> void:
		var w := TAU * freq / RATE
		var alpha := sin(w) / (2.0 * q)
		var a0 := 1.0 + alpha
		_b0 = alpha / a0
		_a1 = -2.0 * cos(w) / a0
		_a2 = (1.0 - alpha) / a0

	func process(x: float) -> float:
		var y := _b0 * x - _b0 * _x2 - _a1 * _y1 - _a2 * _y2
		_x2 = _x1
		_x1 = x
		_y2 = _y1
		_y1 = y
		return y
