extends GutTest
## Efeitos fluidos do combate ([2] Artista Técnico, 01/12/2026): o CombatFx com o
## desenho suave (src/vfx/combat_fx_suave.gd). A API de antes continua igual, o
## suave desligado volta ao desenho e aos tempos de antes, há teto de efeitos, o
## relógio é o real (o tick de fora) e a poeira segue os sinais do herói.

var _fx: CombatFx = null


func before_each() -> void:
	_fx = CombatFx.new()
	# Este arquivo prova o desenho suave (código). Os efeitos com sprites livres têm o teste próprio (test_sprite_fx.gd).
	if _fx.sprites != null:
		_fx.remove_child(_fx.sprites)
		_fx.sprites.free()
		_fx.sprites = null
	add_child_autofree(_fx)


func _spawn_all(fx: CombatFx) -> void:
	fx.slash(Vector2(2.0, 2.0), Vector2.RIGHT, 1.6, 110.0, false)
	fx.slash(Vector2(2.0, 2.0), Vector2.RIGHT, 1.9, 140.0, true)
	fx.ring(Vector2(2.0, 2.0), 3.0)
	fx.spark(Vector2(3.0, 2.0), 60.0, false)
	fx.spark(Vector2(3.0, 2.0), 60.0, true)
	fx.burst(Vector2(3.0, 3.0), 50.0, Color("b8862f"), 40.0)
	fx.burst(Vector2(3.0, 3.0), 10.0, Color("e5383b"), 22.0)


func test_suave_is_on_by_default() -> void:
	assert_not_null(_fx.suave, "vfx_jam.json liga o suave")


func test_old_api_still_creates_every_effect() -> void:
	_spawn_all(_fx)
	assert_eq(_fx._items.size(), 8, "7 efeitos e a poeira do golpe forte")
	_fx.strike_shape(Strike.new())
	assert_eq(_fx._items.size(), 9)


func test_times_come_from_suave_when_on() -> void:
	_fx.slash(Vector2.ZERO, Vector2.RIGHT, 1.6, 110.0, false)
	_fx.burst(Vector2.ZERO, 10.0, Color.WHITE, 30.0)
	assert_almost_eq(float(_fx._items[0]["time"]), _fx.suave.time_of(CombatFx.Kind.SLASH), 0.0001)
	assert_almost_eq(float(_fx._items[1]["time"]), _fx.suave.time_of(CombatFx.Kind.BURST), 0.0001)


func test_off_gives_the_old_times_and_no_dust() -> void:
	_fx.suave = null
	_spawn_all(_fx)
	assert_almost_eq(float(_fx._items[0]["time"]), CombatFx.SLASH_TIME, 0.0001)
	assert_almost_eq(float(_fx._items[2]["time"]), CombatFx.RING_TIME, 0.0001)
	assert_almost_eq(float(_fx._items[3]["time"]), CombatFx.SPARK_TIME, 0.0001)
	assert_almost_eq(float(_fx._items[5]["time"]), CombatFx.BURST_TIME, 0.0001)
	assert_eq(_fx._items.size(), 7, "sem suave o golpe forte não levanta poeira")
	_fx.dust(Vector2.ZERO, Vector2.RIGHT, &"step")
	assert_eq(_fx._items.size(), 7, "sem suave não há poeira")


func test_items_expire_on_the_outside_clock() -> void:
	_spawn_all(_fx)
	_fx.dust(Vector2.ZERO, Vector2.RIGHT, &"step")
	_fx.tick(0.1)
	assert_gt(_fx._items.size(), 0)
	var longest: float = 0.0
	for kind: int in [CombatFx.Kind.SLASH, CombatFx.Kind.RING, CombatFx.Kind.SPARK,
			CombatFx.Kind.BURST, CombatFx.Kind.DUST]:
		longest = maxf(longest, _fx.suave.time_of(kind))
	_fx.tick(longest)
	assert_eq(_fx._items.size(), 0, "tudo some no tempo dado, sem relógio próprio")


func test_item_cap_drops_the_oldest() -> void:
	for i: int in CombatFx.MAX_ITEMS + 25:
		_fx.spark(Vector2(float(i), 0.0), 40.0, false)
	assert_eq(_fx._items.size(), CombatFx.MAX_ITEMS)
	assert_eq(CombatFx.MAX_ITEMS, 96)
	assert_eq((_fx._items[0]["origin"] as Vector2).x, 25.0, "os 25 mais velhos saíram")


func test_drawing_every_kind_through_a_frame_does_not_fail() -> void:
	_spawn_all(_fx)
	_fx.dust(Vector2(1.0, 1.0), Vector2.RIGHT, &"heavy")
	var ground: Node2D = autofree(Node2D.new())
	add_child(ground)
	for i: int in 40:
		_fx.tick(1.0 / 60.0)
		_fx.suave.draw_ground(ground, _fx._items)
	await wait_process_frames(2)
	assert_true(true)


func test_a_burst_keeps_its_shards_between_frames() -> void:
	_fx.burst(Vector2(3.0, 3.0), 50.0, Color("b8862f"), 40.0)
	_fx.tick(0.1)
	var suave: CombatFxSuave = _fx.suave
	suave.draw_air(_fx, _fx._items)
	var first: PackedVector2Array = suave._air.points.duplicate()
	suave.draw_air(_fx, _fx._items)
	assert_eq(suave._air.points, first, "a mesma semente: as lascas não tremem")


func test_watch_hero_turns_signals_into_dust_once() -> void:
	var hero: Hero = autofree(Hero.new())
	hero.ground_pos = Vector2(2.0, 2.0)
	_fx.watch_hero(hero)
	_fx.watch_hero(hero)  # duas vezes não liga duas vezes
	hero.stepped.emit(Vector2(2.0, 2.0), Vector2.RIGHT)
	hero.dodged.emit(Vector2(2.0, 2.0), Vector2.UP)
	hero.dodge_ended.emit(Vector2(3.0, 2.0), Vector2.UP)
	hero.special_started.emit()
	assert_eq(_fx._items.size(), 4)
	for item: Dictionary in _fx._items:
		assert_eq(int(item["kind"]), CombatFx.Kind.DUST)


func test_air_effects_are_one_triangle_list() -> void:
	_spawn_all(_fx)
	_fx.tick(0.05)
	_fx.suave.draw_air(_fx, _fx._items)
	var tris: VfxTris = _fx.suave._air
	assert_gt(tris.points.size(), 0)
	assert_eq(tris.points.size() % 3, 0)
	assert_eq(tris.points.size(), tris.colors.size())


func test_dust_kinds_have_their_own_strength() -> void:
	for kind: StringName in [&"step", &"dodge_start", &"dodge_end", &"heavy", &"special"]:
		_fx.dust(Vector2.ZERO, Vector2.RIGHT, kind)
	assert_eq(_fx._items.size(), 5)
	assert_gt(float(_fx._items[1]["strength"]), float(_fx._items[0]["strength"]), "a esquiva levanta mais que o passo")


func test_items_hold_positions_not_actors() -> void:
	_spawn_all(_fx)
	for item: Dictionary in _fx._items:
		for value: Variant in item.values():
			assert_false(value is Object, "o fx guarda só posições e números, nunca o inimigo")
