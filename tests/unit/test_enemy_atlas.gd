extends GutTest
## VOLTA AO 2D (02/12/2026): as funções _3d_test_* conferiam a arte 3D (atlas do herói, Atirador ou Tique) e estão desligadas (o GUT não roda função que começa com _); para religar com a arte 3D, tire o prefixo _3d_. Lista em tests/unit/antigo/LEIA_ME_volta_ao_2d.md.
## A conferência do atlas 3D de inimigo (src/ai/enemy_atlas.gd): o atlas só entra se não muda o tempo
## de golpe (soma de "phases" = quadros), se toda animação dos dados tem arte e se cada quadro cabe.
## Sem janela e sem imagem: tudo sobre o JSON do atlas e sobre actor_sprites.json.

const HERO_JSON: String = "res://assets/art/characters/char_heroi_atlas_unico.json"
## Quadros por animação de um atlas de teste do Corda-Curta (as fases de "ataque" [0,1,3] somam 4).
const CORDA: Dictionary = {"idle": 12, "andar": 10, "aviso": 8, "ataque": 4, "brecha": 6, "dano": 3, "morte": 12}


## Um JSON de atlas de teste: cada animação com count quadros nos dois lados, em grade de 64x64 dentro
## de 2048 px, cada um pequeno o bastante para caber no quadro de 256 px.
func _json(counts: Dictionary, back_counts: Dictionary = {}) -> Dictionary:
	var animations: Dictionary = {}
	var cell: int = 0
	for animation: Variant in counts:
		var sides: Dictionary = {}
		for side: String in ["se", "ne"]:
			var count: int = int(counts[animation])
			if side == "ne" and back_counts.has(animation):
				count = int(back_counts[animation])
			var list: Array = []
			for i: int in count:
				list.append({"x": (cell % 32) * 64, "y": (cell / 32) * 64, "w": 60, "h": 60, "ox": 100, "oy": 150})
				cell += 1
			sides[side] = list
		animations[str(animation)] = sides
	return {"schema": "trimmed_atlas_v1", "size": [2048, 2048], "animations": animations}


func _cfg(actor: String) -> Dictionary:
	return GameData.actor_sprite(actor)


func _3d_test_the_real_hero_atlas_passes() -> void:
	var problems: Array[String] = EnemyAtlas.problems_of_json(GameData.load_json(HERO_JSON), _cfg("heroi"))
	assert_eq(problems, [] as Array[String], "o atlas do herói é válido: %s" % str(problems))


func test_a_matching_enemy_atlas_passes() -> void:
	assert_eq(EnemyAtlas.problems_of_json(_json(CORDA), _cfg("corda_curta")), [] as Array[String])


func test_the_ranged_enemy_may_use_a_fallback_for_brecha() -> void:
	# O Atirador diz brecha -> idle: sem "brecha" no atlas basta a de reserva.
	var counts: Dictionary = {"idle": 12, "andar": 10, "aviso": 8, "ataque": 3, "dano": 3, "morte": 12}
	assert_eq(EnemyAtlas.problems_of_json(_json(counts), _cfg("atirador_ponteiros")), [] as Array[String])


func test_phases_that_do_not_add_up_are_refused() -> void:
	var counts: Dictionary = CORDA.duplicate()
	counts["ataque"] = 6
	var problems: Array[String] = EnemyAtlas.problems_of_json(_json(counts), _cfg("corda_curta"))
	assert_eq(problems.size(), 1, str(problems))
	assert_true(problems[0].begins_with("ataque:"), problems[0])


func test_a_missing_animation_without_fallback_is_refused() -> void:
	var counts: Dictionary = CORDA.duplicate()
	counts.erase("brecha")
	var problems: Array[String] = EnemyAtlas.problems_of_json(_json(counts), _cfg("corda_curta"))
	assert_eq(problems.size(), 1, str(problems))
	assert_true(problems[0].begins_with("brecha:"), problems[0])


func test_back_side_with_another_count_is_refused() -> void:
	var problems: Array[String] = EnemyAtlas.problems_of_json(_json(CORDA, {"andar": 8}), _cfg("corda_curta"))
	assert_eq(problems.size(), 1, str(problems))
	assert_true(problems[0].begins_with("andar:"), problems[0])


func test_a_frame_outside_the_image_or_the_256_box_is_refused() -> void:
	var data: Dictionary = _json(CORDA)
	var frames: Array = ((data["animations"] as Dictionary)["idle"] as Dictionary)["se"]
	(frames[0] as Dictionary)["x"] = 2040
	assert_true(EnemyAtlas.problems_of_json(data, _cfg("corda_curta")).size() > 0, "fora da imagem")
	data = _json(CORDA)
	frames = ((data["animations"] as Dictionary)["idle"] as Dictionary)["se"]
	(frames[1] as Dictionary)["ox"] = 220
	assert_true(EnemyAtlas.problems_of_json(data, _cfg("corda_curta")).size() > 0, "ox + w passa dos 256 px")


func test_wrong_schema_or_oversized_image_or_no_idle_is_refused() -> void:
	var data: Dictionary = _json(CORDA)
	data["schema"] = "outro"
	assert_eq(EnemyAtlas.problems_of_json(data, _cfg("corda_curta")).size(), 1)
	data = _json(CORDA)
	data["size"] = [8192, 2048]
	assert_true(EnemyAtlas.problems_of_json(data, _cfg("corda_curta")).size() > 0, "passa do limite de textura")
	var counts: Dictionary = CORDA.duplicate()
	counts.erase("idle")
	assert_true(EnemyAtlas.problems_of_json(_json(counts), _cfg("corda_curta")).size() > 0, "sem idle")


func _3d_test_expected_frames_comes_from_the_phases_only() -> void:
	var animations: Dictionary = _cfg("corda_curta")["animations"]
	assert_eq(EnemyAtlas.expected_frames(animations["ataque"]), 4)
	assert_eq(EnemyAtlas.expected_frames(animations["idle"]), -1, "idle: o tempo vem do fps, quadros livres")
	assert_eq(EnemyAtlas.expected_frames(_cfg("heroi")["animations"]["ataque3"]), 16)


# --- O gancho do ActorSprite.make(): atlas recusado volta para as tiras; atlas bom é usado ---

func _fake_atlas(counts: Dictionary) -> Dictionary:
	var image: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	return {"color": ImageTexture.create_from_image(image), "normal": null, "size": Vector2(2048.0, 2048.0),
			"animations": EnemyAtlas.parse_animations(_json(counts))}


func after_each() -> void:
	ActorSprite._atlases.erase("cordacurta")


func _hook_is_in() -> bool:
	return FileAccess.get_file_as_string("res://src/gameplay/actor_sprite.gd").contains("EnemyAtlas.problems")


func test_a_bad_atlas_falls_back_to_the_strips_of_today() -> void:
	if not _hook_is_in():
		pending("gancho em actor_sprite.gd aguarda o OK do Programador Líder (proposta em src/gameplay/antigo/)")
		return
	var counts: Dictionary = CORDA.duplicate()
	counts["ataque"] = 6
	ActorSprite._atlases["cordacurta"] = _fake_atlas(counts)
	var sprite: ActorSprite = ActorSprite.make("corda_curta")
	assert_not_null(sprite, "o Corda-Curta continua com arte")
	autofree(sprite)
	assert_true(sprite._atlas.is_empty(), "atlas recusado: usa as tiras")
	assert_eq(sprite.region_rect.size, Vector2(256.0, 256.0), "um quadro de 256 px da tira")
	assert_true(ActorSprite._atlas_of("cordacurta").is_empty(), "a recusa fica guardada")


func test_a_good_atlas_is_used_and_keeps_the_attack_timing() -> void:
	if not _hook_is_in():
		pending("gancho em actor_sprite.gd aguarda o OK do Programador Líder")
		return
	ActorSprite._atlases["cordacurta"] = _fake_atlas(CORDA)
	var sprite: ActorSprite = ActorSprite.make("corda_curta")
	assert_not_null(sprite)
	autofree(sprite)
	assert_false(sprite._atlas.is_empty(), "atlas aceito")
	assert_eq(sprite.frame_count("ataque"), 4)
	# Os quadros do golpe saem do relógio como com as tiras: preparo 0 quadros, ativo 1, recuperação 3.
	var toward: Vector2 = Vector2(1.0, 0.2)
	sprite.play_phases("ataque", 0.0, 0.12, 0.3, 0.05, toward)
	assert_eq(sprite.frame_index(), 0, "ativo: o quadro do acerto")
	sprite.play_phases("ataque", 0.0, 0.12, 0.3, 0.12 + 0.31, toward)
	assert_eq(sprite.frame_index(), 3, "no fim fica o último")


const ATIRADOR_GAME: String = "res://assets/art/characters/char_atirador_atlas_unico.json"
const ATIRADOR_QA: String = "res://production/qa/tripo-inimigos/atirador/render/atlas/char_atirador_atlas_unico.json"


func test_the_real_3d_atirador_atlas_passes_the_check() -> void:
	var path: String = ATIRADOR_GAME if FileAccess.file_exists(ATIRADOR_GAME) else ATIRADOR_QA
	if not FileAccess.file_exists(path):
		pending("atlas do Atirador não existe em assets/art nem na pasta de QA")
		return
	var data: Dictionary = GameData.load_json(path)
	var problems: Array[String] = EnemyAtlas.problems_of_json(data, _cfg("atirador_ponteiros"))
	assert_eq(problems, [] as Array[String], "atlas 3D do Atirador: %s" % str(problems))


func _3d_test_the_atirador_in_game_uses_its_3d_atlas_on_both_sides() -> void:
	if not FileAccess.file_exists(ATIRADOR_GAME):
		pending("atlas do Atirador ainda não entrou em assets/art/characters")
		return
	ActorSprite._atlases.erase("atirador")
	var sprite: ActorSprite = ActorSprite.make("atirador_ponteiros")
	assert_not_null(sprite)
	autofree(sprite)
	assert_false(sprite._atlas.is_empty(), "Atirador carrega o atlas 3D em jogo")
	assert_eq(sprite.frame_count("ataque"), 3, "ataque mantém os 3 quadros de phases [0,1,2]")
	assert_eq(sprite.frame_count("brecha"), sprite.frame_count("idle"), "brecha usa idle como reserva")
	sprite.play_clock("idle", 0.0, Vector2(1.0, 0.0))
	var front_rect: Rect2 = sprite.region_rect
	sprite.play_clock("idle", 0.0, Vector2(-1.0, 0.0))
	assert_ne(sprite.region_rect, front_rect, "olhar para cima troca para o lado de costas (ne)")
