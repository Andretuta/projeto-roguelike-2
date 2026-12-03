extends GutTest
## Números de dano flutuantes ([2] Programador de UI e HUD; design/cartas-pacote-2.md, 3): estilo por tipo de golpe,
## subida de 34 px em 0,55 s, no máximo 12 vivos e os pulsos de Ferrugem juntos num número por 0,5 s.

const RATES: Array[int] = [60, 144]


func _strike(damage: float = 10.0, kind: StringName = Strike.KIND_ATTACK) -> Strike:
	var strike: Strike = Strike.new()
	strike.damage = damage
	strike.kind = kind
	return strike


func _numbers() -> DamageNumbers:
	var numbers: DamageNumbers = DamageNumbers.new()
	add_child_autofree(numbers)
	return numbers


func _enemy(numbers: DamageNumbers) -> Enemy:
	var enemy: Enemy = Enemy.new()
	enemy.max_health = 100000.0
	enemy.health = 100000.0
	add_child_autofree(enemy)
	numbers.watch(enemy)
	return enemy


func test_cada_tipo_de_golpe_tem_a_sua_cor_e_o_seu_tamanho() -> void:
	var plain: Dictionary = DamageNumbers.style_for(_strike())
	assert_eq(plain["cor"], Color("f4ead5"), "Regra: golpe comum é marfim.")
	assert_eq(plain["px"], 22)
	var third: Strike = _strike()
	third.combo_index = 2
	assert_eq(DamageNumbers.style_for(third)["px"], 26, "Regra: o 3º golpe é maior (26).")
	assert_eq(DamageNumbers.style_for(_strike(10.0, Strike.KIND_SPECIAL))["px"], 26, "Regra: a Badalada é maior (26).")
	var dot: Dictionary = DamageNumbers.style_for(_strike(4.0, Strike.KIND_DOT))
	assert_eq(dot["cor"], Color("5fbf7a"), "Regra: Ferrugem é verde.")
	assert_eq(dot["px"], 18)
	var echo: Strike = _strike()
	echo.is_echo = true
	assert_eq(DamageNumbers.style_for(echo)["cor"], Color("c4a6ff"), "Regra: eco é violeta.")
	assert_eq(DamageNumbers.style_for(echo)["px"], 22)
	for tag: StringName in [&"estilhaco", &"tempo_guardado"]:
		var combo: Strike = _strike()
		combo.tag = tag
		var style: Dictionary = DamageNumbers.style_for(combo)
		assert_eq(style["px"], 28, "Regra: combo é 28 px (%s)." % tag)
		assert_ne(str(style["cor2"]), "", "Regra: combo é bicolor (%s)." % tag)
	var estalo: Strike = _strike()
	estalo.tag = &"estalo"
	assert_eq(DamageNumbers.style_for(estalo)["cor"], Color("c9fbff"), "Regra: Estalo é ciano-branco.")
	assert_eq(DamageNumbers.style_for(estalo)["px"], 30)


func test_o_dano_de_um_golpe_vira_um_numero_inteiro_sobre_o_inimigo() -> void:
	var numbers: DamageNumbers = _numbers()
	var enemy: Enemy = _enemy(numbers)
	enemy.take_hit(_strike(17.0))
	assert_eq(numbers.live_texts(), ["17"], "Regra: o número é o dano do golpe, inteiro.")
	var tiny: Enemy = _enemy(numbers)
	tiny.take_hit(_strike(0.2))
	assert_eq(numbers.live_count(), 1, "Regra: dano que some no arredondamento não mostra número.")


func test_o_numero_sobe_34_px_em_055_s_e_some_a_60_e_144_qps() -> void:
	for fps: int in RATES:
		var numbers: DamageNumbers = _numbers()
		numbers.spawn_text(Vector2.ZERO, "9", DamageNumbers.style_named("golpe"))
		var start_y: float = float(DamageNumbers.motion(0.0)["dy"])
		var end_y: float = float(DamageNumbers.motion(0.55)["dy"])
		assert_almost_eq(start_y - end_y, 34.0, 0.01, "Regra: sobe 34 px.")
		assert_eq(float(DamageNumbers.motion(0.55)["alpha"]), 0.0, "Regra: some no fim.")
		for i: int in int(round(0.5 * float(fps))):
			numbers._process(1.0 / float(fps))
		assert_eq(numbers.live_count(), 1, "Regra: aos 0,5 s ainda aparece (%d qps)." % fps)
		for i: int in int(round(0.1 * float(fps))):
			numbers._process(1.0 / float(fps))
		assert_eq(numbers.live_count(), 0, "Regra: aos 0,6 s já saiu (%d qps)." % fps)
		assert_false(numbers.is_processing(), "Regra: sem números, o nó não gasta quadro (%d qps)." % fps)


func test_no_maximo_12_numeros_vivos() -> void:
	var numbers: DamageNumbers = _numbers()
	for i: int in 30:
		numbers.spawn_text(Vector2(float(i), 0.0), str(i), DamageNumbers.style_named("golpe"))
	assert_eq(numbers.live_count(), 12, "Regra: teto de 12 vivos.")
	assert_eq(numbers.live_texts()[11], "29", "Regra: o mais novo fica, o mais velho sai.")


func test_os_pulsos_de_ferrugem_do_mesmo_inimigo_saem_juntos_a_cada_05_s() -> void:
	for fps: int in RATES:
		var numbers: DamageNumbers = _numbers()
		var enemy: Enemy = _enemy(numbers)
		enemy.take_hit(_strike(6.0, Strike.KIND_DOT))
		assert_eq(numbers.live_texts(), ["6"], "Regra: o 1º pulso aparece na hora.")
		var step: float = 1.0 / float(fps)
		var elapsed: float = 0.0
		var hits: int = 0
		while elapsed < 0.5 - step:
			elapsed += step
			if hits < 3 and elapsed > 0.1 * float(hits + 1):
				enemy.take_hit(_strike(6.0, Strike.KIND_DOT))
				hits += 1
			numbers._process(step)
		assert_eq(numbers.spawned_total, 1, "Regra: dentro dos 0,5 s só 1 número (%d qps)." % fps)
		for i: int in int(round(0.1 * float(fps))):
			numbers._process(step)
		assert_eq(numbers.live_texts().back(), "18", "Regra: os 3 pulsos seguintes saem somados em 1 número (%d qps)." % fps)


func test_inimigo_morto_ainda_mostra_o_golpe_que_matou_e_o_no_nao_quebra() -> void:
	var room: CombatRoom = (load("res://scenes/rooms/combat_room.tscn") as PackedScene).instantiate()
	room.hero_input_source = HeroInputSource.new()
	room.room_id = "casa_pesos_1"
	add_child_autofree(room)
	var numbers: DamageNumbers = DamageNumbers.create(room.world, room.world.enemies)
	var enemy: Enemy = room.world.enemies[0]
	enemy.health = 10.0
	enemy.take_hit(_strike(50.0))
	assert_eq(numbers.live_texts(), ["50"], "Regra: o golpe final aparece.")
	for i: int in 60:
		numbers._process(1.0 / 60.0)
	assert_eq(numbers.live_count(), 0, "Regra: o número termina sozinho, com o inimigo morto ou não.")


func test_o_hud_cria_um_no_de_numeros_por_sala() -> void:
	var room: CombatRoom = (load("res://scenes/rooms/combat_room.tscn") as PackedScene).instantiate()
	room.hero_input_source = HeroInputSource.new()
	room.room_id = "casa_pesos_1"
	add_child_autofree(room)
	var hud: CombatHud = CombatHud.new()
	add_child_autofree(hud)
	hud.bind(room)
	hud._watch_enemy_status(room.world)
	var count: int = 0
	for child: Node in room.world.get_children():
		count += 1 if child is DamageNumbers else 0
	assert_eq(count, 1, "Regra: um nó de números por sala, sem duplicar.")
	var enemy: Enemy = room.world.enemies[0]
	enemy.take_hit(_strike(12.0))
	assert_eq((room.world.get_node("DamageNumbers") as DamageNumbers).live_texts().back(), "12", "Regra: inimigo da sala mostra o dano.")
