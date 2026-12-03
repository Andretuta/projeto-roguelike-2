extends GutTest
## Os 12 sons de carta e de tela (P9, 02/12/2026; src/audio/audio_director.gd, assets/data/audio_events.json). Cada som
## toca 1 vez por acontecimento (não 2, não 0), com a carta equipada e só com ela; o pulso de ferrugem respeita o limite
## de vozes do manifesto. Os sons de tela tocam com o jogo pausado (while_paused). Sem janela: só --headless.
## Os acontecimentos de tempo rodam a 60 e a 144 qps.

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
	&"card_mao_ligeira_fio", &"card_passo_duplo_segundo", &"card_passo_duplo_carga", &"card_badalada_dupla_eco",
	&"card_lamina_corroida_pega", &"card_lamina_corroida_pulso", &"card_badalada_muda_para", &"card_badalada_muda_solta",
	&"ui_card_sobe_nivel", &"ui_card_na_hora", &"ui_card_troca", &"ui_vaga_acende",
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
	_director = AudioDirector.new()
	add_child_autofree(_director)
	_director.bind_room(_room)
	_director.flush()


func _count(event: StringName) -> int:
	return int(_director.play_counts.get(event, 0))


func _advance() -> void:
	_room.world.step(_step)
	_clock = _room.world.sim_time
	# O diretor confere as cargas de esquiva a cada quadro de tela (_process); a simulação do teste não gira o motor.
	_director.call("_watch_dodge_charges")


func _advance_for(seconds: float) -> void:
	var end: float = _clock + seconds
	while _clock < end - 0.0001:
		_advance()


func _spawn(at: Vector2, health: float = ENEMY_HEALTH) -> Enemy:
	var all: Dictionary = _enemies_cfg["enemies"]
	var cfg: Dictionary = GameData.merged(all["corda_curta"], {"max_health": health})
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(&"corda_curta", cfg, 0.0)
	enemy.apply_group(1.0, "teste_sem_empurrao", {"no_knockback": true})
	_room.world.add_enemy(enemy, at)
	return enemy


# Esquiva e espera ela acabar.
func _dodge_and_settle() -> void:
	_input.next.move = Vector2.RIGHT
	_input.next.dodge_pressed = true
	_advance()
	var guard: int = 0
	while _hero.state == Hero.State.DODGE and guard < 600:
		_advance()
		guard += 1
	_input.next.move = Vector2.ZERO


# ------------------------------------------------------------ o manifesto

func test_os_12_eventos_existem_e_ja_dizem_quem_os_liga() -> void:
	var events: Dictionary = GameData.audio()["events"]
	for event: StringName in EVENTS:
		assert_true(events.has(String(event)), "Manifesto: o evento %s existe." % event)
		var spec: Dictionary = events.get(String(event), {})
		assert_false(str(spec.get("signal", "pendente")).contains("pendente"), "Manifesto: %s já tem o sinal que o liga." % event)


func test_sons_de_tela_tocam_com_o_jogo_pausado() -> void:
	_room_with([], 60)
	for event: StringName in [&"ui_card_na_hora", &"ui_card_sobe_nivel", &"ui_card_troca"]:
		var player: Node = _director.play(event)
		assert_not_null(player, "Tela: %s toca." % event)
		if player != null:
			assert_eq(player.process_mode, Node.PROCESS_MODE_ALWAYS, "Tela: %s não para com a oferta aberta (jogo pausado)." % event)
	var other: Node = _director.play(&"card_mao_ligeira_fio")
	assert_not_null(other, "Carta: o fio da Mão Ligeira toca.")
	if other != null:
		assert_ne(other.process_mode, Node.PROCESS_MODE_ALWAYS, "Carta: som de carta continua pausável.")


# ------------------------------------------------------------ Mão Ligeira

func test_mao_ligeira_um_fio_por_golpe_do_combo() -> void:
	for rate: int in RATES:
		for with_card: bool in [true, false]:
			_room_with([["pressa_ataque", 1]] if with_card else [], rate)
			_spawn(_hero.ground_pos + Vector2(1.2, 0.0))
			_input.next.attack_held = true
			var started: Array[int] = [0]
			_hero.attack_started.connect(func(_index: int) -> void: started[0] += 1)
			var guard: int = 0
			while guard < 2000 and not (started[0] >= 3 and _hero.state != Hero.State.ATTACK):
				guard += 1
				_advance()
				if started[0] >= 3:
					_input.next.attack_held = false
			var expected: int = 3 if with_card else 0
			assert_eq(_count(&"card_mao_ligeira_fio"), expected, "Mão Ligeira: %d fios no combo de 3 golpes (carta: %s, %d qps)." % [expected, str(with_card), rate])


# ------------------------------------------------------------ Passo Duplo

func test_passo_duplo_segundo_toca_da_2a_esquiva_em_diante() -> void:
	for rate: int in RATES:
		_room_with([["pressa_esquiva", 3]], rate)
		_dodge_and_settle()
		assert_eq(_count(&"card_passo_duplo_segundo"), 0, "Passo Duplo: a 1ª esquiva não toca o segundo (%d qps)." % rate)
		_dodge_and_settle()
		assert_eq(_count(&"card_passo_duplo_segundo"), 1, "Passo Duplo: a 2ª esquiva toca 1 vez (%d qps)." % rate)
		_dodge_and_settle()
		assert_eq(_count(&"card_passo_duplo_segundo"), 2, "Passo Duplo N3: a 3ª esquiva também toca (%d qps)." % rate)


func test_sem_a_carta_a_esquiva_nao_toca_nada_de_passo_duplo() -> void:
	for rate: int in RATES:
		_room_with([], rate)
		_dodge_and_settle()
		_advance_for(2.0)
		assert_eq(_count(&"card_passo_duplo_segundo"), 0, "Sem Passo Duplo: nada de segundo (%d qps)." % rate)
		assert_eq(_count(&"card_passo_duplo_carga"), 0, "Sem Passo Duplo: a carga que volta não toca (%d qps)." % rate)


func test_passo_duplo_carga_toca_uma_vez_por_carga_que_volta() -> void:
	for rate: int in RATES:
		_room_with([["pressa_esquiva", 1]], rate)
		_advance_for(0.2)
		assert_eq(_count(&"card_passo_duplo_carga"), 0, "Passo Duplo: equipar a carta não toca a carga (%d qps)." % rate)
		_dodge_and_settle()
		_dodge_and_settle()
		var before: int = _count(&"card_passo_duplo_carga")
		_advance_for(3.0)
		assert_eq(_count(&"card_passo_duplo_carga") - before, 2, "Passo Duplo N1: 2 cargas gastas, 2 sons de carga que volta (%d qps)." % rate)


# ------------------------------------------------------------ Badalada Dupla

func test_eco_da_badalada_dupla_toca_uma_vez() -> void:
	for rate: int in RATES:
		_room_with([["eco_especial", 1]], rate)
		_spawn(_hero.ground_pos + Vector2(2.0, 0.0))
		_advance_for(0.1)
		_input.next.special_pressed = true
		_advance_for(0.5)
		assert_eq(_count(&"card_badalada_dupla_eco"), 0, "Badalada Dupla: o eco ainda não caiu aos 0,5 s (%d qps)." % rate)
		_advance_for(1.0)
		assert_eq(_count(&"card_badalada_dupla_eco"), 1, "Badalada Dupla: o eco toca 1 vez, 0,8 s depois (%d qps)." % rate)


# ------------------------------------------------------------ Ferrugem

func test_ferrugem_pega_uma_vez_e_pega_de_novo_depois_que_acaba() -> void:
	for rate: int in RATES:
		_room_with([], rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(3.0, 0.0))
		dummy.status.apply_rust(1, _hero, 4.0)
		dummy.status.apply_rust(2, _hero, 4.0)
		assert_eq(_count(&"card_lamina_corroida_pega"), 1, "Ferrugem: a 1ª pilha pega e as seguintes não repetem o som (%d qps)." % rate)
		_advance_for(4.6)
		assert_eq(dummy.status.stacks(EnemyStatus.FERRUGEM), 0, "Pré-condição: a ferrugem acabou (%d qps)." % rate)
		dummy.status.apply_rust(1, _hero, 4.0)
		assert_eq(_count(&"card_lamina_corroida_pega"), 2, "Ferrugem: depois de acabar, pega de novo (%d qps)." % rate)


func test_pulso_da_ferrugem_toca_por_pulso_e_respeita_o_limite_de_vozes() -> void:
	for rate: int in RATES:
		_room_with([], rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(3.0, 0.0))
		dummy.status.apply_rust(1, _hero, 4.0)
		_advance_for(0.55)
		assert_eq(_count(&"card_lamina_corroida_pulso"), 1, "Ferrugem: 1 pulso em 0,5 s, 1 som (%d qps)." % rate)
		_advance_for(1.0)
		assert_eq(_count(&"card_lamina_corroida_pulso"), 3, "Ferrugem: 3 pulsos em 1,5 s, 3 sons (%d qps)." % rate)
	for rate: int in RATES:
		_room_with([], rate)
		for index: int in 14:
			var crowd: Enemy = _spawn(_hero.ground_pos + Vector2(2.0 + 0.3 * float(index % 7), -1.0 + float(index / 7)))
			crowd.status.apply_rust(1, _hero, 4.0)
		_advance_for(0.55)
		var played: int = _count(&"card_lamina_corroida_pulso")
		assert_gte(played, 1, "Ferrugem: 14 inimigos pulsando tocam o som (%d qps)." % rate)
		assert_lte(played, 3, "Ferrugem: 14 pulsos juntos tocam no máximo 3 vozes (o manifesto manda 3 e 0,08 s) (%d qps)." % rate)
		var live: Array = _director.call("_live_voices", &"card_lamina_corroida_pulso")
		assert_lte(live.size(), 3, "Ferrugem: nunca mais de 3 vozes vivas do pulso (%d qps)." % rate)


# ------------------------------------------------------------ Badalada Muda

func test_parado_toca_ao_parar_e_ao_soltar() -> void:
	for rate: int in RATES:
		_room_with([], rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(3.0, 0.0))
		assert_true(dummy.status.apply_stop(1.0), "Pré-condição: o Parado pegou (%d qps)." % rate)
		assert_eq(_count(&"card_badalada_muda_para"), 1, "Badalada Muda: 1 som ao parar (%d qps)." % rate)
		dummy.status.apply_stop(1.5)
		assert_eq(_count(&"card_badalada_muda_para"), 1, "Badalada Muda: renovar o Parado não repete o som (%d qps)." % rate)
		_advance_for(0.5)
		assert_eq(_count(&"card_badalada_muda_solta"), 0, "Badalada Muda: parado ainda, nada de soltar (%d qps)." % rate)
		_advance_for(1.2)
		assert_eq(_count(&"card_badalada_muda_solta"), 1, "Badalada Muda: 1 som ao voltar a andar (%d qps)." % rate)


func test_inimigo_que_morre_parado_nao_toca_o_soltar() -> void:
	for rate: int in RATES:
		_room_with([], rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(3.0, 0.0), 10.0)
		dummy.status.apply_stop(5.0)
		assert_eq(_count(&"card_badalada_muda_para"), 1, "Pré-condição: parou (%d qps)." % rate)
		var strike: Strike = Strike.new()
		strike.kind = Strike.KIND_ATTACK
		strike.shape = Strike.Shape.CIRCLE
		strike.origin = dummy.ground_pos
		strike.reach = 2.0
		strike.damage = 1000.0
		strike.source = _hero
		var already: Array[Actor] = []
		_room.world.strike_enemies(strike, already)
		_advance_for(0.3)
		assert_false(dummy.is_alive(), "Pré-condição: o inimigo morreu (%d qps)." % rate)
		assert_eq(_count(&"card_badalada_muda_solta"), 0, "Badalada Muda: quem morre parado não 'solta' (%d qps)." % rate)


# ------------------------------------------------------------ Telas

func test_oferta_na_hora_toca_so_dentro_da_meta() -> void:
	_room_with([], 60)
	var screen: CardOfferScreen = CardOfferScreen.new()
	autofree(screen)
	_director.bind_offer(screen)
	screen.offer_shown.emit(false, 3)
	assert_eq(_count(&"ui_card_na_hora"), 0, "Na hora: fora da meta não toca.")
	screen.offer_shown.emit(true, 3)
	assert_eq(_count(&"ui_card_na_hora"), 1, "Na hora: dentro da meta toca 1 vez.")


func test_escolha_sobe_nivel_e_troca_tocam_o_certo() -> void:
	_room_with([], 60)
	var screen: CardOfferScreen = CardOfferScreen.new()
	autofree(screen)
	_director.bind_offer(screen)
	screen.card_picked.emit({"kind": &"nova", "leveled_up": false})
	assert_eq(_count(&"ui_card_sobe_nivel") + _count(&"ui_card_troca"), 0, "Escolha: carta nova no nível 1 não toca nada.")
	screen.card_picked.emit({"kind": &"melhoria", "leveled_up": true})
	assert_eq(_count(&"ui_card_sobe_nivel"), 1, "Escolha: melhoria toca o de subir de nível.")
	assert_eq(_count(&"ui_card_troca"), 0, "Escolha: melhoria não toca o de troca.")
	screen.card_picked.emit({"kind": &"troca", "leveled_up": false})
	assert_eq(_count(&"ui_card_troca"), 1, "Escolha: troca toca o de troca.")
	assert_eq(_count(&"ui_card_sobe_nivel"), 1, "Escolha: troca sem nível não toca o de subir.")


func test_vaga_acende_toca_uma_vez_por_acendimento() -> void:
	_room_with([], 60)
	var slots: CardSlots = CardSlots.new()
	autofree(slots)
	_director.bind_card_slots(slots)
	slots.slot_lit.emit(&"attack", &"pressa_ataque", 1)
	assert_eq(_count(&"ui_vaga_acende"), 1, "Vaga: acender toca 1 vez.")


# ------------------------------------------------------------ Telas: a oferta vira, voa e chega (sinais novos da CardOfferScreen)

func _offer_screen() -> CardOfferScreen:
	_room_with([], 60)
	var screen: CardOfferScreen = CardOfferScreen.new()
	autofree(screen)
	_director.bind_offer(screen)
	return screen


func test_carta_que_vira_toca_um_toque_por_carta_e_o_tom_muda() -> void:
	var screen: CardOfferScreen = _offer_screen()
	var files: Array[int] = []
	for index: int in 3:
		_director.set("_last_start", {})
		screen.card_flipped.emit(index)
		files.append(int(_director.get("_last_file").get(&"ui_card_flip", -1)))
		assert_eq(_count(&"ui_card_flip"), index + 1, "Virar: 1 toque por carta (carta %d)." % index)
	assert_ne(files[0], files[1], "Virar: o tom muda da 1ª para a 2ª carta.")
	assert_ne(files[1], files[2], "Virar: o tom muda da 2ª para a 3ª carta.")


func test_pular_a_animacao_toca_so_um_toque_pelo_cooldown() -> void:
	var screen: CardOfferScreen = _offer_screen()
	_director.set("_last_start", {})
	for index: int in 3:
		screen.card_flipped.emit(index)
	assert_eq(_count(&"ui_card_flip"), 1, "Virar: 3 sinais no mesmo quadro (animação pulada) tocam 1 vez só (cooldown_s 0,05).")


func test_luz_sai_uma_vez_e_chega_uma_vez() -> void:
	var screen: CardOfferScreen = _offer_screen()
	screen.card_light_started.emit(1, Palette.suit("eco"))
	assert_eq(_count(&"ui_card_luz"), 1, "Luz: a carta que vira luz toca 1 vez.")
	assert_eq(_count(&"ui_card_aura"), 0, "Luz: a aura ainda não.")
	screen.card_light_arrived.emit(Palette.suit("eco"))
	assert_eq(_count(&"ui_card_aura"), 1, "Aura: a luz que chega toca 1 vez.")
	assert_eq(_count(&"ui_card_luz"), 1, "Aura: a luz não repete.")


func test_aura_toca_junto_o_tom_do_naipe_da_cor() -> void:
	var screen: CardOfferScreen = _offer_screen()
	for suit: String in ["pressa", "pausa", "eco", "ferrugem"]:
		screen.card_light_arrived.emit(Palette.suit(suit))
		assert_eq(_count(StringName("ui_card_suit_" + suit)), 1, "Aura: a cor de %s toca o ui_card_suit_%s." % [suit, suit])
		_director.set("_last_start", {})
	assert_eq(_count(&"ui_card_aura"), 4, "Aura: uma por chegada.")
	var before: int = _count(&"ui_card_suit_pressa") + _count(&"ui_card_suit_pausa") + _count(&"ui_card_suit_eco") + _count(&"ui_card_suit_ferrugem")
	screen.card_light_arrived.emit(Palette.BRASS)
	assert_eq(_count(&"ui_card_aura"), 5, "Aura: cor sem naipe (combo, latão) toca a aura.")
	assert_eq(_count(&"ui_card_suit_pressa") + _count(&"ui_card_suit_pausa") + _count(&"ui_card_suit_eco") + _count(&"ui_card_suit_ferrugem"), before, "Aura: e nenhum tom de naipe.")


func test_os_3_eventos_novos_da_oferta_ja_dizem_quem_os_liga() -> void:
	var events: Dictionary = GameData.audio()["events"]
	for event: String in ["ui_card_flip", "ui_card_luz", "ui_card_aura"]:
		assert_true(events.has(event), "Manifesto: %s existe." % event)


func test_clique_na_carta_toca_o_pick_uma_vez_por_escolha() -> void:
	var screen: CardOfferScreen = _offer_screen()
	screen.card_chosen.emit(1)
	assert_eq(_count(&"ui_card_pick"), 1, "Escolha: o clique toca o ui_card_pick 1 vez.")
	screen.card_picked.emit({"kind": &"nova", "leveled_up": false})
	assert_eq(_count(&"ui_card_pick"), 1, "Escolha: o card_picked (mesmo instante) não toca de novo.")
	screen.card_flipped.emit(0)
	screen.card_light_started.emit(1, Palette.suit("eco"))
	assert_eq(_count(&"ui_card_pick"), 1, "Escolha: virar e a luz não tocam o clique.")


# ------------------------------------------------------------ Menu e carregamento

func test_menu_move_toca_um_tique_por_foco() -> void:
	_room_with([], 60)
	var title: TitleScreen = TitleScreen.new()
	autofree(title)
	_director.bind_title(title)
	title.focus_moved.emit()
	assert_eq(_count(&"ui_menu_move"), 1, "Menu: o foco que anda toca 1 tique.")


func test_carregamento_comeca_o_laco_e_ao_terminar_para_e_toca_o_pronto() -> void:
	_room_with([], 60)
	var loading: LoadingScreen = LoadingScreen.new()
	autofree(loading)
	_director.bind_loading(loading)
	loading.loading_started.emit()
	assert_eq(_count(&"ui_loading_loop"), 1, "Carregando: o laço começa 1 vez.")
	var loop: Node = _director.get("_loading_loop")
	assert_not_null(loop, "Carregando: o laço está tocando.")
	loading.loading_started.emit()
	assert_eq(_count(&"ui_loading_loop"), 1, "Carregando: um 2º aviso não abre outro laço.")
	assert_eq(_count(&"ui_loading_done"), 0, "Carregando: o pronto ainda não.")
	loading.loading_done.emit()
	assert_eq(_count(&"ui_loading_done"), 1, "Carregando: ao terminar toca o pronto 1 vez.")
	assert_null(_director.get("_loading_loop"), "Carregando: o laço foi solto.")
	await wait_seconds(0.6)
	assert_false(is_instance_valid(loop), "Carregando: o laço saiu da cena depois do fade.")


func test_carregamento_sem_aparecer_nao_toca_nada() -> void:
	_room_with([], 60)
	var loading: LoadingScreen = LoadingScreen.new()
	autofree(loading)
	_director.bind_loading(loading)
	assert_eq(_count(&"ui_loading_loop") + _count(&"ui_loading_done"), 0, "Caminho rápido: sem sinal, sem som.")


func test_sons_de_menu_e_carregamento_tocam_com_o_jogo_pausado() -> void:
	_room_with([], 60)
	for event: StringName in [&"ui_menu_move", &"ui_loading_done"]:
		var player: Node = _director.play(event)
		assert_not_null(player, "%s toca." % event)
		if player != null:
			assert_eq(player.process_mode, Node.PROCESS_MODE_ALWAYS, "%s não para com o jogo pausado." % event)
	var loop: Node = _director.start_loop(&"ui_loading_loop", null, AudioDirector.NOWHERE, 0.3, false)
	assert_not_null(loop, "O laço de carregamento toca.")
	if loop != null:
		assert_eq(loop.process_mode, Node.PROCESS_MODE_ALWAYS, "O laço não para com o jogo pausado.")
