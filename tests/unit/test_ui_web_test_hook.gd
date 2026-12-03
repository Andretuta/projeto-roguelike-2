extends GutTest
## O gancho de teste do navegador (src/ui/web_test_hook.gd): só liga na web com a feature "teste_web";
## no jogo normal, no pacote do jam e nestes testes não existe. O resto confere o estado que o robô lê.


func test_so_liga_na_web_com_a_feature_de_teste() -> void:
	assert_false(WebTestHook.allowed_for(true, false), "Regra: pacote web do jam (sem a feature) não liga.")
	assert_false(WebTestHook.allowed_for(false, true), "Regra: fora da web não liga.")
	assert_false(WebTestHook.allowed_for(false, false), "Regra: jogo normal não liga.")
	assert_true(WebTestHook.allowed_for(true, true), "Regra: só web + teste_web liga.")
	assert_false(WebTestHook.wanted(), "Regra: nestes testes (PC, sem a feature) o gancho está desligado.")


func test_a_tela_de_oferta_nao_cria_o_gancho_no_jogo_normal() -> void:
	var screen: CardOfferScreen = CardOfferScreen.new()
	add_child_autofree(screen)
	assert_null(screen.get_node_or_null("WebTestHook"), "Regra: sem a feature a tela não cria o gancho.")


func test_o_comando_separa_nome_e_indice() -> void:
	assert_eq(WebTestHook.parse_command("escolher:2"), ["escolher", 2], "Regra: escolher:2 vira o índice 2.")
	assert_eq(WebTestHook.parse_command("morrer"), ["morrer", -1], "Regra: comando sem índice diz -1.")
	assert_eq(WebTestHook.parse_command("escolher:x"), ["escolher", -1], "Regra: índice que não é número diz -1.")


func test_a_fase_segue_a_ordem_da_tentativa() -> void:
	var fim: int = RunScreens.Mode.FINAL
	var morte: int = RunScreens.Mode.DEATH
	assert_eq(WebTestHook.fase_for(true, false, 0, false, true), "titulo", "Regra: título antes de tudo.")
	assert_eq(WebTestHook.fase_for(false, true, 0, false, false), "carregando", "Regra: carregamento depois do título.")
	assert_eq(WebTestHook.fase_for(false, false, fim, false, true), "final", "Regra: tela final.")
	assert_eq(WebTestHook.fase_for(false, false, morte, true, true), "morte", "Regra: a morte ganha da oferta aberta.")
	assert_eq(WebTestHook.fase_for(false, false, 0, true, true), "oferta", "Regra: oferta aberta com a sala.")
	assert_eq(WebTestHook.fase_for(false, false, 0, false, true), "luta", "Regra: sala com o herói lutando.")
	assert_eq(WebTestHook.fase_for(false, false, 0, false, false), "sem_sala", "Regra: sem sala ainda.")


const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
## Sala pequena e vazia (sem ondas), a mesma forma do test_hero_combat.
const SALA_VAZIA: Dictionary = {
	"size_u": [20, 12],
	"hero_start": [10, 6],
	"elevator": [18, 0, 8, 8],
	"attack_tokens": {"melee": 2, "ranged": 1},
	"token_rest": 0.0,
	"waves": [],
}


## Imita o main: só o que o gancho lê (run, screens, title, loading).
class FakeMain extends Node:
	var run: TowerRun = null
	var screens: RunScreens = null
	var title: TitleScreen = null
	var loading: Node = null


func test_morrer_pelo_caminho_normal_derruba_o_heroi() -> void:
	var room: CombatRoom = (load(ROOM_SCENE) as PackedScene).instantiate()
	room.room_override = GameData.merged(SALA_VAZIA, {})
	add_child_autofree(room)
	room.set_process(false)
	room.world.set_process(false)
	var run: TowerRun = TowerRun.new()
	run.room = room
	var main: FakeMain = FakeMain.new()
	main.run = run
	add_child_autofree(main)
	var screen: CardOfferScreen = CardOfferScreen.new()
	add_child_autofree(screen)
	var hook: WebTestHook = WebTestHook.new()
	add_child_autofree(hook)
	hook.bind(main, screen)
	assert_true(room.hero.is_alive(), "Regra: o herói começa de pé.")
	assert_true(hook._cumpre("morrer"), "Regra: com o herói de pé, morrer é aceito.")
	assert_false(room.hero.is_alive(), "Regra: o herói caiu pelo dano normal (Actor.take_hit).")
	assert_eq(hook._estado_da_partida()["vida"], 0.0, "Regra: a vida no estado é zero.")
	assert_false(hook._cumpre("morrer"), "Regra: herói caído não aceita outra morte (o pedido fica pendente).")


func test_pedido_sem_sala_espera_e_nao_quebra() -> void:
	var hook: WebTestHook = WebTestHook.new()
	add_child_autofree(hook)
	assert_false(hook._cumpre("morrer"), "Regra: morrer sem sala fica pendente.")
	assert_false(hook._cumpre("escolher:0"), "Regra: escolher sem oferta fica pendente.")
	assert_false(hook._cumpre("jogar_de_novo"), "Regra: jogar de novo sem tela final fica pendente.")
	var estado: Dictionary = hook._estado_da_partida()
	assert_eq(estado["fase"], "sem_sala", "Regra: sem main o estado diz sem_sala.")
	assert_eq(estado["mortes"], 0, "Regra: começa com zero mortes.")
	assert_eq(estado["recomecos"], 0, "Regra: começa com zero recomeços.")


func test_o_estado_diz_a_oferta_e_as_vagas() -> void:
	var screen: CardOfferScreen = CardOfferScreen.new()
	add_child_autofree(screen)
	var deck: CardDeck = CardDeck.new()
	var closed: Dictionary = WebTestHook.snapshot(screen, deck, null)
	assert_false(closed["oferta_aberta"], "Regra: tela fechada.")
	assert_eq(closed["sala_inimigos"], -1, "Regra: sem sala o estado diz -1.")
	assert_eq(closed["vagas"].size(), 4, "Regra: 4 vagas (3 comuns e o combo).")
	var offer: Array = [{"id": "pressa_ataque", "slot": "ataque", "kind": "nova", "level_after": 1},
			{"id": "eco_especial", "slot": "especial", "kind": "nova", "level_after": 1},
			{"id": "pausa_especial", "slot": "especial", "kind": "nova", "level_after": 1}]
	screen.show_offer(offer, deck, false)
	deck.take(&"eco_especial", 1)
	var open: Dictionary = WebTestHook.snapshot(screen, deck, null, [{"carta": "x"}])
	assert_true(open["oferta_aberta"], "Regra: tela aberta.")
	assert_eq(open["cartas"], 3, "Regra: 3 cartas.")
	assert_eq(open["pontos_das_cartas"].size(), 3, "Regra: o robô recebe o ponto de cada carta para clicar.")
	assert_eq(open["vagas"][1], {"vaga": "special", "carta": "eco_especial", "nivel": 2}, "Regra: a vaga Especial mostra carta e nível.")
	assert_eq(open["escolhas"], 1, "Regra: conta as escolhas registradas.")
	assert_eq(JSON.parse_string(JSON.stringify(open))["cartas"], 3.0, "Regra: o estado vira JSON.")


func test_limpar_sem_sala_nao_faz_nada() -> void:
	assert_eq(WebTestHook.clear_enemies(null), 0, "Regra: sem sala, nada a limpar.")


func test_limpar_repetido_termina_a_sala_de_verdade() -> void:
	var room: CombatRoom = (load("res://scenes/rooms/combat_room.tscn") as PackedScene).instantiate()
	room.hero_input_source = HeroInputSource.new()
	room.room_id = "casa_pesos_1"
	add_child_autofree(room)
	room.set_process(false)
	room.world.set_process(false)
	watch_signals(room)
	var killed: int = 0
	for step: int in 60 * 90:
		room.world.step(1.0 / 60.0)
		room._process(1.0 / 60.0)
		if step % 20 == 0:
			killed += WebTestHook.clear_enemies(room)
		if get_signal_emit_count(room, "room_cleared") > 0:
			break
	assert_gt(killed, 0, "Regra: o gancho matou inimigos pelo dano normal.")
	assert_signal_emit_count(room, "room_cleared", 1, "Regra: a sala termina sozinha pelo caminho de verdade (room_cleared).")


func _sala_com_main() -> Array:
	var room: CombatRoom = (load(ROOM_SCENE) as PackedScene).instantiate()
	room.room_override = GameData.merged(SALA_VAZIA, {})
	add_child_autofree(room)
	room.set_process(false)
	room.world.set_process(false)
	var run: TowerRun = TowerRun.new()
	run.room = room
	var main: FakeMain = FakeMain.new()
	main.run = run
	add_child_autofree(main)
	var screen: CardOfferScreen = CardOfferScreen.new()
	add_child_autofree(screen)
	var hook: WebTestHook = WebTestHook.new()
	add_child_autofree(hook)
	hook.bind(main, screen)
	return [room, hook]


func test_subir_com_a_sala_em_luta_nao_sobe_e_fica_pendente() -> void:
	var parts: Array = _sala_com_main()
	var room: CombatRoom = parts[0]
	var hook: WebTestHook = parts[1]
	room.has_next_floor = true
	assert_false(hook._cumpre("subir"), "Regra: com a sala em luta, subir fica pendente.")
	assert_null(room.hero.input_source as WebTestHook.PassoAteOElevador, "Regra: sem sala vencida o herói não ganha passo.")


func test_subir_sem_proximo_andar_nao_sobe() -> void:
	var parts: Array = _sala_com_main()
	var room: CombatRoom = parts[0]
	var hook: WebTestHook = parts[1]
	room.phase = CombatRoom.Phase.CLEARED
	room.has_next_floor = false
	assert_false(hook._cumpre("subir"), "Regra: no último andar não há para onde subir.")


func test_subir_com_o_herói_fora_do_elevador_anda_ate_ele() -> void:
	var parts: Array = _sala_com_main()
	var room: CombatRoom = parts[0]
	var hook: WebTestHook = parts[1]
	room.phase = CombatRoom.Phase.CLEARED
	room.has_next_floor = true
	room.hero.ground_pos = room.world.elevator.center() + Vector2(-6.0, 0.0)
	assert_false(hook._cumpre("subir"), "Regra: fora do elevador o pedido espera.")
	var passo: WebTestHook.PassoAteOElevador = room.hero.input_source as WebTestHook.PassoAteOElevador
	assert_not_null(passo, "Regra: o herói passa a usar o passo até o elevador.")
	var comando: HeroInput = passo.read(room.hero)
	assert_gt(comando.move.x, 0.5, "Regra: o passo aponta para o centro do elevador.")
	hook._solta_entrada()
	assert_false(room.hero.input_source is WebTestHook.PassoAteOElevador, "Regra: ao soltar, o herói volta à fonte normal.")


func test_subir_em_cima_do_elevador_sobe_pelo_sinal_da_saida() -> void:
	var parts: Array = _sala_com_main()
	var room: CombatRoom = parts[0]
	var hook: WebTestHook = parts[1]
	room.phase = CombatRoom.Phase.CLEARED
	room.has_next_floor = true
	room.hero.ground_pos = room.world.elevator.center()
	var pedidos: Array = []
	room.ascent_requested.connect(func() -> void: pedidos.append(true))
	assert_true(hook._cumpre("subir"), "Regra: em cima do elevador, com a sala vencida, sobe.")
	assert_eq(room.phase, CombatRoom.Phase.LEAVING, "Regra: a sala entra em saída, como a tecla E faz.")
	assert_eq(pedidos.size(), 1, "Regra: pede a subida uma vez (ascent_requested, o caminho normal).")
	var estado: Dictionary = hook._estado_da_partida()
	assert_true(estado["subindo"], "Regra: o estado diz que está subindo.")
	assert_true(estado["no_elevador"], "Regra: o estado diz que o herói está no elevador.")
	assert_true(estado["sala_vencida"] == false, "Regra: saindo, a sala não conta como vencida em luta.")
