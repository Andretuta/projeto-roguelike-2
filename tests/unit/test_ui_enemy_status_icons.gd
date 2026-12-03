extends GutTest
## Ícones de estado sobre o inimigo e na barra do Vigia (P7a; [2] Programador de UI e HUD). Usa um dublê do
## EnemyStatus com a assinatura de production/fase-2-ordem-de-trabalho.md 7.2b até o código do Líder chegar.

const StatusDouble: GDScript = preload("res://tests/unit/status_double.gd")


func _icons(section: String = "inimigo") -> Array:
	var status: RefCounted = StatusDouble.new()
	var icons: EnemyStatusIcons = EnemyStatusIcons.new()
	add_child_autofree(icons)
	icons.bind(status, section)
	return [icons, status]


func test_sem_estado_nada_aparece_e_nada_gasta_quadro() -> void:
	var pair: Array = _icons()
	var icons: EnemyStatusIcons = pair[0]
	assert_false(icons.visible, "Regra: sem estado, sem ícone.")
	assert_false(icons.is_processing(), "Regra: sem estado, o nó não gasta quadro.")
	assert_eq(icons.active_kinds().size(), 0)


func test_cada_estado_aparece_na_ordem_e_some_quando_acaba() -> void:
	var pair: Array = _icons()
	var icons: EnemyStatusIcons = pair[0]
	var status: RefCounted = pair[1]
	status.apply(&"ferrugem", 3, 4.0)
	status.apply(&"parado", 1, 1.5)
	status.apply(&"lento", 1, 3.0)
	assert_eq(icons.active_kinds(), [&"parado", &"lento", &"ferrugem"], "Regra: fila Parado, Lento, Ferrugem.")
	assert_true(icons.is_processing(), "Regra: com estado, o desenho acompanha o arco.")
	status.end(&"lento")
	assert_eq(icons.active_kinds(), [&"parado", &"ferrugem"], "Regra: o estado que acaba sai da fila.")
	status.end(&"parado")
	status.end(&"ferrugem")
	assert_false(icons.visible, "Regra: sem nenhum estado, some.")
	assert_false(icons.is_processing(), "Regra: e para de gastar quadro.")


func test_os_icones_nao_se_sobrepoem_e_o_numero_da_ferrugem_e_o_das_pilhas() -> void:
	var pair: Array = _icons()
	var icons: EnemyStatusIcons = pair[0]
	var status: RefCounted = pair[1]
	status.apply(&"parado", 1, 1.0)
	status.apply(&"lento", 1, 1.0)
	status.apply(&"ferrugem", 5, 4.0)
	var gap: float = icons.slot_center(&"lento").x - icons.slot_center(&"parado").x
	assert_gte(gap, 26.0 + 4.0, "Regra: dois ícones de 26 px não se encostam.")
	assert_eq(status.stacks(&"ferrugem"), 5, "Regra: o número é o das pilhas do status (1 a 5).")
	assert_eq(icons.slot_center(&"inexistente"), Vector2.INF, "Regra: estado ausente não tem lugar.")


func test_o_ícone_fica_a_direita_da_barra_e_longe_do_aviso() -> void:
	# O "!" do aviso (enemy.gd) fica no meio (x -9 a 9) em cima da barra; a barra vai de -28 a 28.
	var enemy: Node2D = Node2D.new()
	add_child_autofree(enemy)
	var status: RefCounted = StatusDouble.new()
	var icons: EnemyStatusIcons = EnemyStatusIcons.new()
	enemy.add_child(icons)
	icons.bind(status, "inimigo", enemy)
	status.apply(&"parado", 1, 1.0)
	var center: Vector2 = icons.slot_center(&"parado")
	assert_gt(center.x - 9.0, 28.0, "Regra: o ícone começa depois da barra de vida (56 px) e longe do '!'.")
	assert_lt(center.y, 0.0, "Regra: acima dos pés.")


func test_o_do_chefe_e_maior_que_o_do_inimigo() -> void:
	var small: Array = _icons("inimigo")
	var big: Array = _icons("chefe")
	(small[1] as RefCounted).apply(&"parado", 1, 1.0)
	(small[1] as RefCounted).apply(&"lento", 1, 1.0)
	(big[1] as RefCounted).apply(&"parado", 1, 1.0)
	(big[1] as RefCounted).apply(&"lento", 1, 1.0)
	var gap_small: float = (small[0] as EnemyStatusIcons).slot_center(&"lento").x - (small[0] as EnemyStatusIcons).slot_center(&"parado").x
	var gap_big: float = (big[0] as EnemyStatusIcons).slot_center(&"lento").x - (big[0] as EnemyStatusIcons).slot_center(&"parado").x
	assert_gt(gap_big, gap_small, "Regra: na barra do Vigia os ícones são maiores.")


func test_o_pulso_da_ferrugem_faz_o_icone_pulsar_e_acaba_a_60_e_144_qps() -> void:
	for fps: int in [60, 144]:
		var pair: Array = _icons()
		var icons: EnemyStatusIcons = pair[0]
		var status: RefCounted = pair[1]
		status.apply(&"ferrugem", 2, 4.0)
		status.pulsed.emit(2, 8.0)
		assert_gt(icons._pulse_left, 0.0, "Regra: o pulso acende o realce (%d qps)." % fps)
		for i: int in int(round(0.2 * float(fps))):
			icons._process(1.0 / float(fps))
		assert_eq(icons._pulse_left, 0.0, "Regra: 0,2 s depois o realce acabou (%d qps)." % fps)


func test_a_hora_parada_deixa_o_arco_parado_e_o_icone_mais_apagado() -> void:
	var pair: Array = _icons()
	var status: RefCounted = pair[1]
	status.apply(&"parado", 1, 2.0)
	status.paused = true
	status.tick(1.0)
	assert_eq(status.seconds_left(&"parado"), 2.0, "Regra: na Hora Parada o tempo do estado não corre.")
	assert_true(status.is_paused(), "Regra: o ícone lê is_paused() para apagar.")
	assert_lt(EnemyStatusIcons.cfg()["inimigo"]["parada_alfa"], 1.0, "Regra: parado na Hora Parada = ícone mais apagado.")


func test_inimigo_sem_status_nao_ganha_icone() -> void:
	var enemy: Node2D = Node2D.new()
	add_child_autofree(enemy)
	assert_null(EnemyStatusIcons.attach_to_enemy(enemy), "Regra: sem status (antes do EnemyStatus), nada é criado.")
	assert_null(enemy.get_node_or_null("StatusIcons"), "Regra: nenhum nó sobra.")


func _enemy_with_status() -> Array:
	var enemy: Node2D = (preload("res://tests/unit/enemy_with_status_double.gd") as GDScript).new()
	add_child_autofree(enemy)
	return [enemy, enemy.get(&"status")]


func test_a_camada_desenha_todos_os_inimigos_e_so_gasta_quadro_com_estado() -> void:
	var layer: EnemyStatusLayer = EnemyStatusLayer.new()
	add_child_autofree(layer)
	var first: Array = _enemy_with_status()
	var second: Array = _enemy_with_status()
	layer.watch(first[0])
	layer.watch(second[0])
	layer.watch(first[0])
	assert_eq(layer.watched_count(), 2, "Regra: o mesmo inimigo não entra duas vezes.")
	assert_false(layer.is_processing(), "Regra: sem estado, a camada não gasta quadro.")
	(first[1] as RefCounted).apply(&"parado", 1, 1.5)
	(first[1] as RefCounted).apply(&"ferrugem", 3, 4.0)
	(second[1] as RefCounted).apply(&"lento", 1, 3.0)
	assert_eq(layer.icon_count(), 3, "Regra: a camada conta os ícones de todos os inimigos.")
	assert_true(layer.is_processing(), "Regra: com estado, desenha.")
	(first[1] as RefCounted).end(&"parado")
	(first[1] as RefCounted).end(&"ferrugem")
	(second[1] as RefCounted).end(&"lento")
	assert_false(layer.is_processing(), "Regra: sem nenhum estado, para de gastar quadro.")


func test_a_camada_esquece_quem_saiu_da_sala() -> void:
	var layer: EnemyStatusLayer = EnemyStatusLayer.new()
	add_child_autofree(layer)
	var pair: Array = _enemy_with_status()
	layer.watch(pair[0])
	(pair[1] as RefCounted).apply(&"parado", 1, 1.0)
	(pair[0] as Node).free()
	layer._draw()
	assert_eq(layer.watched_count(), 0, "Regra: inimigo que morreu sai da lista, sem erro.")


func test_inimigo_sem_status_nao_entra_na_camada() -> void:
	var layer: EnemyStatusLayer = EnemyStatusLayer.new()
	add_child_autofree(layer)
	var enemy: Node2D = Node2D.new()
	add_child_autofree(enemy)
	layer.watch(enemy)
	assert_eq(layer.watched_count(), 0, "Regra: sem status (antes do EnemyStatus), nada é ligado.")


func test_a_camada_pulsa_a_ferrugem_e_o_pulso_acaba_a_60_e_144_qps() -> void:
	for fps: int in [60, 144]:
		var layer: EnemyStatusLayer = EnemyStatusLayer.new()
		add_child_autofree(layer)
		var pair: Array = _enemy_with_status()
		layer.watch(pair[0])
		(pair[1] as RefCounted).apply(&"ferrugem", 2, 4.0)
		(pair[1] as RefCounted).pulsed.emit(2, 8.0)
		var entries: PackedFloat32Array = EnemyStatusIcons.entries_for(pair[1], Vector2.ZERO, "inimigo", [&"ferrugem"], 0.0, 0.14)
		assert_gt(entries[EnemyStatusIcons.E_POP], 1.0, "Regra: o pulso aumenta o ícone (%d qps)." % fps)
		for i: int in int(round(0.25 * float(fps))):
			layer._process(1.0 / float(fps))
		assert_eq(float(layer._items[0]["pulse"]), 0.0, "Regra: 0,25 s depois o pulso acabou (%d qps)." % fps)


func test_o_hud_cria_uma_camada_por_sala() -> void:
	var room: CombatRoom = (load("res://scenes/rooms/combat_room.tscn") as PackedScene).instantiate()
	room.hero_input_source = HeroInputSource.new()
	room.room_id = "casa_pesos_1"
	add_child_autofree(room)
	var hud: CombatHud = CombatHud.new()
	add_child_autofree(hud)
	hud.bind(room)
	var layer: Node = room.world.get_node_or_null("StatusLayer")
	assert_not_null(layer, "Regra: o HUD põe a camada de estados no mundo da sala.")
	hud._watch_enemy_status(room.world)
	var count: int = 0
	for child: Node in room.world.get_children():
		count += 1 if child is EnemyStatusLayer else 0
	assert_eq(count, 1, "Regra: ligar de novo não cria uma segunda camada.")
	for enemy: Enemy in room.world.enemies:
		assert_eq((layer as EnemyStatusLayer).has_enemy(enemy), enemy.get(&"status") != null and not (enemy is Vigia),
				"Regra: entra na camada quem tem status e não é o Vigia.")


func test_o_atlas_tem_uma_celula_por_estado_e_passo_e_cada_uma_tem_pixels() -> void:
	var image: Image = StatusIconAtlas.texture().get_image()
	assert_eq(StatusIconAtlas.step_for(0.0), 0, "Regra: arco vazio = passo 0 (sem arco).")
	assert_eq(StatusIconAtlas.step_for(1.0), StatusIconAtlas.ARC_STEPS)
	assert_eq(StatusIconAtlas.step_for(0.01), 1, "Regra: um tiquinho de tempo ainda mostra o 1º pedaço do arco.")
	assert_eq(StatusIconAtlas.icon_cell(&"inexistente", 0.5), -1, "Regra: estado desconhecido não tem célula.")
	assert_eq(StatusIconAtlas.icon_cell(&"lento", 1.0), StatusIconAtlas.STEPS + StatusIconAtlas.ARC_STEPS, "Regra: Lento é o 2º estado.")
	for kind: StringName in StatusIconAtlas.KINDS:
		var counts: Array[int] = []
		for fraction: float in [0.0, 0.5, 1.0]:
			var rect: Rect2i = Rect2i(StatusIconAtlas.cell_rect(StatusIconAtlas.icon_cell(kind, fraction)))
			var opaque: int = 0
			for y: int in range(rect.position.y, rect.end.y):
				for x: int in range(rect.position.x, rect.end.x):
					opaque += 1 if image.get_pixel(x, y).a > 0.5 else 0
			counts.append(opaque)
			assert_gt(opaque, 400, "Regra: a célula de %s a %.0f%% não está vazia." % [kind, fraction * 100.0])
		assert_lt(counts[0], counts[1], "Regra: mais tempo = mais arco (%s)." % kind)
		assert_lt(counts[1], counts[2], "Regra: arco inteiro tem mais que meio (%s)." % kind)
	var half: Rect2i = Rect2i(StatusIconAtlas.cell_rect(StatusIconAtlas.icon_cell(&"parado", 0.5)))
	assert_gt(image.get_pixel(half.position.x + 32, half.position.y + 1).a, 0.5, "Regra: o arco começa no alto.")
	assert_lt(image.get_pixel(half.position.x + 2, half.position.y + 32).a, 0.05, "Regra: meio arco não chega ao lado esquerdo.")
	assert_gt(image.get_pixel(half.position.x + 62, half.position.y + 32).a, 0.5, "Regra: meio arco chega ao lado direito (sentido do relógio).")


func test_cada_icone_e_um_retangulo_do_atlas_e_a_ferrugem_leva_o_numero() -> void:
	var status: RefCounted = StatusDouble.new()
	status.apply(&"parado", 1, 2.0)
	status.apply(&"ferrugem", 4, 4.0)
	var entries: PackedFloat32Array = EnemyStatusIcons.entries_for(status, Vector2.ZERO, "inimigo", EnemyStatusIcons.active_of(status), 0.0, 0.0)
	assert_eq(entries.size(), 2 * EnemyStatusIcons.E_STRIDE)
	assert_eq(int(entries[EnemyStatusIcons.E_CELL]), StatusIconAtlas.icon_cell(&"parado", 1.0), "Regra: a célula vem do estado e da fração do tempo.")
	status.tick(2.0)
	entries = EnemyStatusIcons.entries_for(status, Vector2.ZERO, "inimigo", [&"ferrugem"], 0.0, 0.0)
	assert_eq(int(entries[EnemyStatusIcons.E_CELL]), StatusIconAtlas.icon_cell(&"ferrugem", 0.5), "Regra: o arco encolhe com o tempo.")
	assert_eq(int(entries[EnemyStatusIcons.E_STACKS]), 4)


func test_a_camada_le_o_enemy_status_de_verdade() -> void:
	var layer: EnemyStatusLayer = EnemyStatusLayer.new()
	add_child_autofree(layer)
	var enemy: Enemy = Enemy.new()
	add_child_autofree(enemy)
	layer.watch(enemy)
	assert_eq(layer.watched_count(), 1, "Regra: todo Enemy tem status, então entra na camada.")
	enemy.status.apply_stop(2.0)
	enemy.status.apply_slow(0.5, 3.0)
	enemy.status.apply_rust(4, null, 1.0)
	assert_eq(EnemyStatusIcons.active_of(enemy.status), [&"parado", &"lento", &"ferrugem"], "Regra: a fila lê o status real.")
	assert_eq(layer.icon_count(), 3, "Regra: o sinal changed do status real liga os ícones.")
	var entries: PackedFloat32Array = EnemyStatusIcons.entries_for(enemy.status, Vector2.ZERO, "inimigo", EnemyStatusIcons.active_of(enemy.status), 0.0, 0.0)
	assert_eq(int(entries[2 * EnemyStatusIcons.E_STRIDE + EnemyStatusIcons.E_STACKS]), 4, "Regra: o número da Ferrugem é o das pilhas do status.")
	enemy.status.clear_all()
	assert_eq(layer.icon_count(), 0, "Regra: sem estado, sem ícone.")
