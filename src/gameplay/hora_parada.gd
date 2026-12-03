class_name HoraParada
extends Node
## A Hora Parada da versão do jam (production/hora-parada-e-vigia-espec.md, seção 1;
## design/versao-jam-dados.md, seção 5; docs/architecture/adr-0004). Toda a lógica:
## a Corda, o estado parado, o caderno de golpes e o Estalo. O visual é do
## HoraParadaVfx ([2] Artista Técnico); aqui só se chamam begin_stop, mark, release e
## clear, e o dano do Estalo sai UMA vez, no sinal reached do visual.
##
## Como o mundo usa (blocos "# [B] Hora Parada" em combat_world.gd):
##   advance_vfx(delta)  todo passo, no relógio real: anda o visual e solta os reached.
##   tick(delta)         todo passo no relógio do herói: o tempo parado. (O Parado de carta, freeze_one, é
##                       do EnemyStatus e anda no relógio do próprio inimigo: pausa na Hora Parada.)
##                       Devolve a sobra de tempo quando a parada acaba neste passo.
##   is_stopped()        o mundo anda só o herói e anota os golpes (note).
##
## Linha do tempo: toggle() liga (Corda 100 -> 0) e o tempo para por "duration" s ou até
## toggle() de novo; o fim chama o Estalo (vfx.release); cada reached aplica o dano
## guardado do alvo, de uma vez; depois do último, estalo_done, o ajuste dos avisos e
## ended, nesta ordem (o áudio depende dela).
##
## A Corda vive a partida inteira: passa de sala para sala (cada sala cria um
## HoraParada novo, que lê o valor guardado em _carried_corda). reset_run() ou
## forget_run() volta ao valor inicial; o TowerRun chama um deles em partida nova.

## O tempo parou.
signal started
## Um golpe do herói ficou guardado no inimigo parado (uma vez por golpe).
signal marked(enemy)
## O Estalo atingiu este inimigo (o dano guardado caiu).
signal estalo_pulse(enemy)
## O último alvo do Estalo foi atingido; os avisos ainda não foram ajustados.
signal estalo_done
## Acabou tudo: a parada e o Estalo. Os avisos já foram ajustados.
signal ended
## A Corda mudou (valor novo e máximo).
signal corda_changed(value: float, maximum: float)
## A Corda chegou ao máximo (pode ligar).
signal corda_full
## Tentou ligar sem poder (Corda incompleta, Estalo em curso, sem herói).
signal denied

const DATA_PATH: String = "res://assets/data/hora_parada.json"
## Folga das comparações de tempo (a mesma do hero.gd): soma de floats não erra um passo.
const TIME_EPS: float = 1e-6

## A Corda da partida, entre uma sala e outra. -1 = a partida ainda não começou.
static var _carried_corda: float = -1.0

var world: CombatWorld = null
## O visual. null se a sala foi montada sem ele (testes).
var vfx: HoraParadaVfx = null
## Corda agora, de 0 a corda_max.
var corda: float = 0.0
## Quando falso, a tecla não liga a parada (a sala sem poder; testes).
var listens_to_input: bool = true

var _cfg: Dictionary = {}
var _stopped: bool = false
var _elapsed: float = 0.0
var _estalo_active: bool = false
var _reached_left: int = 0
# O caderno: instance_id do inimigo -> {"enemy": Enemy, "damage": float, "order": int}.
var _book: Dictionary = {}
var _marks_made: int = 0


## Liga ao mundo (chame depois de world.fx existir). make_vfx falso monta só a lógica.
func setup(new_world: CombatWorld, make_vfx: bool = true) -> void:
	world = new_world
	_cfg = GameData.load_json(DATA_PATH)
	corda = _carried_corda if _carried_corda >= 0.0 else GameData.num(_cfg, "corda_start", 100.0)
	_carried_corda = corda
	world.enemy_died.connect(_on_enemy_died)
	if make_vfx and world.fx != null:
		vfx = HoraParadaVfx.create(world)
		vfx.manual_clock = true
		vfx.reached.connect(_on_reached)


func _exit_tree() -> void:
	# Troca de sala: tira o visual, descarta o caderno sem dano, Corda como estava.
	abort()


func _input(event: InputEvent) -> void:
	if listens_to_input and InputMap.has_action(&"hora_parada") \
			and event.is_action_pressed(&"hora_parada") and not event.is_echo():
		toggle()


## Liga a parada (com a Corda cheia) ou, se já parou, solta o Estalo agora.
func toggle() -> void:
	if _stopped:
		_release()
		return
	if _estalo_active or world == null or world.hero == null or not world.hero.is_alive() \
			or world.is_riding() or corda < corda_max() - TIME_EPS:
		denied.emit()
		return
	_set_corda(0.0)
	_stopped = true
	_elapsed = 0.0
	if vfx != null:
		vfx.begin_stop()
	started.emit()


## Verdadeiro durante os segundos da parada (não conta o Estalo, em que o tempo já anda).
func is_stopped() -> bool:
	return _stopped


## Verdadeiro do fim da parada até ended: o Estalo ainda está soltando o dano.
func is_estalo_running() -> bool:
	return _estalo_active


## O relógio deste inimigo está parado: pela Hora Parada ou pelo Parado de carta (EnemyStatus).
func is_frozen(enemy: Enemy) -> bool:
	return _stopped or enemy.status.is_stopped()


## Para só este inimigo por seconds: é o Parado do EnemyStatus (não acumula; elite e guardião x 0,4; ao acabar,
## 2,0 s de imunidade; o relógio dele pausa na Hora Parada). Não mexe nos outros. Devolve falso se não pegou.
## A Badalada Muda e o Golpe Arrastado usam (as duas dividem a imunidade).
func freeze_one(enemy: Enemy, seconds: float) -> bool:
	if enemy == null or not is_instance_valid(enemy):
		return false
	return enemy.status.apply_stop(seconds)


## A Corda da partida volta ao começo (partida nova, também depois de morrer).
func reset_run() -> void:
	abort()
	_set_corda(GameData.num(_cfg, "corda_start", 100.0))


## Como reset_run(), sem precisar de uma sala: para o TowerRun entre uma partida e outra.
static func forget_run() -> void:
	_carried_corda = -1.0


## Valor máximo da Corda.
func corda_max() -> float:
	return GameData.num(_cfg, "corda_max", 100.0)


## Põe a Corda num valor (testes e ferramentas de desenvolvimento).
func set_corda(value: float) -> void:
	_set_corda(value)


## Duração da parada, em segundos.
func duration() -> float:
	return GameData.num(_cfg, "duration", 3.0)


## Segundos que faltam para a parada acabar sozinha (0 fora dela).
func time_left() -> float:
	return maxf(0.0, duration() - _elapsed) if _stopped else 0.0


## Anda o visual no relógio real (inclusive na pausa do acerto) e solta os reached.
func advance_vfx(delta: float) -> void:
	if vfx != null:
		vfx.step(delta)


## Anda no relógio do herói: o fim da parada. Devolve a sobra de tempo
## (segundos) se a parada acabou neste passo: o mundo a passa aos inimigos como tempo normal.
func tick(delta: float) -> float:
	if not _stopped:
		return 0.0
	if world.hero == null or not world.hero.is_alive():
		abort()
		return 0.0
	_elapsed += delta
	var duration: float = GameData.num(_cfg, "duration", 3.0)
	if _elapsed < duration - TIME_EPS:
		return 0.0
	var leftover: float = maxf(0.0, _elapsed - duration)
	_release()
	return leftover


## Anota o golpe do herói num inimigo parado: sem dano, sem pausa, sem empurrão.
## O dano é o do Strike, sem cartas; deixa a Marca.
func note(enemy: Enemy, strike: Strike) -> void:
	var key: int = enemy.get_instance_id()
	if not _book.has(key):
		_book[key] = {"enemy": enemy, "damage": 0.0, "order": _marks_made}
		_marks_made += 1
	var entry: Dictionary = _book[key]
	entry["damage"] = float(entry["damage"]) + strike.damage
	enemy.status.set_marked(true)
	enemy.status.log_stopped_damage(strike.damage)
	if vfx != null:
		vfx.mark(enemy)
	marked.emit(enemy)


## Dano guardado agora neste inimigo (0 se não está no caderno).
func noted_damage(enemy: Enemy) -> float:
	var entry: Dictionary = _book.get(enemy.get_instance_id(), {})
	return float(entry.get("damage", 0.0))


## Descarta tudo sem dano: troca de sala ou morte. A Corda fica como estava.
func abort() -> void:
	var was_active: bool = _stopped or _estalo_active
	_stopped = false
	_estalo_active = false
	_reached_left = 0
	_unmark_all()
	_book.clear()
	_marks_made = 0
	_clear_stops()
	if vfx != null and is_instance_valid(vfx):
		vfx.clear()
	if was_active:
		ended.emit()


# O fim da parada: o visual solta o risco e, a cada reached, cai o dano de um alvo.
func _release() -> void:
	_stopped = false
	var targets: Array = _targets_in_order()
	_book_keep_only(targets)
	_estalo_active = true
	_reached_left = targets.size()
	if vfx != null:
		vfx.release(world.hero, targets)
	else:
		# Sala montada sem o visual: não há risco, o dano de todos cai agora.
		for target: Variant in targets:
			_on_reached(target)
	if _estalo_active and _reached_left <= 0:
		# Sem alvo nenhum: não há reached a esperar.
		_finish()


func _targets_in_order() -> Array:
	var entries: Array = _book.values()
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["order"]) < int(b["order"]))
	var targets: Array = []
	for entry: Dictionary in entries:
		var enemy: Variant = entry["enemy"]
		if is_instance_valid(enemy) and (enemy as Enemy).is_alive():
			targets.append(enemy)
	return targets


# Fica no caderno só quem vai receber o Estalo.
func _book_keep_only(targets: Array) -> void:
	for key: Variant in _book.keys():
		var enemy: Variant = (_book[key] as Dictionary)["enemy"]
		if not is_instance_valid(enemy) or not targets.has(enemy):
			_unmark(enemy)
			_book.erase(key)


func _on_reached(enemy: Variant) -> void:
	if not _estalo_active:
		return
	if is_instance_valid(enemy) and enemy is Enemy and (enemy as Enemy).is_alive():
		var entry: Dictionary = _book.get((enemy as Enemy).get_instance_id(), {})
		if not entry.is_empty():
			_book.erase((enemy as Enemy).get_instance_id())
			_hit_with_estalo(enemy as Enemy, float(entry["damage"]))
			_unmark(enemy)
			estalo_pulse.emit(enemy)
	_reached_left -= 1
	if _reached_left <= 0:
		_finish()


# Todo o dano guardado de uma vez, até o teto do alvo (o Vigia: 12% da vida máxima).
func _hit_with_estalo(enemy: Enemy, stored: float) -> void:
	var damage: float = stored
	# Tempo Guardado: o Estalo causa a fração a mais das cartas do herói, arredondada, antes do teto do alvo.
	var bonus: float = world.hero.estalo_bonus_fraction() if world != null and world.hero != null else 0.0
	if bonus > 0.0:
		damage = roundf(damage * (1.0 + bonus))
	var cap: float = _cap_fraction(enemy)
	if cap > 0.0:
		damage = minf(damage, enemy.max_health * cap)
	var strike: Strike = Strike.new()
	# KIND_DOT: sem o som de acerto do herói; quem toca é o pulso do Estalo (time_stop_estalo_pulse).
	strike.kind = Strike.KIND_DOT
	strike.tag = &"estalo"
	strike.shape = Strike.Shape.CIRCLE
	strike.origin = enemy.ground_pos
	strike.reach = 0.0
	strike.damage = damage
	strike.knockback = 0.0
	strike.cancels_telegraph = false
	strike.source = world.hero if world != null else null
	enemy.take_hit(strike)


func _cap_fraction(enemy: Enemy) -> float:
	var cfg: Dictionary = enemy.config
	if cfg.has("estalo_cap_fraction"):
		return GameData.num(cfg, "estalo_cap_fraction")
	var block: Variant = cfg.get("hora_parada", null)
	if block is Dictionary:
		return GameData.num(block, "estalo_cap_fraction_of_max_health", GameData.num(block, "estalo_cap_fraction"))
	return 0.0


# Depois do último reached: estalo_done, o ajuste dos avisos e ended, nesta ordem.
func _finish() -> void:
	_estalo_active = false
	_unmark_all()
	_book.clear()
	_marks_made = 0
	estalo_done.emit()
	var minimum: float = GameData.num(_cfg, "return_min_warning", 0.5)
	for enemy: Enemy in world.enemies.duplicate():
		enemy.stretch_telegraph(minimum)
	world.hold_enemies(GameData.num(_cfg, "return_no_new_warning", 0.3))
	ended.emit()


func _on_enemy_died(enemy: Enemy) -> void:
	if _stopped and not bool(_cfg.get("corda_fills_while_stopped", false)):
		return
	var costs: Dictionary = _cfg.get("enemy_cost", {})
	var cost: float = GameData.num(costs, str(enemy.enemy_id))
	if cost <= 0.0:
		return
	if enemy.is_elite:
		cost *= GameData.num(_cfg, "elite_cost_scale", 3.0)
	_set_corda(corda + GameData.num(_cfg, "corda_per_cost", 1.3) * cost)


func _set_corda(value: float) -> void:
	var maximum: float = corda_max()
	var before: float = corda
	corda = clampf(value, 0.0, maximum)
	_carried_corda = corda
	if is_equal_approx(corda, before):
		return
	corda_changed.emit(corda, maximum)
	if corda >= maximum - TIME_EPS and before < maximum - TIME_EPS:
		corda_full.emit()


# Tira a Marca do inimigo (o dano guardado dele zera junto).
func _unmark(enemy: Variant) -> void:
	if is_instance_valid(enemy) and enemy is Enemy:
		(enemy as Enemy).status.set_marked(false)


func _unmark_all() -> void:
	for entry: Dictionary in _book.values():
		_unmark(entry["enemy"])


# A parada é descartada (sala trocada, herói morto): ninguém fica com o Parado de carta.
func _clear_stops() -> void:
	if world == null or not is_instance_valid(world):
		return
	for enemy: Variant in world.enemies:
		if is_instance_valid(enemy) and enemy is Enemy:
			(enemy as Enemy).status.clear(EnemyStatus.PARADO)
