extends Node
## Звук игры: музыка, фон (эмбиент), эффекты, голоса и шёпоты-галлюцинации.
##
## Звуки ищутся ПО ИМЕНИ в папках assets/audio/<категория>/:
## - один файл:  assets/audio/sfx/pickup.ogg  (подходят .ogg, .wav, .mp3);
## - несколько вариантов: папка assets/audio/sfx/footstep/ с любыми файлами внутри —
##   каждый раз играет случайный (шаги, шёпоты).
## Нет файла — тишина; в отладке один раз пишем в вывод, какого звука не хватает.
## Список всех нужных звуков — assets/audio/README.md.
##
## Каналы (шины) громкости: Music, Ambience, SFX, Voice и Whispers (шёпоты с эффектами,
## идёт в Voice). Раскладка каналов — default_bus_layout.tres.

const ROOT := "res://assets/audio/"
const EXTENSIONS: PackedStringArray = ["ogg", "wav", "mp3"]
const SFX_POOL_SIZE := 8
const SILENT_DB := -40.0

## Микс: базовая громкость каждого вида звука в децибелах (0 — как в файле,
## -6 — примерно вдвое тише, -12 — вчетверо). Подкручивать громкость игры — здесь.
const MIX_SFX_DB := -9.0
const MIX_AMBIENCE_DB := -15.0
const MIX_MUSIC_DB := -8.0
const MIX_VOICE_DB := -2.0

const BUS_MUSIC := &"Music"
const BUS_AMBIENCE := &"Ambience"
const BUS_SFX := &"SFX"
const BUS_VOICE := &"Voice"
const BUS_WHISPERS := &"Whispers"

## Уже найденные звуки: путь → список вариантов.
var _cache: Dictionary[String, Array] = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _music_name: String = ""
var _ambience_name: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in SFX_POOL_SIZE:
		_sfx_players.append(_make_player(BUS_SFX))
	_music = _make_player(BUS_MUSIC)
	_ambience = _make_player(BUS_AMBIENCE)
	# Музыка и фон играют по кругу, даже если в файле не включён повтор.
	_music.finished.connect(_music.play)
	_ambience.finished.connect(_ambience.play)


## Короткий звук (шаг, подбор предмета, дверь...). pitch_variation — случайный разброс высоты.
func play_sfx(sound: String, volume_db: float = 0.0, pitch_variation: float = 0.0) -> void:
	var stream := _pick("sfx/" + sound)
	if stream == null:
		return
	var player := _free_sfx_player()
	player.stream = stream
	player.volume_db = volume_db + MIX_SFX_DB
	player.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	player.play()


## Реплика или голос (без эффектов).
func play_voice(sound: String, volume_db: float = 0.0) -> void:
	var stream := _pick("voice/" + sound)
	if stream == null:
		return
	var player := _make_player(BUS_VOICE)
	player.stream = stream
	player.volume_db = volume_db + MIX_VOICE_DB
	player.finished.connect(player.queue_free)
	player.play()


## Шёпот-галлюцинация: эхо и искажения, звучит с той стороны экрана, где screen_position.
func play_whisper(sound: String, screen_position: Vector2, volume_db: float = 0.0) -> void:
	var stream := _pick("voice/" + sound)
	if stream == null:
		return
	var player := AudioStreamPlayer2D.new()
	player.bus = BUS_WHISPERS
	player.stream = stream
	player.volume_db = volume_db + MIX_VOICE_DB
	player.pitch_scale = randf_range(0.85, 1.05)
	player.max_distance = 5000.0
	player.panning_strength = 1.5
	player.position = screen_position
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


## Сменить музыку с плавным переходом. Пустое имя — выключить.
func play_music(sound: String, fade: float = 2.0) -> void:
	if sound == _music_name:
		return
	_music_name = sound
	_crossfade(_music, "music/" + sound if not sound.is_empty() else "", fade, MIX_MUSIC_DB)


## Сменить фоновый звук (гул, ветер, тиканье часов...). Пустое имя — выключить.
func play_ambience(sound: String, fade: float = 2.0) -> void:
	if sound == _ambience_name:
		return
	_ambience_name = sound
	_crossfade(_ambience, "ambience/" + sound if not sound.is_empty() else "", fade, MIX_AMBIENCE_DB)


## Громкость канала: 0.0 — тишина, 1.0 — обычная.
func set_bus_volume(bus: StringName, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index >= 0:
		AudioServer.set_bus_volume_db(index, linear_to_db(clampf(linear, 0.0, 1.0)))


func get_bus_volume(bus: StringName) -> float:
	var index := AudioServer.get_bus_index(bus)
	return db_to_linear(AudioServer.get_bus_volume_db(index)) if index >= 0 else 0.0


# --- Внутреннее ------------------------------------------------------------------

func _make_player(bus: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player


func _free_sfx_player() -> AudioStreamPlayer:
	for player in _sfx_players:
		if not player.playing:
			return player
	return _sfx_players[0]


func _crossfade(player: AudioStreamPlayer, path: String, fade: float, target_db: float) -> void:
	var stream: AudioStream = _pick(path) if not path.is_empty() else null
	var tween := create_tween()
	if player.playing:
		tween.tween_property(player, "volume_db", SILENT_DB, fade * 0.5)
	tween.tween_callback(func() -> void:
		player.stream = stream
		if stream != null:
			player.volume_db = SILENT_DB
			player.play()
		else:
			player.stop())
	if stream != null:
		tween.tween_property(player, "volume_db", target_db, fade * 0.5)


## Случайный вариант звука по пути вида "sfx/footstep" (null — нет такого звука).
func _pick(path: String) -> AudioStream:
	var variants := _find_variants(path)
	if variants.is_empty():
		return null
	return variants.pick_random() as AudioStream


func _find_variants(path: String) -> Array:
	if _cache.has(path):
		return _cache[path]
	var variants: Array = []
	for extension in EXTENSIONS:
		var file := ROOT + path + "." + extension
		if ResourceLoader.exists(file):
			variants.append(load(file))
	var folder := ROOT + path + "/"
	if DirAccess.dir_exists_absolute(folder):
		for file_name in ResourceLoader.list_directory(folder):
			if file_name.get_extension().to_lower() in EXTENSIONS:
				variants.append(load(folder + file_name))
	if variants.is_empty() and OS.is_debug_build():
		print("Audio: нет звука «%s» — положите файл %s%s.ogg (или папку с вариантами)" % [path, ROOT, path])
	_cache[path] = variants
	return variants
