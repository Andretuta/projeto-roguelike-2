extends GutTest
## A memória dos bonecos (production/orcamento-cenario-3d.md, 3.1): a arena do Vigia libera os atlas e as tiras que ela
## não usa (o herói nunca sai), tudo recarrega sem erro ao voltar a uma sala comum (5 recomeços sem vazamento), e
## todo atlas de boneco é importado SEM mipmaps (o ActorSprite desenha sem eles; tirar corta 25% da memória sem
## mudar a imagem). Sem janela.

# Volta ao 2D (02/12/2026): o herói e o Atirador voltaram às tiras; o atlas 3D deles está em antigo/3d_2026-12-02/.
const HERO_ATLAS: String = "res://assets/art/characters/char_heroi_idle_se_256.png"
const SHOOTER_ATLAS: String = "res://assets/art/characters/char_atirador_idle_se_256.png"
const SHOOTER_STRIP: String = "res://assets/art/characters/char_atirador_idle_se_256.png"
const MELEE_STRIP: String = "res://assets/art/characters/char_cordacurta_idle_se_256.png"
const POINTER_ATLAS: String = "res://assets/art/projectiles/proj_ponteiro_atlas_unico.png"
const POINTER_DIR: String = "res://assets/art/projectiles/"
const POINTER_NAME: String = "proj_ponteiro_atlas_unico"


func before_each() -> void:
	ActorSprite.release_unused([])
	Projectile.release_models()


func after_each() -> void:
	ActorSprite._atlases.erase("vigia")
	ActorSprite._atlases.erase("vigia_cabeca_f2")


# Como uma sala comum usa a arte: herói, Corda-Curta, Tique (a mesma arte), Atirador e o ponteiro. Devolve os nós
# para o teste soltá-los (a sala saindo da cena).
func _use_common_room_art() -> Array[ActorSprite]:
	var sprites: Array[ActorSprite] = []
	for actor_id: String in ["heroi", "corda_curta", "atirador_ponteiros"]:
		var sprite: ActorSprite = ActorSprite.make(actor_id)
		assert_not_null(sprite, "%s tem arte" % actor_id)
		if sprite != null:
			sprites.append(sprite)
	Projectile.model_of(POINTER_NAME, POINTER_DIR)
	return sprites


func _free_all(sprites: Array[ActorSprite]) -> void:
	for sprite: ActorSprite in sprites:
		sprite.free()
	sprites.clear()


func test_the_arena_releases_common_room_art_and_the_hero_stays() -> void:
	var sprites: Array[ActorSprite] = _use_common_room_art()
	assert_true(ResourceLoader.has_cached(SHOOTER_ATLAS), "o Atirador está na memória na sala comum")
	assert_true(ResourceLoader.has_cached(MELEE_STRIP), "as tiras do Corda-Curta também")
	assert_true(ResourceLoader.has_cached(POINTER_ATLAS), "e o ponteiro")
	assert_true(ResourceLoader.has_cached(HERO_ATLAS), "e o herói (tira)")
	# A sala comum sai da cena (os nós soltam as texturas); a arena monta e libera.
	_free_all(sprites)
	var freed: Dictionary = VigiaArena.release()
	assert_true(int(freed["atlases"]) >= 1, "saiu atlas: %s" % str(freed))
	assert_false(ResourceLoader.has_cached(SHOOTER_ATLAS), "Atirador liberado")
	assert_false(ResourceLoader.has_cached(SHOOTER_STRIP), "tiras do Atirador liberadas")
	assert_false(ResourceLoader.has_cached(POINTER_ATLAS), "ponteiro liberado")
	assert_true(ResourceLoader.has_cached(HERO_ATLAS), "o herói NUNCA sai: tira de cor")
	assert_false(_strips_of("heroi").is_empty(), "cache de tiras do herói de pé")
	# Desde 02/12/2026 o dado do Vigia aponta para a arte própria (tiras 2D): ela e a camada da cabeça são o que a arena usa.
	assert_eq(VigiaArena.actors(), ["vigia", "vigia_cabeca_f2"] as Array[String], "arte própria do Vigia")
	# Com o corpo provisório pedido pelo dado (volta atrás), a arte do Corda-Curta fica.
	var provisional: Dictionary = {"art": "corda_curta", "scale": 1.8}
	assert_eq(VigiaArena.actors(provisional), ["corda_curta"] as Array[String], "provisório")


func test_strips_are_released_too() -> void:
	var melee: ActorSprite = ActorSprite.make("corda_curta")
	melee.play_clock("andar", 0.0, Vector2.RIGHT)
	assert_true(ResourceLoader.has_cached(MELEE_STRIP) and not _strips_of("cordacurta").is_empty(), "tiras na memória")
	melee.free()
	var freed: Dictionary = ActorSprite.release_unused([])
	assert_true(int(freed["strips"]) >= 2, "saíram as tiras: %s" % str(freed))
	assert_false(ResourceLoader.has_cached(MELEE_STRIP), "tira idle liberada")
	assert_true(_strips_of("cordacurta").is_empty(), "cache de tiras vazio para o Corda-Curta")


func _strips_of(art: String) -> Array:
	var found: Array = []
	for path: Variant in ActorSprite._strips.keys():
		if str(path).contains("char_%s_" % art):
			found.append(path)
	return found


func test_the_provisional_body_art_is_kept_when_the_vigia_atlas_is_missing() -> void:
	var sprites: Array[ActorSprite] = _use_common_room_art()
	_free_all(sprites)
	# O provisório (Corda-Curta) é usado pelo Vigia: monta antes de liberar, como o Vigia faz ao nascer.
	var boss_body: ActorSprite = ActorSprite.make("corda_curta")
	assert_true(ResourceLoader.has_cached(MELEE_STRIP))
	VigiaArena.release({"art": "corda_curta", "scale": 1.8})
	assert_true(ResourceLoader.has_cached(MELEE_STRIP), "o corpo provisório fica na memória")
	assert_false(ResourceLoader.has_cached(SHOOTER_ATLAS), "o resto sai")
	boss_body.free()


func test_the_own_art_keeps_the_vigia_and_the_head_layer_and_frees_the_provisional_body() -> void:
	var tex: Texture2D = ImageTexture.create_from_image(Image.create_empty(16, 16, false, Image.FORMAT_RGBA8))
	var frame: Dictionary = {"region": Rect2(0.0, 0.0, 2.0, 2.0), "origin": Vector2(10.0, 10.0)}
	# Atlas de mentira que passa na conferência do EnemyAtlas: toda animação declarada, com os quadros das fases.
	var declared: Dictionary = GameData.actor_sprite("vigia").get("animations", {})
	var animations: Dictionary = {}
	for animation: Variant in declared:
		var count: int = maxi(EnemyAtlas.expected_frames(declared[animation]), 2)
		var list: Array = []
		for _i: int in count:
			list.append(frame)
		animations[str(animation)] = {"se": list, "ne": list}
	var fake: Dictionary = {"color": tex, "normal": null, "size": tex.get_size(), "animations": animations}
	ActorSprite._atlases["vigia"] = fake
	ActorSprite._atlases["vigia_cabeca_f2"] = {"color": tex, "normal": null, "size": tex.get_size(),
			"animations": {"idle": {"se": [frame, frame]}}}
	var own_body: Dictionary = {"art": "vigia", "scale": 1.0, "fallback": {"art": "corda_curta", "scale": 1.8}}
	assert_eq(VigiaArena.actors(own_body), ["vigia", "vigia_cabeca_f2"] as Array[String])
	var sprites: Array[ActorSprite] = _use_common_room_art()
	_free_all(sprites)
	var freed: Dictionary = VigiaArena.release(own_body)
	assert_true(ActorSprite._atlases.has("vigia") and ActorSprite._atlases.has("vigia_cabeca_f2"), "o Vigia e a cabeça ficam")
	assert_false(_strips_of("cordacurta").size() > 0, "com a arte própria, o corpo provisório sai: %s" % str(freed))
	assert_true(ActorSprite._atlases.has("heroi"))


func test_after_the_arena_a_common_room_reloads_without_error() -> void:
	var sprites: Array[ActorSprite] = _use_common_room_art()
	_free_all(sprites)
	VigiaArena.release()
	assert_false(ResourceLoader.has_cached(SHOOTER_ATLAS))
	var started: int = Time.get_ticks_usec()
	var again: Array[ActorSprite] = _use_common_room_art()
	var reload_ms: float = float(Time.get_ticks_usec() - started) / 1000.0
	assert_eq(again.size(), 3, "os 3 bonecos voltam")
	assert_true(ResourceLoader.has_cached(SHOOTER_ATLAS), "o Atirador voltou à memória")
	assert_true(ResourceLoader.has_cached(MELEE_STRIP), "o Corda-Curta voltou")
	for sprite: ActorSprite in again:
		sprite.play_clock("idle", 0.0, Vector2.RIGHT)
		assert_not_null(sprite.texture, "desenha a textura relida")
	assert_true(Projectile.model_of(POINTER_NAME, POINTER_DIR).has("color"), "o ponteiro 3D voltou")
	gut.p("recarga de herói + Corda-Curta + Atirador + ponteiro depois da arena: %.1f ms (sem janela)" % reload_ms)
	_free_all(again)


func test_five_restarts_do_not_leak() -> void:
	var resources_after: Array[int] = []
	var objects_after: Array[int] = []
	for round_index: int in 6:
		var sprites: Array[ActorSprite] = _use_common_room_art()
		_free_all(sprites)
		VigiaArena.release()
		# Volta à sala comum e solta de novo: o ciclo de um recomeço da corrida.
		var back: Array[ActorSprite] = _use_common_room_art()
		_free_all(back)
		VigiaArena.release()
		resources_after.append(int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)))
		objects_after.append(int(Performance.get_monitor(Performance.OBJECT_COUNT)))
		assert_false(ResourceLoader.has_cached(SHOOTER_ATLAS), "rodada %d: Atirador fora" % round_index)
		assert_true(ResourceLoader.has_cached(HERO_ATLAS), "rodada %d: herói dentro" % round_index)
	# Do 2º recomeço ao 6º (5 recomeços depois do primeiro ciclo): nada cresce.
	assert_eq(resources_after[5], resources_after[1], "recursos estáveis em 5 recomeços: %s" % str(resources_after))
	assert_eq(objects_after[5], objects_after[1], "objetos estáveis em 5 recomeços: %s" % str(objects_after))


func test_release_unused_with_nothing_kept_still_never_frees_the_hero() -> void:
	var sprites: Array[ActorSprite] = _use_common_room_art()
	var result: Dictionary = ActorSprite.release_unused([])
	assert_true((result["kept"] as Array).has("heroi") and (result["kept"] as Array).has("heroipreparo"))
	assert_true(ActorSprite._atlases.has("heroi"))
	_free_all(sprites)


func test_preload_paths_and_art_paths() -> void:
	assert_eq(VigiaArena.preload_paths().size(), 0, "sem o atlas do Vigia, nada a pedir")
	var hero: Array[String] = ActorSprite.art_paths("heroi")
	assert_eq(hero.size(), 0, "em 2D o herói não tem atlas: nada a pedir por art_paths (as tiras vêm do ActorSprite)")
	assert_eq(ActorSprite.art_paths("nao_existe").size(), 0)
	assert_true(VigiaArena.is_arena({"kind": "mostrador"}))
	assert_false(VigiaArena.is_arena({"kind": "luta"}))


# ------------------------------------------------------------------ sem mipmaps nos atlas de boneco

func _import_files() -> Array[String]:
	var found: Array[String] = []
	for folder: String in ["res://assets/art/characters", "res://assets/art/projectiles"]:
		for file: String in DirAccess.get_files_at(folder):
			if file.ends_with("_atlas_unico.png.import") or file.ends_with("_atlas_unico_n.png.import"):
				found.append("%s/%s" % [folder, file])
	return found


func test_every_character_atlas_is_imported_without_mipmaps() -> void:
	var files: Array[String] = _import_files()
	assert_true(files.size() >= 2, "acha os atlas que sobraram (ponteiro; herói e Atirador voltaram às tiras): %d" % files.size())
	for path: String in files:
		var text: String = FileAccess.get_file_as_string(path)
		assert_true(text.contains("mipmaps/generate=false"), "%s: sem mipmaps (regra: o ActorSprite não os lê)" % path)
