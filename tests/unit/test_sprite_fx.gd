extends GutTest
## Efeitos com arte livre CC0 ([2] Artista Técnico, 02/12/2026): o SpriteFx (src/vfx/sprite_fx.gd) no lugar do desenho
## por código. Cada efeito tem enabled e fonte; "codigo" devolve o desenho de antes; a morte só vale para corpos grandes.

var _fx: CombatFx = null


func before_each() -> void:
	SpriteFx.fonte_override = {}
	_fx = CombatFx.new()
	add_child_autofree(_fx)


func after_each() -> void:
	SpriteFx.fonte_override = {}


func test_sprites_are_on_by_default() -> void:
	assert_not_null(_fx.sprites, "vfx_jam.json liga o bloco vfx_livres e as texturas existem")


func test_the_atlases_stay_inside_512_px() -> void:
	for file: String in ["kenney_corte.png", "kenney_part.png", "pvfx_atlas.png"]:
		var tex: Texture2D = load(SpriteFx.DIR + file) as Texture2D
		assert_not_null(tex, file)
		if tex != null:
			assert_lte(maxi(tex.get_width(), tex.get_height()), 512, "%s: nada de textura acima de 512" % file)


func test_slash_and_spark_are_drawn_by_sprites_not_by_the_old_code() -> void:
	_fx.slash(Vector2(2.0, 2.0), Vector2.RIGHT, 1.6, 110.0, false)
	_fx.spark(Vector2(3.0, 2.0), 60.0, true)
	assert_eq(_fx._items.size(), 0, "o código de antes não desenha o que o SpriteFx assumiu")
	assert_true(_fx.sprites.has_items())


func test_the_code_source_gives_the_old_drawing_back() -> void:
	SpriteFx.fonte_override = {"*": "codigo"}
	var old: CombatFx = CombatFx.new()
	add_child_autofree(old)
	assert_null(old.sprites, "fonte codigo em tudo desliga o SpriteFx")
	old.slash(Vector2(2.0, 2.0), Vector2.RIGHT, 1.6, 110.0, false)
	assert_eq(old._items.size(), 1)


func test_each_effect_can_take_the_other_source() -> void:
	SpriteFx.fonte_override = {"corte": "pvfx", "impacto": "codigo"}
	var mixed: CombatFx = CombatFx.new()
	add_child_autofree(mixed)
	mixed.slash(Vector2(2.0, 2.0), Vector2.RIGHT, 1.6, 110.0, true)
	mixed.spark(Vector2(3.0, 2.0), 60.0, false)
	assert_eq(String(mixed.sprites._items[0]["style"]), "pvfx")
	assert_eq(mixed._items.size(), 1, "o impacto ficou com o código")


func test_death_needs_a_big_body_and_small_bursts_keep_the_old_drawing() -> void:
	_fx.burst(Vector2(3.0, 3.0), 10.0, Color("e5383b"), 22.0)
	assert_eq(_fx._items.size(), 1, "o virote que some (22 px) segue no desenho de antes")
	_fx.burst(Vector2(3.0, 3.0), 50.0, Color("b8862f"), 60.0)
	assert_eq(_fx._items.size(), 1, "o inimigo que cai vai para o SpriteFx")
	assert_true(_fx.sprites.has_items())


func test_dust_goes_to_sprites_and_items_expire() -> void:
	_fx.dust(Vector2(2.0, 2.0), Vector2.RIGHT, &"step")
	assert_eq(_fx._items.size(), 0)
	assert_true(_fx.sprites.has_items())
	for i: int in 60:
		_fx.tick(0.1)
	assert_false(_fx.sprites.has_items(), "tudo some no tempo dado")


func test_the_cap_keeps_the_newest() -> void:
	for i: int in SpriteFx.MAX_ITEMS + 10:
		_fx.sprites.add_dust(Vector2(float(i), 0.0), Vector2.RIGHT, 1.0)
	assert_eq(_fx.sprites._items.size(), SpriteFx.MAX_ITEMS)


func test_the_heavy_cut_aiming_up_goes_behind_the_hero_and_the_rest_stays_in_front() -> void:
	# chão (0,-1) = cima-direita na tela (sobe); (1,0) = diagonal para baixo; (-1,-1) = cima
	_fx.slash(Vector2(2.0, 2.0), Vector2(0.0, -1.0), 2.0, 160.0, true)
	_fx.slash(Vector2(2.0, 2.0), Vector2(-0.70710678, -0.70710678), 2.0, 160.0, true)
	_fx.slash(Vector2(2.0, 2.0), Vector2(1.0, 0.0), 2.0, 160.0, true)
	_fx.slash(Vector2(2.0, 2.0), Vector2(0.0, -1.0), 1.6, 120.0, false)
	var cuts: Array = _fx.sprites._items.filter(func(item: Dictionary) -> bool: return String(item["fx"]) == "corte")
	var behind: Array = cuts.map(func(item: Dictionary) -> bool: return bool(item["atras"]))
	assert_eq(behind, [true, true, false, false], "forte para cima vai para trás; para baixo e o leve ficam na frente")
	assert_not_null(_fx.sprites._behind, "a camada de trás existe")


func test_the_pvfx_frame_data_is_complete() -> void:
	for name: String in ["quickdraw-slash", "greatsword-sweep", "metal-clang", "hit-spark", "death-poof", "dodge-roll-whoosh"]:
		assert_true(SpriteFx._pvfx.has(name), name)
		assert_gt((SpriteFx._pvfx[name]["frames"] as Array).size(), 0)
