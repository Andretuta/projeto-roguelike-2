extends GutTest
## Os 2 ganchos da torre para a memória da arena do Vigia (01/12/2026; decisão A + M do Diretor Técnico,
## production/orcamento-cenario-3d.md 3.1; a lógica é do Programador de Inimigos e Projéteis em VigiaArena):
##   (a) _request_next pede em segundo plano os arquivos do Vigia (VigiaArena.preload_paths) só quando a sala seguinte é a arena;
##   (b) _swap_rooms solta a arte do que a arena não usa (Atirador, Corda-Curta, ponteiro) só ao entrar nela;
##   (c) o herói nunca sai, em nenhuma troca; a troca entre salas comuns não solta nada;
##   (d) arena -> recomeço -> sala comum: a arte volta sem erro.
## Sem janela.

# Volta ao 2D (02/12/2026): herói e Atirador voltaram às tiras (o atlas 3D está em antigo/3d_2026-12-02/).
const HERO_ATLAS: String = "res://assets/art/characters/char_heroi_idle_se_256.png"
const SHOOTER_ATLAS: String = "res://assets/art/characters/char_atirador_idle_se_256.png"
const POINTER_ATLAS: String = "res://assets/art/projectiles/proj_ponteiro_atlas_unico.png"
const POINTER_DIR: String = "res://assets/art/projectiles/"
const POINTER_NAME: String = "proj_ponteiro_atlas_unico"

var _saved_vigia: Variant = null


class FakeInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


func before_each() -> void:
	ActorSprite.release_unused([])
	Projectile.release_models()
	_saved_vigia = null


func after_each() -> void:
	if _saved_vigia != null:
		var actors: Dictionary = GameData._read(GameData.ACTOR_SPRITES_PATH)["actors"]
		actors["vigia"] = _saved_vigia
		_saved_vigia = null
	ActorSprite.release_unused([])
	Projectile.release_models()


func _tower_run(index: int) -> TowerRun:
	var run: TowerRun = TowerRun.new()
	run.tower_name = "vigia"
	run.hero_input_source = FakeInput.new()
	add_child_autofree(run)
	run.set_process(false)
	run.start(index)
	return run


# Dá ao Vigia, só neste teste, a arte do herói (que existe): assim preload_paths() devolve arquivos de verdade enquanto o
# atlas do Vigia não chega. Devolvido no after_each.
func _lend_the_hero_art_to_the_vigia() -> void:
	var actors: Dictionary = GameData._read(GameData.ACTOR_SPRITES_PATH)["actors"]
	_saved_vigia = (actors["vigia"] as Dictionary).duplicate(true)
	(actors["vigia"] as Dictionary)["art"] = "heroi"


# Quantas tiras de desenho do personagem (o Corda-Curta não tem atlas, só tiras) estão guardadas no cache do ActorSprite.
func _strips_of(art: String) -> int:
	var count: int = 0
	for path: Variant in ActorSprite._strips.keys():
		if ActorSprite._strips[path] != null and str(path).begins_with("%schar_%s_" % [ActorSprite.ART_DIR, art]):
			count += 1
	return count


# O que a sala comum deixa na memória: herói, Corda-Curta, Atirador e o ponteiro.
func _warm_common_room_art() -> void:
	for actor_id: String in ["heroi", "corda_curta", "atirador_ponteiros"]:
		var sprite: ActorSprite = ActorSprite.make(actor_id)
		assert_not_null(sprite, "%s tem arte" % actor_id)
		if sprite != null:
			sprite.free()
	Projectile.model_of(POINTER_NAME, POINTER_DIR)


func _3d_test_the_floor_before_the_arena_requests_the_vigia_files_and_the_others_do_not() -> void:
	_lend_the_hero_art_to_the_vigia()
	var wanted: Array[String] = VigiaArena.preload_paths()
	assert_gt(wanted.size(), 0, "Regra: com arte, o Vigia tem arquivos a pedir (o teste empresta a do herói).")
	var before_arena: TowerRun = _tower_run(5)
	before_arena.room.room_cleared.emit(before_arena.room._stats())
	for path: String in wanted:
		assert_true(before_arena._requested.has(path), "Regra: no andar 6 a torre já pede %s para a arena." % path)
	var first: TowerRun = _tower_run(0)
	first.room.room_cleared.emit(first.room._stats())
	for path: String in wanted:
		assert_false(first._requested.has(path), "Regra: o andar 1 não pede a arte do Vigia (%s)." % path)
	before_arena._drop_requested()
	first._drop_requested()


func test_the_request_without_the_vigia_atlas_is_empty_and_changes_nothing() -> void:
	assert_eq(VigiaArena.preload_paths().size(), 0, "Hoje o atlas do Vigia ainda não existe: nada a pedir.")
	var run: TowerRun = _tower_run(5)
	run.room.room_cleared.emit(run.room._stats())
	assert_gt(run._requested.size(), 0, "A sala da arena e os inimigos seguem pedidos.")
	run._drop_requested()


func test_entering_the_arena_frees_the_common_room_art_and_keeps_the_hero() -> void:
	var run: TowerRun = _tower_run(5)
	_warm_common_room_art()
	assert_gt(_strips_of("atirador"), 0, "Antes: as tiras do Atirador estão na memória.")
	assert_gt(_strips_of("cordacurta"), 0, "Antes: as tiras do Corda-Curta estão na memória.")
	assert_true(Projectile._models.size() > 0, "Antes: o ponteiro 3D está na memória.")
	var hero: Hero = run.room.hero
	run._swap_rooms()
	assert_eq(run.floor_index, 6, "A torre entrou no 7º andar (a arena).")
	assert_eq(_strips_of("atirador"), 0, "Regra: ao entrar na arena as tiras do Atirador saem.")
	# O Corda-Curta só sai quando o Vigia tem atlas próprio: sem ele, o corpo provisório do chefe É o Corda-Curta 1,8x.
	var body_is_the_melee: bool = VigiaArena.actors().has("corda_curta")
	if body_is_the_melee:
		assert_gt(_strips_of("cordacurta"), 0, "Regra: sem o atlas do Vigia, as tiras do Corda-Curta (o corpo provisório) ficam.")
	else:
		assert_eq(_strips_of("cordacurta"), 0, "Regra: com o atlas do Vigia, as tiras do Corda-Curta saem.")
	assert_eq(Projectile._models.size(), 0, "Regra: e o desenho 3D do ponteiro.")
	assert_true(ActorSprite._atlases.has("heroi"), "Regra: o herói nunca sai.")
	assert_true(is_instance_valid(hero) and hero == run.room.hero, "O mesmo herói segue na sala nova.")
	await wait_frames(3)
	assert_false(ResourceLoader.has_cached(SHOOTER_ATLAS), "Depois que a sala antiga sai da cena, o arquivo do Atirador some da memória.")
	assert_false(ResourceLoader.has_cached(POINTER_ATLAS), "O arquivo do ponteiro também.")
	assert_true(ResourceLoader.has_cached(HERO_ATLAS), "E o do herói fica.")
	run._drop_requested()


func test_swapping_between_common_rooms_frees_nothing() -> void:
	var run: TowerRun = _tower_run(0)
	_warm_common_room_art()
	run._swap_rooms()
	assert_eq(run.floor_index, 1, "A torre subiu para o 2º andar (sala comum).")
	assert_true(ActorSprite._atlases.has("atirador"), "Regra: entre salas comuns nada é solto (o Atirador fica).")
	assert_gt(_strips_of("cordacurta"), 0, "As tiras do Corda-Curta ficam.")
	assert_gt(Projectile._models.size(), 0, "O ponteiro 3D fica.")
	run._drop_requested()


func test_arena_then_restart_then_common_room_reloads_without_error() -> void:
	var run: TowerRun = _tower_run(5)
	_warm_common_room_art()
	run._swap_rooms()
	await wait_frames(3)
	assert_false(ActorSprite._atlases.has("atirador"), "Na arena o Atirador não está na memória.")
	run.start(0)
	_warm_common_room_art()
	assert_true(ActorSprite._atlases.has("atirador"), "Regra: de volta à sala comum o Atirador carrega de novo.")
	assert_true(ActorSprite._atlases.has("heroi"), "E o herói segue.")
	var sprite: ActorSprite = ActorSprite.make("atirador_ponteiros")
	assert_not_null(sprite, "O Atirador tem arte de novo.")
	if sprite != null:
		sprite.play_clock("idle", 0.0, Vector2.RIGHT)
		assert_not_null(sprite.texture, "e desenha a textura relida")
		sprite.free()
	run._drop_requested()
