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
const CASA_ID: String = "casa_pesos_1"
## A arena do Vigia (combat_rooms.json): sala do jam que não segue a regra das salas de combate.
const ARENA_ID: String = "mostrador_iv"
const DUMMY_HEALTH: float = 100000.0
## Quantas conferências este arquivo faz. Atualize ao acrescentar ou tirar uma.
## 151 até 01/12; 187 com a versão do jam (salas 2 a 4 nos laços por sala, espaço do jam, torre do salão e _check_jam);
## 195 com a morte à vista (véu depois da queda, fala 1,2 s, herói caído: 5 conferências novas em _check_dead_hero e 3 em _check_jam);
## 202 com os golpes do herói 3D (impulso do especial e combo emendado sem quadro de idle: 3 em _check_special_lunge e 4 em _check_combo_chain);
## 205 com a corrida no mesmo passo em que o golpe acaba (3 conferências novas em _check_combo_chain);
## 207 com os golpes de 12 e 16 quadros da etapa 4 (golpe 2 entra no quadro 0 logo depois do último quadro do golpe 1;
## o especial passa pelos 16 quadros em ordem);
## 217 com a arena do Vigia nos dados (mostrador_iv, 01/12): ela sai da regra das salas do jam (24 pontos, pilares,
## elevador) e ganha as 4 conferências dela em _check_vigia_arena; os laços por sala (cenário, pré-carga) passam a contá-la
## (6 conferências a mais);
## 231 com o corte do jam (02/12): as salas casa_pesos_5 e casa_pesos_6 entram nos laços por sala (7 conferências cada: lustres,
## espaço do jam, cenário, mecanismos, decalques, luzes e janelas = 14 a mais).
const EXPECTED_CHECKS: int = 231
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
## O quadro do herói a cada passo da última _swing_names.
var _swing_frames: Array[int] = []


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
	_check_combo_chain()
	_check_special()
	_check_special_lunge()
	_check_dodge()
	_check_melee_enemy()
	_check_dead_hero()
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
	await _check_casa_pesos()
	_check_pillars()
	_check_pillar_holes()
	_check_perception()
	_check_offscreen()
	_check_waves_and_victory()
	_check_enemy_scene_preload()
	await _check_ascent()
	_check_death_and_restart()
	await _check_restart_fade()
	_check_jam()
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
	# Com o botão segurado o golpe seguinte começa no mesmo passo em que o anterior acaba (o herói não
	# sai de ATTACK): o fim de um golpe é sair de ATTACK ou um golpe novo começar.
	var started: Array[int] = [0]
	_room.hero.attack_started.connect(func(_index: int) -> void: started[0] += 1)
	while ended < 3 and guard < 2000:
		guard += 1
		var started_before: int = started[0]
		_room.world.step(STEP)
		var attacking: bool = _room.hero.state == Hero.State.ATTACK
		if was_attacking and (not attacking or started[0] > started_before):
			ended += 1
		was_attacking = attacking
	var elapsed: float = _room.world.sim_time - start
	var dealt: float = DUMMY_HEALTH - dummy.health
	_expect(_near(dealt, 75.0, 0.01), "dano do combo = 75", "(%.0f)" % dealt)
	_expect(_near(elapsed, 1.15, 0.05), "tempo do combo = 1,15 s", "(%.3f s)" % elapsed)
	_input.next.attack_held = false
	_advance(1.0)
	_expect(_room.hero.state == Hero.State.FREE, "sem comando o herói volta a ficar livre")


# Combo emendado (01/12/2026): com o próximo golpe já pedido (botão segurado, ou clique guardado
# no fim da recuperação), ataque1 -> ataque2 -> ataque3 -> ataque1 se emendam. O desenho nunca cai
# em "idle" no meio: o golpe seguinte começa no mesmo passo em que o anterior acaba.
func _check_combo_chain() -> void:
	print("Combo emendado: nenhum quadro de idle entre um golpe e o seguinte")
	var held: Array[String] = _swing_names(1.45, [], true)
	_expect(_dedupe(held).slice(0, 4) == ["ataque1", "ataque2", "ataque3", "ataque1"],
			"botão segurado: ataque1, ataque2, ataque3 e de novo ataque1, em ordem", str(_dedupe(held)))
	_expect(_idle_inside(held) == 0, "botão segurado: 0 quadros de idle entre os golpes",
			"(%d passos de idle)" % _idle_inside(held))
	# Cliques soltos, cada um dado 0,11 s antes de o golpe acabar (o pedido guardado dura 0,15 s).
	var taps: Array[String] = _swing_names(1.75, [0.0, 0.2, 0.5, 1.05], false)
	_expect(_dedupe(taps) == ["ataque1", "ataque2", "ataque3", "ataque1", "idle"],
			"cliques guardados: os 4 golpes em ordem e só depois o idle", str(_dedupe(taps)))
	_expect(_idle_inside(taps) == 0, "cliques guardados: 0 quadros de idle entre os golpes",
			"(%d passos de idle)" % _idle_inside(taps))
	# Golpe acabando com a tecla de andar segurada: a corrida começa no mesmo passo, sem idle no meio.
	var then_run: Array[String] = _swing_names(0.6, [0.0], false, Vector2.RIGHT)
	_expect(_dedupe(then_run) == ["ataque1", "corrida"], "andando: o ataque1 acaba e a corrida começa, sem idle no meio",
			str(_dedupe(then_run)))
	var special_run: Array[String] = _swing_names(0.8, [0.0], false, Vector2.RIGHT, true)
	_expect(_dedupe(special_run) == ["especial", "corrida"], "andando: o especial acaba e a corrida começa, sem idle no meio",
			str(_dedupe(special_run)))
	var stand_still: Array[String] = _swing_names(0.6, [0.0], false)
	_expect(_dedupe(stand_still) == ["ataque1", "idle"], "parado: o ataque1 acaba e o desenho volta ao idle",
			str(_dedupe(stand_still)))
	# Com os golpes de 12 quadros (etapa 4): o pedido guardado durante o golpe 1 emenda o golpe 2 sem quadro de
	# idle: o último quadro do golpe 1 é seguido pelo quadro 0 do golpe 2.
	var chained: Array[String] = _swing_names(0.5, [0.0, 0.2], false)
	var chained_frames: Array[int] = _swing_frames.duplicate()
	var seam: int = chained.find("ataque2")
	var sprite: ActorSprite = _room.hero.get_node_or_null(^"Sprite") as ActorSprite
	var last_frame: int = (sprite.frame_count("ataque1") - 1) if sprite != null else -1
	_expect(seam > 0 and last_frame >= 3 and chained_frames[seam - 1] == last_frame and chained_frames[seam] == 0,
			"golpe 1 -> golpe 2: o último quadro do golpe 1 (11 no 3D, 3 no 2D de 02/12/2026) é seguido pelo quadro 0, sem idle no meio",
			"(quadros %d -> %d)" % [chained_frames[seam - 1] if seam > 0 else -1, chained_frames[seam] if seam >= 0 else -1])
	# O especial sozinho usa os 16 quadros do ataque3, em ordem, do primeiro ao último.
	var special_only: Array[String] = _swing_names(0.8, [0.0], false, Vector2.ZERO, true)
	var played: Array[int] = []
	for i: int in special_only.size():
		if special_only[i] == "especial" and (played.is_empty() or played[-1] != _swing_frames[i]):
			played.append(_swing_frames[i])
	# 2D (02/12/2026): o especial usa os quadros do ataque3 do herói (6 nas tiras; eram 16 no atlas 3D).
	var special_sprite: ActorSprite = _room.hero.get_node_or_null(^"Sprite") as ActorSprite
	var special_count: int = special_sprite.frame_count("ataque3") if special_sprite != null else 16
	var all_frames: Array[int] = []
	for i: int in special_count:
		all_frames.append(i)
	_expect(played == all_frames, "o especial sozinho passa pelos %d quadros do ataque3 em ordem" % special_count, str(played))


# O nome da animação do herói a cada passo da simulação (STEP), por seconds. taps: instantes, em s,
# em que um clique de ataque é dado (um passo); hold: botão de ataque segurado o tempo todo; move: a
# tecla de andar segurada; special: o primeiro clique é o do especial, não o do ataque.
func _swing_names(seconds: float, taps: Array, hold: bool, move: Vector2 = Vector2.ZERO,
		special: bool = false) -> Array[String]:
	_new_room()
	var hero: Hero = _room.hero
	var sprite: ActorSprite = hero.get_node_or_null(^"Sprite") as ActorSprite
	var names: Array[String] = []
	_swing_frames.clear()
	if sprite == null:
		return names
	_input.next.aim = Vector2.RIGHT
	_input.next.move = move
	_input.next.attack_held = hold
	var pending: Array = taps.duplicate()
	var first_tap: bool = true
	var clock: float = 0.0
	for i: int in int(round(seconds / STEP)):
		if not pending.is_empty() and clock >= float(pending[0]) - 0.0001:
			pending.pop_front()
			if special and first_tap:
				_input.next.special_pressed = true
			else:
				_input.next.attack_pressed = true
			first_tap = false
		_room.world.step(STEP)
		clock += STEP
		names.append(sprite.animation_name())
		_swing_frames.append(sprite.frame_index())
	return names


# A lista sem repetições seguidas: ["a", "a", "b", "b", "a"] -> ["a", "b", "a"].
func _dedupe(names: Array[String]) -> Array[String]:
	var result: Array[String] = []
	for name: String in names:
		if result.is_empty() or result[-1] != name:
			result.append(name)
	return result


# Quantos passos de "idle" há entre o primeiro e o último passo de um golpe.
func _idle_inside(names: Array[String]) -> int:
	var first: int = -1
	var last: int = -1
	for i: int in names.size():
		if names[i].begins_with("ataque"):
			first = i if first < 0 else first
			last = i
	var idle: int = 0
	for i: int in range(maxi(first, 0), last + 1):
		idle += 1 if names[i] == "idle" else 0
	return idle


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


# Impulso do especial (01/12/2026): os quadros novos do especial são os do ataque3 (o pé de trás fica
# preso enquanto o herói avança), então ele avança a mesma distância (combat_hero.json,
# special.lunge_distance = attack.lunge_distance), na mesma janela: do começo ao fim do ativo.
func _check_special_lunge() -> void:
	print("Especial: avança como o ataque3, sem mudar dano, tempos nem alcance")
	var attack: Dictionary = _hero_cfg["attack"]
	var special: Dictionary = _hero_cfg["special"]
	_expect(GameData.num(special, "lunge_distance") > 0.0
			and _near(GameData.num(special, "lunge_distance"), GameData.num(attack, "lunge_distance"), 0.0001),
			"o especial tem o mesmo impulso do ataque nos dados",
			"(especial %.2f U, ataque %.2f U)" % [GameData.num(special, "lunge_distance"), GameData.num(attack, "lunge_distance")])
	_new_room()
	var hero: Hero = _room.hero
	hero.max_health = DUMMY_HEALTH
	var origin: Vector2 = hero.ground_pos
	_input.next.aim = Vector2.RIGHT
	_input.next.special_pressed = true
	var window: float = GameData.num(special, "windup") + GameData.num(special, "active")
	_advance(window + 0.02)
	var at_end_of_active: Vector2 = hero.ground_pos
	_advance(GameData.num(special, "recovery") + 0.1)
	_expect(_near(at_end_of_active.distance_to(origin), GameData.num(attack, "lunge_distance"), 0.02)
			and _near(at_end_of_active.y, origin.y, 0.001),
			"o especial avança 0,4 U para a frente até o fim do ativo",
			"(%.3f U)" % at_end_of_active.distance_to(origin))
	_expect(hero.ground_pos.distance_to(at_end_of_active) < 0.001 and hero.state == Hero.State.FREE,
			"na recuperação ele para: nenhum passo depois da janela",
			"(%.4f U a mais)" % hero.ground_pos.distance_to(at_end_of_active))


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


# Herói caído (01/12/2026): o corpo não leva golpe, o inimigo que anunciava o golpe desiste e
# ninguém começa outro; o herói não solta efeito de dano depois de morto.
func _check_dead_hero() -> void:
	print("Herói caído: sem golpe e sem aviso sobre o corpo")
	_new_room()
	var hero: Hero = _room.hero
	var hurt: Array[float] = []
	hero.damaged.connect(func(_who: Actor, _strike: Strike) -> void: hurt.append(1.0))
	var enemy: Enemy = _spawn("corda_curta", hero.ground_pos + Vector2(1.4, 0.0), -1.0, 0.0)
	_advance(0.5)
	_expect(enemy.state == Enemy.State.TELEGRAPH, "o inimigo está anunciando o golpe quando o herói cai")
	var blow: Strike = Strike.new()
	blow.shape = Strike.Shape.CIRCLE
	blow.origin = hero.ground_pos
	blow.reach = 1.0
	blow.damage = 9999.0
	_expect(hero.take_hit(blow) and not hero.is_alive(), "o herói cai com um golpe grande")
	var hits_at_death: int = hurt.size()
	_advance(0.2)  # passa a pausa do golpe (hitstop_hero_hurt, 0,06 s), em que o mundo para
	_expect(enemy.state != Enemy.State.TELEGRAPH and enemy.state != Enemy.State.STRIKING,
			"o aviso some quando o herói cai: o golpe não sai sobre o corpo", "(estado %d)" % enemy.state)
	var attacked: bool = false
	for i: int in 240:
		_room.world.step(STEP)
		attacked = attacked or enemy.state == Enemy.State.TELEGRAPH or enemy.state == Enemy.State.STRIKING
	_expect(not attacked, "durante a queda e depois dela ninguém anuncia nem bate no corpo (4 s)")
	_expect(not hero.take_hit(blow) and hurt.size() == hits_at_death,
			"o corpo não leva golpe nem solta efeito de dano", "(%d avisos de dano)" % (hurt.size() - hits_at_death))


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
	var floors: Array = _all_rooms()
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
	# As regras de espaço da seção 6 valem para as salas do salão; as do jam (com
	# "level") seguem as do [2] Game Designer em design/versao-jam-dados.md, parte 2.
	_check_jam_space()
	_check_vigia_arena()
	var points_ok: bool = true
	var clear_ok: bool = true
	var pillars_ok: bool = true
	var gaps_ok: bool = true
	var keep_out_ok: bool = true
	var core_ok: bool = true
	var floors: Array = _all_rooms()
	for floor_id: Variant in floors:
		var cfg: Dictionary = GameData.room(str(floor_id))
		if cfg.has("level"):
			continue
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
	_expect(points_ok, "salão: 12 a 16 pontos de surgimento, 3 ou mais por quadrante")
	_expect(clear_ok, "salão: pontos de surgimento a 2 U ou mais dos pilares")
	_expect(pillars_ok, "salão: 4 a 6 pilares de raio 0,8 U")
	_expect(gaps_ok, "salão: vão de 4 U ou mais entre pilares e entre pilar e parede")
	_expect(keep_out_ok, "salão: nenhum pilar a menos de 6 U da entrada e do elevador")
	_expect(core_ok, "salão: miolo livre de 16 x 12 U no centro")


# Salas do jam (design/versao-jam-dados.md, parte 2): 24 pontos de surgimento; pilares
# a 7,6 U ou mais um do outro (centro a centro) e a 4,2 U ou mais das paredes (borda);
# nenhum ponto de surgimento nem pilar dentro do elevador ou da chegada; nenhum ponto
# em cima de pilar (borda a borda, 1 U de folga); 4 a 6 pilares de raio 0,8 U.
func _check_jam_space() -> void:
	for floor_id: Variant in _all_rooms():
		var cfg: Dictionary = GameData.room(str(floor_id))
		if not cfg.has("level"):
			continue
		# A arena do Vigia não é sala de combate comum (sem pilares, pontos nem elevador, por desenho):
		# tem as conferências dela em _check_vigia_arena.
		if str(floor_id) == ARENA_ID:
			continue
		var size: Vector2 = GameData.vec2(cfg, "size_u")
		var radius: float = GameData.num(cfg, "pillar_radius", 0.8)
		var pillars: Array[Vector2] = _points(cfg, "pillars")
		var spawns: Array[Vector2] = _points(cfg, "spawn_points")
		var pads: Array[Rect2] = []
		for key: String in ["elevator", "arrival_pad"]:
			if cfg.has(key):
				pads.append(GameData.rect(cfg, key))
		var problems: Array[String] = []
		if spawns.size() != 24:
			problems.append("%d pontos" % spawns.size())
		if pillars.size() < 4 or pillars.size() > 6 or not _near(radius, 0.8, 0.001):
			problems.append("%d pilares" % pillars.size())
		for i: int in pillars.size():
			var pillar: Vector2 = pillars[i]
			var to_wall: float = minf(minf(pillar.x, pillar.y), minf(size.x - pillar.x, size.y - pillar.y))
			if to_wall - radius < 4.2 - 0.01:
				problems.append("pilar %s a %.1f U da parede" % [pillar, to_wall - radius])
			for j: int in range(i + 1, pillars.size()):
				if pillar.distance_to(pillars[j]) < 7.6 - 0.01:
					problems.append("pilares %s e %s a %.1f U" % [pillar, pillars[j], pillar.distance_to(pillars[j])])
			for pad: Rect2 in pads:
				if _distance_to_rect(pillar, pad) < radius:
					problems.append("pilar %s no elevador ou na chegada" % pillar)
		for point: Vector2 in spawns:
			for pad: Rect2 in pads:
				if pad.has_point(point):
					problems.append("ponto %s no elevador ou na chegada" % point)
			for pillar: Vector2 in pillars:
				if point.distance_to(pillar) - radius < 1.0:
					problems.append("ponto %s em cima do pilar %s" % [point, pillar])
		_expect(problems.is_empty(), "%s: espaço da sala do jam (24 pontos, pilares, elevador, chegada)" % str(floor_id),
				str(problems))


# A arena do Vigia (mostrador_iv; design/versao-jam-dados.md, parte 4): um retângulo de 36 x 36 U sem pilares,
# sem pontos de surgimento e sem elevador de saída (é o fim da torre); o herói chega pelo piso de chegada e
# começa em cima dele, em (18, 32); o corpo do Vigia nasce em (18, 18) pela onda; a câmera abre a 0,85.
func _check_vigia_arena() -> void:
	print("Arena do Vigia (mostrador_iv)")
	var cfg: Dictionary = GameData.room(ARENA_ID)
	var size: Vector2 = GameData.vec2(cfg, "size_u")
	var start: Vector2 = GameData.vec2(cfg, "hero_start")
	var pad: Rect2 = GameData.rect(cfg, "arrival_pad")
	var waves: Array = cfg.get("waves", [])
	var groups: Array = []
	if waves.size() == 1:
		groups = (waves[0] as Dictionary).get("groups", [])
	var group: Dictionary = groups[0] if groups.size() == 1 else {}
	var body: Array = group.get("positions", [])
	_expect(size == Vector2(36.0, 36.0) and start == Vector2(18.0, 32.0)
			and _near(GameData.num(cfg.get("camera", {}), "zoom"), 0.85, 0.001)
			and _near(GameData.num(cfg, "restart_delay"), 2.95, 0.001),
			"arena do Vigia: 36 x 36 U, herói em (18, 32), câmera a 0,85, recomeço como nas outras salas (2,95 s)",
			"%s %s" % [size, start])
	_expect(_points(cfg, "pillars").is_empty() and _points(cfg, "spawn_points").is_empty() and not cfg.has("elevator"),
			"arena do Vigia: sem pilares, sem pontos de surgimento e sem elevador de saída")
	_expect(cfg.has("arrival_pad") and pad.has_point(start) and Rect2(Vector2.ZERO, size).encloses(pad),
			"arena do Vigia: o piso de chegada está dentro da sala e o herói começa em cima dele", str(pad))
	_expect(str(group.get("enemy", "")) == "vigia" and body.size() == 1 and GameData.pair(body[0]) == Vector2(18.0, 18.0),
			"arena do Vigia: uma só onda, com o Vigia nascendo em (18, 18)", str(group))


# Cada sala da torre, montada com o cenário do kit, cabe nos tetos do TIME.md
# ("Limites por sala", revistos em 30/11/2026 para a sala fechada): 72 peças,
# 48 partes de mecanismo, 48 decalques, 48 luzes aditivas e 6 janelas. Mede
# também o mapa de luz (o maior passo, em ms) e confere a faixa das paredes da
# frente (quem fica atrás delas ganha buraco; quem está no meio da sala, não).
# Os andares da torre e, junto, toda sala de combat_rooms.json que declara um nível
# (ADR-0005, item 11): as regras de espaço, de orçamento e de ondas valem para elas.
func _all_rooms() -> Array:
	var ids: Array = GameData.tower().get("floors", []).duplicate()
	for variant: String in GameData.tower_variants():
		for room_id: Variant in GameData.tower(variant).get("floors", []):
			if not room_id in ids:
				ids.append(room_id)
	for room_id: String in GameData.room_ids():
		if GameData.room(room_id).has("level") and not room_id in ids:
			ids.append(room_id)
	return ids


# Casa dos Pesos, sala 1 (nível 1): a primeira sala do nível 1 montada no jogo, sem
# mexer no jogo de sempre (que abre o salão). As regras de espaço, os tetos de cenário e
# a pré-carga dos inimigos dela já são conferidos pelos laços de _all_rooms().
func _check_casa_pesos() -> void:
	print("Casa dos Pesos, sala 1 (nível 1): kit n1, peças novas e abertura")
	var casa: Dictionary = GameData.room(CASA_ID)
	var salao: Dictionary = GameData.room(SALAO_ID)
	_expect(int(GameData.num(casa, "level")) == 1 and str(casa.get("kit", "")) == "n1"
			and GameData.vec2(casa, "size_u") == Vector2(44.0, 30.0)
			and _points(casa, "pillars") == _points(salao, "pillars"),
			"sala de nível 1, kit n1, 44 x 30 U e os mesmos 5 pilares do salão")
	var waves: Array = casa.get("waves", [])
	var counts: Array[String] = []
	for wave: Variant in waves:
		counts.append("%d+%d" % [_wave_count(wave, "corda_curta"), _wave_count(wave, "atirador_ponteiros")])
	_expect(counts == (["3+0", "4+2", "5+2"] as Array[String]) and bool((waves[0] as Dictionary).get("sentinel", false)),
			"sala 1 do jam: 3 sentinelas; 4 + 2; 5 + 2 (design/versao-jam-dados.md)", str(counts))
	var tower: Dictionary = GameData.tower()
	_expect((tower.get("floors", []) as Array) == ["casa_pesos_1", "casa_pesos_2", "casa_pesos_3", "casa_pesos_4", "casa_pesos_5", "casa_pesos_6", "mostrador_iv"]
			and str(tower.get("start_room", "x")) == "" and _near(GameData.num(tower.get("ascent", {}), "heal"), 10.0, 0.001)
			and _near(GameData.num(GameData.room("mostrador_iv"), "ascent_heal"), 100.0, 0.001),
			"a torre do jogo é a do jam (corte v2 de 02/12): 6 salas e o Vigia, uma por andar, +10 na subida e cura total para o Vigia; tower.start_room vazio")
	var salao_tower: Dictionary = GameData.tower("salao")
	_expect((salao_tower.get("floors", []) as Array) == ["salao_andar_1", "salao_andar_2"]
			and _near(GameData.num(salao_tower.get("ascent", {}), "heal"), 25.0, 0.001)
			and _near(GameData.num(salao_tower.get("ascent", {}), "cruise_time"), 2.6, 0.001),
			"a torre do salão continua em tower.variants.salao (2 andares, +25), com o resto da subida igual")
	var n1: Dictionary = GameData.scenery_kit("n1")
	var base: Dictionary = GameData.scenery_kit("torre01")
	var n1_wall: Dictionary = n1.get("wall", {})
	var base_wall: Dictionary = base.get("wall", {})
	_expect(str(GameData.kit_links("n1").get("base", "")) == "torre01"
			and str(n1_wall.get("surface", "")) == "parede_vigas_tile"
			and GameData.num(n1_wall, "rows") == GameData.num(base_wall, "rows")
			and (n1.get("props", {}) as Dictionary).has("caixote")
			and (n1.get("props", {}) as Dictionary).has("peso_grande")
			and not (base.get("props", {}) as Dictionary).has("peso_grande"),
			"o kit n1 herda o torre01 e só traz o que muda (parede com vigas, pesos); o torre01 não ganha nada")
	var recolored: String = RoomKit.texture("n1", "piso_laje_tile").resource_path
	var original: String = RoomKit.texture("torre01", "piso_laje_tile").resource_path
	# O n1 usa o piso próprio: o 3D de n1_3d/ (ambiente em arte 3D, 01/12/2026) ou, sem ele, o trocado de cor de n1/.
	_expect((recolored.contains("/environment/n1/") or recolored.contains("/environment/n1_3d/")) and not original.contains("/n1"),
			"o kit n1 usa o piso próprio (n1_3d/ ou n1/); o torre01 segue na original", "(%s | %s)" % [recolored, original])
	var wanted: Array[String] = ["parede_vigas_tile"]
	var marks: Dictionary = (n1_wall.get("ornaments", {}) as Dictionary).get("riscos", {}).get("marks", {})
	for key: String in ["groups", "fresh"]:
		for piece: Variant in marks.get(key, []):
			wanted.append(str(piece))
	var missing: Array[String] = []
	for piece: String in wanted:
		if RoomKit.texture("n1", piece) == null:
			missing.append(piece)
	for prop_name: String in ["peso_grande", "monte_corda"]:
		var file: String = str(((n1.get("props", {}) as Dictionary).get(prop_name, {}) as Dictionary).get("file", ""))
		if RoomKit.shared(file, "n1") == null:
			missing.append(file)
	_expect(missing.is_empty() and wanted.size() == 14, "todas as peças novas do nível 1 são achadas pelo kit", str(missing))
	var sheet_a: ImageTexture = MarkSheet.compose("n1", marks, false)
	var sheet_b: ImageTexture = MarkSheet.compose("n1", marks, false)
	_expect(sheet_a != null and sheet_b != null and sheet_a.get_width() > 600 and sheet_a.get_height() > 400
			and sheet_a.get_image().get_data() == sheet_b.get_image().get_data(),
			"a folha de riscos sai igual a cada montagem (mesma semente)",
			"(%s)" % (str(sheet_a.get_size()) if sheet_a != null else "sem folha"))
	_new_real_room(CASA_ID)
	var solids: Array = _room.world.get(&"_solids")
	var heavy: int = 0
	for solid: Variant in solids:
		if _near((solid as Vector3).z, 1.2, 0.001):
			heavy += 1
	_expect(heavy == 2 and _room.world.enemies.size() == 3 and _room.hero.is_alive(),
			"2 pesos grandes são obstáculos sólidos de raio 1,2 U; a sala nasce com o herói e 3 sentinelas",
			"(%d pesos, %d inimigos)" % [heavy, _room.world.enemies.size()])
	_free_room()
	_input = FakeInput.new()
	var run: TowerRun = TowerRun.new()
	run.hero_input_source = _input
	root.add_child(run)
	run.start_room(CASA_ID)
	await process_frame
	_expect(run.room != null and run.room.room_id == CASA_ID and run.floor_count() == 1,
			"start_room abre só a Casa dos Pesos, com 1 andar")
	run.start_room()
	await process_frame
	_expect(run.room != null and run.room.room_id == CASA_ID and run.floor_count() == 7,
			"start_room sem nome volta à torre do jogo: casa_pesos_1, 7 andares")
	run.use_tower("salao")
	await process_frame
	_expect(run.room != null and run.room.room_id == SALAO_ID and run.floor_count() == 2,
			"use_tower(salao) abre o salão de antes, com 2 andares (o teste e o console)")
	run.free()


func _check_scenery_budget() -> void:
	print("Orçamento de cenário de cada sala pronta (TIME.md)")
	var floors: Array = _all_rooms()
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
	var heal: float = GameData.num(GameData.tower().get("ascent", {}), "heal", 20.0)
	_expect(_near(hero.health, 60.0 + heal, 0.01), "a vida sobe %.0f durante a subida" % heal, "(60 -> %.1f)" % hero.health)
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
	_expect(run.stage == TowerRun.Stage.NONE and run.floor_index == 1 and _near(hero.health, 50.0 + heal, 0.01),
			"segurar a esquiva 0,5 s pula a cena, com a cura inteira", "(vida %.0f)" % hero.health)
	run.free()


# Cenas dos inimigos de todas as ondas carregadas na montagem da sala (picos de
# quadro, 30/11/2026): surgir na 2ª onda não carrega cena nenhuma na hora.
func _check_enemy_scene_preload() -> void:
	print("Cenas dos inimigos carregadas na montagem da sala")
	var all_loaded: bool = true
	var no_load_on_spawn: bool = true
	var detail: String = ""
	var floors: Array = _all_rooms()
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


# Versão do jam (design/versao-jam-dados.md): molde das salas, bando de Tiques, elite,
# misericórdia, tempo do recomeço e os sinais de fim e de queda da tentativa.
func _check_jam() -> void:
	print("Versão do jam: molde, Tique, elite, misericórdia, recomeço, fim")
	var room_1: Dictionary = GameData.room(CASA_ID)
	var room_3: Dictionary = GameData.room("casa_pesos_3")
	var scenery_1: Dictionary = room_1.get("scenery", {})
	var scenery_3: Dictionary = room_3.get("scenery", {})
	_expect(str(room_3.get("kit", "")) == "n1" and GameData.vec2(room_3, "size_u") == Vector2(44.0, 30.0)
			and scenery_3.get("wall_gx") == scenery_1.get("wall_gx") and scenery_3.get("props") != scenery_1.get("props")
			and _points(room_3, "pillars").size() == 4 and int(GameData.num(room_3, "floor")) == 3
			and str(room_3.get("_comment", "")).begins_with("Sala 3"),
			"as salas 2 a 4 herdam a sala 1 (mold) e só trocam pilares, objetos, pontos e ondas")
	var restart: Dictionary = GameData.tower().get("restart", {})
	var total: float = GameData.num(room_1, "restart_delay") + GameData.num(restart, "fade_out") + GameData.num(restart, "fade_in")
	_expect(_near(total, GameData.num(GameData.jam(), "restart_after_death_seconds"), 0.001),
			"morrer: o herói está de pé em 3,5 s (restart_delay + fade_out + fade_in)", "(%.2f s)" % total)
	_expect(total <= 3.5 + 0.001, "o recomeço não passa de 3,5 s", "(%.2f s)" % total)
	# Morte à vista (01/12/2026): o véu espera a queda do herói e fecha com o último quadro dela;
	# o dia e a fala do Relojoeiro ficam 1,2 s inteiros na tela antes de a sala nova montar.
	var jam: Dictionary = GameData.jam()
	var veil_delay: float = GameData.num(jam, "death_screen_delay")
	var veil_fade: float = GameData.num(jam, "death_screen_fade")
	var fall: float = GameData.num((GameData.actor_sprite("heroi")["animations"] as Dictionary)["morte"], "seconds")
	_expect(_near(fall, Hero._DEATH_ANIM_TIME, 0.001) and _near(veil_delay, 0.55, 0.001) and _near(veil_delay + veil_fade, fall, 0.001),
			"morte: o véu começa aos 0,55 s e fecha com o último quadro da queda (0,8 s)",
			"(atraso %.2f + véu %.2f, queda %.2f s)" % [veil_delay, veil_fade, fall])
	var screen_gone: float = GameData.num(room_1, "restart_delay") + GameData.num(restart, "fade_out")
	var line_full: float = veil_delay + RunScreens.LINE_AT + RunScreens.TEXT_FADE
	var day_full: float = veil_delay + RunScreens.DAY_TICK_AT
	_expect(screen_gone - line_full >= 1.2 - 0.001 and screen_gone - day_full >= 1.2 - 0.001,
			"morte: a fala e o dia novo ficam 1,2 s inteiros na tela antes de a sala montar",
			"(fala %.2f s, dia %.2f s)" % [screen_gone - line_full, screen_gone - day_full])
	# Bando de Tiques: 6 nascem juntos, vizinhos a 1,0 U, e só 2 mordem por vez.
	_new_room({"size_u": [30, 20], "hero_start": [15, 10], "max_alive": 10, "token_rest": 1.0,
			"attack_tokens": {"melee": 1, "ranged": 1, "swarm": 2},
			"spawn_points": [[25, 10], [5, 10], [15, 2]],
			"waves": [{"groups": [{"enemy": "tique", "count": 6}]}]})
	_room._process(STEP)
	var marks: Array = _room.world.spawn_marks
	var neighbor: float = INF
	var spots: Dictionary = {}
	for i: int in marks.size():
		var here: Vector2 = (marks[i] as Dictionary)["at"]
		spots[str(here.snapped(Vector2(0.01, 0.01)))] = true
		var there: Vector2 = (marks[(i + 1) % marks.size()] as Dictionary)["at"]
		neighbor = minf(neighbor, here.distance_to(there))
	_expect(marks.size() == 6 and spots.size() == 6 and _near(neighbor, 1.0, 0.01),
			"6 Tiques surgem juntos em volta de um ponto, vizinhos a 1,0 U", "(%d avisos, %.2f U)" % [marks.size(), neighbor])
	_make_dummy_hero()
	_advance(1.0, true)
	var biting_max: int = 0
	for i: int in 480:
		_room.world.step(STEP)
		_room._process(STEP)
		var biting: int = 0
		for enemy: Enemy in _room.world.enemies:
			if enemy.state == Enemy.State.TELEGRAPH or enemy.state == Enemy.State.STRIKING:
				biting += 1
		biting_max = maxi(biting_max, biting)
	_expect(_count("tique") == 6 and biting_max == 2 and String(_room.world.enemies[0].config.get("token", "")) == "swarm",
			"com 6 Tiques no herói, só 2 mordem por vez (ficha swarm)", "(máximo %d)" % biting_max)
	var tique_cfg: Dictionary = _room.world.enemies[0].config
	var tique_reserve: Dictionary = tique_cfg.get("fallback", {})
	_expect(_near(_room.world.enemies[0].art_scale, 1.0, 0.001) and str(tique_cfg.get("art", "")) == "tique" and bool(tique_cfg.get("art_3d", false))
			and str(tique_reserve.get("art", "")) == "corda_curta" and _near(float(tique_reserve.get("art_scale", 0.0)), 0.55, 0.001),
			"arte do Tique: 2D próprio (02/12/2026, tiras char_tique_*): chave ligada, escala 1, o Corda-Curta a 55% segue como reserva")
	# Elite: o grupo da sala 4 dá 188 de vida, friso, sem tremor nem empurrão.
	_new_room({"waves": [{"groups": [{"enemy": "corda_curta", "positions": [[14, 6]],
			"mark": "corda_dupla", "health_scale": 2.5}]}]})
	var elite: Enemy = _room.world.enemies[0]
	var before: Vector2 = elite.ground_pos
	var blow: Strike = Strike.new()
	blow.shape = Strike.Shape.CIRCLE
	blow.origin = before - Vector2(1.0, 0.0)
	blow.reach = 3.0
	blow.damage = 20.0
	blow.knockback = 1.0
	elite.take_hit(blow)
	_advance(0.2)
	_expect(elite.is_elite and _near(elite.max_health, 188.0, 0.001) and elite.mark == "corda_dupla",
			"elite (corda_dupla, ×2,5): 188 de vida e a marca", "(%.0f)" % elite.max_health)
	_expect(elite.ground_pos.distance_to(before) < 0.3 and is_zero_approx(elite.get(&"_shake_left")),
			"o elite não treme nem é empurrado pelo golpe", "(andou %.2f U)" % elite.ground_pos.distance_to(before))
	# Misericórdia: o herói leva o dano vezes damage_taken_scale.
	_new_room()
	var hero: Hero = _room.hero
	hero.damage_taken_scale = 0.86
	var hit: Strike = Strike.new()
	hit.shape = Strike.Shape.CIRCLE
	hit.origin = hero.ground_pos
	hit.reach = 1.0
	hit.damage = 10.0
	var health_before: float = hero.health
	hero.take_hit(hit)
	_expect(_near(health_before - hero.health, 8.6, 0.001), "misericórdia: com 2 mortes, 10 de dano tiram 8,6",
			"(%.2f)" % (health_before - hero.health))
	_free_room()
	# A tentativa avisa a queda do herói e o fim da torre (a tela "Continua.").
	_input = FakeInput.new()
	var run: TowerRun = TowerRun.new()
	run.hero_input_source = _input
	run.hero_damage_scale = 0.79
	root.add_child(run)
	run.set_process(false)
	var seen: Dictionary = {"finished": 0, "fell": 0}
	run.run_finished.connect(func(_stats: Dictionary) -> void: seen["finished"] += 1)
	run.hero_fell.connect(func(_stats: Dictionary) -> void: seen["fell"] += 1)
	run.start(6)
	_expect(_near(run.room.hero.damage_taken_scale, 0.79, 0.001) and not run.room.has_next_floor and run.room.floor_number == 7,
			"o herói novo da tentativa leva a misericórdia; o Vigia (andar 7) é o último")
	_clear_run_room(run)
	_advance_run(run, GameData.num(GameData.room("mostrador_iv"), "final_delay", 0.0) + 0.2)
	_expect(int(seen["finished"]) == 1 and run.room.phase == CombatRoom.Phase.CLEARED,
			"limpar a última sala avisa o fim da tentativa uma vez (run_finished)", "(%d)" % int(seen["finished"]))
	run.start(0)
	_room = run.room
	_room.set_process(false)
	_room.world.set_process(false)
	var fatal: Strike = Strike.new()
	fatal.shape = Strike.Shape.CIRCLE
	fatal.origin = _room.hero.ground_pos
	fatal.reach = 1.0
	fatal.damage = 1000.0
	_room.hero.take_hit(fatal)
	_expect(int(seen["fell"]) == 1 and not _room.hero.is_alive(), "a morte do herói chega à tentativa (hero_fell)")
	run.free()
	_room = null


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
