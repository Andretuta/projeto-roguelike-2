extends Node
## Memória de vídeo e quadro mais lento da arena do Vigia (mostrador_iv) com o atlas 3D v3 de QA e com o corpo provisório de hoje,
## SEM trocar nada oficial (Programador de Inimigos e Projéteis, 02/12/2026). Um processo por medida:
##   python tools/run_hidden.py --timeout 100 -- --windowed --resolution 1280x720 --rendering-driver opengl3 \
##       res://tests/playtest/vigia_memoria.tscn -- --modo=3d [--subida]
## --modo=hoje|3d: o corpo (Corda-Curta a 1,8 ou o atlas do Vigia lido da pasta de QA, só em memória, sem mipmaps).
## --subida: antes da sala, carrega e SEGURA as peças da subida (env_fundo_*, env_poco_*, env_engrenagem_grande: o grupo "subida" do
## robô), como a cena de subida deixa na memória; sem a opção = a arena com as peças da subida liberadas.
## Como o jogo: VigiaArena.release() antes de montar a sala (solta Corda-Curta, Atirador, Tique e o tiro; o herói fica).
## Conta do robô: Performance.RENDER_TEXTURE_MEM_USED (conta toda textura como se tivesse mipmaps). Conta real: bytes dos atlas.

const QA_DIR: String = "res://production/qa/tripo-inimigos/vigia/render/atlas/"
const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"

var _held: Array[Texture2D] = []


class QuietInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


func _ready() -> void:
	var mode: String = "3d"
	var with_climb: bool = false
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--modo="):
			mode = argument.trim_prefix("--modo=")
		elif argument == "--subida":
			with_climb = true
	var before: float = _mem()
	var read_ms: float = 0.0
	var real_bytes: float = 0.0
	if mode == "3d":
		var started: int = Time.get_ticks_usec()
		real_bytes += _inject("vigia", QA_DIR + "char_vigia_atlas_unico")
		real_bytes += _inject("vigia_cabeca_f2", QA_DIR + "char_vigia_cabeca_f2_atlas_unico")
		read_ms = float(Time.get_ticks_usec() - started) / 1000.0
		var file: Dictionary = GameData._read(Vigia.DATA_PATH)
		file["body"] = {"art": "vigia", "scale": 1.0, "height_px": 300.0,
				"fallback": {"art": "corda_curta", "scale": 1.8, "height_px": 112.0}}
	if with_climb:
		_hold_climb_pieces()
	var after_climb: float = _mem()
	var freed: Dictionary = VigiaArena.release()
	var room: CombatRoom = (load(ROOM_SCENE) as PackedScene).instantiate()
	room.hero_input_source = QuietInput.new()
	room.room_id = "mostrador_iv"
	var built_at: int = Time.get_ticks_usec()
	add_child(room)
	var built_ms: float = float(Time.get_ticks_usec() - built_at) / 1000.0
	var frames: Array[float] = []
	var last: int = Time.get_ticks_usec()
	for index: int in 14:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		frames.append(float(now - last) / 1000.0)
		last = now
	await get_tree().create_timer(2.5, true).timeout
	var boss: Vigia = null
	for enemy: Enemy in room.world.enemies:
		if enemy is Vigia:
			boss = enemy
	var own_art: bool = boss != null and boss._own_art and boss._sprite != null and not boss._sprite._atlas.is_empty()
	var worst: float = 0.0
	var worst_at: int = 0
	for index: int in frames.size():
		if frames[index] > worst:
			worst = frames[index]
			worst_at = index
	print("[memoria] modo=%s subida=%s corpo_3d=%s | antes de tudo %.2f MB, depois da subida %.2f MB, arena montada %.2f MB (robô) | atlas lido e criado %.0f ms, real %.2f MB | montar a sala %.1f ms | pior quadro nos 14 primeiros %.1f ms (o %dº) | liberou %s" % [
			mode, with_climb, own_art, before, after_climb, _mem(), read_ms, real_bytes / 1048576.0, built_ms, worst, worst_at + 1, str(freed)])
	var used: Array[String] = []
	for path: String in _files("res://assets/art/environment"):
		var file_name: String = path.get_file()
		if file_name.begins_with("env_fundo_") or file_name.begins_with("env_poco_") or file_name.begins_with("env_engrenagem_grande"):
			used.append("%s=%s" % [file_name, "na memoria" if ResourceLoader.has_cached(path) else "fora"])
	print("[memoria] pecas do grupo subida na arena: %s" % ", ".join(used))
	print("[memoria] quadros (ms): %s" % ", ".join(frames.map(func(v: float) -> String: return "%.1f" % v)))
	get_tree().quit(0)


func _mem() -> float:
	return Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0


# Lê o atlas da pasta de QA e o põe no cache do ActorSprite (a conferência do jogo decide). Devolve os bytes reais (RGBA8).
func _inject(art: String, path: String) -> float:
	var data: Dictionary = GameData.load_json(path + ".json")
	var color: Image = Image.load_from_file(ProjectSettings.globalize_path(path + ".png"))
	var bytes: float = float(color.get_width() * color.get_height() * 4)
	var normal: Texture2D = null
	if FileAccess.file_exists(path + "_n.png"):
		var normal_image: Image = Image.load_from_file(ProjectSettings.globalize_path(path + "_n.png"))
		bytes += float(normal_image.get_width() * normal_image.get_height() * 3)
		normal = ImageTexture.create_from_image(normal_image)
	var texture: Texture2D = ImageTexture.create_from_image(color)
	var atlas: Dictionary = {"color": texture, "normal": normal, "size": texture.get_size(), "animations": EnemyAtlas.parse_animations(data)}
	var problems: Array[String] = EnemyAtlas.problems(atlas, GameData.actor_sprite(art))
	print("[memoria] atlas %s %s, problemas: %s" % [art, str(texture.get_size()), str(problems)])
	if problems.is_empty():
		ActorSprite._atlases[art] = atlas
	return bytes


# As peças da subida (o mesmo critério do robô: env_fundo_, env_poco_, env_engrenagem_grande): carregadas e seguradas.
func _hold_climb_pieces() -> void:
	var count: int = 0
	var real: float = 0.0
	for path: String in _files("res://assets/art/environment"):
		if path.get_file().begins_with("env_fundo_") or path.get_file().begins_with("env_poco_") or path.get_file().begins_with("env_engrenagem_grande"):
			var texture: Texture2D = load(path) as Texture2D
			if texture != null:
				_held.append(texture)
				count += 1
				real += float(texture.get_width() * texture.get_height() * 4)
	# Desenha uma vez cada uma, para a placa de vídeo recebê-las (como a cena de subida faz).
	print("[memoria] peças da subida seguradas: %d, %.2f MB reais" % [count, real / 1048576.0])
	for texture: Texture2D in _held:
		var sprite: Sprite2D = Sprite2D.new()
		sprite.texture = texture
		sprite.scale = Vector2(0.01, 0.01)
		add_child(sprite)


func _files(folder: String) -> Array[String]:
	var found: Array[String] = []
	for sub: String in DirAccess.get_directories_at(folder):
		found.append_array(_files(folder + "/" + sub))
	for name: String in DirAccess.get_files_at(folder):
		if name.ends_with(".png"):
			found.append(folder + "/" + name)
	return found
