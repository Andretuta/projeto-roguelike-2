extends GutTest
## Peso do golpe ([2] Artista Técnico, 02/12/2026, pedido 4c506df4): o ImpactFx (src/vfx/impact_fx.gd) só mexe na
## imagem e na câmera. Dano, alcance e tempos do golpe não mudam; cada parte desliga por dado.

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const TEST_ROOM: Dictionary = {
	"size_u": [20, 12],
	"hero_start": [10, 6],
	"attack_tokens": {"melee": 2, "ranged": 1},
	"token_rest": 0.0,
	"waves": [],
}


class FakeInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


func after_each() -> void:
	ImpactFx.force_off = false


func _room() -> CombatRoom:
	var room: CombatRoom = (load(ROOM_SCENE) as PackedScene).instantiate()
	room.hero_input_source = FakeInput.new()
	room.room_override = GameData.merged(TEST_ROOM, {})
	add_child_autofree(room)
	room.set_process(false)
	room.world.set_process(false)
	room.world.hold_enemies(9999.0)
	return room


func _enemy(room: CombatRoom, at: Vector2, health: float) -> Enemy:
	var all: Dictionary = GameData.load_json("res://assets/data/combat_enemies.json")["enemies"]
	var cfg: Dictionary = (all["tique"] as Dictionary).duplicate(true)
	cfg["max_health"] = health
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(&"tique", cfg, 0.0)
	room.world.add_enemy(enemy, at)
	return enemy


func _hit(room: CombatRoom, heavy: bool, damage: float = 1.0, kind: StringName = Strike.KIND_ATTACK) -> Strike:
	var strike: Strike = Strike.new()
	strike.kind = kind
	strike.origin = Vector2(10.0, 6.0)
	strike.direction = Vector2.RIGHT
	strike.reach = 2.0
	strike.arc_degrees = 120.0
	strike.damage = damage
	strike.heavy = heavy
	strike.source = room.hero
	return strike


func test_it_is_on_by_default_and_force_off_removes_it() -> void:
	var room: CombatRoom = _room()
	assert_not_null(room.world.fx.impact, "o bloco impacto do vfx_jam.json vem ligado")
	ImpactFx.force_off = true
	assert_null(ImpactFx.create())


func test_a_light_hit_squashes_the_enemy_throws_chips_and_punches_the_camera_and_all_comes_back() -> void:
	var room: CombatRoom = _room()
	var enemy: Enemy = _enemy(room, Vector2(11.2, 6.0), 1000.0)
	var health: float = enemy.health
	assert_true(enemy.take_hit(_hit(room, false, 3.0)))
	assert_eq(enemy.health, health - 3.0, "o dano é o do golpe, sem nada a mais")
	var fx: ImpactFx = room.world.fx.impact
	room.world.step(1.0 / 60.0)
	assert_gt(enemy.scale.x, 1.0, "achata: mais largo")
	assert_lt(enemy.scale.y, 1.0, "achata: mais baixo")
	assert_gt(fx._chips.size(), 0, "lascas")
	assert_eq(fx._rings.size(), 0, "golpe leve sem onda de choque")
	assert_gt(room.world.camera.punch_amount(), 0.0, "soco de zoom")
	assert_gt(room.world.camera.kick_offset().length(), 0.0, "empurrão")
	assert_lte(room.world.camera.kick_offset().length(), 8.0, "nunca acima do teto")
	for i: int in 40:
		room.world.step(1.0 / 60.0)
	assert_eq(enemy.scale, Vector2.ONE, "volta ao tamanho")
	assert_eq(enemy.skew, 0.0)
	assert_eq(room.world.camera.punch_amount(), 0.0)
	assert_false(fx.has_items(), "tudo some")


func test_a_heavy_hit_adds_the_shock_ring_and_darkens_the_background() -> void:
	var room: CombatRoom = _room()
	var enemy: Enemy = _enemy(room, Vector2(11.2, 6.0), 1000.0)
	enemy.take_hit(_hit(room, true, 3.0))
	var fx: ImpactFx = room.world.fx.impact
	assert_eq(fx._rings.size(), 1)
	assert_gte(fx._dark_age, 0.0)
	assert_eq(room.world.ground_drawables()[0], fx, "o chão do impacto desenha antes de tudo (o aviso vermelho fica por cima)")


func test_rust_damage_does_not_shake_anything() -> void:
	var room: CombatRoom = _room()
	var enemy: Enemy = _enemy(room, Vector2(11.2, 6.0), 1000.0)
	enemy.take_hit(_hit(room, false, 1.0, Strike.KIND_DOT))
	assert_false(room.world.fx.impact.has_items())
	assert_eq(room.world.camera.punch_amount(), 0.0)


func test_killing_the_last_enemy_pauses_longer_and_slows_time_for_a_moment() -> void:
	var room: CombatRoom = _room()
	var enemy: Enemy = _enemy(room, Vector2(11.2, 6.0), 2.0)
	var other: Enemy = _enemy(room, Vector2(13.0, 6.0), 2.0)
	var fx: ImpactFx = room.world.fx.impact
	enemy.take_hit(_hit(room, false, 5.0))
	assert_almost_eq(room.world._hitstop_left, 0.11, 0.001, "pausa da morte")
	assert_eq(fx.time_scale(), 1.0, "ainda há inimigo: sem câmera lenta")
	other.take_hit(_hit(room, false, 5.0))
	assert_eq(fx.time_scale(), 1.0, "a pausa da morte corre no tempo de verdade, sem câmera lenta por cima")
	var stopped_at: float = room.world.sim_time
	for i: int in 8:
		room.world.step(1.0 / 60.0)  # 0,133 s: passa a pausa de 0,11 s
	assert_lt(fx.time_scale(), 1.0, "o último caiu: câmera lenta depois da pausa")
	assert_lt(room.world.sim_time - stopped_at, 0.04, "a pausa não passou de 0,12 s")
	var start: float = room.world.sim_time
	for i: int in 30:
		room.world.step(1.0 / 60.0)
	assert_lt(room.world.sim_time - start, 0.5 - 0.11, "o mundo andou mais devagar")
	for i: int in 30:
		room.world.step(1.0 / 60.0)
	assert_eq(fx.time_scale(), 1.0, "e volta ao normal")


func test_getting_hit_jolts_the_hero_and_shows_the_red_edge() -> void:
	var room: CombatRoom = _room()
	var strike: Strike = Strike.new()
	strike.kind = Strike.KIND_ENEMY_MELEE
	strike.origin = room.hero.ground_pos + Vector2(1.0, 0.0)
	strike.direction = Vector2.LEFT
	strike.reach = 2.0
	strike.damage = 1.0
	assert_true(room.hero.take_hit(strike))
	var fx: ImpactFx = room.world.fx.impact
	room.world.step(1.0 / 60.0)
	assert_gte(fx._vignette_age, 0.0, "vinheta vermelha")
	assert_ne(room.hero.scale, Vector2.ONE, "tranco do herói")
	assert_lt(room.hero.skew, 0.0, "inclina para longe de quem bateu (empurrado para a esquerda da tela)")
	for i: int in 40:
		room.world.step(1.0 / 60.0)
	assert_eq(room.hero.scale, Vector2.ONE)
	assert_lt(fx._vignette_age, 0.0, "a vinheta some")


func test_motion_scale_zero_turns_off_the_camera_moves() -> void:
	var room: CombatRoom = _room()
	room.world.camera.set_impact_limits(0.0, 8.0)
	var enemy: Enemy = _enemy(room, Vector2(11.2, 6.0), 1000.0)
	enemy.take_hit(_hit(room, true, 1.0))
	assert_eq(room.world.camera.punch_amount(), 0.0)
	assert_eq(room.world.camera.kick_offset(), Vector2.ZERO)
	room.world.shake(6.0)
	assert_eq(room.world.camera.trauma(), 0.0, "nem o tremor de antes")
