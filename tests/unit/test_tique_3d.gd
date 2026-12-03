extends GutTest
## VOLTA AO 2D (02/12/2026): as funções _3d_test_* conferiam a arte 3D (atlas do herói, Atirador ou Tique) e estão desligadas (o GUT não roda função que começa com _); para religar com a arte 3D, tire o prefixo _3d_. Lista em tests/unit/antigo/LEIA_ME_volta_ao_2d.md.
## O Tique 3D no jogo (production/qa/tripo-inimigos/plano_tique.md; visto final do Diretor de Arte em 02/12/2026): o bloco
## "tique" de actor_sprites.json existe e bate com o atlas, o Tique nasce com a arte nova, a RESERVA (o Corda-Curta a 55%)
## volta com a chave "art_3d" desligada e sozinha se o atlas falta, nenhum número de gameplay mudou (só a arte), a barra
## de vida e o centro dos efeitos ficam no corpo novo, e a memória o libera. Sem janela.

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const ATLAS_BASE: String = "res://assets/art/characters/char_tique_atlas_unico"
const OLD_ENEMIES: String = "res://assets/data/antigo/combat_enemies_antes_do_tique_3d_2026-12-02.json.txt"
const ROOM: Dictionary = {
	"size_u": [30, 20],
	"hero_start": [15, 10],
	"attack_tokens": {"melee": 2, "ranged": 1},
	"token_rest": 0.0,
	"waves": [],
}
## Só o desenho mudou: tudo isto fica como estava antes de o Tique 3D entrar.
const ART_KEYS: Array[String] = ["_comment", "art", "art_scale", "body_height_px", "art_3d", "fallback"]
const FRAMES: Dictionary = {"idle": 4, "andar": 4, "aviso": 3, "ataque": 3, "dano": 2, "morte": 5}

var _room: CombatRoom = null
var _world: CombatWorld = null


func before_each() -> void:
	ActorSprite._atlases.erase("tique")
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.room_override = GameData.merged(ROOM, {})
	add_child_autofree(_room)
	_room.set_process(false)
	_room.world.set_process(false)
	_world = _room.world


func after_each() -> void:
	ActorSprite._atlases.erase("tique")


func _entry() -> Dictionary:
	return ((GameData.load_json("res://assets/data/combat_enemies.json")["enemies"] as Dictionary)["tique"] as Dictionary).duplicate(true)


func _spawn(entry: Dictionary) -> Enemy:
	var enemy: Enemy = (load(str(entry["scene"])) as PackedScene).instantiate()
	enemy.setup(&"tique", entry, 0.0)
	_world.add_enemy(enemy, Vector2(10.0, 10.0))
	return enemy


func _atlas_json() -> Dictionary:
	return GameData.load_json(ATLAS_BASE + ".json")


# ------------------------------------------------------------------ o bloco e o atlas

func _3d_test_the_block_exists_and_matches_the_atlas() -> void:
	var block: Dictionary = GameData.actor_sprite("tique")
	assert_false(block.is_empty(), "o bloco tique está em actor_sprites.json")
	var atlas: Dictionary = _atlas_json()
	assert_eq(int(block["frame_px"]), 128)
	assert_eq(int(atlas["frame_px"]), int(block["frame_px"]), "quadro do atlas = quadro do bloco")
	assert_eq(block["pivot_px"], [64.0, 92.0], "pivô pedido no plano")
	assert_eq(atlas["pivot_px"], block["pivot_px"], "pivô do atlas = pivô do bloco")
	assert_eq(str(block["art"]), str(atlas["art"]))
	var animations: Dictionary = block["animations"]
	assert_eq(float(animations["idle"]["fps"]), 6.0)
	assert_true(bool(animations["idle"]["loop"]))
	assert_eq(float(animations["andar"]["fps"]), 10.0)
	assert_true(bool(animations["andar"]["loop"]))
	assert_eq(animations["ataque"]["phases"], [0.0, 1.0, 2.0])
	assert_eq(float(animations["dano"]["fps"]), 12.0)
	assert_eq(float(animations["morte"]["seconds"]), 0.5)
	assert_eq(str(animations["brecha"]["fallback"]), "idle", "sem brecha própria: usa o idle")


func _3d_test_the_frames_per_animation_and_side_match_the_json() -> void:
	var listed: Dictionary = _atlas_json()["animations"]
	for animation: String in FRAMES:
		for side: String in ["se", "ne"]:
			assert_eq((listed[animation][side] as Array).size(), int(FRAMES[animation]), "%s %s" % [animation, side])
	assert_true(ActorSprite.art_available("tique"), "o jogo aceita o atlas (conferência do EnemyAtlas)")
	var atlas: Dictionary = ActorSprite._atlas_of("tique")
	assert_eq(EnemyAtlas.problems(atlas, GameData.actor_sprite("tique")).size(), 0)


func _3d_test_each_animation_shows_the_json_frames_in_se_and_ne() -> void:
	var listed: Dictionary = _atlas_json()["animations"]
	var sprite: ActorSprite = ActorSprite.make("tique")
	add_child_autofree(sprite)
	var toward: Dictionary = {"se": Vector2(1.0, 0.0), "ne": Vector2(0.0, -1.0)}
	for animation: String in FRAMES:
		for side: String in ["se", "ne"]:
			var records: Array = listed[animation][side]
			for index: int in [0, records.size() - 1]:
				sprite.play_span(animation, 0.0 if index == 0 else 1.0, toward[side])
				var record: Dictionary = records[index]
				assert_eq(sprite.shown_side(), side, "%s lado" % animation)
				assert_eq(sprite.frame_index(), index, "%s %s quadro" % [animation, side])
				assert_eq(sprite.region_rect, Rect2(float(record["x"]), float(record["y"]), float(record["w"]), float(record["h"])),
						"%s %s q%d: o recorte é o do json" % [animation, side, index])
	# O espelho: a direção para a esquerda no chão vira flip_h do mesmo quadro.
	sprite.play_span("idle", 0.0, Vector2(0.0, 1.0))
	assert_true(sprite.flip_h, "sw = o se espelhado")
	assert_eq(sprite.shown_side(), "se")
	sprite.play_span("idle", 0.0, Vector2(-1.0, 0.0))
	assert_true(sprite.flip_h, "nw = o ne espelhado")
	assert_eq(sprite.shown_side(), "ne")


func _3d_test_the_attack_phases_play_q0_q1_q2() -> void:
	var enemy: Enemy = _spawn(_entry())
	enemy._set_state(Enemy.State.STRIKING)
	var strike_time: float = enemy._num("strike_time")
	for case: Array in [[0.01, 0], [strike_time + 0.04, 1], [strike_time + 0.22, 2]]:
		enemy._strike_clock = float(case[0])
		enemy._update_sprite(0.0)
		assert_eq(enemy._sprite.frame_index(), int(case[1]), "ataque a %.2f s" % float(case[0]))
	enemy._set_state(Enemy.State.TELEGRAPH)
	enemy._state_time = enemy._num("telegraph") * 0.99
	enemy._update_sprite(0.0)
	assert_eq(enemy._sprite.shown_animation(), "aviso")
	assert_eq(enemy._sprite.frame_index(), 2, "o aviso trava no 3º quadro (q2)")


# ------------------------------------------------------------------ quem usa a arte nova e a reserva

func _3d_test_the_tique_is_born_with_the_new_art() -> void:
	var enemy: Enemy = _spawn(_entry())
	assert_not_null(enemy._sprite)
	assert_false(enemy._sprite._atlas.is_empty(), "usa o atlas 3D")
	assert_eq(enemy.art_scale, 1.0)
	assert_eq(enemy.body_height_px, 40.0)
	var pick: Dictionary = EnemyArt.resolve(_entry(), "tique")
	assert_eq(str(pick["art"]), "tique")
	assert_false(bool(pick["fallback"]))


func test_the_reserve_with_the_key_off() -> void:
	var entry: Dictionary = _entry()
	entry["art_3d"] = false
	var enemy: Enemy = _spawn(entry)
	assert_not_null(enemy._sprite)
	assert_true(enemy._sprite._atlas.is_empty(), "sem atlas: as tiras do Corda-Curta")
	assert_eq(enemy.art_scale, 0.55, "o Corda-Curta a 55% de hoje")
	assert_eq(enemy.body_height_px, -1.0, "a altura padrão de hoje")
	assert_eq(enemy._body_height_px() * enemy.art_scale, 112.0 * 0.55, "barra de vida e efeitos na mesma altura de hoje")
	enemy._update_sprite(0.0)
	assert_eq(enemy._sprite.shown_animation(), "idle")
	assert_true(bool(EnemyArt.resolve(entry, "tique")["fallback"]))


## TIQUE 2D (chefe, 02/12/2026 à tarde): o Tique tem tiras próprias (char_tique_<animação>_se_256.png). Sem atlas, a
## arte vale pelas tiras: nasce com o desenho próprio, escala 1 e 52 px de corpo, e não cai na reserva.
func test_the_tique_is_born_with_its_own_2d_strips() -> void:
	ActorSprite._atlases["tique"] = {}
	assert_true(ActorSprite.art_available("tique"), "sem atlas, valem as tiras 2D do Tique")
	var enemy: Enemy = _spawn(_entry())
	assert_not_null(enemy._sprite, "o Tique é desenhado")
	assert_true(enemy._sprite._atlas.is_empty(), "sem atlas: tiras")
	assert_eq(enemy.art_scale, 1.0)
	assert_eq(enemy.body_height_px, 52.0)
	assert_false(bool(EnemyArt.resolve(_entry(), "tique")["fallback"]))
	enemy._update_sprite(0.0)
	assert_eq(enemy._sprite.shown_animation(), "idle")
	assert_not_null(enemy._sprite.texture)
	for animation: String in ["idle", "andar", "aviso", "ataque", "dano", "morte"]:
		assert_true(enemy._sprite.has_own(animation), "tira própria: %s" % animation)
	assert_true(enemy._sprite.has("brecha"), "brecha usa o idle")


func test_enemies_without_a_reserve_block_are_untouched() -> void:
	for id: String in ["corda_curta", "atirador_ponteiros"]:
		var entry: Dictionary = (GameData.load_json("res://assets/data/combat_enemies.json")["enemies"] as Dictionary)[id]
		var pick: Dictionary = EnemyArt.resolve(entry, id)
		assert_false(bool(pick["fallback"]), id)
		assert_eq(float(pick["art_scale"]), GameData.num(entry, "art_scale", 1.0), id)
		assert_lt(float(pick["body_height_px"]), 0.0, "%s segue com a altura padrão" % id)


# ------------------------------------------------------------------ só a arte mudou

func test_no_gameplay_number_changed() -> void:
	var old: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(OLD_ENEMIES)) as Dictionary)["enemies"]["tique"]
	var now: Dictionary = _entry()
	for key: Variant in old.keys():
		if ART_KEYS.has(str(key)):
			continue
		assert_eq(now.get(key), old[key], "tique.%s igual ao de antes" % str(key))
	for key: Variant in now.keys():
		if ART_KEYS.has(str(key)):
			continue
		assert_true(old.has(key), "tique.%s não é chave nova" % str(key))
	# E com a reserva ligada o inimigo tem os mesmos números do da arte nova.
	var off: Dictionary = _entry()
	off["art_3d"] = false
	var with_new: Enemy = _spawn(_entry())
	var with_old: Enemy = _spawn(off)
	for property: String in ["max_health", "body_radius"]:
		assert_eq(with_new.get(property), with_old.get(property), property)
	for key: String in ["reach", "arc_degrees", "damage", "telegraph", "aim_lock", "strike_time", "recovery", "attack_distance", "wait_distance"]:
		assert_eq(with_new._num(key), with_old._num(key), key)


func _3d_test_the_health_bar_and_effects_follow_the_new_body() -> void:
	var enemy: Enemy = _spawn(_entry())
	assert_eq(enemy._body_height_px() * enemy.art_scale, 40.0, "a barra de vida e o sinal de alerta ficam 40 px acima dos pés")
	assert_eq(enemy.center_height_px(), 20.0, "o efeito de golpe e a faísca saem do meio do corpo (20 px)")
	# O corpo novo: o topo do bicho (do json) fica a ~40 px do pivô; a barra tem de ficar acima dele.
	var tops: Array[float] = []
	var pivot_y: float = float((_atlas_json()["pivot_px"] as Array)[1])
	for animation: String in ["idle", "andar", "aviso", "ataque"]:
		for side: String in ["se", "ne"]:
			for record: Dictionary in (_atlas_json()["animations"][animation][side] as Array):
				tops.append(pivot_y - float(record["oy"]))
	assert_lte(tops.max(), enemy._body_height_px() * enemy.art_scale + 0.5, "nenhum quadro de combate passa da altura do corpo")


# ------------------------------------------------------------------ memória

func _3d_test_memory_releases_the_tique_atlas_and_it_comes_back() -> void:
	var enemy: Enemy = _spawn(_entry())
	assert_true(ActorSprite._atlases.has("tique"))
	assert_true(ResourceLoader.has_cached(ATLAS_BASE + ".png"), "o atlas está na memória")
	enemy.free()
	var freed: Dictionary = VigiaArena.release()
	assert_false(ActorSprite._atlases.has("tique"), "a arena do Vigia solta o Tique: %s" % str(freed))
	assert_false(ResourceLoader.has_cached(ATLAS_BASE + ".png"), "e a textura sai da memória")
	var again: Enemy = _spawn(_entry())
	assert_false(again._sprite._atlas.is_empty(), "ao voltar a uma sala comum o Tique recarrega sozinho")
	again._update_sprite(0.0)
	assert_not_null(again._sprite.texture)
