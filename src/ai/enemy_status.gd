class_name EnemyStatus
extends RefCounted
## Os estados de um inimigo, num dono só (Programador Líder, 02/12/2026; contrato em
## production/fase-2-ordem-de-trabalho.md 7.2b e production/FERRAMENTAS.md). Cada inimigo tem um
## (Enemy.status, nunca nulo). As cartas não guardam estado de inimigo: aplicam aqui.
##
##   Parado   (Badalada Muda, Golpe Arrastado): o relógio dele para. Não acumula (vale o maior restante); ao
##            acabar vêm 'immune_after' segundos de imunidade; elite e guardião ficam parados x 'tough_scale'.
##            O aviso pausa, não cancela (o relógio dele é o time_factor).
##   Lento:   o relógio anda a 'factor'. Vale a maior lentidão e a maior duração; elite e guardião a 100%.
##   Ferrugem: pilhas até 'max_stacks'; cada pilha nova renova a duração; pulsa de 'pulse_interval' em
##            'pulse_interval' com dano = dano por pilha x pilhas x 'pulse_interval'. O dano por pilha é o maior
##            entre as cartas de Ferrugem equipadas (uma tabela só: Hero.rust_damage_per_stack).
##   Marca:   a Hora Parada anota o inimigo (o dano que ele guarda está em damage_logged_while_stopped).
##
## O tempo: tick(delta) anda no relógio do mundo (Enemy.tick), então a Hora Parada e a pausa do acerto
## pausam tudo sozinhas: Lento e Parado não perdem tempo, a Ferrugem congela inteira (não soma, não pulsa).
## No Parado de carta a Ferrugem segue pulsando (o inimigo parado ainda anda no relógio do mundo).
## time_factor() é o fator composto (Hora Parada x Parado x Lento x o fator manual base_factor).
## Números em assets/data/enemy_status.json.

## Mudou um estado: nasceu, renovou, mudou de pilhas ou acabou (acabou: stacks 0 e seconds_left 0,0).
## Não sai todo quadro: a tela lê por pergunta (seconds_left, total, stacks, is_paused).
signal changed(kind: StringName, stacks: int, seconds_left: float)
## A Ferrugem pulsou (antes do dano cair: o dano chega pelo Actor.damaged, como KIND_DOT).
signal pulsed(stacks: int, damage: float)

const PARADO: StringName = &"parado"
const LENTO: StringName = &"lento"
const FERRUGEM: StringName = &"ferrugem"
const MARCA: StringName = &"marca"
const DATA_PATH: String = "res://assets/data/enemy_status.json"
## Tolerância de float nas comparações de tempo (0,07 + 0,08 não dá 0,15 exato).
const TIME_EPS: float = 1e-6

## Fator de tempo manual (o antigo Enemy.time_factor = x: fotos e testes). 1 = normal.
var base_factor: float = 1.0
## Dano que a Hora Parada guardou neste inimigo (zera quando a Marca sai).
var damage_logged_while_stopped: float = 0.0

static var _table: Dictionary = {}

var _enemy: Enemy = null
# tipo -> segundos que faltam (só os tipos com tempo: parado, lento, ferrugem)
var _left: Dictionary = {}
# tipo -> duração da última aplicação (o arco da tela)
var _total: Dictionary = {}
var _slow_factor: float = 1.0
var _immune_left: float = 0.0
var _rust_stacks: int = 0
var _rust_pulse_left: float = 0.0
var _rust_dps: float = 0.0
# Intervalo entre pulsos, pedido às cartas em cada aplicação (não a cada passo: revisão do Diretor Técnico, 02/12).
var _rust_interval: float = 0.5
var _rust_source: Actor = null
var _marked: bool = false


## Tabela de números (lida uma vez).
static func table() -> Dictionary:
	if _table.is_empty():
		_table = GameData.load_json(DATA_PATH)
	return _table


## Esquece a tabela lida (testes que trocam o arquivo).
static func reload() -> void:
	_table = {}


static func _block(block_name: String) -> Dictionary:
	var block: Variant = table().get(block_name, {})
	if block is Dictionary:
		return block
	return {}


## Liga o status ao inimigo dono (Enemy._init). Sem dono, o status só conta tempo e emite sinais.
func bind(enemy: Enemy) -> void:
	_enemy = enemy


# --- aplicar -------------------------------------------------------------------------------------

## Parado por seconds (elite e guardião: x tough_scale). Devolve falso se não pegou: inimigo morto, ou dentro
## da imunidade que vem depois de um Parado. Já parado: vale o maior restante (não acumula).
func apply_stop(seconds: float) -> bool:
	if seconds <= 0.0 or not _alive() or _immune_left > TIME_EPS:
		return false
	if _is_tough():
		seconds *= GameData.num(_block("parado"), "tough_scale", 1.0)
	if seconds <= 0.0:
		return false
	var before: float = float(_left.get(PARADO, 0.0))
	var after: float = maxf(before, seconds)
	_left[PARADO] = after
	if after > before + TIME_EPS:
		_total[PARADO] = after
		changed.emit(PARADO, 1, after)
	return true


## Lento: o relógio anda a factor (0,5 = metade) por seconds. Vale a maior lentidão e a maior duração.
## Devolve falso se não pegou (factor >= 1, inimigo morto).
func apply_slow(factor: float, seconds: float) -> bool:
	if seconds <= 0.0 or factor >= 1.0 - TIME_EPS or not _alive():
		return false
	if _is_tough():
		seconds *= GameData.num(_block("lento"), "tough_scale", 1.0)
	factor = clampf(factor, 0.0, 1.0)
	var before: float = float(_left.get(LENTO, 0.0))
	var strongest: float = factor if before <= TIME_EPS else minf(_slow_factor, factor)
	var after: float = maxf(before, seconds)
	var is_news: bool = before <= TIME_EPS or after > before + TIME_EPS or strongest < _slow_factor - TIME_EPS
	_slow_factor = strongest
	_left[LENTO] = after
	if is_news:
		if after > before + TIME_EPS:
			_total[LENTO] = after
		changed.emit(LENTO, 1, after)
	return true


## Põe pilhas de Ferrugem (as pilhas passam do teto: vale o teto) e renova a duração. source é quem golpeou
## (o herói: o dano do pulso sai em nome dele); dps é o dano por pilha por segundo da carta que aplicou.
## Na Hora Parada não soma. Devolve as pilhas que ficaram.
func apply_rust(added: int, source: Actor = null, dps: float = 0.0) -> int:
	if added <= 0 or not _alive() or is_paused():
		return _rust_stacks
	var block: Dictionary = _block("ferrugem")
	var duration: float = GameData.num(block, "stack_duration", 4.0)
	var first: bool = _rust_stacks <= 0
	if source != null:
		_rust_source = source
	_rust_interval = _pulse_interval(_rust_source)
	if first:
		_rust_pulse_left = _rust_interval
		_rust_dps = 0.0
	_rust_stacks = mini(_rust_stacks + added, int(GameData.num(block, "max_stacks", 5.0)))
	_rust_dps = maxf(_rust_dps, dps)
	_left[FERRUGEM] = duration
	_total[FERRUGEM] = duration
	changed.emit(FERRUGEM, _rust_stacks, duration)
	return _rust_stacks


## Tira a Ferrugem e devolve quantas pilhas tinha (o combo Estilhaço).
func consume_rust() -> int:
	var taken: int = _rust_stacks
	_end_rust()
	return taken


## A Hora Parada anota (ou solta) o inimigo.
func set_marked(on: bool) -> void:
	if on == _marked:
		return
	_marked = on
	if not on:
		damage_logged_while_stopped = 0.0
	changed.emit(MARCA, 1 if on else 0, 0.0)


## Soma o dano que a Hora Parada guardou neste inimigo (o golpe do herói que não feriu).
func log_stopped_damage(amount: float) -> void:
	damage_logged_while_stopped += amount


## Tira um estado agora (sem imunidade: não é o fim natural dele).
func clear(kind: StringName) -> void:
	match kind:
		PARADO:
			_end_timed(PARADO)
		LENTO:
			_end_timed(LENTO)
			_slow_factor = 1.0
		FERRUGEM:
			_end_rust()
		MARCA:
			set_marked(false)


## Tira todos os estados (morte do inimigo).
func clear_all() -> void:
	for kind: StringName in [PARADO, LENTO, FERRUGEM, MARCA]:
		clear(kind)
	_immune_left = 0.0


# --- perguntas -----------------------------------------------------------------------------------

## Segundos que faltam do estado (0,0 sem ele; a Marca não tem tempo).
func seconds_left(kind: StringName) -> float:
	return float(_left.get(kind, 0.0))


## Duração da última aplicação do estado (o arco da tela); 0,0 sem ele.
func total(kind: StringName) -> float:
	return float(_total.get(kind, 0.0)) if _left.has(kind) else 0.0


## Pilhas: as da Ferrugem (1 a 5); 1 nos outros estados ativos; 0 sem o estado.
func stacks(kind: StringName) -> int:
	if kind == FERRUGEM:
		return _rust_stacks
	if kind == MARCA:
		return 1 if _marked else 0
	return 1 if _left.has(kind) else 0


func is_active(kind: StringName) -> bool:
	return stacks(kind) > 0


## Verdadeiro durante a Hora Parada: os temporizadores não andam.
func is_paused() -> bool:
	if _enemy == null or not is_instance_valid(_enemy):
		return false
	var world: CombatWorld = _enemy.world
	return world != null and world.time_stop != null and world.time_stop.is_stopped()


func is_stopped() -> bool:
	return _left.has(PARADO)


func is_slowed_or_stopped() -> bool:
	return _left.has(PARADO) or _left.has(LENTO)


## Segundos que faltam para o próximo pulso da Ferrugem (0,0 sem Ferrugem). Só leitura, para o CardFx provisório.
func rust_pulse_left() -> float:
	return _rust_pulse_left if _rust_stacks > 0 else 0.0


## Segundos de imunidade ao Parado que ainda faltam (0,0 fora dela).
func immune_left() -> float:
	return _immune_left


## O fator de tempo composto: 0 na Hora Parada ou Parado; senão o do Lento (e o manual base_factor).
func time_factor() -> float:
	if _left.has(PARADO) or is_paused():
		return 0.0
	if _left.has(LENTO):
		return minf(base_factor, _slow_factor)
	return base_factor


# --- relógio -------------------------------------------------------------------------------------

## Anda delta segundos no relógio do mundo (Enemy.tick, no fim do passo do inimigo).
func tick(delta: float) -> void:
	if delta <= 0.0:
		return
	if not _alive():
		clear_all()
		return
	if is_paused():
		return
	_tick_immunity(delta)
	_tick_timed(PARADO, delta)
	_tick_timed(LENTO, delta)
	_tick_rust(delta)


func _tick_immunity(delta: float) -> void:
	if _immune_left > 0.0:
		_immune_left = maxf(0.0, _immune_left - delta)
		if _immune_left <= TIME_EPS:
			_immune_left = 0.0


func _tick_timed(kind: StringName, delta: float) -> void:
	if not _left.has(kind):
		return
	var left: float = float(_left[kind]) - delta
	if left > TIME_EPS:
		_left[kind] = left
		return
	_end_timed(kind)
	if kind == LENTO:
		_slow_factor = 1.0
	elif kind == PARADO:
		_immune_left = GameData.num(_block("parado"), "immune_after", 0.0)


func _end_timed(kind: StringName) -> void:
	if not _left.has(kind):
		return
	_left.erase(kind)
	_total.erase(kind)
	changed.emit(kind, 0, 0.0)


func _tick_rust(delta: float) -> void:
	if _rust_stacks <= 0:
		return
	# O intervalo entre pulsos pode ser menor (combo Fricção); o dano de cada pulso segue o intervalo base da tabela.
	var base_interval: float = GameData.num(_block("ferrugem"), "pulse_interval", 0.5)
	var interval: float = _rust_interval
	var life: float = float(_left.get(FERRUGEM, 0.0))
	# Só o tempo que a pilha ainda vive neste passo: o pulso que cai no fim da pilha não se perde.
	_rust_pulse_left -= minf(delta, life)
	while _rust_pulse_left <= TIME_EPS and _alive():
		_rust_pulse(base_interval)
		if _rust_stacks <= 0:
			return
		_rust_pulse_left += interval
	life -= delta
	if life <= TIME_EPS or not _alive():
		_end_rust()
	else:
		_left[FERRUGEM] = life


# Intervalo entre pulsos da Ferrugem: o da tabela, ou o menor que as cartas de quem aplicou pedem (Hero.rust_pulse_interval).
func _pulse_interval(source: Actor) -> float:
	var interval: float = GameData.num(_block("ferrugem"), "pulse_interval", 0.5)
	if source != null and is_instance_valid(source) and source.has_method(&"rust_pulse_interval"):
		var asked: float = float(source.call(&"rust_pulse_interval"))
		if asked > 0.0:
			interval = minf(interval, asked)
	return interval


# Pulso de ferrugem: dano de tipo DOT (sem som de acerto, sem empurrão, sem pausa), marcado como eco (não cria
# pilha nem dispara cartas), em nome de quem aplicou.
func _rust_pulse(interval: float) -> void:
	var per_stack: float = _rust_dps
	if _rust_source != null and is_instance_valid(_rust_source) and _rust_source.has_method(&"rust_damage_per_stack"):
		per_stack = maxf(per_stack, float(_rust_source.call(&"rust_damage_per_stack")))
	var count: int = _rust_stacks
	var damage: float = per_stack * float(count) * interval
	pulsed.emit(count, damage)
	if _enemy == null or not is_instance_valid(_enemy):
		return
	var strike: Strike = Strike.new()
	strike.source = _rust_source if _rust_source != null and is_instance_valid(_rust_source) else null
	strike.origin = _enemy.ground_pos
	strike.kind = Strike.KIND_DOT
	strike.damage = damage
	strike.knockback = 0.0
	strike.is_echo = true
	_enemy.take_hit(strike)


func _end_rust() -> void:
	var was_on: bool = _rust_stacks > 0 or _left.has(FERRUGEM)
	_rust_stacks = 0
	_rust_dps = 0.0
	_rust_pulse_left = 0.0
	_rust_source = null
	_left.erase(FERRUGEM)
	_total.erase(FERRUGEM)
	if was_on:
		changed.emit(FERRUGEM, 0, 0.0)


func _alive() -> bool:
	return _enemy == null or not is_instance_valid(_enemy) or _enemy.is_alive()


# Elite (friso dourado) e guardião (chefe, marca "guardian" no config) contam como duros.
func _is_tough() -> bool:
	if _enemy == null or not is_instance_valid(_enemy):
		return false
	return _enemy.is_elite or bool(_enemy.config.get("guardian", false))
