extends GutTest
## Fricção (combo_friccao, Pacote 2, 02/12/2026). Aceite do GD (design/cartas-pacote-2.md §2):
##   1 pilha de Lâmina Corroída N1 com Fricção causa exatamente 24 de dano em 4,0 s (12 pulsos de 2) a 60 e 144 qps;
##   sem Fricção (ou com a Fricção apagada por falta de Pressa) causa 16 (8 pulsos de 2).
## Quem pulsa é o EnemyStatus (a carta só diz o intervalo, 0,33 s). Números em cards.json. Sem janela: só --headless.

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const TEST_ROOM: Dictionary = {
	"size_u": [20, 12],
	"hero_start": [10, 6],
	"attack_tokens": {"melee": 2, "ranged": 1},
	"token_rest": 0.0,
	"waves": [],
}
const HERO_HEALTH: float = 100000.0
const ENEMY_HEALTH: float = 100000.0
const RATES: Array[int] = [60, 144]
const EXACT: float = 0.001


class FakeInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


class Count extends RefCounted:
	var pulses: Array = []

	func on_pulsed(stacks: int, damage: float) -> void:
		pulses.append([stacks, damage])


var _room: CombatRoom = null
var _hero: Hero = null
var _step: float = 1.0 / 60.0
var _clock: float = 0.0
var _enemies_cfg: Dictionary = {}


func _room_with(cards: Array, rate: int) -> void:
	_enemies_cfg = GameData.load_json(GameData.ENEMIES_PATH)
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.hero_input_source = FakeInput.new()
	_room.room_override = GameData.merged(TEST_ROOM, {})
	add_child_autofree(_room)
	_room.set_process(false)
	_room.world.set_process(false)
	_room.world.hold_enemies(9999.0)
	_hero = _room.hero
	_hero.max_health = HERO_HEALTH
	_hero.health = HERO_HEALTH
	var deck: CardDeck = CardDeck.new()
	for pair: Array in cards:
		deck.take(StringName(pair[0]), int(pair[1]) - 1)
	deck.bind(_hero)
	_step = 1.0 / float(rate)
	_clock = 0.0


func _advance_for(seconds: float) -> void:
	var end: float = _clock + seconds
	while _clock < end - 0.0001:
		_room.world.step(_step)
		_clock = _room.world.sim_time


func _spawn(at: Vector2) -> Enemy:
	var all: Dictionary = _enemies_cfg["enemies"]
	var cfg: Dictionary = GameData.merged(all["corda_curta"], {"max_health": ENEMY_HEALTH})
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(&"corda_curta", cfg, 0.0)
	enemy.apply_group(1.0, "teste_sem_empurrao", {"no_knockback": true})
	_room.world.add_enemy(enemy, at)
	return enemy


# Põe 1 pilha (como a Lâmina Corroída faria) e anda 4,6 s. Devolve o dano total de ferrugem e os pulsos.
func _one_stack_run(cards: Array, rate: int) -> Dictionary:
	_room_with(cards, rate)
	var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(3.0, 0.0))
	var count: Count = Count.new()
	dummy.status.pulsed.connect(count.on_pulsed)
	dummy.status.apply_rust(1, _hero, _hero.rust_damage_per_stack())
	var before: float = dummy.health
	_advance_for(4.6)
	return {"dano": before - dummy.health, "pulsos": count.pulses.size(), "primeiro": count.pulses[0] if not count.pulses.is_empty() else [], "pilhas": dummy.status.stacks(EnemyStatus.FERRUGEM)}


# ------------------------------------------------------------ Aceite

func test_com_friccao_1_pilha_da_24_em_12_pulsos_de_2() -> void:
	for rate: int in RATES:
		var run: Dictionary = _one_stack_run([["ferrugem_ataque", 1], ["pressa_esquiva", 1], ["combo_friccao", 1]], rate)
		assert_eq(int(run["pulsos"]), 12, "Fricção: 12 pulsos em 4,0 s (%d qps)." % rate)
		assert_almost_eq(float(run["dano"]), 24.0, EXACT, "Fricção: 1 pilha da Lâmina N1 causa 24 em 4,0 s (%d qps)." % rate)
		assert_almost_eq(float((run["primeiro"] as Array)[1]), 2.0, EXACT, "Fricção: cada pulso segue dando 2 (4 dps x 1 pilha x 0,5) (%d qps)." % rate)
		assert_eq(int(run["pilhas"]), 0, "Fricção: a ferrugem acaba em 4,0 s, não dura mais (%d qps)." % rate)


func test_sem_friccao_1_pilha_da_16_em_8_pulsos() -> void:
	for rate: int in RATES:
		var run: Dictionary = _one_stack_run([["ferrugem_ataque", 1], ["pressa_esquiva", 1]], rate)
		assert_eq(int(run["pulsos"]), 8, "Sem Fricção: 8 pulsos em 4,0 s (%d qps)." % rate)
		assert_almost_eq(float(run["dano"]), 16.0, EXACT, "Sem Fricção: 16 em 4,0 s (%d qps)." % rate)


func test_friccao_apagada_por_falta_de_pressa_da_16() -> void:
	for rate: int in RATES:
		# Ferrugem + combo, sem nenhuma carta de Pressa: apagado.
		var run: Dictionary = _one_stack_run([["ferrugem_ataque", 1], ["combo_friccao", 1]], rate)
		assert_almost_eq(_hero.rust_pulse_interval(), 0.0, EXACT, "Pré-condição: o combo apagado não muda o intervalo (%d qps)." % rate)
		assert_eq(int(run["pulsos"]), 8, "Fricção apagada: 8 pulsos (%d qps)." % rate)
		assert_almost_eq(float(run["dano"]), 16.0, EXACT, "Fricção apagada: 16 em 4,0 s (%d qps)." % rate)


func test_o_intervalo_do_heroi_e_033_com_a_friccao() -> void:
	_room_with([["ferrugem_ataque", 1], ["pressa_esquiva", 1], ["combo_friccao", 1]], 60)
	assert_almost_eq(_hero.rust_pulse_interval(), 0.33, EXACT, "Fricção: o herói pede pulsos de 0,33 s.")


func test_friccao_vale_com_mais_pilhas_e_com_a_oxidante() -> void:
	for rate: int in RATES:
		_room_with([["ferrugem_especial", 1], ["pressa_esquiva", 1], ["combo_friccao", 1]], rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(3.0, 0.0))
		dummy.status.apply_rust(3, _hero, _hero.rust_damage_per_stack())
		var before: float = dummy.health
		_advance_for(4.6)
		# 3 pilhas x 4 dps x 0,5 = 6 por pulso, 12 pulsos = 72 (sem Fricção: 48).
		assert_almost_eq(before - dummy.health, 72.0, EXACT, "Fricção + Badalada Oxidante N1: 3 pilhas dão 72 em 4,0 s (%d qps)." % rate)


func test_na_hora_parada_a_ferrugem_com_friccao_nao_pulsa() -> void:
	for rate: int in RATES:
		_room_with([["ferrugem_ataque", 1], ["pressa_esquiva", 1], ["combo_friccao", 1]], rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(3.0, 0.0))
		dummy.status.apply_rust(1, _hero, _hero.rust_damage_per_stack())
		var stop: HoraParada = _room.world.time_stop
		stop.set_corda(stop.corda_max())
		stop.toggle()
		assert_true(stop.is_stopped(), "Pré-condição: a Hora Parada está ligada (%d qps)." % rate)
		var before: float = dummy.health
		_advance_for(1.0)
		assert_true(stop.is_stopped(), "Pré-condição: a Hora Parada segue ligada (%d qps)." % rate)
		assert_almost_eq(dummy.health, before, EXACT, "Fricção: na Hora Parada a ferrugem congela inteira (%d qps)." % rate)
