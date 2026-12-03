extends Node
## Foto do Vigia 3D (atlas v3, ainda não final) na arena (mostrador_iv), SEM trocar nada oficial (Programador de Inimigos e
## Projéteis, 02/12/2026). Os atlas vêm da pasta de QA (production/qa/tripo-inimigos/vigia/render/atlas/: o corpo e a camada da
## cabeça trincada), lidos do disco e postos só em memória (nada copiado para assets/art/characters, actor_sprites.json e
## boss_vigia.json não mudam; sem import = sem mipmaps). O bloco "vigia" dormente de actor_sprites.json confere o atlas
## (EnemyAtlas.problems) e o corpo vem de um bloco "body" só em memória (art "vigia", escala 1, 300 px).
## A sala é a arena de verdade (mostrador_iv, piso escuro do mostrador, câmera 0,85) sem o Vigia da onda; o mundo fica parado
## e cada estado é forçado por código (Vigia.begin_attack e o relógio do golpe). Fotos:
##  - fileira de 4 Vigias (se, sw = espelho do se, nw = espelho do ne, ne) com o herói na frente: sem o decalque do chão
##    (camada GroundLayer escondida; o aviso vermelho do chão atrapalharia a medida): parado, trava (q3) de cada aviso A a D
##    com pisca e sem pisca, o quadro de acerto de cada ataque (e o meio de B e D);
##  - recortes 2x de cada aviso (com | sem pisca) em se e ne;
##  - comparacao_hoje_3d: o Vigia provisório de hoje (Corda-Curta a 1,8) ao lado do 3D, com o herói; heroi_encostado*;
##  - chao_aviso_x / chao_ataque_x: um Vigia só COM o chão (a área do aviso e do golpe) e o herói dentro dela;
##  - fase2_*: a cabeça com o vidro trincado por cima.
## Sempre sem janela na tela:
##   python tools/run_hidden.py --timeout 280 -- --windowed --resolution 1920x1080 --rendering-driver opengl3 \
##       res://tests/playtest/vigia_3d_fotos.tscn -- --shots=res://production/qa/evidence/vigia-3d-no-jogo/rodada-1

const ROOM_ID: String = "mostrador_iv"
const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const ART: String = "vigia"
const HEAD: String = "vigia_cabeca_f2"
const QA_DIR: String = "res://production/qa/tripo-inimigos/vigia/render/atlas/"
const BODY_3D: Dictionary = {"art": "vigia", "scale": 1.0, "height_px": 300.0}
const BODY_TODAY: Dictionary = {"art": "corda_curta", "scale": 1.8, "height_px": 112.0}
const FACINGS: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0), Vector2(0.0, -1.0)]
const FACING_NAMES: Array[String] = ["se", "sw", "nw", "ne"]
const LETTERS: Array[String] = ["A", "B", "C", "D"]
## Fileira: pés a esta altura da foto (fração) e colunas (fração da largura); o herói à frente, no meio.
const ROW_Y: float = 0.60
const ROW_X: Array[float] = [0.17, 0.39, 0.61, 0.83]
const HERO_ROW_Y: float = 0.90

var _shots: String = "res://production/qa/evidence/vigia-3d-no-jogo/sonda"
var _room: CombatRoom = null
var _count: int = 0
var _positions: Dictionary = {"estados": {}}
var _ground_layers: Array[Node] = []
var _hero_ground: Vector2 = Vector2.ZERO
var _hero_photo: Vector2 = Vector2.ZERO
var _photo_per_world: float = 1.0
var _image_size: Vector2 = Vector2.ZERO
var _all: Array[Vigia] = []
var _bodies_ok: bool = false


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	if ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	var started: int = Time.get_ticks_usec()
	var body_ok: bool = _inject(ART, QA_DIR + "char_vigia_atlas_unico", GameData.actor_sprite(ART))
	var head_ok: bool = _inject(HEAD, QA_DIR + "char_vigia_cabeca_f2_atlas_unico", GameData.actor_sprite(HEAD))
	print("[sonda] atlas do Vigia lidos e postos em memória em %.0f ms (corpo %s, cabeça %s)" % [
			float(Time.get_ticks_usec() - started) / 1000.0, body_ok, head_ok])
	if not body_ok:
		_finish("ATLAS DO VIGIA NÃO PASSOU NA CONFERÊNCIA", 4)
		return
	# O corpo da arte própria só em memória (o boss_vigia.json oficial não muda).
	var file: Dictionary = GameData._read(Vigia.DATA_PATH)
	file["body"] = {"art": "vigia", "scale": 1.0, "height_px": 300.0,
			"fallback": {"art": "corda_curta", "scale": 1.8, "height_px": 112.0}}
	var cfg: Dictionary = (GameData.room(ROOM_ID) as Dictionary).duplicate(true)
	cfg["waves"] = []
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.room_override = cfg
	add_child(_room)
	get_tree().create_timer(270.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


# Lê o atlas da pasta de QA como o ActorSprite lê o oficial, mas do disco e sem import: ImageTexture sem mipmaps. Põe no cache
# estático da arte se a conferência aceita (a mesma que o jogo faz).
func _inject(art: String, path: String, spec: Dictionary) -> bool:
	var data: Dictionary = GameData.load_json(path + ".json")
	var color: Image = Image.load_from_file(ProjectSettings.globalize_path(path + ".png"))
	if data.is_empty() or color == null:
		print("[sonda] %s: arquivo não carregou" % art)
		return false
	var normal: Texture2D = null
	var normal_image: Image = null
	if FileAccess.file_exists(path + "_n.png"):
		normal_image = Image.load_from_file(ProjectSettings.globalize_path(path + "_n.png"))
	if normal_image != null:
		normal = ImageTexture.create_from_image(normal_image)
	var texture: Texture2D = ImageTexture.create_from_image(color)
	var atlas: Dictionary = {"color": texture, "normal": normal, "size": texture.get_size(),
			"animations": EnemyAtlas.parse_animations(data)}
	var problems: Array[String] = EnemyAtlas.problems(atlas, spec)
	print("[sonda] atlas %s: %d animações, %s, problemas da conferência: %s" % [
			art, (atlas["animations"] as Dictionary).size(), str(texture.get_size()), str(problems)])
	if not problems.is_empty():
		return false
	ActorSprite._atlases[art] = atlas
	return true


func _play() -> void:
	_room.set_process(false)
	_room.world.set_process(false)
	_room.hero.health = _room.hero.max_health
	_find_ground_layers(_room)
	# O herói no meio da arena e a câmera nele (a câmera não anda: o mundo está parado).
	_room.hero.ground_pos = Vector2(18.0, 20.0)
	_room.world.camera.snap_to(_room.hero.position)
	await _wait(0.6)
	var image: Image = get_viewport().get_texture().get_image()
	_image_size = Vector2(image.get_width(), image.get_height())
	var ratio: float = float(image.get_width()) / get_viewport().get_visible_rect().size.x
	_hero_ground = _room.hero.ground_pos
	_hero_photo = _screen_of(_room.hero) * ratio
	_photo_per_world = _room.hero.get_global_transform_with_canvas().get_scale().x * ratio
	_positions["ratio"] = ratio
	_positions["sala"] = ROOM_ID
	_positions["foto_px_por_px_de_arte"] = _photo_per_world
	_positions["foto"] = [image.get_width(), image.get_height()]
	print("[sonda] foto %dx%d, ratio %.3f, px da foto por px de arte (zoom x ratio) %.3f" % [
			image.get_width(), image.get_height(), ratio, _photo_per_world])
	_room.hero.visible = false
	await _wait(0.3)
	_shot("_vazio")
	await _wait(0.3)
	_shot("_vazio2")
	_room.hero.visible = true
	await _rows()
	await _comparison()
	await _ground_shots()
	await _phase_two()
	_save_positions()
	_finish("fotos: %d" % _count, 0)


# ------------------------------------------------------------------ montagem

func _find_ground_layers(node: Node) -> void:
	if node is GroundLayer:
		_ground_layers.append(node)
	for child: Node in node.get_children():
		_find_ground_layers(child)


func _ground_visible(on: bool) -> void:
	for layer: Node in _ground_layers:
		(layer as CanvasItem).visible = on


# O ponto do chão (U) que aparece no ponto da foto dado (px da foto), com a câmera parada.
func _ground_at(photo: Vector2) -> Vector2:
	var delta_world: Vector2 = (photo - _hero_photo) / _photo_per_world
	return Iso.to_ground(Iso.to_screen(_hero_ground) + delta_world)


func _photo_pos(fx: float, fy: float) -> Vector2:
	return Vector2(_image_size.x * fx, _image_size.y * fy)


func _spawn(photo_feet: Vector2, facing: Vector2, three: bool) -> Vigia:
	var cfg: Dictionary = ((GameData.load_json("res://assets/data/combat_enemies.json")["enemies"] as Dictionary)["vigia"] as Dictionary).duplicate(true)
	cfg["body"] = BODY_3D.duplicate() if three else BODY_TODAY.duplicate()
	var boss: Vigia = (load(str(cfg["scene"])) as PackedScene).instantiate()
	boss.setup(&"vigia", cfg, 0.0)
	_room.world.add_enemy(boss, _ground_at(photo_feet))
	boss.facing = facing
	boss.aim_dir = facing
	boss._bar.visible = false
	_all.append(boss)
	return boss


func _clear_bosses() -> void:
	for boss: Vigia in _all:
		_room.world.enemies.erase(boss)
		boss.queue_free()
	_all.clear()


func _hero_to(photo_feet: Vector2) -> void:
	_room.hero.ground_pos = _ground_at(photo_feet)


# ------------------------------------------------------------------ estados

func _set_idle(boss: Vigia) -> void:
	boss.current_attack = null
	boss.anim_suffix = ""
	boss._circles.clear()
	boss._shake_left = 0.0
	boss._strike_clock = -1.0
	boss._walk_left = 0.0
	boss._anim_clock = 0.2
	boss._set_state(Enemy.State.MOVING)
	boss._update_sprite(0.0)
	boss.queue_redraw()


# O quadro da trava do aviso (o último, q3) do golpe `letter`; `blink` = com o pisca do jogo ligado, senão sem.
func _set_warning(boss: Vigia, letter: String, blink: bool) -> void:
	var facing: Vector2 = boss.facing
	boss.begin_attack(letter)
	boss.facing = facing
	boss.aim_dir = facing
	var attack: VigiaAttack = boss.current_attack
	var t: float = attack.telegraph * 0.99
	# Um instante entre 76% e 99% do aviso em que o pisca do jogo está ligado (ou desligado), no quadro travado.
	var guard: int = 0
	while guard < 80:
		boss._attack_clock = t
		boss._state_time = t
		if boss._telegraph_blink_on() == blink or not blink:
			break
		t -= 0.004
		guard += 1
	boss._attack_clock = t
	boss._state_time = t
	boss._update_sprite(0.0)
	if not blink:
		boss._sprite.set_glow(Palette.DANGER, 0.0)
		if boss.art_layer() != null:
			boss.art_layer().follow(boss._sprite)
	boss.queue_redraw()


# O quadro de acerto do golpe: o primeiro (part 0.0) ou o meio (0.5) do golpe.
func _set_strike(boss: Vigia, letter: String, part: float) -> void:
	var facing: Vector2 = boss.facing
	boss.begin_attack(letter)
	boss.facing = facing
	boss.aim_dir = facing
	var attack: VigiaAttack = boss.current_attack
	var inside: float = maxf(0.01, attack.strike_total() * part)
	boss._attack_clock = attack.telegraph + inside
	boss._sync_state(attack)
	boss._strike_clock = inside
	boss._update_sprite(0.0)
	boss.queue_redraw()


# ------------------------------------------------------------------ fotos

func _rows() -> void:
	_ground_visible(false)
	var row: Array[Vigia] = []
	for index: int in 4:
		row.append(_spawn(_photo_pos(ROW_X[index], ROW_Y), FACINGS[index], true))
	_hero_to(_photo_pos(0.5, HERO_ROW_Y))
	var first: Vigia = row[0]
	print("[sonda] Vigia 3D usa atlas: %s | escala %.2f | altura do corpo %.0f px | camada da cabeça: %s" % [
			not first._sprite._atlas.is_empty(), first.art_scale, first._body_height_px(), first.art_layer() != null])
	_pose_all(row, "parado", func(boss: Vigia) -> void: _set_idle(boss))
	await _settle()
	_record_and_shoot("parado", row)
	for letter: String in LETTERS:
		var low: String = letter.to_lower()
		_pose_all(row, "", func(boss: Vigia) -> void: _set_warning(boss, letter, true))
		await _settle()
		_pose_all(row, "", func(boss: Vigia) -> void: _set_warning(boss, letter, true))
		await _frame()
		var with_blink: Image = _record_and_shoot("aviso_" + low, row)
		_pose_all(row, "", func(boss: Vigia) -> void: _set_warning(boss, letter, false))
		await _settle()
		_pose_all(row, "", func(boss: Vigia) -> void: _set_warning(boss, letter, false))
		await _frame()
		var without_blink: Image = _record_and_shoot("aviso_" + low + "_sem_pisca", row)
		_crops_2x("aviso_" + low, row, with_blink, without_blink)
	for letter: String in LETTERS:
		var low: String = letter.to_lower()
		var parts: Array[float] = [0.0]
		if letter == "B" or letter == "D":
			parts.append(0.5)
		for part: float in parts:
			_pose_all(row, "", func(boss: Vigia) -> void: _set_strike(boss, letter, part))
			await _settle()
			_pose_all(row, "", func(boss: Vigia) -> void: _set_strike(boss, letter, part))
			await _frame()
			_record_and_shoot("ataque_" + low + ("" if part == 0.0 else "_meio"), row)
	_pose_all(row, "", func(boss: Vigia) -> void: _set_idle(boss))
	_clear_bosses()


func _comparison() -> void:
	_ground_visible(true)
	var today: Vigia = _spawn(_photo_pos(0.33, ROW_Y + 0.05), FACINGS[0], false)
	var three: Vigia = _spawn(_photo_pos(0.62, ROW_Y + 0.05), FACINGS[0], true)
	_hero_to(_photo_pos(0.475, 0.93))
	_set_idle(today)
	_set_idle(three)
	await _settle()
	_set_idle(today)
	_set_idle(three)
	await _frame()
	_record_and_shoot("comparacao_hoje_3d", [today, three] as Array[Vigia], ["hoje", "3d"])
	# O herói encostado: o contato de corpo (raio do Vigia 1,5 + raio do herói 0,35) e a distância em que ele para de andar (3,0).
	_clear_bosses()
	for pair: Array in [["encostado", 1.9], ["parada_3u", 3.0]]:
		for who: Array in [["3d", true], ["hoje", false]]:
			var boss: Vigia = _spawn(_photo_pos(0.45, 0.50), FACINGS[0], bool(who[1]))
			_set_idle(boss)
			_room.hero.ground_pos = boss.ground_pos + FACINGS[0] * float(pair[1])
			_room.hero.facing = Vector2(-1.0, 0.0)
			await _settle()
			_set_idle(boss)
			await _frame()
			var label: String = "heroi_%s_%s" % [str(pair[0]), str(who[0])]
			_record_and_shoot(label, [boss] as Array[Vigia], [str(who[0])])
			_crop_pair(label, boss, _room.hero)
			_clear_bosses()


# Um Vigia só, COM o chão, o herói dentro da área do golpe.
func _ground_shots() -> void:
	_ground_visible(true)
	var reach: Dictionary = {"A": 4.5, "B": 3.5, "C": 5.0, "D": 4.0}
	for letter: String in LETTERS:
		var low: String = letter.to_lower()
		for phase: String in ["aviso", "ataque"]:
			var boss: Vigia = _spawn(_photo_pos(0.40, 0.55), FACINGS[0], true)
			_room.hero.ground_pos = boss.ground_pos + FACINGS[0] * float(reach[letter])
			_room.hero.facing = Vector2(-1.0, 0.0)
			if phase == "aviso":
				_set_warning(boss, letter, false)
			else:
				_set_strike(boss, letter, 0.0)
			if letter == "D":
				# Os 5 círculos da Estocada: onde o herói está, escalonados (o relógio do golpe decide quais já aparecem).
				for index: int in boss._circles.size():
					boss._circles[index]["pos"] = _room.hero.ground_pos + Vector2(float(index % 3) - 1.0, float(index / 3) - 0.5) * 1.6
					boss._circles[index]["started"] = true
				boss._attack_clock = boss.current_attack.circle_start(2) + 0.2 if phase == "aviso" else boss._attack_clock
			await _settle()
			if phase == "aviso":
				_set_warning(boss, letter, false)
			else:
				_set_strike(boss, letter, 0.0)
			await _frame()
			_record_and_shoot("chao_%s_%s" % [phase, low], [boss] as Array[Vigia], ["3d"])
			_clear_bosses()


# A cabeça com o vidro trincado (fase 2) por cima do corpo.
func _phase_two() -> void:
	_ground_visible(false)
	var row: Array[Vigia] = []
	for index: int in 4:
		row.append(_spawn(_photo_pos(ROW_X[index], ROW_Y), FACINGS[index], true))
	_hero_to(_photo_pos(0.5, HERO_ROW_Y))
	for boss: Vigia in row:
		boss.enter_phase(1)
	_pose_all(row, "", func(boss: Vigia) -> void: _set_idle(boss))
	await _settle()
	_pose_all(row, "", func(boss: Vigia) -> void: _set_idle(boss))
	await _frame()
	_record_and_shoot("fase2_parado", row)
	_pose_all(row, "", func(boss: Vigia) -> void: _set_strike(boss, "A", 0.0))
	await _settle()
	_pose_all(row, "", func(boss: Vigia) -> void: _set_strike(boss, "A", 0.0))
	await _frame()
	_record_and_shoot("fase2_ataque_a", row)
	_pose_all(row, "", func(boss: Vigia) -> void: _set_warning(boss, "A", false))
	await _settle()
	_pose_all(row, "", func(boss: Vigia) -> void: _set_warning(boss, "A", false))
	await _frame()
	_record_and_shoot("fase2_aviso_a_sem_pisca", row)
	_clear_bosses()


func _pose_all(row: Array[Vigia], _label: String, action: Callable) -> void:
	for boss: Vigia in row:
		action.call(boss)


func _settle() -> void:
	_redraw_ground()
	await _wait(0.25)
	_redraw_ground()


func _frame() -> void:
	_redraw_ground()
	await get_tree().process_frame


# O mundo está parado (sem process): a camada do chão só se redesenha se pedirmos.
func _redraw_ground() -> void:
	for layer: Node in _ground_layers:
		(layer as CanvasItem).queue_redraw()


# ------------------------------------------------------------------ registro

func _record_and_shoot(label: String, row: Array[Vigia], names: Array = []) -> Image:
	var ratio: float = float(_positions["ratio"])
	var list: Array = []
	for index: int in row.size():
		var boss: Vigia = row[index]
		var sprite: ActorSprite = boss._sprite
		var who: String = str(names[index]) if index < names.size() else FACING_NAMES[index]
		var layer: ActorSprite = boss.art_layer()
		list.append({"nome": who, "quem": "3d" if not boss._sprite._atlas.is_empty() else "hoje",
				"pe": _vec(_screen_of(boss) * ratio), "lado": sprite.shown_side(), "anim": sprite.shown_animation(),
				"quadro": sprite.frame_index(), "pisca": boss._telegraph_blink_on() if boss.state == Enemy.State.TELEGRAPH else false,
				"camada_cabeca": layer != null and layer.visible})
		print("[sonda] %s %s: anim=%s lado=%s quadro=%d pé=%s" % [label, who, sprite.shown_animation(), sprite.shown_side(),
				sprite.frame_index(), str(_screen_of(boss) * ratio)])
	(_positions["estados"] as Dictionary)[label] = list
	_positions["heroi"] = _vec(_screen_of(_room.hero) * ratio)
	return _shot(label)


func _vec(value: Vector2) -> Array:
	return [value.x, value.y]


func _screen_of(node: Node2D) -> Vector2:
	return node.get_global_transform_with_canvas().origin


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _shot(label: String) -> Image:
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
	_count += 1
	print("[sonda] foto %s (%dx%d)" % [label, image.get_width(), image.get_height()])
	return image


# Recorte 2x (sem suavizar) de cada boneco do aviso em se e ne: com o pisca à esquerda, sem o pisca à direita.
func _crops_2x(label: String, row: Array[Vigia], with_blink: Image, without_blink: Image) -> void:
	var ratio: float = float(_positions["ratio"])
	for index: int in row.size():
		if FACING_NAMES[index] != "se" and FACING_NAMES[index] != "ne":
			continue
		var feet: Vector2 = _screen_of(row[index]) * ratio
		var rect: Rect2i = Rect2i(int(feet.x) - 190, int(feet.y) - 340, 380, 380)
		rect = rect.intersection(Rect2i(0, 0, with_blink.get_width(), with_blink.get_height()))
		var left: Image = with_blink.get_region(rect)
		var right: Image = without_blink.get_region(rect)
		left.convert(Image.FORMAT_RGB8)
		right.convert(Image.FORMAT_RGB8)
		var both: Image = Image.create(rect.size.x * 2 + 8, rect.size.y, false, Image.FORMAT_RGB8)
		both.fill(Color.BLACK)
		both.blit_rect(left, Rect2i(Vector2i.ZERO, rect.size), Vector2i.ZERO)
		both.blit_rect(right, Rect2i(Vector2i.ZERO, rect.size), Vector2i(rect.size.x + 8, 0))
		both.resize(both.get_width() * 2, both.get_height() * 2, Image.INTERPOLATE_NEAREST)
		both.save_png(ProjectSettings.globalize_path("%s/%s_%s_2x.png" % [_shots, label, FACING_NAMES[index]]))
		_count += 1


# Recorte do Vigia com o herói encostado, a 1x e a 2x.
func _crop_pair(label: String, boss: Vigia, hero: Node2D) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	var ratio: float = float(_positions["ratio"])
	var a: Vector2 = _screen_of(boss) * ratio
	var b: Vector2 = _screen_of(hero) * ratio
	var middle: Vector2 = (a + b) * 0.5
	var rect: Rect2i = Rect2i(int(middle.x) - 330, int(middle.y) - 380, 660, 440).intersection(Rect2i(0, 0, image.get_width(), image.get_height()))
	var piece: Image = image.get_region(rect)
	piece.resize(piece.get_width() * 2, piece.get_height() * 2, Image.INTERPOLATE_NEAREST)
	piece.save_png(ProjectSettings.globalize_path("%s/%s_2x.png" % [_shots, label]))
	_count += 1


func _save_positions() -> void:
	var file: FileAccess = FileAccess.open(ProjectSettings.globalize_path("%s/posicoes.json" % _shots), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_positions, "  "))
		file.close()


func _finish(message: String, code: int) -> void:
	print("[sonda] %s" % message)
	get_tree().quit(code)
