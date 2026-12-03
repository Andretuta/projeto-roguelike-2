extends GutTest
## Tempo Guardado (combo_tempo_guardado, Pacote 2, 02/12/2026). Aceite do GD (design/cartas-pacote-2.md §2):
##   1. Inimigo Parado por Badalada Muda que recebe 75 de dano toma +38 ao voltar a andar.
##   2. Estalo que daria 190 em comum dá 238 (round(190 x 1,25)); no Vigia não passa de 288 (o teto de 12% da vida).
## O Parado e o Estalo moram no EnemyStatus e na HoraParada. Números em cards.json. Cada aceite roda a 60 e a 144 qps.
## Sem janela: só --headless.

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
# Pausa (Badalada Muda) + Eco (Golpe em Eco) + o combo.
const FULL_DECK: Array = [["pausa_especial", 1], ["eco_ataque", 1], ["combo_tempo_guardado", 1]]


class FakeInput extends HeroInputSource:
	var next: HeroInput = HeroInput.new()

	func read(_hero: Hero) -> HeroInput:
		var current: HeroInput = next
		next = HeroInput.new()
		next.move = current.move
		next.aim = current.aim
		next.attack_held = current.attack_held
		return current


class Log extends RefCounted:
	var effects: Array = []

	func on_effect(card_id: StringName, kind: StringName, at: Vector2, data: Dictionary) -> void:
		effects.append({"card": card_id, "kind": kind, "at": at, "data": data})


var _room: CombatRoom = null
var _input: FakeInput = null
var _hero: Hero = null
var _step: float = 1.0 / 60.0
var _clock: float = 0.0
var _enemies_cfg: Dictionary = {}
var _log: Log = null


func _room_with(cards: Array, rate: int) -> void:
	_enemies_cfg = GameData.load_json(GameData.ENEMIES_PATH)
	_input = FakeInput.new()
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.hero_input_source = _input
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
	_input.next.aim = Vector2.RIGHT
	_step = 1.0 / float(rate)
	_clock = 0.0
	_log = Log.new()
	_hero.card_effect.connect(_log.on_effect)
	# O 1º passo liga o combo aos inimigos da sala.
	_advance()


func _advance() -> void:
	_room.world.step(_step)
	_clock = _room.world.sim_time


func _advance_for(seconds: float) -> void:
	var end: float = _clock + seconds
	while _clock < end - 0.0001:
		_advance()


func _spawn(at: Vector2, health: float = ENEMY_HEALTH, extra: Dictionary = {}) -> Enemy:
	var all: Dictionary = _enemies_cfg["enemies"]
	var cfg: Dictionary = GameData.merged(GameData.merged(all["corda_curta"], {"max_health": health}), extra)
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(&"corda_curta", cfg, 0.0)
	enemy.apply_group(1.0, "teste_sem_empurrao", {"no_knockback": true})
	_room.world.add_enemy(enemy, at)
	return enemy


func _hit(enemy: Enemy, damage: float, kind: StringName = Strike.KIND_ATTACK, is_echo: bool = false) -> void:
	var strike: Strike = Strike.new()
	strike.kind = kind
	strike.source = _hero
	strike.origin = enemy.ground_pos
	strike.damage = damage
	strike.is_echo = is_echo
	enemy.take_hit(strike)


# ------------------------------------------------------------ Aceite 1: o dano guardado volta, 50% arredondado

func test_75_de_dano_parado_voltam_38_ao_andar() -> void:
	for rate: int in RATES:
		_room_with(FULL_DECK, rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(3.0, 0.0))
		dummy.status.apply_stop(1.5)
		var before: float = dummy.health
		_hit(dummy, 75.0)
		assert_almost_eq(before - dummy.health, 75.0, EXACT, "Pré-condição: o golpe de 75 pegou o inimigo Parado (%d qps)." % rate)
		_advance_for(1.0)
		assert_almost_eq(before - dummy.health, 75.0, EXACT, "Tempo Guardado: enquanto está Parado, nada volta (%d qps)." % rate)
		_advance_for(0.7)
		assert_false(dummy.status.is_stopped(), "Pré-condição: o Parado acabou (%d qps)." % rate)
		assert_almost_eq(before - dummy.health, 75.0 + 38.0, EXACT, "Tempo Guardado: ao voltar a andar o inimigo toma round(75 x 0,5) = 38 de novo (%d qps)." % rate)
		var combos: Array = _log.effects.filter(func(e: Dictionary) -> bool: return e["kind"] == Hero.EFFECT_COMBO)
		assert_eq(combos.size(), 1, "Tempo Guardado: 1 efeito de combo na volta (%d qps)." % rate)
		_advance_for(1.0)
		assert_almost_eq(before - dummy.health, 75.0 + 38.0, EXACT, "Tempo Guardado: a volta acontece uma vez só (%d qps)." % rate)


func test_soma_varios_golpes_enquanto_parado() -> void:
	for rate: int in RATES:
		_room_with(FULL_DECK, rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(3.0, 0.0))
		dummy.status.apply_stop(1.0)
		var before: float = dummy.health
		_hit(dummy, 20.0)
		_hit(dummy, 20.0)
		_hit(dummy, 35.0, Strike.KIND_SPECIAL)
		_advance_for(1.2)
		# 75 guardados: 20 + 20 + 35.
		assert_almost_eq(before - dummy.health, 75.0 + 38.0, EXACT, "Tempo Guardado: golpes de Ataque e Badalada se somam (%d qps)." % rate)


func test_so_conta_dano_real_enquanto_parado() -> void:
	for rate: int in RATES:
		_room_with(FULL_DECK, rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(3.0, 0.0))
		var before: float = dummy.health
		_hit(dummy, 40.0)
		dummy.status.apply_stop(1.0)
		_hit(dummy, 20.0, Strike.KIND_ATTACK, true)
		_hit(dummy, 10.0, Strike.KIND_DOT)
		_advance_for(1.2)
		# Antes de parar, eco e DOT não contam: 0 guardado, nada volta. Só os 40 + 20 + 10 do que foi tomado.
		assert_almost_eq(before - dummy.health, 70.0, EXACT, "Tempo Guardado: dano antes do Parado, eco e ferrugem não são guardados (%d qps)." % rate)
		_hit(dummy, 20.0)
		assert_almost_eq(before - dummy.health, 90.0, EXACT, "Tempo Guardado: dano depois do Parado não guarda nada (%d qps)." % rate)
		_advance_for(0.5)
		assert_almost_eq(before - dummy.health, 90.0, EXACT, "Tempo Guardado: e nada volta (%d qps)." % rate)


func test_quem_morre_parado_nao_leva_a_volta() -> void:
	for rate: int in RATES:
		_room_with(FULL_DECK, rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(3.0, 0.0), 100.0)
		dummy.status.apply_stop(1.0)
		_hit(dummy, 150.0)
		assert_false(dummy.is_alive(), "Pré-condição: o inimigo morreu (%d qps)." % rate)
		_advance_for(1.5)
		assert_eq(_log.effects.size(), 0, "Tempo Guardado: quem morre Parado não leva a volta nem emite efeito (%d qps)." % rate)


func test_parado_sem_dano_nao_volta_nada() -> void:
	_room_with(FULL_DECK, 60)
	var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(3.0, 0.0))
	dummy.status.apply_stop(0.5)
	var before: float = dummy.health
	_advance_for(0.8)
	assert_almost_eq(dummy.health, before, EXACT, "Tempo Guardado: Parado sem dano não devolve nada.")
	assert_eq(_log.effects.size(), 0, "Tempo Guardado: sem dano guardado, sem efeito.")


# ------------------------------------------------------------ Aceite 2: o Estalo causa 25% a mais

func test_estalo_de_190_vira_238_em_comum() -> void:
	for rate: int in RATES:
		_room_with(FULL_DECK, rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(3.0, 0.0))
		var before: float = dummy.health
		_room.world.time_stop.call("_hit_with_estalo", dummy, 190.0)
		assert_almost_eq(before - dummy.health, 238.0, EXACT, "Tempo Guardado: o Estalo de 190 vira round(190 x 1,25) = 238 (%d qps)." % rate)


func test_estalo_sem_o_combo_fica_igual() -> void:
	for rate: int in RATES:
		_room_with([["pausa_especial", 1], ["eco_ataque", 1]], rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(3.0, 0.0))
		var before: float = dummy.health
		_room.world.time_stop.call("_hit_with_estalo", dummy, 190.0)
		assert_almost_eq(before - dummy.health, 190.0, EXACT, "Sem o combo o Estalo de 190 segue 190 (%d qps)." % rate)


func test_estalo_no_vigia_nao_passa_do_teto_de_288() -> void:
	for rate: int in RATES:
		_room_with(FULL_DECK, rate)
		# O teto do guardião é a fração da vida máxima: 12% de 2400 = 288 (o número do Vigia).
		var guardian: Enemy = _spawn(_hero.ground_pos + Vector2(3.0, 0.0), 2400.0, {"estalo_cap_fraction": 0.12})
		var before: float = guardian.health
		_room.world.time_stop.call("_hit_with_estalo", guardian, 400.0)
		assert_almost_eq(before - guardian.health, 288.0, EXACT, "Tempo Guardado: o Estalo com o bônus não passa de 288 no guardião (%d qps)." % rate)
		var small: Enemy = _spawn(_hero.ground_pos + Vector2(3.0, 1.0), 2400.0, {"estalo_cap_fraction": 0.12})
		var small_before: float = small.health
		_room.world.time_stop.call("_hit_with_estalo", small, 200.0)
		assert_almost_eq(small_before - small.health, 250.0, EXACT, "Tempo Guardado: abaixo do teto o bônus vale inteiro: 200 x 1,25 = 250 (%d qps)." % rate)


func test_combo_apagado_nao_da_bonus_no_estalo() -> void:
	for rate: int in RATES:
		# Pausa + combo, sem nenhuma carta de Eco: apagado.
		_room_with([["pausa_especial", 1], ["combo_tempo_guardado", 1]], rate)
		assert_almost_eq(_hero.estalo_bonus_fraction(), 0.0, EXACT, "Pré-condição: o combo apagado não dá bônus (%d qps)." % rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(3.0, 0.0))
		var before: float = dummy.health
		_room.world.time_stop.call("_hit_with_estalo", dummy, 190.0)
		assert_almost_eq(before - dummy.health, 190.0, EXACT, "Tempo Guardado apagado: o Estalo fica 190 (%d qps)." % rate)
