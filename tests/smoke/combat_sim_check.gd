extends SceneTree
## Conferência sem janela das regras do combate, da arena maior, da câmera e da
## cena de subida, contra os números de design/combate-e-cartas.md (seções 1, 2
## e 6) e de production/TIME.md (itens "Chão, mundo e câmera" e "Cena de
## subida"). Avança a simulação quadro a quadro com comandos falsos, sem teclado.
## Não usa o gdUnit4 (ainda não instalado).
##
## Rodar, na raiz do projeto:
##   godot --headless --path . -s res://tests/smoke/combat_sim_check.gd
## Sai com 0 se tudo passou e com 1 se algo falhou.

const STEP: float = 1.0 / 120.0
const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const SALAO_ID: String = "salao_andar_1"
const DUMMY_HEALTH: float = 100000.0
## Quantas conferências este arquivo faz. Atualize ao acrescentar ou tirar uma.
const EXPECTED_CHECKS: int = 136
## Sala pequena e vazia para as regras de combate: 20 x 12 U, sem ondas, com as
## fichas antigas (2 de perto + 1 de longe) e sem descanso de ficha.
const TEST_ROOM: Dictionary = {
	"size_u": [20, 12],
	"hero_start": [10, 6],
	"attack_tokens": {"melee": 2, "ranged": 1},
	"token_rest": 0.0,
	"waves": [],
}
## Sala do tamanho do Salão, vazia, para a câmera.
const BIG_ROOM: Dictionary = {
	"size_u": [44, 30],
	"hero_start": [22, 15],
	"waves": [],
}


class FakeInput extends HeroInputSource:
	var next: HeroInput = HeroInput.new()
	## Vetor herói -> cursor no chão, para a câmera; INF = sem cursor.
	var cursor: Vector2 = Vector2.INF

	func read(_hero: Hero) -> HeroInput:
		var current: HeroInput = next
		next = HeroInput.new()
		next.move = current.move
		next.aim = current.aim
		next.attack_held = current.attack_held
		return current

	func cursor_ground_offset(_hero: Hero) -> Vector2:
		return cursor


var _failures: int = 0
var _passed: int = 0
var _room: CombatRoom = null
var _input: FakeInput = null
var _hero_cfg: Dictionary = {}
var _enemies_cfg: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


# Espera o primeiro quadro: antes dele a raiz ainda não está na árvore e o
# _ready da sala não roda.
func _run() -> void:
	await process_frame
	_hero_cfg = GameData.load_json(GameData.HERO_PATH)
	_enemies_cfg = GameData.load_json(GameData.ENEMIES_PATH)
	_check_projection()
	_check_combo()
	_check_special()
	_check_dodge()
	_check_melee_enemy()
	_check_enemy_art()
	_check_cancel()
	_check_tokens()
	_check_token_rest()
	_check_camera()
	_check_front_wall_art()
	_check_chandelier_recipe()
	_check_relief_sides()
	_check_shake_and_hitstop()
	_check_salao_data()
	_check_scenery_budget()
	_check_pillars()
	_check_pillar_holes()
	_check_perception()
	_check_offscreen()
	_check_waves_and_victory()
	_check_enemy_scene_preload()
	await _check_ascent()
	_check_death_and_restart()
	await _check_restart_fade()
	_check_player_input()
	# Um erro de script interrompe uma conferência sem contar falha: por isso o
	# total de conferências feitas também tem que bater.
	var complete: bool = _passed + _failures == EXPECTED_CHECKS
	var passed: bool = _failures == 0 and complete
	print("combat_sim_check: %s (%d de %d conferências feitas, %d falhas)" % [
			"PASSOU" if passed else "FALHOU", _passed + _failures, EXPECTED_CHECKS, _failures])
	quit(0 if passed else 1)


func _expect(condition: bool, label: String, detail: String = "") -> void:
	if condition:
		_passed += 1
		print("  ok    %s %s" % [label, detail])
	else:
		_failures += 1
		print("  FALHA %s %s" % [label, detail])


func _near(a: float, b: float, tolerance: float) -> bool:
	return absf(a - b) <= tolerance


# Sala nova montada à mão, com os comandos falsos. O relógio é dado à mão.
# extra entra por cima de base (por exemplo pilares ou outra câmera).
func _new_room(extra: Dictionary = {}, base: Dictionary = TEST_ROOM) -> void:
	_free_room()
	_input = FakeInput.new()
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.hero_input_source = _input
	_room.room_override = GameData.merged(base, extra)
	root.add_child(_room)
	_room.set_process(false)
	_room.world.set_process(false)


# A sala de verdade dos dados, com os comandos falsos.
func _new_real_room(room_id: String) -> void:
	_free_room()
	_input = FakeInput.new()
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.hero_input_source = _input
	_room.room_id = room_id
	root.add_child(_room)
	_room.set_process(false)
	_room.world.set_process(false)


func _free_room() -> void:
	if _room != null and is_instance_valid(_room):
		_room.free()
	_room = null


func _advance(seconds: float, with_room: bool = false) -> void:
	var steps: int = int(round(seconds / STEP))
	for i: int in steps:
		_room.world.step(STEP)
		if with_room:
			_room._process(STEP)


func _spawn(id: String, at: Vector2, health: float = -1.0, spawn_delay: float = 0.0,
		overrides: Dictionary = {}) -> Enemy:
	var all: Dictionary = _enemies_cfg["enemies"]
	var cfg: Dictionary = GameData.merged(all[id], overrides)
	if health > 0.0:
		cfg["max_health"] = health
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(StringName(id), cfg, spawn_delay)
	_room.world.add_enemy(enemy, at)
	return enemy


func _make_dummy_hero() -> Hero:
	var hero: Hero = _room.hero
	hero.max_health = DUMMY_HEALTH
	hero.health = DUMMY_HEALTH
	return hero


func _check_projection() -> void:
	print("Projeção e transformações do kit (production/TIME.md)")
	var width: float = Iso.to_screen(Vector2(44.0, 0.0)).x - Iso.to_screen(Vector2(0.0, 30.0)).x
	var depth: float = Iso.to_screen(Vector2(44.0, 30.0)).y
	_expect(_near(width, 3349.0, 1.0) and _near(depth, 1674.0, 1.0), "piso do Salão mede 3349 x 1674 px",
			"(%.0f x %.0f)" % [width, depth])
	var back: Vector2 = Iso.to_ground(Iso.to_screen(Vector2(3.5, 7.25)))
	_expect(back.distance_to(Vector2(3.5, 7.25)) < 0.001, "ida e volta chão-mundo")
	_expect(_near(Iso.input_to_ground(Vector2.RIGHT).length(), 1.0, 0.001), "comando mantém a velocidade")
	var on_floor: Vector2 = Iso.floor_transform(Vector2(2.0, 1.0)) * Vector2(64.0, 128.0)
	_expect(on_floor.distance_to(Iso.to_screen(Vector2(3.0, 3.0))) < 0.01,
			"textura de piso: 64 px = 1 U no chão", str(on_floor))
	var on_wall: Vector2 = Iso.wall_transform(Vector2(2.0, 0.0), true) * Vector2(64.0, -100.0)
	_expect(on_wall.distance_to(Iso.to_screen(Vector2(3.0, 0.0)) + Vector2(0.0, -100.0)) < 0.01,
			"textura de parede: anda no chão e sobe sem achatar", str(on_wall))


func _check_combo() -> void:
	print("Combo de 3 golpes")
	_new_room()
	var dummy: Enemy = _spawn("corda_curta", _room.hero.ground_pos + Vector2(1.2, 0.0), DUMMY_HEALTH, 9999.0)
	_input.next.aim = Vector2.RIGHT
	_input.next.attack_held = true
	var start: float = _room.world.sim_time
	var ended: int = 0
	var was_attacking: bool = false
	var guard: int = 0
	while ended < 3 and guard < 2000:
		guard += 1
		_room.world.step(STEP)
		var attacking: bool = _room.hero.state == Hero.State.ATTACK
		if was_attacking and not attacking:
			ended += 1
		was_attacking = attacking
	var elapsed: float = _room.world.sim_time - start
	var dealt: float = DUMMY_HEALTH - dummy.health
	_expect(_near(dealt, 75.0, 0.01), "dano do combo = 75", "(%.0f)" % dealt)
	_expect(_near(elapsed, 1.15, 0.05), "tempo do combo = 1,15 s", "(%.3f s)" % elapsed)
	_input.next.attack_held = false
	_advance(1.0)
	_expect(_room.hero.state == Hero.State.FREE, "sem comando o herói volta a ficar livre")


func _check_special() -> void:
	print("Especial Badalada")
	_new_room()
	var near: Enemy = _spawn("corda_curta", _room.hero.ground_pos + Vector2(0.0, 2.0), DUMMY_HEALTH, 9999.0)
	var far: Enemy = _spawn("corda_curta", _room.hero.ground_pos + Vector2(3.6, 0.0), DUMMY_HEALTH, 9999.0)
	_input.next.special_pressed = true
	_advance(0.7)
	_expect(_near(DUMMY_HEALTH - near.health, 40.0, 0.01), "acerta a 2,0 U com 40 de dano")
	_expect(_near(DUMMY_HEALTH - far.health, 0.0, 0.01), "não acerta a 3,6 U")
	_expect(near.ground_pos.distance_to(_room.hero.ground_pos) > 4.0, "empurra 2,5 U",
			"(ficou a %.2f U)" % near.ground_pos.distance_to(_room.hero.ground_pos))
	_expect(_near(_room.hero.special_cooldown_left(), 4.0 - 0.7, 0.1), "recarga de 4 s contada do uso",
			"(faltam %.2f s)" % _room.hero.special_cooldown_left())
	near.ground_pos = _room.hero.ground_pos + Vector2(0.0, 1.5)
	var before: float = near.health
	_input.next.special_pressed = true
	_advance(0.7)
	_expect(_near(near.health, before, 0.01), "não sai de novo durante a recarga")


func _check_dodge() -> void:
	print("Esquiva")
	_new_room()
	var hero: Hero = _room.hero
	var origin: Vector2 = hero.ground_pos
	_input.next.move = Vector2.RIGHT
	_input.next.dodge_pressed = true
	_advance(0.1)
	var blow: Strike = Strike.new()
	blow.shape = Strike.Shape.CIRCLE
	blow.origin = hero.ground_pos
	blow.reach = 1.0
	blow.damage = 5.0
	_expect(not hero.take_hit(blow), "invencível aos 0,10 s")
	_advance(0.1)
	_expect(hero.take_hit(blow), "vulnerável aos 0,20 s (depois de 0,18 s)")
	_input.next.move = Vector2.ZERO
	_advance(0.15)
	_expect(_near(hero.ground_pos.distance_to(origin), 3.2, 0.1), "percorre 3,2 U",
			"(%.2f U)" % hero.ground_pos.distance_to(origin))
	_expect(hero.dodge_charges() == 0, "sem carga logo depois")
	_advance(0.6)
	_expect(hero.dodge_charges() == 1, "carga de volta 0,55 s depois do fim")
	# Esquiva corta o golpe.
	_input.next.aim = Vector2.RIGHT
	_input.next.attack_pressed = true
	_advance(0.05)
	_expect(hero.state == Hero.State.ATTACK, "ataque começou")
	_input.next.dodge_pressed = true
	_advance(STEP * 2.0)
	_expect(hero.state == Hero.State.DODGE, "esquiva corta o ataque no meio")
	# Não atravessa a borda do piso.
	hero.ground_pos = Vector2(19.0, 6.0)
	_advance(1.0)
	_input.next.move = Vector2.RIGHT
	_input.next.dodge_pressed = true
	_advance(0.4)
	_expect(hero.ground_pos.x <= 20.0, "não atravessa a borda do piso", "(x = %.2f)" % hero.ground_pos.x)


func _check_melee_enemy() -> void:
	print("Corda-Curta: anúncio, golpe e brecha")
	_new_room()
	var hero: Hero = _room.hero
	var enemy: Enemy = _spawn("corda_curta", hero.ground_pos + Vector2(1.4, 0.0), -1.0, 1.0)
	_advance(0.9)
	_expect(enemy.state == Enemy.State.SPAWNING, "espera 1,0 s depois de surgir")
	_advance(0.2)
	_expect(enemy.state == Enemy.State.TELEGRAPH, "anuncia a 1,5 U")
	_expect(_near(hero.health, 100.0, 0.01), "não fere durante o anúncio")
	_advance(0.6)
	_expect(_near(hero.health, 93.0, 0.01), "patada causa 7 depois de 0,6 s", "(vida %.0f)" % hero.health)
	_advance(0.5)
	_expect(enemy.state == Enemy.State.RECOVERING, "brecha depois do golpe")
	_advance(0.6)
	_expect(enemy.state != Enemy.State.RECOVERING, "brecha acaba em 0,9 s")
	# Esquivar o golpe anunciado.
	_new_room()
	hero = _room.hero
	enemy = _spawn("corda_curta", hero.ground_pos + Vector2(1.4, 0.0), -1.0, 0.0)
	_advance(0.5)
	_input.next.move = Vector2.LEFT
	_input.next.dodge_pressed = true
	_advance(0.4)
	_expect(_near(hero.health, 100.0, 0.01), "esquivar no fim do anúncio evita o dano")


# A arte dos inimigos (actor_sprites.json): cada tipo tem as tiras que o código
# usa, e o anúncio mostra a tira "aviso" no tempo do jogo, segurando o último
# quadro no fim.
func _check_enemy_art() -> void:
	print("Inimigos desenhados")
	for id: String in ["corda_curta", "atirador_ponteiros"]:
		_new_room()
		var enemy: Enemy = _spawn(id, _room.hero.ground_pos + Vector2(6.0, 0.0), -1.0, 0.0)
		_expect(enemy.has_art(), "%s é desenhado com a arte" % id)
		var sprite: ActorSprite = enemy.get_node_or_null("Sprite") as ActorSprite
		var missing: Array[String] = []
		for animation: String in ["idle", "andar", "aviso", "ataque", "brecha", "dano", "morte"]:
			if sprite == null or not sprite.has(animation):
				missing.append(animation)
		_expect(missing.is_empty(), "%s tem todas as animações que o código usa" % id, str(missing))
	_new_room()
	var hero: Hero = _room.hero
	var melee: Enemy = _spawn("corda_curta", hero.ground_pos + Vector2(1.4, 0.0), DUMMY_HEALTH, 0.0)
	_advance(0.58)
	var art: ActorSprite = melee.get_node_or_null("Sprite") as ActorSprite
	var on_last: bool = art != null and art.texture != null \
			and art.texture.resource_path.contains("_aviso_") \
			and art.region_rect.end.x >= art.texture.get_width() - 1.0
	_expect(melee.state == Enemy.State.TELEGRAPH and on_last,
			"no fim do anúncio a arte mostra o último quadro do aviso",
			"(estado %s, região %s)" % [Enemy.State.keys()[melee.state], art.region_rect if art != null else Rect2()])


func _check_cancel() -> void:
	print("Cancelar anúncio")
	_new_room()
	var hero: Hero = _room.hero
	var enemy: Enemy = _spawn("corda_curta", hero.ground_pos + Vector2(1.4, 0.0), DUMMY_HEALTH, 0.0)
	_advance(0.2)
	var light: Strike = Strike.new()
	light.shape = Strike.Shape.CIRCLE
	light.origin = hero.ground_pos
	light.reach = 3.0
	light.damage = 1.0
	enemy.take_hit(light)
	_expect(enemy.state == Enemy.State.TELEGRAPH, "golpe comum não cancela o anúncio")
	var heavy: Strike = light.duplicate_strike()
	heavy.cancels_telegraph = true
	enemy.take_hit(heavy)
	_expect(enemy.state == Enemy.State.STUNNED, "golpe 3 e Badalada cancelam o anúncio")
	_expect(_room.world.tokens.in_use(&"melee") == 0, "a ficha de ataque é devolvida")


func _check_tokens() -> void:
	print("Fichas de ataque (2 de perto + 1 de longe, sem descanso)")
	_new_room()
	var hero: Hero = _make_dummy_hero()
	for i: int in 4:
		_spawn("corda_curta", hero.ground_pos + Vector2.from_angle(float(i) * 1.5) * 1.4, -1.0, 0.0)
	for i: int in 3:
		_spawn("atirador_ponteiros", hero.ground_pos + Vector2.from_angle(float(i) * 2.0) * 5.0, -1.0, 0.0)
	var most_melee: int = 0
	var most_ranged: int = 0
	var shots: int = 0
	var seen: Dictionary = {}
	for i: int in int(12.0 / STEP):
		_room.world.step(STEP)
		var melee: int = 0
		var ranged: int = 0
		for enemy: Enemy in _room.world.enemies:
			if enemy.state != Enemy.State.TELEGRAPH:
				continue
			if enemy is MeleeEnemy:
				melee += 1
			else:
				ranged += 1
		most_melee = maxi(most_melee, melee)
		most_ranged = maxi(most_ranged, ranged)
		for projectile: Projectile in _room.world.projectiles:
			if not seen.has(projectile.get_instance_id()):
				seen[projectile.get_instance_id()] = true
				shots += 1
	_expect(most_melee == 2, "no máximo 2 de perto anunciam juntos", "(máximo visto: %d)" % most_melee)
	_expect(most_ranged == 1, "no máximo 1 de longe anuncia", "(máximo visto: %d)" % most_ranged)
	_expect(shots >= 3, "os atiradores disparam", "(%d tiros em 12 s)" % shots)
	_expect(hero.health < DUMMY_HEALTH, "os golpes ferem o herói parado")


func _check_token_rest() -> void:
	print("Fichas do andar 1 (1 de perto, descanso de 0,6 s)")
	_new_room({"attack_tokens": {"melee": 1, "ranged": 1}, "token_rest": 0.6})
	var hero: Hero = _make_dummy_hero()
	for i: int in 3:
		_spawn("corda_curta", hero.ground_pos + Vector2.from_angle(float(i) * 2.1) * 1.4, -1.0, 0.0)
	var most: int = 0
	var last_strike: float = -100.0
	var shortest_gap: float = INF
	var was: Dictionary = {}
	var strikes: int = 0
	for i: int in int(10.0 / STEP):
		_room.world.step(STEP)
		var announcing: int = 0
		for enemy: Enemy in _room.world.enemies:
			var id: int = enemy.get_instance_id()
			var before: int = int(was.get(id, Enemy.State.SPAWNING))
			if enemy.state == Enemy.State.TELEGRAPH:
				announcing += 1
				if before != Enemy.State.TELEGRAPH and last_strike > -50.0:
					shortest_gap = minf(shortest_gap, _room.world.sim_time - last_strike)
			elif enemy.state == Enemy.State.STRIKING and before == Enemy.State.TELEGRAPH:
				last_strike = _room.world.sim_time
				strikes += 1
			was[id] = enemy.state
		most = maxi(most, announcing)
	_expect(most == 1 and strikes >= 4, "com 1 ficha só um de perto anuncia por vez",
			"(máximo visto: %d, golpes: %d)" % [most, strikes])
	_expect(shortest_gap >= 0.6 - STEP * 2.0, "a ficha descansa 0,6 s depois do golpe",
			"(menor intervalo: %.3f s)" % shortest_gap)


func _check_camera() -> void:
	print("Câmera (production/TIME.md, Chão, mundo e câmera)")
	_new_room({}, BIG_ROOM)
	var hero: Hero = _room.hero
	var camera: RoomCamera = _room.world.camera
	var body_up: Vector2 = Vector2(0.0, 72.0)
	_advance(1.5)
	_expect(camera.center.distance_to(hero.position - body_up) < 1.0, "no meio da sala a câmera centra no corpo do herói",
			"(a %.1f px)" % camera.center.distance_to(hero.position - body_up))
	# Atraso: depois de 0,12 s a câmera andou 63% do caminho (1 - 1/e).
	var from: Vector2 = camera.center
	hero.ground_pos += Vector2(2.0, 0.0)
	var target: Vector2 = hero.position - body_up
	_advance(0.12)
	var covered: float = from.distance_to(camera.center) / from.distance_to(target)
	_expect(_near(covered, 0.63, 0.04), "atraso suave de 0,12 s", "(andou %.0f%% em 0,12 s)" % (covered * 100.0))
	# Limite do fundo: no meio da parede do fundo o centro fica a 3 U da borda.
	hero.ground_pos = Vector2(22.0, 2.0)
	_advance(2.0)
	var under: Vector2 = Iso.to_ground(camera.center)
	_expect(_near(under.y, 3.0, 0.05), "no fundo o centro da câmera fica a 3 U da borda do piso", "(a %.2f U)" % under.y)
	# Limite da frente, em px da tela (sala fechada): na coluna do centro, a borda
	# de baixo fica no máximo 20 px abaixo do fim da faixa da parede da frente.
	var band_end: float = _room.world.front_walls.band_end_px()
	hero.ground_pos = Vector2(22.0, 20.0)
	_advance(2.0)
	var below: float = camera.visible_rect().end.y - (_front_edge_y(camera.center.x, Vector2(44.0, 30.0)) + band_end)
	var apart_front: Vector2 = (hero.position - body_up) - camera.center
	_expect(below <= 20.5 and apart_front.y <= 216.5,
			"na frente a tela não desce mais de 20 px abaixo da faixa da parede (herói a 10 U dela)",
			"(%.1f px abaixo; herói %.0f px abaixo do centro)" % [below, apart_front.y])
	# Herói junto da parede da frente: a caixa cresce para baixo até 378 px.
	hero.ground_pos = Vector2(22.0, 29.5)
	_advance(2.0)
	apart_front = (hero.position - body_up) - camera.center
	_expect(apart_front.y > 216.5 and apart_front.y <= 378.5,
			"junto da parede da frente o herói desce na tela até 378 px do centro (85%)",
			"(%.0f px abaixo do centro)" % apart_front.y)
	# Lado: a borda esquerda da tela não passa da quina da esquerda; a caixa cresce
	# para o lado até 672 px.
	hero.ground_pos = Vector2(6.0, 24.0)
	_advance(2.0)
	var corner_x: float = Iso.to_screen(Vector2(0.0, 30.0)).x
	var apart_side: float = camera.center.x - (hero.position.x - body_up.x)
	_expect(camera.visible_rect().position.x >= corner_x - 0.5 and apart_side > 384.5 and apart_side <= 672.5,
			"no lado a tela não passa da quina e o herói vai até 672 px do centro",
			"(borda %.0f, quina %.0f; herói a %.0f px)" % [camera.visible_rect().position.x, corner_x, apart_side])
	# Herói primeiro: no canto a regra do herói vence a dos 7 U.
	hero.ground_pos = Vector2(1.0, 1.0)
	_advance(2.0)
	var apart: Vector2 = (camera.center - (hero.position - body_up)).abs()
	under = Iso.to_ground(camera.center)
	_expect(apart.x <= 384.5 and apart.y <= 216.5 and under.x < 7.0,
			"no canto o herói fica a no máximo 384 x 216 px do centro",
			"(a %.0f x %.0f px; centro a %.1f U da borda)" % [apart.x, apart.y, under.x])
	# Nem na esquiva o herói sai da caixa central.
	hero.ground_pos = Vector2(22.0, 15.0)
	_advance(2.0)
	_input.next.move = Iso.input_to_ground(Vector2.RIGHT)
	_input.next.dodge_pressed = true
	var worst: Vector2 = Vector2.ZERO
	for i: int in int(0.6 / STEP):
		_room.world.step(STEP)
		worst = worst.max((camera.center - (hero.position - body_up)).abs())
	_input.next.move = Vector2.ZERO
	_expect(worst.x <= 384.5 and worst.y <= 216.5 and worst.x > 10.0, "na esquiva o herói não sai da caixa central",
			"(chegou a %.0f x %.0f px do centro)" % [worst.x, worst.y])
	# Avanço da mira: 20% da distância ao cursor, até 3 U.
	_advance(2.0)
	_input.cursor = Vector2(20.0, 0.0)
	_advance(3.0)
	var look: Vector2 = camera.center - (hero.position - body_up)
	_expect(look.distance_to(Iso.to_screen(Vector2(3.0, 0.0))) < 2.0, "a mira puxa a câmera até 3 U",
			"(%.1f U no chão)" % Iso.to_ground(look).length())
	_input.cursor = Vector2.INF
	# Zoom por sala: o retângulo visível divide pelo zoom.
	var beside: Vector2 = Vector2(22.0 + 11.0, 15.0 - 11.0)
	_new_room({}, BIG_ROOM)
	_advance(0.5)
	var seen_at_one: bool = _room.world.is_on_screen(beside)
	_new_room({"camera": {"zoom": 0.85}}, BIG_ROOM)
	_advance(0.5)
	var view: Vector2 = _room.world.camera.visible_rect().size
	_expect(view.distance_to(Vector2(1920.0, 1080.0) / 0.85) < 1.0, "zoom 0,85 mostra 2259 x 1271 px do mundo", str(view))
	_expect(not seen_at_one and _room.world.is_on_screen(beside),
			"um ponto a 995 px do herói está fora da tela no zoom 1,0 e dentro no 0,85")


# Parede da frente com a arte do Diretor de Arte: face de arcos com o topo na
# linha do corte, tampo de blocos de 1,5 U e a tinta abaixo da face.
func _check_front_wall_art() -> void:
	print("Parede da frente: tampo de blocos e face de arcos")
	_new_room({}, BIG_ROOM)
	var walls: FrontWalls = _room.world.front_walls
	var face: Polygon2D = walls.get_node_or_null("FaceLeft") as Polygon2D
	var cap: Polygon2D = walls.get_node_or_null("CapLeft") as Polygon2D
	var art_ok: bool = face != null and cap != null and face.texture != null and cap.texture != null \
			and face.texture.resource_path.contains("parede_frente_arcos") \
			and cap.texture.resource_path.contains("tampo_blocos")
	_expect(art_ok, "a face usa a peça de arcos e o tampo usa a peça de blocos do kit")
	if not art_ok:
		return
	var drop: float = cap.polygon[2].y - cap.polygon[1].y
	_expect(_near(drop, 1.5 * 2.0 * Iso.AXIS_PX.y, 0.5),
			"o tampo tem 1,5 U de espessura (96 px da arte a 64 px por U)", "(%.1f px na vertical)" % drop)
	# O topo da face fica na linha do corte (a beira de dentro do tampo, na quina)
	# e o tampo cobre o começo dela; abaixo da face só tinta.
	var corner_top: float = face.polygon[1].y
	var inner_corner: float = cap.polygon[1].y
	_expect(_near(corner_top, inner_corner, 0.5), "o topo da face fica na linha do corte, sob o tampo",
			"(face %.1f, corte %.1f)" % [corner_top, inner_corner])
	var ink: Polygon2D = walls.get_node_or_null("InkLeft") as Polygon2D
	var face_foot: float = face.polygon[2].y
	_expect(ink != null and ink.texture == null and ink.polygon[1].y <= face_foot + 0.5 and ink.polygon[1].y >= face_foot - 2.0,
			"a tinta começa no pé da face", "(pé %.1f, tinta %.1f)" % [face_foot, ink.polygon[1].y if ink != null else -1.0])


# Pilar na frente de alguém: continua opaco e abre um buraco macio em volta da
# figura (nada de pilar de vidro); sem ninguém atrás, o buraco fecha.
func _check_pillar_holes() -> void:
	print("Pilar opaco com buraco macio em volta de quem está atrás")
	_new_room({"pillars": [[13, 6]]})
	var hero: Hero = _room.hero
	var pillar: Pillar = _room.world.pillars[0]
	hero.ground_pos = Vector2(11.5, 4.5)
	_advance(0.5)
	_expect(_room.world.pillar_hole_count() == 1, "o herói atrás do pilar abre um buraco macio",
			"(%d buracos)" % _room.world.pillar_hole_count())
	_expect(is_equal_approx(pillar.modulate.a, 1.0), "o pilar continua opaco (nada de vidro)",
			"(alfa %.2f)" % pillar.modulate.a)
	hero.ground_pos = Vector2(20.0, 12.0)
	_advance(0.5)
	_expect(_room.world.pillar_hole_count() == 0, "sem ninguém atrás o buraco fecha",
			"(%d buracos)" % _room.world.pillar_hole_count())


# Receita dos lustres (Diretor de Arte, 30/11/2026): no máximo 2 por sala, o ponto
# do chão sob o gancho a até 3 U de uma parede do fundo e a 6 U ou mais do
# elevador; cobertura de 0,15 sobre o herói.
func _check_chandelier_recipe() -> void:
	print("Lustres: perto das paredes do fundo, longe do elevador")
	var floors: Array = GameData.tower().get("floors", [])
	for id: Variant in floors:
		var cfg: Dictionary = GameData.room(str(id))
		var spots: Array = (cfg.get("scenery", {}) as Dictionary).get("chandeliers", [])
		var elevator: Array = cfg.get("elevator", [0, 0, 0, 0])
		var pad: Rect2 = Rect2(float(elevator[0]), float(elevator[1]), float(elevator[2]), float(elevator[3]))
		var worst_wall: float = 0.0
		var nearest_lift: float = INF
		for value: Variant in spots:
			var spot: Vector2 = GameData.pair(value)
			worst_wall = maxf(worst_wall, minf(spot.x, spot.y))
			var close: Vector2 = Vector2(clampf(spot.x, pad.position.x, pad.end.x), clampf(spot.y, pad.position.y, pad.end.y))
			nearest_lift = minf(nearest_lift, spot.distance_to(close))
		_expect(spots.size() <= 2 and worst_wall <= 3.0 and nearest_lift >= 6.0,
				"%s: %d lustres, o mais longe da parede a %.1f U, o mais perto do elevador a %.1f U" % [
				str(id), spots.size(), worst_wall, nearest_lift])
	var cover: float = GameData.num((GameData.scenery_kit("torre01").get("interior", {}) as Dictionary).get("chandeliers", {}), "cover_alpha", 1.0)
	_expect(_near(cover, 0.15, 0.001), "o lustre fica a 0,15 de opacidade quando cobre o herói", "(%.2f)" % cover)


# Lateral das peças de parede por material ([2] Artista Técnico, 30/11/2026): todo
# "side" usado no kit existe em wall.relief_sides, e as faixas do Blender carregam.
func _check_relief_sides() -> void:
	print("Lateral das peças de parede: materiais do kit")
	var wall: Dictionary = GameData.scenery_kit("torre01").get("wall", {})
	var sides: Dictionary = wall.get("relief_sides", {})
	var unknown: Array[String] = []
	_collect_unknown_sides(GameData.scenery_kit("torre01"), sides, unknown)
	_expect(not sides.is_empty() and unknown.is_empty(), "todo \"side\" usado no kit existe em relief_sides",
			"(desconhecidos: %s)" % str(unknown))
	var missing: Array[String] = []
	for key: String in sides:
		if key.begins_with("_") or not (sides[key] as Dictionary).has("band"):
			continue
		if RoomKit.texture("torre01", str((sides[key] as Dictionary)["band"])) == null:
			missing.append(key)
	_expect(missing.is_empty(), "a faixa de cada material da lateral existe como textura",
			"(sem textura: %s)" % str(missing))


func _collect_unknown_sides(node: Variant, sides: Dictionary, unknown: Array[String]) -> void:
	if node is Dictionary:
		var dict: Dictionary = node
		for key: Variant in dict:
			if str(key) == "side" and not sides.has(str(dict[key])) and not str(dict[key]) in unknown:
				unknown.append(str(dict[key]))
			elif str(key) != "relief_sides":
				_collect_unknown_sides(dict[key], sides, unknown)
	elif node is Array:
		for item: Variant in node:
			_collect_unknown_sides(item, sides, unknown)


# Tremor por trauma (Whumpkit Lite) e teto da pausa no impacto.
func _check_shake_and_hitstop() -> void:
	print("Tremor de tela e pausa no impacto")
	var light: Array[Vector2] = _shake_trace(3.0)
	var light_again: Array[Vector2] = _shake_trace(3.0)
	var heavy: Array[Vector2] = _shake_trace(12.0)
	var light_peak: float = 0.0
	var heavy_peak: float = 0.0
	var same: bool = light.size() == light_again.size()
	for i: int in light.size():
		light_peak = maxf(light_peak, light[i].length())
		heavy_peak = maxf(heavy_peak, heavy[i].length())
		if same and light[i].distance_to(light_again[i]) > 0.001:
			same = false
	_expect(same and light_peak > 0.1, "o mesmo impacto treme igual toda vez (ruído com semente)",
			"(pico %.2f px)" % light_peak)
	_expect(heavy_peak > light_peak * 2.5 and heavy_peak <= 20.5 * 1.5,
			"golpe forte treme bem mais que o fraco (trauma ao quadrado)",
			"(fraco %.1f px, forte %.1f px)" % [light_peak, heavy_peak])
	_new_room()
	var world: CombatWorld = _room.world
	world.request_hitstop(1.0)
	world.request_hitstop(0.9)
	var started: float = world.sim_time
	_advance(0.38)
	var frozen: bool = is_equal_approx(world.sim_time, started)
	_advance(0.06)
	_expect(frozen and world.sim_time > started, "a pausa no impacto nunca passa de 0,4 s, nem empilhando",
			"(congelou até 0,38 s: %s; andou depois de 0,44 s: %s)" % [frozen, world.sim_time > started])


# Deslocamento do tremor quadro a quadro, numa sala nova, depois de um impacto.
func _shake_trace(pixels: float) -> Array[Vector2]:
	_new_room({}, BIG_ROOM)
	_advance(0.5)
	var camera: RoomCamera = _room.world.camera
	_room.world.shake(pixels)
	var trace: Array[Vector2] = []
	for i: int in int(0.4 / STEP):
		_room.world.step(STEP)
		trace.append(camera.position - camera.center)
	return trace


# Linha do chão da borda da frente na coluna x (a mais alta das duas bordas).
func _front_edge_y(x: float, floor_size: Vector2) -> float:
	var half: float = Iso.AXIS_PX.y / Iso.AXIS_PX.x
	return minf(x * half + 2.0 * floor_size.y * Iso.AXIS_PX.y, 2.0 * floor_size.x * Iso.AXIS_PX.y - x * half)


func _check_salao_data() -> void:
	print("Dados do Salão e dos andares (design, seção 6)")
	var salao: Dictionary = GameData.room(SALAO_ID)
	_expect(GameData.vec2(salao, "size_u") == Vector2(44.0, 30.0), "Salão de 44 x 30 U")
	var waves: Array = salao.get("waves", [])
	var counts: Array[String] = []
	var life: float = 0.0
	for wave: Variant in waves:
		var melee: int = _wave_count(wave, "corda_curta")
		var ranged: int = _wave_count(wave, "atirador_ponteiros")
		counts.append("%d+%d" % [melee, ranged])
		life += float(melee) * _enemy_health("corda_curta") + float(ranged) * _enemy_health("atirador_ponteiros")
	_expect(counts == (["3+0", "4+2", "5+2"] as Array[String]) and bool((waves[0] as Dictionary).get("sentinel", false)),
			"sala 1: 3 sentinelas; 4 + 2; 5 + 2", str(counts))
	_expect(_near(life, 1100.0, 0.1), "sala 1 soma 1100 de vida", "(%.0f)" % life)
	var tokens: Dictionary = salao.get("attack_tokens", {})
	_expect(int(tokens.get("melee", 0)) == 1 and int(tokens.get("ranged", 0)) == 1
			and _near(GameData.num(salao, "token_rest"), 1.0, 0.001), "andar 1: fichas 1 + 1, descanso de 1,0 s")
	var entry: Vector2 = GameData.vec2(salao, "hero_start")
	var sentinel_ok: bool = true
	var first_groups: Array = (waves[0] as Dictionary).get("groups", [])
	for group: Variant in first_groups:
		var positions: Array = (group as Dictionary).get("positions", [])
		for point: Variant in positions:
			if not _near(GameData.pair(point).distance_to(entry), 16.0, 1.0):
				sentinel_ok = false
	_expect(sentinel_ok, "sentinelas a 16 U da entrada (mais ou menos 1 U)")
	# As regras de espaço valem para todos os andares da torre.
	var points_ok: bool = true
	var clear_ok: bool = true
	var pillars_ok: bool = true
	var gaps_ok: bool = true
	var keep_out_ok: bool = true
	var core_ok: bool = true
	var floors: Array = GameData.tower().get("floors", [])
	for floor_id: Variant in floors:
		var cfg: Dictionary = GameData.room(str(floor_id))
		var size: Vector2 = GameData.vec2(cfg, "size_u")
		var radius: float = GameData.num(cfg, "pillar_radius", 0.8)
		var pillars: Array[Vector2] = _points(cfg, "pillars")
		var spawns: Array[Vector2] = _points(cfg, "spawn_points")
		var quadrants: Array[int] = [0, 0, 0, 0]
		for point: Vector2 in spawns:
			quadrants[(1 if point.x >= size.x * 0.5 else 0) + (2 if point.y >= size.y * 0.5 else 0)] += 1
			for pillar: Vector2 in pillars:
				if point.distance_to(pillar) - radius < 2.0:
					clear_ok = false
		if spawns.size() < 12 or spawns.size() > 16 or int(quadrants.min()) < 3:
			points_ok = false
		if pillars.size() < 4 or pillars.size() > 6 or not _near(radius, 0.8, 0.001):
			pillars_ok = false
		var core: Rect2 = Rect2(size * 0.5 - Vector2(8.0, 6.0), Vector2(16.0, 12.0))
		var start: Vector2 = GameData.vec2(cfg, "hero_start")
		var lift: Rect2 = GameData.rect(cfg, "elevator")
		for i: int in pillars.size():
			var pillar: Vector2 = pillars[i]
			var to_wall: float = minf(minf(pillar.x, pillar.y), minf(size.x - pillar.x, size.y - pillar.y))
			if to_wall - radius < 4.0:
				gaps_ok = false
			for j: int in range(i + 1, pillars.size()):
				if pillar.distance_to(pillars[j]) - radius * 2.0 < 4.0:
					gaps_ok = false
			if pillar.distance_to(start) < 6.0 or _distance_to_rect(pillar, lift) < 6.0:
				keep_out_ok = false
			if _distance_to_rect(pillar, core) < radius:
				core_ok = false
	_expect(points_ok, "12 a 16 pontos de surgimento, 3 ou mais por quadrante")
	_expect(clear_ok, "pontos de surgimento a 2 U ou mais dos pilares")
	_expect(pillars_ok, "4 a 6 pilares de raio 0,8 U")
	_expect(gaps_ok, "vão de 4 U ou mais entre pilares e entre pilar e parede")
	_expect(keep_out_ok, "nenhum pilar a menos de 6 U da entrada e do elevador")
	_expect(core_ok, "miolo livre de 16 x 12 U no centro")


# Cada sala da torre, montada com o cenário do kit, cabe nos tetos do TIME.md
# ("Limites por sala", revistos em 30/11/2026 para a sala fechada): 72 peças,
# 48 partes de mecanismo, 48 decalques, 48 luzes aditivas e 6 janelas. Mede
# também o mapa de luz (o maior passo, em ms) e confere a faixa das paredes da
# frente (quem fica atrás delas ganha buraco; quem está no meio da sala, não).
func _check_scenery_budget() -> void:
	print("Orçamento de cenário de cada sala pronta (TIME.md)")
	var floors: Array = GameData.tower().get("floors", [])
	for value: Variant in floors:
		var room_id: String = str(value)
		var cfg: Dictionary = GameData.room(room_id)
		var scenery: RoomScenery = RoomScenery.new()
		root.add_child(scenery)
		scenery.setup(cfg, GameData.vec2(cfg, "size_u", Vector2(44.0, 30.0)), int(GameData.num(cfg, "seed", 1.0)))
		var used: Dictionary = scenery.budget()
		_expect(int(used.get("pecas", 999)) <= RoomScenery.MAX_SPRITES,
				"%s: até %d peças de cenário" % [room_id, RoomScenery.MAX_SPRITES], "(%d)" % int(used.get("pecas", 999)))
		_expect(int(used.get("machine_parts", 999)) <= RoomScenery.MAX_MACHINE_PARTS,
				"%s: até %d partes de mecanismo" % [room_id, RoomScenery.MAX_MACHINE_PARTS],
				"(%d)" % int(used.get("machine_parts", 999)))
		_expect(int(used.get("decals", 999)) <= RoomScenery.MAX_DECALS,
				"%s: até %d decalques" % [room_id, RoomScenery.MAX_DECALS], "(%d)" % int(used.get("decals", 999)))
		_expect(int(used.get("lights", 999)) <= RoomScenery.MAX_LIGHTS,
				"%s: até %d luzes aditivas" % [room_id, RoomScenery.MAX_LIGHTS], "(%d)" % int(used.get("lights", 999)))
		_expect(int(used.get("windows", 999)) <= RoomScenery.MAX_WINDOWS,
				"%s: até %d janelas" % [room_id, RoomScenery.MAX_WINDOWS], "(%d)" % int(used.get("windows", 999)))
		var worst_ms: float = 0.0
		var total_ms: float = 0.0
		var steps: int = 0
		while not scenery.light_ready() and steps < 400:
			var started: int = Time.get_ticks_usec()
			scenery.call(&"_process", 0.016)
			var spent: float = float(Time.get_ticks_usec() - started) / 1000.0
			worst_ms = maxf(worst_ms, spent)
			total_ms += spent
			steps += 1
		print("  %s: mapa de luz em %d quadros, %.1f ms no total, maior quadro %.1f ms; peças %d, partes %d, decalques %d, luzes %d, janelas %d" % [
				room_id, steps, total_ms, worst_ms, int(used.get("pecas", 0)), int(used.get("machine_parts", 0)),
				int(used.get("decals", 0)), int(used.get("lights", 0)), int(used.get("windows", 0))])
		scenery.free()
	var walls: FrontWalls = FrontWalls.new()
	root.add_child(walls)
	var kit_cfg: Dictionary = GameData.scenery_kit("torre01")
	walls.setup(kit_cfg.get("interior", {}), Vector2(44.0, 30.0), "torre01", null)
	var behind: Vector2 = Iso.to_screen(Vector2(22.0, 29.0))
	var middle: Vector2 = Iso.to_screen(Vector2(22.0, 15.0))
	_expect(walls.crosses(Rect2(behind + Vector2(-45.0, -150.0), Vector2(90.0, 150.0))),
			"quem está junto da parede da frente fica atrás dela (ganha buraco)")
	_expect(not walls.crosses(Rect2(middle + Vector2(-45.0, -150.0), Vector2(90.0, 150.0))),
			"quem está no meio da sala não cruza a parede da frente")
	walls.free()


func _check_pillars() -> void:
	print("Pilares (design, seção 6.3)")
	var with_pillar: Dictionary = {"pillars": [[13, 6]]}
	_new_room(with_pillar)
	var hero: Hero = _room.hero
	var limit: float = 13.0 - 0.8 - hero.body_radius
	_input.next.move = Vector2.RIGHT
	_advance(2.0)
	_expect(_near(hero.ground_pos.x, limit, 0.02), "o pilar para o movimento", "(x = %.2f)" % hero.ground_pos.x)
	_input.next.move = Vector2.ZERO
	hero.ground_pos = Vector2(10.0, 6.0)
	_advance(0.2)
	_input.next.move = Vector2.RIGHT
	_input.next.dodge_pressed = true
	_advance(0.4)
	_input.next.move = Vector2.ZERO
	_expect(hero.ground_pos.x <= limit + 0.02 and hero.ground_pos.x > 11.0, "o pilar para a esquiva",
			"(x = %.2f)" % hero.ground_pos.x)
	# Projétil para no pilar.
	_new_room(with_pillar)
	hero = _room.hero
	var projectile: Projectile = Projectile.new()
	projectile.setup(Vector2(-10.0, 0.0), 0.25, 12.0, 14.0, 80.0, null)
	_room.world.add_projectile(projectile, Vector2(17.0, 6.0))
	_advance(1.0)
	_expect(_near(hero.health, 100.0, 0.01) and _room.world.projectiles.is_empty(), "o pilar para o projétil")
	# Golpe em área atravessa o pilar.
	hero.ground_pos = Vector2(11.8, 6.0)
	var behind: Enemy = _spawn("corda_curta", Vector2(14.1, 6.0), DUMMY_HEALTH, 9999.0)
	_input.next.special_pressed = true
	_advance(0.5)
	_expect(_near(DUMMY_HEALTH - behind.health, 40.0, 0.01), "a Badalada acerta atrás do pilar")
	# O inimigo contorna o pilar.
	_new_room(with_pillar)
	hero = _make_dummy_hero()
	var walker: Enemy = _spawn("corda_curta", Vector2(16.5, 6.0), -1.0, 0.0)
	var arrived_at: float = -1.0
	for i: int in int(5.0 / STEP):
		_room.world.step(STEP)
		if arrived_at < 0.0 and walker.ground_pos.distance_to(hero.ground_pos) <= 1.6:
			arrived_at = _room.world.sim_time
	_expect(arrived_at > 0.0 and arrived_at < 3.2, "o inimigo contorna o pilar e chega ao herói",
			"(em %.2f s; em linha reta seriam 1,7 s)" % arrived_at)


func _check_perception() -> void:
	print("Sentinelas e percepção (design, seção 6.3)")
	_new_real_room(SALAO_ID)
	var hero: Hero = _make_dummy_hero()
	var world: CombatWorld = _room.world
	var all_asleep: bool = world.enemies.size() == 3
	var starts: Array[Vector2] = []
	for enemy: Enemy in world.enemies:
		starts.append(enemy.ground_pos)
		if enemy.alerted:
			all_asleep = false
	_expect(all_asleep, "a onda 1 já está na sala, de sentinela")
	_advance(3.0, true)
	var still: bool = true
	for i: int in world.enemies.size():
		if world.enemies[i].state != Enemy.State.SENTINEL or world.enemies[i].ground_pos.distance_to(starts[i]) > 0.01:
			still = false
	_expect(still, "com o herói a 16 U a sentinela não se mexe")
	# Sentinelas A (27.5, 16.5), B (30, 13.5) e C (25, 22): B a 3,9 U de A; C a mais de 6 U das duas.
	var a: Enemy = world.enemies[0]
	var b: Enemy = world.enemies[1]
	var c: Enemy = world.enemies[2]
	hero.ground_pos = b.ground_pos + (b.ground_pos - a.ground_pos).normalized() * 11.0
	_advance(0.1, true)
	_expect(b.alerted and a.alerted and hero.ground_pos.distance_to(a.ground_pos) > 12.0,
			"nota o herói a 12 U e avisa o aliado a até 6 U")
	var c_before: bool = c.alerted
	var poke: Strike = Strike.new()
	poke.shape = Strike.Shape.CIRCLE
	poke.origin = c.ground_pos
	poke.reach = 1.0
	poke.damage = 1.0
	c.take_hit(poke)
	_expect(not c_before and c.alerted, "quem está longe só é alertado ao sofrer dano")
	hero.ground_pos = Vector2(2.0, 28.0)
	_advance(1.0, true)
	_expect(a.alerted and a.state != Enemy.State.SENTINEL, "alertado, não esquece")


func _check_offscreen() -> void:
	print("Inimigo fora da tela não ataca (design, seção 6.3)")
	_new_room({}, BIG_ROOM)
	var hero: Hero = _make_dummy_hero()
	# A 1176 px para o lado: fora da tela (960 px), mas dentro do alcance aumentado.
	var shooter: Enemy = _spawn("atirador_ponteiros", hero.ground_pos + Vector2(13.0, -13.0), -1.0, 0.0,
			{"projectile_range": 40.0, "keep_max": 30.0})
	var start_distance: float = shooter.ground_pos.distance_to(hero.ground_pos)
	var announced_early: bool = false
	for i: int in int(1.5 / STEP):
		_room.world.step(STEP)
		if shooter.state == Enemy.State.TELEGRAPH:
			announced_early = true
	_expect(not announced_early and shooter.ground_pos.distance_to(hero.ground_pos) < start_distance - 2.0,
			"fora da tela não anuncia e se aproxima",
			"(andou %.1f U)" % (start_distance - shooter.ground_pos.distance_to(hero.ground_pos)))
	var announced: bool = false
	for i: int in int(4.0 / STEP):
		_room.world.step(STEP)
		if shooter.state == Enemy.State.TELEGRAPH:
			announced = true
	_expect(announced and _room.world.is_on_screen(shooter.ground_pos, 1.5), "dentro da tela, anuncia")


func _check_waves_and_victory() -> void:
	print("Ondas e vitória no Salão (design, seção 6.2)")
	_new_real_room(SALAO_ID)
	var hero: Hero = _make_dummy_hero()
	var world: CombatWorld = _room.world
	var state: Dictionary = {"cleared": false, "most": 0}
	_room.room_cleared.connect(func(_stats: Dictionary) -> void: state["cleared"] = true)
	_expect(_count("corda_curta") == 3 and _count("atirador_ponteiros") == 0 and _room.wave_index == 0,
			"onda 1: 3 Corda-Curta já na sala")
	hero.ground_pos = Vector2(22.0, 15.0)
	_advance(1.2, true)
	_kill(1)
	_advance(0.5, true)
	_expect(_room.wave_index == 0 and world.spawn_marks.is_empty(), "com 2 inimigos vivos a onda seguinte espera")
	_kill(1)
	_advance(0.1, true)
	var spots: Array[Vector2] = []
	var in_range: bool = true
	for mark: Dictionary in world.spawn_marks:
		var at: Vector2 = mark["at"]
		var distance: float = at.distance_to(hero.ground_pos)
		if distance < 8.0 - 0.6 or distance > 14.0 + 0.6:
			in_range = false
		var nearest: Vector2 = _nearest_spawn_point(at)
		if not nearest in spots:
			spots.append(nearest)
	_expect(_room.wave_index == 1 and world.spawn_marks.size() == 6 and world.enemies.size() == 1,
			"sobrando 1 inimigo a onda 2 avisa 6 surgimentos no chão",
			"(avisos: %d)" % world.spawn_marks.size())
	_expect(in_range and spots.size() >= 2, "surgem entre 8 e 14 U do herói, em 2 ou mais pontos",
			"(%d pontos)" % spots.size())
	_advance(0.6, true)
	var early: int = world.enemies.size()
	_advance(0.3, true)
	var all_alert: bool = true
	for enemy: Enemy in world.enemies:
		if not enemy.alerted:
			all_alert = false
	_expect(early == 1 and _count("corda_curta") == 5 and _count("atirador_ponteiros") == 2 and all_alert,
			"depois do aviso de 0,8 s surgem 4 Corda-Curta + 2 Atiradores, alertados")
	state["most"] = maxi(int(state["most"]), world.enemies.size())
	_kill(world.enemies.size() - 1)
	_advance(1.0, true)
	state["most"] = maxi(int(state["most"]), world.enemies.size() + world.spawn_marks.size())
	_expect(_room.wave_index == 2 and world.enemies.size() == 8, "onda 3: 5 Corda-Curta + 2 Atiradores",
			"(vivos: %d)" % world.enemies.size())
	_expect(int(state["most"]) <= 8, "no máximo 8 inimigos vivos", "(máximo visto: %d)" % int(state["most"]))
	_kill(world.enemies.size())
	_advance(0.2, true)
	_expect(bool(state["cleared"]) and _room.phase == CombatRoom.Phase.CLEARED, "vitória quando a última onda acaba")
	# A vitória não sai enquanto a última onda ainda está surgindo.
	_new_real_room(SALAO_ID)
	_make_dummy_hero()
	_advance(1.2, true)
	_kill(_room.world.enemies.size())
	_advance(0.1, true)
	_kill(_room.world.enemies.size())
	var mid_wave: bool = _room.phase == CombatRoom.Phase.FIGHT
	_advance(1.0, true)
	_kill(_room.world.enemies.size())
	_advance(0.1, true)
	_expect(mid_wave and _room.phase == CombatRoom.Phase.FIGHT and _room.wave_index == 2,
			"limpar a sala no meio de um surgimento não dá a vitória antes da hora")


func _check_ascent() -> void:
	print("Cena de subida (design, seção 6.4; production/TIME.md)")
	_free_room()
	_input = FakeInput.new()
	TowerRun.seen_ascent = false
	var run: TowerRun = TowerRun.new()
	run.hero_input_source = _input
	root.add_child(run)
	run.set_process(false)
	run.start(0)
	_clear_run_room(run)
	# Dois quadros de verdade, para o carregamento em segundo plano da sala
	# seguinte terminar antes de a subida ser medida.
	await process_frame
	await process_frame
	var first: CombatRoom = run.room
	var hero: Hero = first.hero
	var lift: ElevatorPad = first.world.elevator
	_expect(first.phase == CombatRoom.Phase.CLEARED and lift.active and first.has_next_floor,
			"sala limpa: o elevador de 8 x 8 U acende", str(lift.rect))
	_press_interact(run)
	_expect(run.stage == TowerRun.Stage.NONE, "longe do elevador, interagir não faz nada")
	# Outro quadro de verdade: dentro do mesmo quadro a ação ainda conta como
	# "acabou de ser apertada", mesmo depois de solta.
	await process_frame
	hero.ground_pos = lift.center()
	hero.health = 60.0
	_advance_run(run, 0.1)
	var waiting: bool = run.stage == TowerRun.Stage.NONE
	_press_interact(run)
	_expect(waiting and run.stage == TowerRun.Stage.LEAVING and first.phase == CombatRoom.Phase.LEAVING,
			"em cima do elevador, interagir começa a subida")
	# O herói joga no elevador, mas não sai dele.
	_input.next.move = Vector2.RIGHT
	_advance_run(run, 1.5)
	_input.next.move = Vector2.ZERO
	_expect(lift.rect.grow(0.001).has_point(hero.ground_pos) and hero.ground_pos.x > lift.center().x + 1.0,
			"o herói anda no elevador e não sai dele", str(hero.ground_pos))
	_expect(first.world.scenery_drop > 300.0 and first.world.shaft.strength() > 0.9,
			"o cenário da sala antiga desce e o poço aparece", "(%.0f px em 1,6 s)" % first.world.scenery_drop)
	# Até a chegada: mede a duração e o maior salto do herói na tela.
	var ride_time: float = 1.5 + STEP
	var jump: float = 0.0
	var last_view: Vector2 = run.room.world.camera.to_view(hero.position)
	var guard: int = 0
	while run.stage != TowerRun.Stage.NONE and guard < 2000:
		guard += 1
		_advance_run(run, STEP)
		ride_time += STEP
		var now_view: Vector2 = run.room.world.camera.to_view(hero.position)
		jump = maxf(jump, now_view.distance_to(last_view))
		last_view = now_view
	var second: CombatRoom = run.room
	_expect(run.floor_index == 1 and second != first and second.hero == hero and second.floor_number == 2,
			"chega ao andar 2 com o mesmo herói")
	_expect(_near(ride_time, 5.0, 0.15), "a subida dura 5 s", "(%.2f s)" % ride_time)
	_expect(_near(hero.health, 85.0, 0.01), "a vida sobe 25 durante a subida", "(60 -> %.1f)" % hero.health)
	_expect(jump < 1.0, "na troca de origem o herói não pula na tela", "(maior salto: %.2f px)" % jump)
	_expect(second.world.enemies.size() > 0 and second.world.enemies_held(), "na chegada os inimigos esperam")
	_advance_run(run, 1.6)
	var world: CombatWorld = second.world
	_expect(not world.enemies_held() and not world.is_riding() and is_zero_approx(world.scenery_drop)
			and world.walk_rect == Rect2(Vector2.ZERO, world.size) and world.shaft.strength() < 0.01,
			"1,5 s depois a sala nova vale inteira e os inimigos agem")
	# Pular: depois de vista uma vez, segurar a esquiva 0,5 s leva à chegada.
	run.start(0)
	_clear_run_room(run)
	await process_frame
	await process_frame
	hero = run.room.hero
	hero.ground_pos = run.room.world.elevator.center()
	hero.health = 50.0
	_press_interact(run)
	Input.action_press(&"dodge")
	_advance_run(run, 0.7)
	Input.action_release(&"dodge")
	_expect(run.stage == TowerRun.Stage.NONE and run.floor_index == 1 and _near(hero.health, 75.0, 0.01),
			"segurar a esquiva 0,5 s pula a cena, com a cura inteira", "(vida %.0f)" % hero.health)
	run.free()


# Cenas dos inimigos de todas as ondas carregadas na montagem da sala (picos de
# quadro, 30/11/2026): surgir na 2ª onda não carrega cena nenhuma na hora.
func _check_enemy_scene_preload() -> void:
	print("Cenas dos inimigos carregadas na montagem da sala")
	var all_loaded: bool = true
	var no_load_on_spawn: bool = true
	var detail: String = ""
	var floors: Array = GameData.tower().get("floors", [])
	for floor_id: Variant in floors:
		_new_real_room(str(floor_id))
		var wanted: Array[StringName] = []
		var waves: Array = GameData.room(str(floor_id)).get("waves", [])
		for wave: Variant in waves:
			var groups: Array = (wave as Dictionary).get("groups", [])
			for group: Variant in groups:
				var id: StringName = StringName(str((group as Dictionary).get("enemy", "")))
				if not id in wanted:
					wanted.append(id)
		for id: StringName in wanted:
			if not _room.has_enemy_scene(id):
				all_loaded = false
				detail += " %s sem cena em %s;" % [id, str(floor_id)]
		if _room.enemy_scene_count() != wanted.size() or wanted.is_empty():
			all_loaded = false
			detail += " %s: %d cenas para %d inimigos;" % [str(floor_id), _room.enemy_scene_count(), wanted.size()]
		var before: int = _room.enemy_scene_count()
		for id: StringName in wanted:
			_room._spawn_enemy(id, _room.world.size * 0.5, true)
		if _room.enemy_scene_count() != before:
			no_load_on_spawn = false
	_free_room()
	_expect(all_loaded, "toda sala tem carregada a cena de cada inimigo das ondas", detail)
	_expect(no_load_on_spawn, "surgir um inimigo de qualquer onda não carrega cena nova")


# O recomeço escurece a tela, monta a sala nova num quadro e tira a velha em outro,
# atrás da cortina (picos de quadro, 30/11/2026).
func _check_restart_fade() -> void:
	print("Recomeço atrás da cortina")
	_free_room()
	_input = FakeInput.new()
	var run: TowerRun = TowerRun.new()
	run.hero_input_source = _input
	root.add_child(run)
	run.start(0)
	await process_frame
	var old_room: CombatRoom = run.room
	old_room.restart_requested.emit()
	await process_frame
	_expect(run.is_restarting() and run.room == old_room,
			"o recomeço começa pela cortina: a sala ainda é a mesma")
	var mounted_at: int = -1
	var started_at: int = -1
	var freed_at: int = -1
	var idle_when_mounted: bool = false
	var frame: int = 0
	while run.is_restarting() and frame < 6000:
		frame += 1
		await process_frame
		if mounted_at < 0 and run.room != old_room:
			mounted_at = frame
			idle_when_mounted = run.room.process_mode == Node.PROCESS_MODE_DISABLED
		if started_at < 0 and mounted_at > 0 and run.room.process_mode != Node.PROCESS_MODE_DISABLED:
			started_at = frame
		if freed_at < 0 and not is_instance_valid(old_room):
			freed_at = frame
	_expect(idle_when_mounted and mounted_at > 0 and started_at > mounted_at and freed_at > started_at,
			"a sala nova é montada parada, ligada no quadro seguinte, e a velha sai depois",
			"(montou no quadro %d, ligou no %d, a velha saiu no %d)" % [mounted_at, started_at, freed_at])
	_expect(not run.is_restarting() and is_zero_approx(run.fade_alpha()) and run.floor_index == 0
			and run.room != null and run.room.hero.is_alive(),
			"no fim a cortina está aberta e a tentativa recomeçou no andar 1",
			"(cortina %.2f)" % run.fade_alpha())
	run.free()


func _check_death_and_restart() -> void:
	print("Morte e recomeço")
	_new_room()
	var state: Dictionary = {"defeated": false, "restart": false}
	_room.hero_defeated.connect(func(_stats: Dictionary) -> void: state["defeated"] = true)
	_room.restart_requested.connect(func() -> void: state["restart"] = true)
	var blow: Strike = Strike.new()
	blow.shape = Strike.Shape.CIRCLE
	blow.origin = _room.hero.ground_pos
	blow.reach = 1.0
	blow.damage = 40.0
	_room.hero.take_hit(blow)
	_expect(not _room.hero.take_hit(blow), "invencível 0,4 s depois de sofrer dano")
	_advance(0.5)
	_room.hero.take_hit(blow)
	_advance(0.5)
	_room.hero.take_hit(blow)
	_expect(not _room.hero.is_alive() and bool(state["defeated"]), "vida em zero derrota o herói")
	_expect(not bool(state["restart"]), "o recomeço espera um instante")
	_advance(2.0, true)
	_expect(bool(state["restart"]), "a sala pede o recomeço sozinha")


func _check_player_input() -> void:
	print("Comandos do jogador pelas ações de entrada")
	_new_room()
	var source: PlayerInputSource = PlayerInputSource.new()
	Input.action_press(&"move_right")
	var command: HeroInput = source.read(_room.hero)
	_expect(command.move.distance_to(Iso.input_to_ground(Vector2.RIGHT)) < 0.01,
			"move_right anda para a direita da tela", str(command.move))
	Input.action_release(&"move_right")
	Input.action_press(&"aim_down", 1.0)
	command = source.read(_room.hero)
	_expect(command.aim.distance_to(Iso.screen_dir_to_ground(Vector2.DOWN)) < 0.01,
			"analógico direito mira no chão", str(command.aim))
	Input.action_release(&"aim_down")
	Input.action_press(&"attack")
	Input.action_press(&"special")
	Input.action_press(&"dodge")
	command = source.read(_room.hero)
	_expect(command.attack_held and command.attack_pressed and command.special_pressed
			and command.dodge_pressed, "ações attack, special e dodge chegam ao herói")
	Input.action_release(&"attack")
	Input.action_release(&"special")
	Input.action_release(&"dodge")
	_free_room()


# Avança a tentativa inteira: o mundo e a sala atuais e a cena de subida.
func _advance_run(run: TowerRun, seconds: float) -> void:
	var steps: int = maxi(1, int(round(seconds / STEP)))
	for i: int in steps:
		run.room.world.step(STEP)
		run.room._process(STEP)
		run._process(STEP)


# Mata todas as ondas da sala atual da tentativa, até ela ficar limpa.
func _clear_run_room(run: TowerRun) -> void:
	_room = run.room
	_room.set_process(false)
	_room.world.set_process(false)
	_make_dummy_hero()
	var guard: int = 0
	while run.room.phase == CombatRoom.Phase.FIGHT and guard < 12:
		guard += 1
		_kill(run.room.world.enemies.size())
		_advance_run(run, 1.2)
	run.room.hero.max_health = 100.0
	run.room.hero.health = 100.0


# Aperta a ação interact por um quadro da sala.
func _press_interact(run: TowerRun) -> void:
	Input.action_press(&"interact")
	run.room._process(STEP)
	Input.action_release(&"interact")
	run._process(STEP)


func _count(id: String) -> int:
	var total: int = 0
	for enemy: Enemy in _room.world.enemies:
		if String(enemy.enemy_id) == id:
			total += 1
	return total


# Mata os primeiros count inimigos vivos da sala.
func _kill(count: int) -> void:
	var blow: Strike = Strike.new()
	blow.shape = Strike.Shape.CIRCLE
	blow.reach = 1000.0
	blow.damage = 100000.0
	var victims: Array[Enemy] = _room.world.enemies.duplicate()
	for i: int in mini(count, victims.size()):
		blow.origin = victims[i].ground_pos
		victims[i].take_hit(blow)


func _wave_count(wave: Variant, id: String) -> int:
	var total: int = 0
	var groups: Array = (wave as Dictionary).get("groups", [])
	for value: Variant in groups:
		var group: Dictionary = value
		if str(group.get("enemy", "")) != id:
			continue
		if group.has("positions"):
			total += (group["positions"] as Array).size()
		else:
			total += int(group.get("count", 1))
	return total


func _enemy_health(id: String) -> float:
	var all: Dictionary = _enemies_cfg["enemies"]
	return GameData.num(all[id], "max_health")


func _points(cfg: Dictionary, key: String) -> Array[Vector2]:
	var result: Array[Vector2] = []
	var raw: Array = cfg.get(key, [])
	for value: Variant in raw:
		result.append(GameData.pair(value))
	return result


func _distance_to_rect(point: Vector2, rect: Rect2) -> float:
	var inside: Vector2 = Vector2(clampf(point.x, rect.position.x, rect.end.x),
			clampf(point.y, rect.position.y, rect.end.y))
	return point.distance_to(inside)


func _nearest_spawn_point(at: Vector2) -> Vector2:
	var best: Vector2 = Vector2.INF
	for point: Vector2 in _points(_room.config(), "spawn_points"):
		if best == Vector2.INF or point.distance_to(at) < best.distance_to(at):
			best = point
	return best
