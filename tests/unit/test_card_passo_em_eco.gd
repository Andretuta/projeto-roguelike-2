extends GutTest
## Passo em Eco (eco_esquiva, Pacote 2, 02/12/2026). Aceite do GD (design/cartas-pacote-2.md §1.6):
##   1. Esquivar saindo de (10, 6) com inimigo a 1,5 U do ponto de partida causa 25 / 35 / 45 de dano após 0,4 s
##      em N1/N2/N3; inimigo a 2,5 U leva 0.
##   2. Não cancela anúncio inimigo nem aplica Ferrugem/Lento (o golpe agendado é um eco sem cancelar aviso; o
##      inimigo atingido fica com time_factor 1,0).
##   3. Esquivar na Hora Parada não agenda eco, e o eco já agendado pausa durante a parada (schedule_strike com
##      espera_hora_parada, do Programador Líder, 02/12/2026): cai o que faltava depois que ela termina.
## Números em cards.json. Tempo no relógio da simulação (world.sim_time), tolerância de 2 passos.
## Cada aceite roda a 60 e a 144 qps. Sem janela: só --headless.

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
const ECHO_DELAY: float = 0.4
const DAMAGE_BY_LEVEL: Array[int] = [25, 35, 45]
const NEAR: Vector2 = Vector2(-1.5, 0.0)
const FAR: Vector2 = Vector2(-2.5, 0.0)
const EXACT: float = 0.001


class FakeInput extends HeroInputSource:
	var next: HeroInput = HeroInput.new()

	func read(_hero: Hero) -> HeroInput:
		var current: HeroInput = next
		next = HeroInput.new()
		next.move = current.move
		next.aim = current.aim
		next.attack_held = current.attack_held
		return current


var _room: CombatRoom = null
var _input: FakeInput = null
var _hero: Hero = null
var _step: float = 1.0 / 60.0
var _clock: float = 0.0
var _enemies_cfg: Dictionary = {}
var _drops: Array[Dictionary] = []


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
	_drops.clear()


func _advance() -> void:
	_room.world.step(_step)
	_clock = _room.world.sim_time


func _advance_watch(dummy: Enemy) -> void:
	var before: float = dummy.health
	_advance()
	if dummy.health < before - 0.001:
		_drops.append({"t": _clock, "dano": roundi(before - dummy.health)})


func _spawn(id: StringName, at: Vector2, health: float, no_push: bool) -> Enemy:
	var all: Dictionary = _enemies_cfg["enemies"]
	var cfg: Dictionary = GameData.merged(all[String(id)], {"max_health": health})
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(id, cfg, 0.0)
	if no_push:
		enemy.apply_group(1.0, "teste_sem_empurrao", {"no_knockback": true})
	_room.world.add_enemy(enemy, at)
	return enemy


# Esquiva para a direita com um inimigo no ponto relativo dado; segue 1,0 s. Devolve o instante da esquiva,
# as quedas de vida e o time_factor do inimigo no fim.
func _dodge_run(rate: int, level: int, offset: Vector2) -> Dictionary:
	_room_with([["eco_esquiva", level]], rate)
	var start: Vector2 = _hero.ground_pos
	var dummy: Enemy = _spawn(&"corda_curta", start + offset, ENEMY_HEALTH, true)
	_advance()
	_drops.clear()
	_input.next.move = Vector2.RIGHT
	_input.next.dodge_pressed = true
	var dodge_clock: float = _clock + _step
	_advance_watch(dummy)
	var end: float = _clock + 1.0
	while _clock < end:
		_advance_watch(dummy)
	return {
		"dodge": dodge_clock,
		"drops": _drops.duplicate(true),
		"factor": dummy.time_factor,
		"moved": _hero.ground_pos.distance_to(start),
	}


# ------------------------------------------------------------ Aceite 1

func test_eco_da_esquiva_depois_de_04_s_com_25_35_45() -> void:
	for rate: int in RATES:
		for level: int in [1, 2, 3]:
			var run: Dictionary = _dodge_run(rate, level, NEAR)
			var drops: Array = run["drops"]
			assert_gt(float(run["moved"]), 1.0, "Pré-condição: o herói esquivou para longe do ponto de partida (N%d, %d qps)." % [level, rate])
			assert_eq(drops.size(), 1, "Passo em Eco: a esquiva dá 1 acerto no inimigo a 1,5 U (N%d, %d qps)." % [level, rate])
			if drops.is_empty():
				continue
			assert_eq(int(drops[0]["dano"]), DAMAGE_BY_LEVEL[level - 1], "Passo em Eco N%d: %d de dano (%d qps)." % [level, DAMAGE_BY_LEVEL[level - 1], rate])
			var gap: float = float(drops[0]["t"]) - float(run["dodge"])
			assert_almost_eq(gap, ECHO_DELAY, 2.0 * _step + 0.001, "Passo em Eco: o eco cai 0,4 s depois da esquiva (N%d, %d qps)." % [level, rate])


func test_inimigo_a_25_u_do_ponto_de_partida_leva_zero() -> void:
	for rate: int in RATES:
		for level: int in [1, 2, 3]:
			var run: Dictionary = _dodge_run(rate, level, FAR)
			assert_eq((run["drops"] as Array).size(), 0, "Passo em Eco: inimigo a 2,5 U do ponto de partida não leva dano (N%d, %d qps)." % [level, rate])


func test_o_eco_fica_no_ponto_de_partida_mesmo_com_o_heroi_longe() -> void:
	for rate: int in RATES:
		# O inimigo fica a 1,5 U do ponto de partida; o herói termina a mais de 2 U dele, e o eco ainda o acerta.
		var run: Dictionary = _dodge_run(rate, 1, NEAR)
		assert_eq((run["drops"] as Array).size(), 1, "Passo em Eco: o eco acerta o ponto de partida, não onde o herói parou (%d qps)." % rate)


func test_o_eco_mata_um_tique_no_n1() -> void:
	for rate: int in RATES:
		_room_with([["eco_esquiva", 1]], rate)
		var tique_cfg: Dictionary = _enemies_cfg["enemies"]["tique"]
		var tique: Enemy = _spawn(&"tique", _hero.ground_pos + NEAR, float(tique_cfg["max_health"]), false)
		_advance()
		_input.next.move = Vector2.RIGHT
		_input.next.dodge_pressed = true
		var end: float = _clock + 1.0
		while _clock < end:
			_advance()
		var dead: bool = not is_instance_valid(tique) or tique.health <= 0.0 or not _room.world.enemies.has(tique)
		assert_true(dead, "Passo em Eco N1: o eco de 25 mata um Tique (20 de vida) (%d qps)." % rate)


# ------------------------------------------------------------ Aceite 2: só dano, sem aviso cancelado nem estado

func test_eco_agendado_e_circulo_de_18_u_sem_cancelar_aviso() -> void:
	for rate: int in RATES:
		_room_with([["eco_esquiva", 2]], rate)
		var mod: CombatModifier = _hero.modifiers()[0]
		var origin: Vector2 = Vector2(10.0, 6.0)
		mod.on_dodge_started(_hero, origin, Vector2.RIGHT)
		var scheduled: Array = _room.world.get(&"_scheduled")
		assert_eq(scheduled.size(), 1, "Passo em Eco: uma esquiva agenda 1 eco (%d qps)." % rate)
		if scheduled.size() != 1:
			continue
		var entry: Dictionary = scheduled[0]
		var echo: Strike = entry["strike"]
		assert_almost_eq(float(entry["left"]), ECHO_DELAY, EXACT, "Passo em Eco: o eco é agendado para 0,4 s (%d qps)." % rate)
		assert_true(echo.is_echo, "Passo em Eco: o golpe agendado é marcado como eco (%d qps)." % rate)
		assert_false(echo.cancels_telegraph, "Passo em Eco: o eco não cancela o aviso do inimigo (%d qps)." % rate)
		assert_eq(echo.shape, Strike.Shape.CIRCLE, "Passo em Eco: o golpe é circular (%d qps)." % rate)
		assert_almost_eq(echo.reach, 1.8, EXACT, "Passo em Eco: raio de 1,8 U (%d qps)." % rate)
		assert_almost_eq(echo.damage, 35.0, EXACT, "Passo em Eco N2: 35 de dano (%d qps)." % rate)
		assert_almost_eq(echo.knockback, 0.6, EXACT, "Passo em Eco: empurrão leve de 0,6 U (%d qps)." % rate)
		assert_eq(echo.origin, origin, "Passo em Eco: o eco nasce no ponto de partida (%d qps)." % rate)
		assert_eq(echo.kind, Strike.KIND_DODGE, "Passo em Eco: o golpe é do tipo esquiva (%d qps)." % rate)


func test_eco_nao_aplica_lento_nem_gera_outro_eco() -> void:
	for rate: int in RATES:
		var run: Dictionary = _dodge_run(rate, 3, NEAR)
		assert_almost_eq(float(run["factor"]), 1.0, EXACT, "Passo em Eco: o inimigo atingido segue com time_factor 1,0, sem Lento (%d qps)." % rate)
		assert_eq((run["drops"] as Array).size(), 1, "Passo em Eco: um eco só, nunca um segundo acerto (%d qps)." % rate)


# ------------------------------------------------------------ Aceite 3: Hora Parada

func test_esquiva_na_hora_parada_nao_agenda_eco() -> void:
	for rate: int in RATES:
		_room_with([["eco_esquiva", 1]], rate)
		var stop: HoraParada = _room.world.time_stop
		stop.set_corda(stop.corda_max())
		stop.toggle()
		assert_true(stop.is_stopped(), "Pré-condição: a Hora Parada está ligada (%d qps)." % rate)
		var mod: CombatModifier = _hero.modifiers()[0]
		mod.on_dodge_started(_hero, _hero.ground_pos, Vector2.RIGHT)
		var scheduled: Array = _room.world.get(&"_scheduled")
		assert_eq(scheduled.size(), 0, "Regra: esquiva na Hora Parada agenda 0 ecos (%d qps)." % rate)


func test_eco_agendado_antes_da_hora_parada_pausa_durante_ela() -> void:
	for rate: int in RATES:
		_room_with([["eco_esquiva", 1]], rate)
		var start: Vector2 = _hero.ground_pos
		var dummy: Enemy = _spawn(&"corda_curta", start + NEAR, ENEMY_HEALTH, true)
		_advance()
		var mod: CombatModifier = _hero.modifiers()[0]
		var scheduled_at: float = _clock
		mod.on_dodge_started(_hero, start, Vector2.RIGHT)
		while _clock < scheduled_at + 0.2 - EXACT:
			_advance()
		assert_eq(dummy.health, ENEMY_HEALTH, "Pré-condição: 0,2 s depois de agendado o eco ainda não caiu (%d qps)." % rate)
		var stop: HoraParada = _room.world.time_stop
		stop.set_corda(stop.corda_max())
		stop.toggle()
		assert_true(stop.is_stopped(), "Pré-condição: a Hora Parada está ligada (%d qps)." % rate)
		var end_clock: float = -1.0
		var drop_clock: float = -1.0
		var guard: int = 0
		while drop_clock < 0.0 and guard < 3000:
			var before: float = dummy.health
			_advance()
			guard += 1
			if end_clock < 0.0 and not stop.is_stopped():
				end_clock = _clock
			if dummy.health < before - 0.001:
				drop_clock = _clock
		assert_gt(end_clock, 0.0, "Pré-condição: a Hora Parada acabou (%d qps)." % rate)
		assert_gt(drop_clock, 0.0, "Regra: o eco agendado antes da parada cai depois dela (%d qps)." % rate)
		assert_gt(drop_clock, end_clock - _step - EXACT, "Regra: o eco não cai durante a Hora Parada (%d qps)." % rate)
		assert_almost_eq(drop_clock - end_clock, 0.2, 2.0 * _step + 0.001, "Regra: o eco cai 0,2 s depois que a parada termina (o que faltava dos 0,4 s) (%d qps)." % rate)
		assert_eq(roundi(ENEMY_HEALTH - dummy.health), DAMAGE_BY_LEVEL[0], "O eco dá o mesmo dano de antes da parada: 25 em N1 (%d qps)." % rate)
