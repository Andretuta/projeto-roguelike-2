extends GutTest
## VOLTA AO 2D (02/12/2026): as funções _3d_test_* conferiam a arte 3D (atlas do herói, Atirador ou Tique) e estão desligadas (o GUT não roda função que começa com _); para religar com a arte 3D, tire o prefixo _3d_. Lista em tests/unit/antigo/LEIA_ME_volta_ao_2d.md.
## O desenho do herói 3D em atlas recortado ("trimmed_atlas_v1", rodada 5, 01/12/2026) no ActorSprite:
## o quadro certo por animação e direção, o pé no pivô com e sem espelho, os quadros de cada fase do
## golpe nos tempos do combate, o relevo em meia resolução e os inimigos em tira intactos.
## Sem janela: o sprite não entra na árvore, só é montado e comandado por código.

const ATLAS_JSON: String = "res://assets/art/characters/char_heroi_atlas_unico.json"
const FRAME: float = 256.0
const PIVOT: Vector2 = Vector2(128.0, 224.0)
## Quadros por animação do herói (a conta do combate não mudou: só a quantidade de quadros).
## 156 quadros até a etapa 3; 176 com a etapa 4 dos golpes (01/12/2026): ataque1 e ataque2 com 12, ataque3 (e o
## especial, que usa os quadros dele) com 16.
const COUNTS: Dictionary = {"idle": 12, "corrida": 10, "ataque1": 12, "ataque2": 12, "ataque3": 16,
		"esquiva": 6, "morte": 20}
## Para a direita e para baixo na tela (de frente, "se", sem espelho)...
const RIGHT_FRONT: Vector2 = Vector2(1.0, 0.2)
## ...para a direita e para cima (de costas, "ne", sem espelho)...
const RIGHT_BACK: Vector2 = Vector2(0.2, -1.0)
## ...e os mesmos para a esquerda (com espelho).
const LEFT_FRONT: Vector2 = Vector2(0.2, 1.0)
const LEFT_BACK: Vector2 = Vector2(-1.0, -0.2)

var _data: Dictionary = {}


func before_all() -> void:
	_data = GameData.load_json(ATLAS_JSON)


func _hero() -> ActorSprite:
	var sprite: ActorSprite = ActorSprite.make("heroi")
	assert_not_null(sprite, "o herói tem arte")
	return autofree(sprite)


func _rect(animation: String, side: String, index: int) -> Dictionary:
	var listed: Dictionary = (_data["animations"] as Dictionary)[animation]
	var frames: Array = (listed as Dictionary)[side]
	var rec: Dictionary = frames[index]
	return rec


func _3d_test_the_hero_reads_the_atlas_not_the_strips() -> void:
	var sprite: ActorSprite = _hero()
	assert_false(sprite._atlas.is_empty(), "o herói usa o atlas")
	assert_eq(sprite.texture.get_size(), Vector2(float(_data["size"][0]), float(_data["size"][1])),
			"a imagem é a do atlas, não uma tira de 256 px")
	assert_true(sprite.region_filter_clip_enabled, "sem puxar a cor do quadro vizinho")


func _3d_test_every_animation_has_the_right_number_of_frames_on_both_sides() -> void:
	for animation: String in COUNTS:
		for side: String in ["se", "ne"]:
			var frames: Array = ((_data["animations"] as Dictionary)[animation] as Dictionary)[side]
			assert_eq(frames.size(), int(COUNTS[animation]), "%s %s" % [animation, side])


func _3d_test_phases_add_up_to_the_frames_and_special_borrows_ataque3() -> void:
	var cfg: Dictionary = GameData.actor_sprite("heroi")
	var animations: Dictionary = cfg["animations"]
	for animation: String in ["ataque1", "ataque2", "ataque3", "especial"]:
		var spec: Dictionary = animations[animation]
		var real: String = str(spec.get("fallback", animation))
		var total: int = 0
		for part: Variant in spec["phases"]:
			total += int(part)
		assert_eq(total, int(COUNTS[real]), "%s: as fases somam os quadros" % animation)
	var sprite: ActorSprite = _hero()
	assert_true(sprite.has("especial"), "o especial tem arte (pelo ataque3)")
	assert_true(sprite.has("morte"))
	assert_false(sprite.has("nao_existe"))


func _3d_test_run_and_idle_cycles_last_what_the_combat_expects() -> void:
	var animations: Dictionary = GameData.actor_sprite("heroi")["animations"]
	# 10 quadros a 20 qps = 0,5 s por ciclo (2 passos de 0,25 s: o hero.gd tira o passo desta conta); idle 12 a 12 = 1,0 s.
	assert_almost_eq(float(COUNTS["corrida"]) / GameData.num(animations["corrida"], "fps"), 0.5, 0.0001)
	assert_almost_eq(float(COUNTS["idle"]) / GameData.num(animations["idle"], "fps"), 1.0, 0.0001)
	var sprite: ActorSprite = _hero()
	sprite.play_clock("corrida", 0.0, RIGHT_FRONT)
	assert_eq(sprite.frame_index(), 0)
	sprite.play_clock("corrida", 0.32, RIGHT_FRONT)
	assert_eq(sprite.frame_index(), 6)
	sprite.play_clock("corrida", 0.5 + 0.01, RIGHT_FRONT)
	assert_eq(sprite.frame_index(), 0, "o ciclo fecha em 0,5 s e recomeça")
	sprite.play_clock("idle", 1.0 + 0.01, RIGHT_FRONT)
	assert_eq(sprite.frame_index(), 0)
	sprite.play_clock("idle", 0.99, RIGHT_FRONT)
	assert_eq(sprite.frame_index(), 11)


func _3d_test_frame_count_and_cycle_seconds_come_from_the_art_and_the_data() -> void:
	var sprite: ActorSprite = _hero()
	for animation: String in ["idle", "corrida", "ataque1", "ataque3", "esquiva", "morte"]:
		assert_eq(sprite.frame_count(animation), int(COUNTS[animation]), animation)
	assert_eq(sprite.frame_count("especial"), int(COUNTS["ataque3"]), "o especial conta os quadros do ataque3 (reserva)")
	assert_eq(sprite.frame_count("nao_existe"), 0)
	assert_almost_eq(sprite.cycle_seconds("corrida"), 0.5, 0.0001)
	assert_almost_eq(sprite.cycle_seconds("idle"), 1.0, 0.0001)
	assert_eq(sprite.cycle_seconds("ataque1"), 0.0, "ataque não diz fps: sem ciclo")
	assert_eq(sprite.cycle_seconds("nao_existe"), 0.0)


func _3d_test_every_frame_shows_its_rectangle_with_the_feet_on_the_pivot() -> void:
	var sprite: ActorSprite = _hero()
	var checked: int = 0
	for animation: String in COUNTS:
		var count: int = int(COUNTS[animation])
		for side: String in ["se", "ne"]:
			var toward: Vector2 = RIGHT_FRONT if side == "se" else RIGHT_BACK
			for i: int in count:
				sprite.play_span(animation, (float(i) + 0.5) / float(count), toward)
				var rec: Dictionary = _rect(animation, side, i)
				var want: Rect2 = Rect2(float(rec["x"]), float(rec["y"]), float(rec["w"]), float(rec["h"]))
				assert_eq(sprite.frame_index(), i, "%s %s %d: o quadro" % [animation, side, i])
				assert_eq(sprite.region_rect, want, "%s %s %d: o retângulo do json" % [animation, side, i])
				assert_false(sprite.flip_h)
				# O pixel do pivô do quadro de 256 px cai em (0, 0) do sprite: o pé não escorrega.
				var feet: Vector2 = sprite.offset + (PIVOT - Vector2(float(rec["ox"]), float(rec["oy"])))
				assert_eq(feet, Vector2.ZERO, "%s %s %d: o pé no pivô" % [animation, side, i])
				checked += 1
	assert_eq(checked, 176, "os 176 quadros do atlas")


func _3d_test_mirrored_frames_keep_the_feet_on_the_pivot_and_mirror_the_cut() -> void:
	var sprite: ActorSprite = _hero()
	for animation: String in COUNTS:
		var count: int = int(COUNTS[animation])
		for side: String in ["se", "ne"]:
			var toward: Vector2 = LEFT_FRONT if side == "se" else LEFT_BACK
			for i: int in count:
				sprite.play_span(animation, (float(i) + 0.5) / float(count), toward)
				var rec: Dictionary = _rect(animation, side, i)
				var width: float = float(rec["w"])
				var ox: float = float(rec["ox"])
				assert_true(sprite.flip_h, "%s %s %d: espelhado para a esquerda" % [animation, side, i])
				assert_eq(sprite.frame_index(), i)
				# O quadro de 256 px inteiro é espelhado: o pixel u do quadro vai para 256 - u (menos o pivô).
				# Pelo pivô (128, 224): o pé continua em (0, 0).
				var feet_x: float = sprite.offset.x + (width - (PIVOT.x - ox))
				assert_eq(feet_x, 0.0, "%s %s %d: o pé no pivô, espelhado" % [animation, side, i])
				# E o recorte é o espelho do recorte sem espelho em torno do pivô.
				var plain_left: float = ox - PIVOT.x
				assert_eq(sprite.offset.x, -(plain_left + width), "%s %s %d: o recorte espelhado" % [animation, side, i])
				assert_eq(sprite.offset.y, float(rec["oy"]) - PIVOT.y)


func _3d_test_the_shader_gets_the_frame_rectangle_and_the_half_resolution_relief() -> void:
	var sprite: ActorSprite = _hero()
	sprite.play_span("ataque3", 0.5, RIGHT_FRONT)
	var rec: Dictionary = _rect("ataque3", "se", 8)
	var size: Vector2 = Vector2(float(_data["size"][0]), float(_data["size"][1]))
	var want: Vector4 = Vector4(float(rec["x"]) / size.x, float(rec["y"]) / size.y,
			(float(rec["x"]) + float(rec["w"])) / size.x, (float(rec["y"]) + float(rec["h"])) / size.y)
	var got: Vector4 = sprite._material.get_shader_parameter("frame_uv")
	assert_almost_eq(got.x, want.x, 0.00001)
	assert_almost_eq(got.y, want.y, 0.00001)
	assert_almost_eq(got.z, want.z, 0.00001)
	assert_almost_eq(got.w, want.w, 0.00001)
	var normal: Texture2D = sprite._material.get_shader_parameter("normal_tex")
	assert_not_null(normal, "o herói recebe luz com relevo")
	assert_eq(normal.get_size() * 2.0, sprite.texture.get_size(), "o relevo tem metade da largura e da altura")
	assert_eq(float(sprite._material.get_shader_parameter("use_normals")), 1.0)
	assert_eq(float(sprite._material.get_shader_parameter("normal_flip")), 1.0)
	sprite.play_span("ataque3", 0.5, LEFT_FRONT)
	assert_eq(float(sprite._material.get_shader_parameter("normal_flip")), -1.0, "espelhado: o relevo vira junto")


func _3d_test_the_side_picks_front_or_back_art() -> void:
	var sprite: ActorSprite = _hero()
	sprite.play_span("corrida", 0.0, RIGHT_FRONT)
	var front: Rect2 = sprite.region_rect
	assert_eq(front, Rect2(float(_rect("corrida", "se", 0)["x"]), float(_rect("corrida", "se", 0)["y"]),
			float(_rect("corrida", "se", 0)["w"]), float(_rect("corrida", "se", 0)["h"])))
	sprite.play_span("corrida", 0.0, RIGHT_BACK)
	assert_ne(sprite.region_rect, front, "de costas é outro quadro")
	assert_eq(sprite.region_rect.position, Vector2(float(_rect("corrida", "ne", 0)["x"]), float(_rect("corrida", "ne", 0)["y"])))
	# Olhando quase reto para cima ou para baixo o lado não troca (sem piscar).
	sprite.play_span("corrida", 0.0, LEFT_FRONT)
	assert_true(sprite.flip_h)
	sprite.play_span("corrida", 0.0, Vector2(1.0, 1.0))
	assert_true(sprite.flip_h, "reto para baixo: continua virado para o lado de antes")


func _expected_phase_frame(phases: Array, windup: float, active: float, recovery: float, time: float) -> int:
	# A mesma regra do jogo, escrita de outro jeito: em que fase o tempo cai e quantos quadros ela tem.
	var spans: Array[float] = [windup, active, recovery]
	var first: int = 0
	var left: float = time
	for phase: int in 3:
		var frames: int = int(phases[phase])
		if left < spans[phase] or phase == 2:
			return first + mini(int(floor(clampf(left / spans[phase], 0.0, 0.999) * float(frames))), frames - 1)
		left -= spans[phase]
		first += frames
	return first


func _3d_test_attack_frames_follow_the_combat_times_and_the_hit_frames_show_only_while_active() -> void:
	var combat: Dictionary = GameData.load_json("res://assets/data/combat_hero.json")
	var steps: Array = (combat["attack"] as Dictionary)["steps"]
	var special: Dictionary = combat["special"]
	var cases: Array[Dictionary] = []
	for i: int in 3:
		var step: Dictionary = steps[i]
		cases.append({"name": "ataque%d" % (i + 1), "windup": float(step["windup"]), "active": float(step["active"]),
				"recovery": float(step["recovery"])})
	cases.append({"name": "especial", "windup": float(special["windup"]), "active": float(special["active"]),
			"recovery": float(special["recovery"])})
	var sprite: ActorSprite = _hero()
	var animations: Dictionary = GameData.actor_sprite("heroi")["animations"]
	for entry: Dictionary in cases:
		var animation: String = entry["name"]
		var phases: Array = (animations[animation] as Dictionary)["phases"]
		var windup: float = entry["windup"]
		var active: float = entry["active"]
		var recovery: float = entry["recovery"]
		var total: float = windup + active + recovery
		var active_first: int = int(phases[0])
		var active_last: int = active_first + int(phases[1]) - 1
		var t: float = 0.0
		while t <= total + 0.05:
			sprite.play_phases(animation, windup, active, recovery, t, RIGHT_FRONT)
			assert_eq(sprite.frame_index(), _expected_phase_frame(phases, windup, active, recovery, t),
					"%s a %.3f s" % [animation, t])
			var in_active: bool = t >= windup and t < windup + active
			var shows_hit: bool = sprite.frame_index() >= active_first and sprite.frame_index() <= active_last
			assert_eq(shows_hit, in_active, "%s a %.3f s: os quadros do acerto só aparecem enquanto o golpe acerta" % [animation, t])
			t += 0.005
		sprite.play_phases(animation, windup, active, recovery, windup + 0.0001, RIGHT_FRONT)
		assert_eq(sprite.frame_index(), active_first, "%s: o primeiro quadro ativo entra no instante do acerto" % animation)
		sprite.play_phases(animation, windup, active, recovery, total + 1.0, RIGHT_FRONT)
		assert_eq(sprite.frame_index(), int(COUNTS["ataque3" if animation == "especial" else animation]) - 1,
				"%s: no fim fica o último quadro" % animation)


func _3d_test_dodge_and_death_spread_their_frames_over_their_time() -> void:
	var sprite: ActorSprite = _hero()
	sprite.play_span("esquiva", 0.0, RIGHT_FRONT)
	assert_eq(sprite.frame_index(), 0)
	sprite.play_span("esquiva", 1.0, RIGHT_FRONT)
	assert_eq(sprite.frame_index(), 5)
	sprite.play_span("morte", 0.0, RIGHT_FRONT)
	assert_eq(sprite.frame_index(), 0)
	sprite.play_span("morte", 0.5, RIGHT_FRONT)
	assert_eq(sprite.frame_index(), 10)
	sprite.play_span("morte", 5.0, RIGHT_FRONT)
	assert_eq(sprite.frame_index(), 19, "depois da morte fica o último quadro")


func test_an_enemy_in_strips_is_untouched() -> void:
	var sprite: ActorSprite = ActorSprite.make("corda_curta")
	assert_not_null(sprite)
	autofree(sprite)
	assert_true(sprite._atlas.is_empty(), "o inimigo não tem atlas")
	assert_false(sprite.region_filter_clip_enabled)
	assert_eq(sprite.region_rect.size, Vector2(FRAME, FRAME), "um quadro de 256 px da tira")
	assert_eq(sprite.offset, -GameData.vec2(GameData.actor_sprite("corda_curta"), "pivot_px"))
	sprite.play_clock("andar", 0.25, RIGHT_FRONT)
	assert_eq(sprite.frame_index(), 2, "8 qps: aos 0,25 s o terceiro quadro")
	assert_eq(sprite.region_rect, Rect2(2.0 * FRAME, 0.0, FRAME, FRAME))
	assert_eq(sprite.texture.get_height(), int(FRAME), "a tira é uma fileira")
	assert_true(sprite.has("andar"))
	assert_null(ActorSprite.make("personagem_que_nao_existe"))


func _3d_test_art_without_an_atlas_file_stays_in_strips() -> void:
	assert_true(ActorSprite._atlas_of("cordacurta").is_empty())
	assert_true(ActorSprite._atlas_of("nao_existe").is_empty())
	assert_false(ActorSprite._atlas_of("heroi").is_empty())


func _3d_test_the_atlas_file_is_sound() -> void:
	assert_eq(str(_data["schema"]), "trimmed_atlas_v1")
	var size: Vector2 = Vector2(float(_data["size"][0]), float(_data["size"][1]))
	var color: Texture2D = load("res://assets/art/characters/char_heroi_atlas_unico.png")
	var normal: Texture2D = load("res://assets/art/characters/char_heroi_atlas_unico_n.png")
	assert_eq(color.get_size(), size, "o json diz o tamanho da imagem")
	assert_eq(normal.get_size() * 2.0, size, "relevo em exatamente metade")
	assert_lte(size.x, 2048.0)
	assert_lte(size.y, 4096.0, "cabe no limite de textura da web")
	var all: Array[Rect2] = []
	for animation: Variant in (_data["animations"] as Dictionary):
		for side: Variant in ((_data["animations"] as Dictionary)[animation] as Dictionary):
			for raw: Variant in (((_data["animations"] as Dictionary)[animation] as Dictionary)[side] as Array):
				var rec: Dictionary = raw
				var area: Rect2 = Rect2(float(rec["x"]), float(rec["y"]), float(rec["w"]), float(rec["h"]))
				assert_true(Rect2(Vector2.ZERO, size).encloses(area), "%s %s dentro da imagem" % [animation, side])
				assert_eq(int(area.position.x) % 2 + int(area.position.y) % 2 + int(area.size.x) % 2 + int(area.size.y) % 2, 0,
						"%s %s: coordenadas pares (o relevo em meia resolução casa)" % [animation, side])
				assert_true(float(rec["ox"]) >= 0.0 and float(rec["oy"]) >= 0.0
						and float(rec["ox"]) + area.size.x <= FRAME and float(rec["oy"]) + area.size.y <= FRAME,
						"%s %s: o recorte cabe no quadro de 256 px" % [animation, side])
				all.append(area)
	assert_eq(all.size(), 176)
	var tight: int = 0
	for i: int in all.size():
		for j: int in range(i + 1, all.size()):
			# Com 2 px de margem em volta de cada um, nenhum recorte encosta em outro.
			if all[i].grow(1.0).intersects(all[j].grow(1.0)):
				tight += 1
	assert_eq(tight, 0, "pelo menos 2 px entre quadros: o filtro não puxa cor do vizinho")
