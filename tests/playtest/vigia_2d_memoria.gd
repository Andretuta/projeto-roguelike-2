extends Node
## Memória de vídeo da arena do Vigia (mostrador_iv) com o corpo provisório (Corda-Curta a 1,8) e com o Vigia 2D (tiras de 512 px e
## relevos), na MESMA conta do robô (Performance.RENDER_TEXTURE_MEM_USED, que conta mipmaps sempre), como o jogo: VigiaArena.release()
## antes de montar a sala. Mede em 3 momentos: antes de tudo, com a sala montada e o Vigia acordado (só a tira de parado carregada) e
## depois de tocar TODAS as animações do Vigia (o pior caso: tudo na memória). Um processo por medida:
##   python tools/run_hidden.py --timeout 100 -- --windowed --resolution 1280x720 --rendering-driver opengl3 \
##       res://tests/playtest/vigia_2d_memoria.tscn -- --corpo=2d [--subida]
## --corpo=provisorio|2d. --subida: segura antes as peças da subida, como a cena de subida deixa na memória.

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const ANIMATIONS: Array[String] = ["idle", "andar", "aviso", "ataque", "dano", "morte"]

var _held: Array[Texture2D] = []


class QuietInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


func _ready() -> void:
	var body: String = "2d"
	var with_climb: bool = false
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--corpo="):
			body = argument.trim_prefix("--corpo=")
		elif argument == "--subida":
			with_climb = true
	if body == "provisorio":
		var file: Dictionary = GameData._read(Vigia.DATA_PATH)
		file["body"] = {"art": "corda_curta", "scale": 1.8, "height_px": 112.0}
	var before: float = _mem()
	if with_climb:
		_hold_climb_pieces()
	var after_climb: float = _mem()
	VigiaArena.release()
	var room: CombatRoom = (load(ROOM_SCENE) as PackedScene).instantiate()
	room.hero_input_source = QuietInput.new()
	room.room_id = "mostrador_iv"
	var built_at: int = Time.get_ticks_usec()
	add_child(room)
	var built_ms: float = float(Time.get_ticks_usec() - built_at) / 1000.0
	var frames: Array[float] = []
	var last: int = Time.get_ticks_usec()
	for _i: int in 14:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		frames.append(float(now - last) / 1000.0)
		last = now
	await get_tree().create_timer(2.5, true).timeout
	var boss: Vigia = null
	for enemy: Enemy in room.world.enemies:
		if enemy is Vigia:
			boss = enemy
	var awake: float = _mem()
	var worst: float = 0.0
	for value: float in frames:
		worst = maxf(worst, value)
	var load_ms: float = 0.0
	if boss != null and boss._sprite != null:
		var started: int = Time.get_ticks_usec()
		for animation: String in ANIMATIONS:
			boss._sprite.play_clock(animation, 0.0, Vector2.RIGHT)
			boss._sprite.play_clock(animation, 0.0, Vector2(0.0, -1.0))
		load_ms = float(Time.get_ticks_usec() - started) / 1000.0
	await get_tree().process_frame
	await get_tree().process_frame
	print("[memoria] corpo=%s subida=%s | antes de tudo %.2f MB, depois da subida %.2f MB, arena montada e Vigia acordado %.2f MB, com TODAS as animações do Vigia carregadas %.2f MB (robô) | montar a sala %.1f ms | pior dos 14 primeiros quadros %.1f ms | carregar as 6 animações de uma vez %.1f ms | arte do Vigia: %s, escala %.2f" % [
			body, with_climb, before, after_climb, awake, _mem(), built_ms, worst, load_ms,
			str(boss != null and boss._own_art), boss.art_scale if boss != null else -1.0])
	get_tree().quit(0)


func _mem() -> float:
	return Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0


func _hold_climb_pieces() -> void:
	for path: String in _files("res://assets/art/environment"):
		var file_name: String = path.get_file()
		if file_name.begins_with("env_fundo_") or file_name.begins_with("env_poco_") or file_name.begins_with("env_engrenagem_grande"):
			var texture: Texture2D = load(path) as Texture2D
			if texture != null:
				_held.append(texture)
	for texture: Texture2D in _held:
		var sprite: Sprite2D = Sprite2D.new()
		sprite.texture = texture
		sprite.scale = Vector2(0.01, 0.01)
		add_child(sprite)


func _files(folder: String) -> Array[String]:
	var found: Array[String] = []
	for sub: String in DirAccess.get_directories_at(folder):
		found.append_array(_files(folder + "/" + sub))
	for file_name: String in DirAccess.get_files_at(folder):
		if file_name.ends_with(".png"):
			found.append(folder + "/" + file_name)
	return found
