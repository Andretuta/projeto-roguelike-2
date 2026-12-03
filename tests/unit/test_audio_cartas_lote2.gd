extends GutTest
## Sons de carta, lote 2 (P9, 02/12/2026; src/audio/audio_director.gd, assets/data/audio_events.json): 7 cartas novas, os 4
## combos e 3 sons de inimigo e de herói. Cada som toca 1 vez por acontecimento, com a carta (ou o combo) equipada e só
## com ela. O acontecimento de tempo roda a 60 e a 144 qps. Sem janela: só --headless.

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
const EVENTS: Array[StringName] = [
	&"card_golpe_arrastado", &"card_golpe_arrastado_trava", &"card_golpe_eco_fantasma", &"card_badalada_rapida_faisca",
	&"card_badalada_rapida_pronta", &"card_badalada_oxidante_anel", &"card_instante_perfeito", &"card_passo_eco_armar",
	&"card_passo_eco_explode", &"card_rastro_ferrugem_arrasto", &"card_rastro_ferrugem_chiado", &"combo_estilhaco",
	&"combo_tempo_guardado", &"combo_pos_imagem_armar", &"combo_pos_imagem_golpe", &"combo_friccao_pulso",
	&"enemy_cordacurta_recover", &"enemy_atirador_projectile_stick", &"hero_dodge_close", &"boss_vigia_stab_land",
]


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
var _director: AudioDirector = null
var _step: float = 1.0 / 60.0
var _clock: float = 0.0
var _enemies_cfg: Dictionary = {}


func _room_with(cards: Array, rate: int, hold: bool = true) -> void:
	_enemies_cfg = GameData.load_json(GameData.ENEMIES_PATH)
	_input = FakeInput.new()
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.hero_input_source = _input
	_room.room_override = GameData.merged(TEST_ROOM, {})
	add_child_autofree(_room)
	_room.set_process(false)
	_room.world.set_process(false)
	if hold:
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
	_director = AudioDirector.new()
	add_child_autofree(_director)
	_director.bind_room(_room)
	_director.flush()
	# O 1º passo liga os combos que escutam os inimigos da sala.
	_advance()


func _count(event: StringName) -> int:
	return int(_director.play_counts.get(event, 0))


func _advance() -> void:
	_room.world.step(_step)
	_clock = _room.world.sim_time
	# O diretor confere o que não tem sinal a cada quadro de tela (_process); a simulação do teste não gira o motor.
	_director.call("_watch_dodge_charges")
	_director.call("_watch_recover")


func _advance_for(seconds: float) -> void:
	var end: float = _clock + seconds
	while _clock < end - 0.0001:
		_advance()


func _spawn(id: StringName, at: Vector2) -> Enemy:
	var all: Dictionary = _enemies_cfg["enemies"]
	var cfg: Dictionary = GameData.merged(all[str(id)], {"max_health": ENEMY_HEALTH})
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(id, cfg, 0.0)
	enemy.apply_group(1.0, "teste_sem_empurrao", {"no_knockback": true})
	_room.world.add_enemy(enemy, at)
	return enemy


func _dodge_and_settle() -> void:
	_input.next.move = Vector2.RIGHT
	_input.next.dodge_pressed = true
	_advance()
	var guard: int = 0
	while _hero.state == Hero.State.DODGE and guard < 600:
		_advance()
		guard += 1
	_input.next.move = Vector2.ZERO


# Segura o ataque até começarem n golpes do combo e solta. Devolve quantos começaram.
func _attack_times(n: int) -> int:
	var started: Array[int] = [0]
	_hero.attack_started.connect(func(_index: int) -> void: started[0] += 1)
	_input.next.attack_held = true
	var guard: int = 0
	while guard < 2000 and not (started[0] >= n and _hero.state != Hero.State.ATTACK):
		guard += 1
		_advance()
		if started[0] >= n:
			_input.next.attack_held = false
	return started[0]


func _enemy_strike() -> Strike:
	var strike: Strike = Strike.new()
	strike.kind = Strike.KIND_ENEMY_MELEE
	strike.shape = Strike.Shape.CIRCLE
	strike.origin = _hero.ground_pos
	strike.direction = Vector2.LEFT
	strike.reach = 1.5
	strike.damage = 10.0
	return strike


func _hit(enemy: Enemy, damage: float) -> void:
	var strike: Strike = Strike.new()
	strike.kind = Strike.KIND_ATTACK
	strike.source = _hero
	strike.origin = enemy.ground_pos
	strike.damage = damage
	enemy.take_hit(strike)


# ------------------------------------------------------------ o manifesto

func test_os_20_eventos_existem_e_ja_dizem_quem_os_liga() -> void:
	var events: Dictionary = GameData.audio()["events"]
	for event: StringName in EVENTS:
		assert_true(events.has(String(event)), "Manifesto: o evento %s existe." % event)
		var spec: Dictionary = events.get(String(event), {})
		assert_false(str(spec.get("signal", "pendente")).contains("pendente"), "Manifesto: %s já tem o sinal que o liga." % event)


# ------------------------------------------------------------ Golpe Arrastado

func test_golpe_arrastado_um_fio_por_golpe_e_o_tranco_no_terceiro() -> void:
	for rate: int in RATES:
		_room_with([["pausa_ataque", 1]], rate)
		var started: int = _attack_times(3)
		assert_gte(started, 3, "Pré-condição: o combo de 3 golpes aconteceu (%d qps)." % rate)
		assert_eq(_count(&"card_golpe_arrastado") + _count(&"card_golpe_arrastado_trava"), started, "Golpe Arrastado: 1 som por golpe (%d qps)." % rate)
		assert_eq(_count(&"card_golpe_arrastado_trava"), 1, "Golpe Arrastado: o 3º golpe toca o tranco no lugar do fio (%d qps)." % rate)
		assert_eq(_count(&"card_golpe_arrastado"), started - 1, "Golpe Arrastado: os outros tocam o fio (%d qps)." % rate)


func test_sem_golpe_arrastado_o_combo_nao_toca_nada_dele() -> void:
	_room_with([["pressa_ataque", 1]], 60)
	_attack_times(3)
	assert_eq(_count(&"card_golpe_arrastado"), 0, "Sem a carta: sem fio.")
	assert_eq(_count(&"card_golpe_arrastado_trava"), 0, "Sem a carta: sem tranco.")


# ------------------------------------------------------------ Eco: Golpe em Eco e Passo em Eco

func test_golpe_em_eco_toca_o_fantasma_uma_vez_por_golpe() -> void:
	for rate: int in RATES:
		_room_with([["eco_ataque", 1]], rate)
		var started: int = _attack_times(1)
		assert_eq(_count(&"card_golpe_eco_fantasma"), 0, "Golpe em Eco: o eco ainda não caiu (%d qps)." % rate)
		_advance_for(3.0)
		assert_gte(started, 1, "Pré-condição: houve golpe (%d qps)." % rate)
		assert_eq(_count(&"card_golpe_eco_fantasma"), started, "Golpe em Eco: 1 fantasma por golpe (%d qps)." % rate)


func test_passo_em_eco_arma_na_esquiva_e_explode_depois() -> void:
	for rate: int in RATES:
		_room_with([["eco_esquiva", 1]], rate)
		_input.next.move = Vector2.RIGHT
		_input.next.dodge_pressed = true
		_advance()
		assert_eq(_count(&"card_passo_eco_armar"), 1, "Passo em Eco: o zumbido toca no início da esquiva (%d qps)." % rate)
		assert_eq(_count(&"card_passo_eco_explode"), 0, "Passo em Eco: a explosão ainda não caiu (%d qps)." % rate)
		_input.next.move = Vector2.ZERO
		_advance_for(1.0)
		assert_eq(_count(&"card_passo_eco_armar"), 1, "Passo em Eco: 1 zumbido por esquiva (%d qps)." % rate)
		assert_eq(_count(&"card_passo_eco_explode"), 1, "Passo em Eco: 1 explosão por esquiva (%d qps)." % rate)


func test_sem_passo_em_eco_a_esquiva_nao_toca_nada_dele() -> void:
	_room_with([], 60)
	_dodge_and_settle()
	_advance_for(1.0)
	assert_eq(_count(&"card_passo_eco_armar"), 0, "Sem a carta: sem zumbido.")
	assert_eq(_count(&"card_passo_eco_explode"), 0, "Sem a carta: sem explosão.")


# ------------------------------------------------------------ Badalada Rápida

func test_badalada_rapida_faisca_sobe_com_a_barra_e_a_pronta_toca_ao_zerar() -> void:
	for rate: int in RATES:
		_room_with([["pressa_especial", 1]], rate)
		_spawn(&"corda_curta", _hero.ground_pos + Vector2(1.2, 0.0))
		_advance()
		# Põe o Especial em recarga com a barra quase cheia de tempo e tira aos poucos: cada acerto de ataque tira segundos.
		_input.next.special_pressed = true
		_advance_for(0.3)
		assert_gt(_hero.special_cooldown_left(), 0.0, "Pré-condição: o Especial está em recarga (%d qps)." % rate)
		var before: int = _count(&"card_badalada_rapida_faisca")
		_attack_times(1)
		_advance_for(0.2)
		assert_gte(_count(&"card_badalada_rapida_faisca"), before + 1, "Badalada Rápida: o acerto de ataque com recarga toca a faísca (%d qps)." % rate)
		assert_eq(_count(&"card_badalada_rapida_pronta"), 0, "Badalada Rápida: a recarga ainda não zerou (%d qps)." % rate)
		_hero.reduce_special_cooldown(1000.0)
		assert_eq(_count(&"card_badalada_rapida_pronta"), 0, "Zerar por fora (sem acerto da carta) não é o clique da carta (%d qps)." % rate)
		# Recarga quase no fim (0,42 s; o acerto tira 0,40 s): o próximo acerto de ataque a zera, e o clique de pronta toca 1 vez.
		_hero.set("_special_cd_left", 0.42)
		_attack_times(1)
		_advance_for(0.3)
		assert_eq(_hero.special_cooldown_left(), 0.0, "Pré-condição: o acerto zerou a recarga (%d qps)." % rate)
		assert_eq(_count(&"card_badalada_rapida_pronta"), 1, "Badalada Rápida: zerar com o acerto toca o clique de pronta, 1 vez (%d qps)." % rate)


func test_badalada_rapida_faisca_escolhe_o_arquivo_pelo_progresso() -> void:
	_room_with([], 60)
	for pair: Array in [[0.1, 0], [0.33, 0], [0.34, 1], [0.66, 1], [0.7, 2], [1.0, 2]]:
		_director.call("_play_progress", &"card_badalada_rapida_faisca", float(pair[0]))
		assert_eq(int(_director.get("_last_file").get(&"card_badalada_rapida_faisca", -1)), int(pair[1]), "Faísca: progresso %.2f usa o arquivo %d." % [float(pair[0]), int(pair[1]) + 1])
		_director.set("_last_start", {})
	assert_eq(int(_director.get("_pick_hint")), -1, "Faísca: o pedido de arquivo não sobra depois do som.")


# ------------------------------------------------------------ Badalada Oxidante

func test_badalada_oxidante_toca_o_anel_no_lugar_do_sino() -> void:
	for rate: int in RATES:
		_room_with([["ferrugem_especial", 1]], rate)
		_input.next.special_pressed = true
		_advance_for(0.3)
		assert_eq(_count(&"card_badalada_oxidante_anel"), 1, "Oxidante: o anel toca (%d qps)." % rate)
		assert_eq(_count(&"hero_special"), 0, "Oxidante: o sino comum não soma (%d qps)." % rate)
	_room_with([], 60)
	_input.next.special_pressed = true
	_advance_for(0.3)
	assert_eq(_count(&"hero_special"), 1, "Sem a carta: o sino comum toca.")
	assert_eq(_count(&"card_badalada_oxidante_anel"), 0, "Sem a carta: sem anel.")


# ------------------------------------------------------------ Instante Perfeito e esquiva certa

func test_esquiva_certa_toca_uma_vez_por_golpe_evitado_e_o_instante_perfeito_so_com_a_carta() -> void:
	for rate: int in RATES:
		for with_card: bool in [true, false]:
			_room_with([["pausa_esquiva", 1]] if with_card else [], rate)
			_input.next.move = Vector2.RIGHT
			_input.next.dodge_pressed = true
			_advance()
			_advance()
			var hurt: bool = _room.world.strike_hero(_enemy_strike())
			assert_false(hurt, "Pré-condição: o golpe atravessou o herói (%d qps)." % rate)
			assert_eq(_count(&"hero_dodge_close"), 1, "Esquiva certa: 1 som por golpe evitado (%d qps)." % rate)
			assert_eq(_count(&"card_instante_perfeito"), 1 if with_card else 0, "Instante Perfeito: só com a carta (carta: %s, %d qps)." % [str(with_card), rate])
			assert_eq(_count(&"card_badalada_rapida_faisca") + _count(&"card_badalada_rapida_pronta"), 0, "A recarga do Instante Perfeito (só do HUD) não toca a faísca da Badalada Rápida (%d qps)." % rate)


func test_golpe_que_acerta_nao_toca_a_esquiva_certa() -> void:
	_room_with([["pausa_esquiva", 1]], 60)
	_room.world.strike_hero(_enemy_strike())
	assert_eq(_count(&"hero_dodge_close"), 0, "Sem esquiva, sem som de esquiva certa.")
	assert_eq(_count(&"card_instante_perfeito"), 0, "Sem esquiva, sem Instante Perfeito.")


# ------------------------------------------------------------ Rastro de Ferrugem

func test_rastro_arrasta_ao_nascer_e_chia_quando_alguem_pisa() -> void:
	for rate: int in RATES:
		_room_with([["ferrugem_esquiva", 1]], rate)
		var dummy: Enemy = _spawn(&"corda_curta", _hero.ground_pos + Vector2(1.5, 0.0))
		_dodge_and_settle()
		assert_eq(_count(&"card_rastro_ferrugem_arrasto"), 1, "Rastro: 1 arrasto por esquiva (%d qps)." % rate)
		_advance_for(1.0)
		assert_gt(dummy.status.stacks(EnemyStatus.FERRUGEM), 0, "Pré-condição: o inimigo pisou na faixa (%d qps)." % rate)
		assert_gte(_count(&"card_rastro_ferrugem_chiado"), 1, "Rastro: o chiado toca quando alguém pisa (%d qps)." % rate)
		assert_lte(_count(&"card_rastro_ferrugem_chiado"), 4, "Rastro: no máximo 1 chiado a cada 0,5 s (%d qps)." % rate)


# ------------------------------------------------------------ Combos

func test_estilhaco_toca_quando_estilhaca() -> void:
	for rate: int in RATES:
		_room_with([["pausa_especial", 1], ["ferrugem_ataque", 1], ["combo_estilhaco", 1]], rate)
		var dummy: Enemy = _spawn(&"corda_curta", _hero.ground_pos + Vector2(2.0, 0.0))
		dummy.status.apply_rust(4, _hero, 4.0)
		dummy.status.apply_slow(0.5, 2.0)
		var strike: Strike = Strike.new()
		strike.kind = Strike.KIND_ATTACK
		strike.source = _hero
		strike.origin = _hero.ground_pos
		strike.direction = Vector2.RIGHT
		strike.damage = 20.0
		var victims: Array[Actor] = [dummy]
		for modifier: CombatModifier in _hero.modifiers():
			if CardFactory.is_combo(modifier.card_id):
				modifier.on_strike_hit(_hero, strike, victims)
		assert_eq(_count(&"combo_estilhaco"), 1, "Estilhaço: 1 som por estilhaço (%d qps)." % rate)
		# Sem pilhas, não estilhaça: nada de som novo.
		for modifier: CombatModifier in _hero.modifiers():
			if CardFactory.is_combo(modifier.card_id):
				modifier.on_strike_hit(_hero, strike, victims)
		assert_eq(_count(&"combo_estilhaco"), 1, "Estilhaço: sem pilhas, sem som novo (%d qps)." % rate)


func test_tempo_guardado_toca_quando_o_dano_volta() -> void:
	for rate: int in RATES:
		_room_with([["pausa_especial", 1], ["eco_ataque", 1], ["combo_tempo_guardado", 1]], rate)
		var dummy: Enemy = _spawn(&"corda_curta", _hero.ground_pos + Vector2(3.0, 0.0))
		dummy.status.apply_stop(1.0)
		_hit(dummy, 75.0)
		_advance_for(0.5)
		assert_eq(_count(&"combo_tempo_guardado"), 0, "Tempo Guardado: enquanto está Parado, nada toca (%d qps)." % rate)
		_advance_for(1.0)
		assert_eq(_count(&"combo_tempo_guardado"), 1, "Tempo Guardado: 1 som quando o dano guardado volta (%d qps)." % rate)


func test_pos_imagem_arma_na_esquiva_e_corta_depois() -> void:
	for rate: int in RATES:
		_room_with([["pressa_ataque", 1], ["eco_especial", 1], ["combo_pos_imagem", 1]], rate)
		_dodge_and_settle()
		assert_eq(_count(&"combo_pos_imagem_armar"), 1, "Pós-imagem: 1 zumbido ao armar (%d qps)." % rate)
		assert_eq(_count(&"card_instante_perfeito"), 0, "Pós-imagem: a janela armada dela não toca o som do Instante Perfeito (%d qps)." % rate)
		assert_eq(_count(&"combo_pos_imagem_golpe"), 0, "Pós-imagem: o corte ainda não caiu (%d qps)." % rate)
		_attack_times(1)
		_advance_for(1.0)
		assert_eq(_count(&"combo_pos_imagem_golpe"), 1, "Pós-imagem: 1 corte fantasma por esquiva (%d qps)." % rate)


func test_friccao_pulsa_no_lugar_do_pulso_da_lamina() -> void:
	for rate: int in RATES:
		_room_with([["ferrugem_ataque", 1], ["pressa_esquiva", 1], ["combo_friccao", 1]], rate)
		var dummy: Enemy = _spawn(&"corda_curta", _hero.ground_pos + Vector2(3.0, 0.0))
		dummy.status.apply_rust(1, _hero, _hero.rust_damage_per_stack())
		_advance_for(4.6)
		assert_eq(_count(&"combo_friccao_pulso"), 12, "Fricção: 12 pulsos, 12 sons (%d qps)." % rate)
		assert_eq(_count(&"card_lamina_corroida_pulso"), 0, "Fricção: o pulso da Lâmina não toca junto (%d qps)." % rate)
	_room_with([["ferrugem_ataque", 1], ["pressa_esquiva", 1]], 60)
	var plain: Enemy = _spawn(&"corda_curta", _hero.ground_pos + Vector2(3.0, 0.0))
	plain.status.apply_rust(1, _hero, _hero.rust_damage_per_stack())
	_advance_for(4.6)
	assert_eq(_count(&"card_lamina_corroida_pulso"), 8, "Sem Fricção: 8 pulsos, 8 sons.")
	assert_eq(_count(&"combo_friccao_pulso"), 0, "Sem Fricção: sem som do combo.")


func test_friccao_apagada_toca_o_pulso_da_lamina() -> void:
	_room_with([["ferrugem_ataque", 1], ["combo_friccao", 1]], 60)
	var dummy: Enemy = _spawn(&"corda_curta", _hero.ground_pos + Vector2(3.0, 0.0))
	dummy.status.apply_rust(1, _hero, _hero.rust_damage_per_stack())
	_advance_for(4.6)
	assert_eq(_count(&"combo_friccao_pulso"), 0, "Fricção apagada (falta Pressa): sem som do combo.")
	assert_eq(_count(&"card_lamina_corroida_pulso"), 8, "Fricção apagada: o pulso da Lâmina toca como sempre.")


# ------------------------------------------------------------ Inimigos

func test_corda_curta_solta_uma_vez_por_brecha() -> void:
	for rate: int in RATES:
		_room_with([], rate, false)
		var enemy: Enemy = _spawn(&"corda_curta", _hero.ground_pos + Vector2(1.6, 0.0))
		var struck: Array[int] = [0]
		enemy.struck.connect(func() -> void: struck[0] += 1)
		var guard: int = 0
		while guard < int(6.0 * rate) and struck[0] < 1:
			guard += 1
			_advance()
		assert_eq(struck[0], 1, "Pré-condição: o Corda-Curta golpeou (%d qps)." % rate)
		assert_eq(_count(&"enemy_cordacurta_recover"), 0, "Corda-Curta: ainda no golpe, sem som de brecha (%d qps)." % rate)
		_advance_for(0.6)
		assert_eq(_count(&"enemy_cordacurta_recover"), 1, "Corda-Curta: 1 som ao entrar na brecha (%d qps)." % rate)
		_advance_for(0.2)
		assert_eq(_count(&"enemy_cordacurta_recover"), 1, "Corda-Curta: a brecha não toca de novo (%d qps)." % rate)


func test_ponteiro_cravado_para_o_laco_e_toca_o_metal() -> void:
	for rate: int in RATES:
		_room_with([], rate, false)
		var shooter: Enemy = _spawn(&"atirador_ponteiros", Vector2(17.0, 6.0))
		var fired: Array[Projectile] = []
		shooter.projectile_fired.connect(func(p: Projectile) -> void: fired.append(p))
		var guard: int = 0
		while guard < int(10.0 * rate) and fired.is_empty():
			guard += 1
			_advance()
		assert_eq(fired.size(), 1, "Pré-condição: o Atirador atirou (%d qps)." % rate)
		if fired.is_empty():
			continue
		assert_eq(_director.call("_live_voices", &"enemy_atirador_projectile").size(), 1, "Pré-condição: o laço do ponteiro está tocando (%d qps)." % rate)
		fired[0].call("_end_flight", Projectile.REASON_PILLAR, "on_pillar")
		assert_eq(fired[0].phase, Projectile.Phase.STUCK, "Pré-condição: o ponteiro cravou (%d qps)." % rate)
		assert_eq(_count(&"enemy_atirador_projectile_stick"), 1, "Ponteiro: 1 toque de metal ao cravar (%d qps)." % rate)
		assert_eq(_director.call("_live_voices", &"enemy_atirador_projectile").size(), 0, "Ponteiro: o laço parou ao cravar (%d qps)." % rate)


func test_ponteiro_que_cai_para_o_laco_sem_o_toque_de_cravar() -> void:
	_room_with([], 60, false)
	var shooter: Enemy = _spawn(&"atirador_ponteiros", Vector2(17.0, 6.0))
	var fired: Array[Projectile] = []
	shooter.projectile_fired.connect(func(p: Projectile) -> void: fired.append(p))
	var guard: int = 0
	while guard < 600 and fired.is_empty():
		guard += 1
		_advance()
	assert_eq(fired.size(), 1, "Pré-condição: o Atirador atirou.")
	if fired.is_empty():
		return
	fired[0].call("_end_flight", Projectile.REASON_RANGE, "on_range_end")
	assert_eq(fired[0].phase, Projectile.Phase.FALLING, "Pré-condição: o ponteiro caiu no fim do alcance.")
	assert_eq(_count(&"enemy_atirador_projectile_stick"), 0, "Ponteiro que cai: sem toque de cravar.")
	assert_eq(_director.call("_live_voices", &"enemy_atirador_projectile").size(), 0, "Ponteiro que cai: o laço parou.")


# O Vigia: a lâmina da Estocada (D) cai e crava, 1 som por círculo, antes do golpe do mesmo círculo.
func test_vigia_stab_land_toca_um_por_circulo_antes_do_golpe() -> void:
	for rate: int in RATES:
		_enemies_cfg = GameData.load_json(GameData.ENEMIES_PATH)
		HoraParada.forget_run()
		_room = (load(ROOM_SCENE) as PackedScene).instantiate()
		_room.room_override = GameData.merged({"size_u": [36, 36], "hero_start": [18, 32], "attack_tokens": {"melee": 2, "ranged": 1}, "token_rest": 0.0, "waves": []}, {})
		add_child_autofree(_room)
		_room.set_process(false)
		_room.world.set_process(false)
		_hero = _room.hero
		_hero.max_health = HERO_HEALTH
		_hero.health = HERO_HEALTH
		_director = AudioDirector.new()
		add_child_autofree(_director)
		_director.bind_room(_room)
		var entry: Dictionary = (GameData.load_json("res://assets/data/combat_enemies.json")["enemies"] as Dictionary).get("vigia", {"scene": "res://scenes/actors/boss_vigia.tscn", "token": "none"})
		var boss: Vigia = (load("res://scenes/actors/boss_vigia.tscn") as PackedScene).instantiate()
		boss.setup(&"vigia", entry, 0.0)
		_room.world.add_enemy(boss, Vector2(18.0, 18.0))
		for _i: int in 250:
			_room.world.step(1.0 / 120.0)
		boss._pause_left = 1000.0
		boss.enter_phase(1)
		boss._pause_left = 1000.0
		_hero.ground_pos = Vector2(18.0, 26.0)
		var before: int = _count(&"boss_vigia_stab_land")
		var struck_before: int = _count(&"boss_vigia_stab")
		var order: Array[String] = []
		boss.circle_stab_falling.connect(func(_i: int) -> void: order.append("cai"))
		boss.circle_struck.connect(func(_i: int) -> void: order.append("golpe"))
		boss.begin_attack("D")
		var guard: int = 0
		while boss.current_attack != null and guard < 20000:
			_room.world.step(1.0 / float(rate))
			guard += 1
		var circles: int = order.count("golpe")
		assert_gt(circles, 0, "Pré-condição: a Estocada golpeou (%d qps)." % rate)
		assert_eq(_count(&"boss_vigia_stab_land") - before, circles, "Vigia: 1 som de lâmina que cai por círculo (%d qps)." % rate)
		assert_eq(_count(&"boss_vigia_stab") - struck_before, circles, "Vigia: o som do golpe segue 1 por círculo (%d qps)." % rate)


# Sala liberada com um inimigo no meio do golpe: a lista de brechas não pode dar erro (conversão de objeto liberado) e esvazia.
func test_inimigo_liberado_na_lista_de_brecha_nao_da_erro_e_a_lista_esvazia() -> void:
	_room_with([], 60, false)
	var enemy: Enemy = _spawn(&"corda_curta", _hero.ground_pos + Vector2(1.6, 0.0))
	var awaiting: Dictionary = _director.get("_awaiting_recover")
	awaiting[enemy.get_instance_id()] = enemy
	enemy.free()
	_director.call("_watch_recover")
	_director.call("_watch_recover")
	assert_eq((_director.get("_awaiting_recover") as Dictionary).size(), 0, "Brecha: o inimigo liberado sai da lista.")
	assert_eq(_count(&"enemy_cordacurta_recover"), 0, "Brecha: o inimigo liberado não toca nada.")
