extends Node
## Prova em foto do golpe 1 INTEIRO do herói (ataque1: preparo q0-q2, ativo q3-q6, recuperação q7-q11) nas 8 direções
## da mira, dentro do jogo real, com a luz da sala. SEM tocar em arquivo oficial. Sem janela na tela:
##   python tools/run_hidden.py --timeout 560 -- --windowed --resolution 1280x720 --rendering-driver opengl3 \
##       res://tests/playtest/heroi_g5_golpe1_inteiro_fotos.tscn -- --atlas=novo --shots=res://production/qa/evidence/heroi-golpe1-inteiro/rodada-1/quadros_novo
## --atlas=hoje : o jogo como está (atlas oficial de preparo, só 3 quadros por golpe, o resto vem do atlas oficial se/ne).
## --atlas=novo : o atlas completo do Animador 3D (production/qa/tripo-heroi/g5-inteiro/atlas, 12 quadros em 5 vistas), lido do
##                disco só em memória (sem mipmaps) e posto no lugar do atlas de preparo; nada oficial é trocado.
## --atlas-pasta=res://...  outra pasta de atlas (para a rodada 2, S e SE refeitos).
## Grava recortes de 480x420 em torno do pé (<direção>_q<N>.png, com a seta amarela da mira), o recorte do q6 com a área de dano
## (<direção>_q6_area.png: setor de 120 graus de alcance 1,6 U, magenta, desenhado em volta de onde o golpe nasceu) e
## posicoes.json (vista, atlas, espelho, escala, pé e origem do golpe de cada quadro).

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const QA_ATLAS: String = "res://production/qa/tripo-heroi/g5-inteiro/atlas/"
const LAST_Q: int = 11
const CROP_LEFT: float = 240.0
const CROP_UP: float = 270.0
const CROP_W: int = 480
const CROP_H: int = 420
const EIGHT_DIRS: Array[Dictionary] = [
	{"id": "1-L", "screen": Vector2(1.0, 0.0)},
	{"id": "2-SE", "screen": Vector2(1.0, 1.0)},
	{"id": "3-S", "screen": Vector2(0.0, 1.0)},
	{"id": "4-SO", "screen": Vector2(-1.0, 1.0)},
	{"id": "5-O", "screen": Vector2(-1.0, 0.0)},
	{"id": "6-NO", "screen": Vector2(-1.0, -1.0)},
	{"id": "7-N", "screen": Vector2(0.0, -1.0)},
	{"id": "8-NE", "screen": Vector2(1.0, -1.0)},
]


class FakeInput extends HeroInputSource:
	var next: HeroInput = HeroInput.new()

	func read(_hero: Hero) -> HeroInput:
		var current: HeroInput = next
		next = HeroInput.new()
		next.aim = current.aim
		return current


## A seta da mira (amarela) e, quando pedido, o contorno da área de dano (magenta), por cima da tela.
class AimArrow extends Control:
	var origin: Vector2 = Vector2.ZERO
	var dir: Vector2 = Vector2.ZERO
	var area: PackedVector2Array = PackedVector2Array()

	func _draw() -> void:
		if area.size() > 2:
			var loop: PackedVector2Array = area.duplicate()
			loop.append(area[0])
			draw_polyline(loop, Color(1.0, 0.1, 0.9, 0.95), 2.0)
		if dir == Vector2.ZERO:
			return
		var tail: Vector2 = origin + dir * 38.0
		var tip: Vector2 = origin + dir * 118.0
		var side: Vector2 = Vector2(-dir.y, dir.x)
		var color: Color = Color(1.0, 0.92, 0.1, 0.95)
		draw_line(tail, tip, color, 3.0)
		draw_colored_polygon(PackedVector2Array([tip + dir * 12.0, tip + side * 8.0, tip - side * 8.0]), color)


var _shots: String = ""
var _mode: String = "hoje"
var _atlas_dir: String = QA_ATLAS
var _room: CombatRoom = null
var _input: FakeInput = null
var _arrow: AimArrow = null
var _count: int = 0
var _records: Array[Dictionary] = []


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		elif argument.begins_with("--atlas="):
			_mode = argument.trim_prefix("--atlas=")
		elif argument.begins_with("--atlas-pasta="):
			_atlas_dir = argument.trim_prefix("--atlas-pasta=")
	if _shots == "" or ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	if _mode == "novo":
		if not _inject(_atlas_dir + "char_heroipreparo_atlas_unico"):
			print("[sonda] atlas novo RECUSADO")
			get_tree().quit(5)
			return
	_input = FakeInput.new()
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.hero_input_source = _input
	_room.room_override = {
		"size_u": [30, 20],
		"hero_start": [15, 10],
		"attack_tokens": {"melee": 1, "ranged": 1},
		"token_rest": 0.0,
		"waves": [],
	}
	add_child(_room)
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_arrow = AimArrow.new()
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_arrow)
	get_tree().create_timer(520.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


# Lê o atlas do golpe inteiro da pasta de QA (sem importar = sem mipmaps) e o põe no cache do ActorSprite no lugar do de preparo.
func _inject(base: String) -> bool:
	var data: Dictionary = GameData.load_json(base + ".json")
	var color: Image = Image.load_from_file(ProjectSettings.globalize_path(base + ".png"))
	if data.is_empty() or color == null:
		return false
	var normal: Texture2D = null
	if FileAccess.file_exists(base + "_n.png"):
		normal = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(base + "_n.png")))
	var texture: Texture2D = ImageTexture.create_from_image(color)
	var atlas: Dictionary = {"color": texture, "normal": normal, "size": texture.get_size(),
			"animations": EnemyAtlas.parse_animations(data)}
	var counts: Array[String] = []
	for animation: String in (atlas["animations"] as Dictionary):
		for side: String in (atlas["animations"][animation] as Dictionary):
			counts.append("%s.%s=%d" % [animation, side, (atlas["animations"][animation][side] as Array).size()])
	print("[sonda] atlas novo lido: %s %s | %s" % [base, str(texture.get_size()), ", ".join(counts)])
	ActorSprite._atlases["heroipreparo"] = atlas
	return true


func _play() -> void:
	_room.set_process(false)
	_room.world.set_process(false)
	var hero: Hero = _room.hero
	var sprite: ActorSprite = hero.get_node_or_null(^"Sprite") as ActorSprite
	await _wait_frames(3)
	var step: float = 1.0 / 240.0
	var missing: int = 0
	for entry: Dictionary in EIGHT_DIRS:
		var label: String = str(entry["id"])
		var screen_dir: Vector2 = (entry["screen"] as Vector2).normalized()
		var ground_dir: Vector2 = Iso.to_ground((entry["screen"] as Vector2) * 100.0).normalized()
		hero.ground_pos = Vector2(15.0, 10.0)
		_input.next.aim = ground_dir
		_input.next.attack_pressed = true
		var wanted: int = 0
		var crop_origin: Vector2 = Vector2.ZERO
		for _i: int in 400:
			_room.world.step(step)
			var idx: int = sprite.frame_index()
			if hero.state == Hero.State.ATTACK and idx >= wanted:
				if idx > wanted:
					print("[sonda] %s q%d PULADO (foi direto para q%d)" % [label, wanted, idx])
					missing += 1
				var feet: Vector2 = sprite.get_global_transform_with_canvas().origin
				if wanted == 0:
					crop_origin = feet
				_arrow.origin = feet
				_arrow.dir = screen_dir
				_arrow.area = PackedVector2Array()
				_arrow.queue_redraw()
				await _wait_frames(2)
				_record(label, idx, hero, sprite, feet, screen_dir)
				_shot("%s_q%d" % [label, idx], crop_origin)
				if idx == 6:
					_arrow.area = _area(hero)
					_arrow.queue_redraw()
					await _wait_frames(2)
					_shot("%s_q6_area" % label, crop_origin)
				wanted = idx + 1
				if idx >= LAST_Q:
					break
			_input.next.aim = ground_dir
		if wanted <= LAST_Q:
			print("[sonda] %s FALTOU chegar a q%d (parou em q%d)" % [label, LAST_Q, wanted - 1])
			missing += 1
		# Termina o ataque e deixa o combo vencer, para o próximo sempre ser o ataque1.
		for _j: int in 110:
			_room.world.step(1.0 / 60.0)
	var out: FileAccess = FileAccess.open("%s/posicoes.json" % _shots, FileAccess.WRITE)
	out.store_string(JSON.stringify({"modo": _mode, "quadros": _records, "recorte": {"largura": CROP_W, "altura": CROP_H,
			"esquerda": CROP_LEFT, "acima": CROP_UP}}, "  "))
	out.close()
	_finish("modo=%s fotos: %d faltas: %d" % [_mode, _count, missing], 0 if missing == 0 else 4)


# O contorno do setor de dano (alcance e abertura do golpe 1 de combat_hero.json) em volta de onde o golpe nasceu, na tela.
func _area(hero: Hero) -> PackedVector2Array:
	var cfg: Dictionary = (GameData.load_json(GameData.HERO_PATH).get("attack", {}) as Dictionary)
	var step_cfg: Dictionary = (cfg.get("steps", [{}]) as Array)[0]
	var reach: float = float(step_cfg.get("reach", 1.6))
	var arc: float = deg_to_rad(float(step_cfg.get("arc_degrees", 120.0)))
	var origin_ground: Vector2 = hero.ground_pos
	var aim: Vector2 = hero.facing
	var strike: Variant = hero.get("_strike")
	if strike != null:
		origin_ground = (strike as Strike).origin
		aim = (strike as Strike).direction
	var feet: Vector2 = (hero.get_node(^"Sprite") as Node2D).get_global_transform_with_canvas().origin
	var scale_px: float = (hero.get_node(^"Sprite") as Node2D).get_global_transform_with_canvas().get_scale().x
	# Onde, na tela, está o ponto do chão `origin_ground` (o pé do herói pode já ter andado do lugar onde o golpe nasceu).
	var anchor: Vector2 = feet + (Iso.to_screen(origin_ground) - Iso.to_screen(hero.ground_pos)) * scale_px
	var points: PackedVector2Array = PackedVector2Array([anchor])
	var samples: int = 16
	for index: int in samples + 1:
		var angle: float = -arc * 0.5 + arc * float(index) / float(samples)
		var ground_dir: Vector2 = aim.rotated(angle)
		points.append(anchor + (Iso.to_screen(origin_ground + ground_dir * reach) - Iso.to_screen(origin_ground)) * scale_px)
	return points


func _record(label: String, q: int, hero: Hero, sprite: ActorSprite, feet: Vector2, screen_dir: Vector2) -> void:
	var from_prep: bool = not sprite._prep_atlas.is_empty() and sprite._atlas_now == sprite._prep_atlas
	var strike: Variant = hero.get("_strike")
	var origin: Vector2 = hero.ground_pos
	if strike != null:
		origin = (strike as Strike).origin
	var scale_px: float = sprite.get_global_transform_with_canvas().get_scale().x
	var record: Dictionary = {
		"direcao": label, "q": q, "anim": sprite.animation_name(), "atlas_de_preparo": from_prep,
		"lado": sprite._side_now, "espelho": sprite.flip_h, "escala_tela_por_px_de_arte": scale_px,
		"pe": [feet.x, feet.y], "ground_pos": [hero.ground_pos.x, hero.ground_pos.y], "origem_do_golpe": [origin.x, origin.y],
		"mira_na_tela": [screen_dir.x, screen_dir.y],
		"u_na_mira_px": (Iso.to_screen(origin + hero.facing * 1.6) - Iso.to_screen(origin)).length() * scale_px / 1.6,
		"alcance_1_6U_na_mira_px": (Iso.to_screen(origin + hero.facing * 1.6) - Iso.to_screen(origin)).length() * scale_px,
	}
	_records.append(record)
	print("[sonda] %s q%d | atlas_preparo=%s lado=%s espelho=%s escala=%.3f pe=(%.1f,%.1f)" % [
		label, q, str(from_prep), sprite._side_now, str(sprite.flip_h), scale_px, feet.x, feet.y])


func _wait_frames(n: int) -> void:
	for _i: int in n:
		await get_tree().process_frame


func _shot(label: String, crop_origin: Vector2) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	var left: int = clampi(int(round(crop_origin.x - CROP_LEFT)), 0, maxi(image.get_width() - CROP_W, 0))
	var top: int = clampi(int(round(crop_origin.y - CROP_UP)), 0, maxi(image.get_height() - CROP_H, 0))
	var piece: Image = image.get_region(Rect2i(left, top, mini(CROP_W, image.get_width()), mini(CROP_H, image.get_height())))
	piece.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
	_count += 1


func _finish(message: String, code: int) -> void:
	print("[sonda] %s" % message)
	get_tree().quit(code)
