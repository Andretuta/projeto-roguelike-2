class_name HudMotion
extends RefCounted
## As contas do HUD em movimento (assets/data/ui_hud_animado.json): a barra de vida com a perda atrasada que escorre, o
## tranco e o clarão ao apanhar e o pulso com vida baixa; a barra da Badalada que esvazia ao usar e varre ao ficar pronta; as
## cargas da Esquiva que enchem e estouram um brilho ao voltar. Só contas e estado: quem desenha é o CombatHud, e nada aqui
## muda o jogo (só lê vida, recarga e cargas). Cada bloco desligado volta ao jeito de antes. Anda por advance_*(delta), no
## mesmo passo do _process do HUD, e por isso rende igual a 60 e a 144 qps. O dono é o [2] Programador de UI e HUD.

const CFG_PATH: String = "res://assets/data/ui_hud_animado.json"
const MAX_PIPS: int = 6

static var _cfg: Dictionary = {}
# As texturas já carregadas: sem guardar a referência, o Godot libera a textura antes do quadro e ela sai branca.
static var _textures: Dictionary = {}

# --- vida
var life_ratio: float = 1.0
var trail_ratio: float = 1.0
var _life_known: bool = false
var _hold_left: float = 0.0
var _drain_rate: float = 0.0
var _draining: bool = false
var _hit_age: float = 999.0
var _clock: float = 0.0
var hits_seen: int = 0

# --- especial
var special_shown: float = 1.0
var _special_target: float = 1.0
var _special_ready: bool = true
var _ready_age: float = 999.0
var _fall_from: float = 1.0
var _fall_t: float = 999.0

# --- cargas da esquiva
var _pip_fill: Array[float] = []
var _pip_age: Array[float] = []
var _last_charges: int = -1
var _dodge_total: float = 0.0
var pips_regained: int = 0

# --- vagas de carta
var _slots_age: float = 999.0


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = GameData.load_json(CFG_PATH)
	return _cfg


static func clear_cache() -> void:
	_cfg = {}


static func block(name: String) -> Dictionary:
	var found: Variant = cfg().get(name, {})
	return found if found is Dictionary else {}


static func num(block_name: String, key: String, fallback: float) -> float:
	return GameData.num(block(block_name), key, fallback)


## O bloco está ligado? Sem a chave, ligado.
static func enabled(block_name: String) -> bool:
	return bool(block(block_name).get("ligado", true))


## Uma chave de sim ou não do bloco (por exemplo vida.moldura): vale só com o bloco ligado.
static func flag(block_name: String, key: String) -> bool:
	return enabled(block_name) and bool(block(block_name).get(key, true))


static func texture(key: String) -> Texture2D:
	var path: String = str(block("texturas").get(key, ""))
	if path == "" or not ResourceLoader.exists(path):
		return null
	if not _textures.has(path):
		_textures[path] = load(path) as Texture2D
	return _textures[path]


# ---------------------------------------------------------------- vida

## Põe a vida mostrada direto em ratio (nova sala, novo herói): sem rastro nem tranco.
func reset_life(ratio: float) -> void:
	life_ratio = clampf(ratio, 0.0, 1.0)
	trail_ratio = life_ratio
	_life_known = true
	_hold_left = 0.0
	_draining = false
	_hit_age = 999.0


## Anda a vida: ratio é vida/vida_máxima. Perdeu vida: o rastro marfim fica onde estava por espera_s e depois escorre até
## a vida em escorre_s; tranco e clarão começam. Ganhou vida: o rastro acompanha.
func advance_life(delta: float, ratio: float) -> void:
	ratio = clampf(ratio, 0.0, 1.0)
	_clock += delta
	if not _life_known:
		reset_life(ratio)
		return
	var lost: bool = ratio < life_ratio - 0.00001
	life_ratio = ratio
	if not enabled("vida"):
		trail_ratio = ratio
		_hit_age = 999.0
		return
	_hit_age += delta
	if lost:
		hits_seen += 1
		_hit_age = 0.0
		_hold_left = num("vida", "espera_s", 0.2)
		_draining = false
		trail_ratio = maxf(trail_ratio, ratio)
		return
	if trail_ratio <= ratio:
		trail_ratio = ratio
		_draining = false
		return
	if _hold_left > 0.0:
		_hold_left -= delta
		if _hold_left > 0.0:
			return
		delta = -_hold_left
		_hold_left = 0.0
	if not _draining:
		_draining = true
		_drain_rate = (trail_ratio - ratio) / maxf(num("vida", "escorre_s", 0.4), 0.001)
	trail_ratio = maxf(ratio, trail_ratio - _drain_rate * delta)
	if trail_ratio <= ratio:
		_draining = false


## O tranco da barra ao apanhar: um deslocamento que treme e some em tranco_s (zero fora do golpe).
func shake_offset() -> Vector2:
	var duration: float = maxf(num("vida", "tranco_s", 0.28), 0.001)
	if not enabled("vida") or _hit_age >= duration:
		return Vector2.ZERO
	var left: float = 1.0 - _hit_age / duration
	var amplitude: float = num("vida", "tranco_px", 7.0) * left * left
	return Vector2(sin(_hit_age * 95.0) * amplitude, cos(_hit_age * 71.0) * amplitude * 0.45)


## O clarão marfim em cima da barra: força de clarao_alfa que apaga em clarao_s.
func flash_alpha() -> float:
	var duration: float = maxf(num("vida", "clarao_s", 0.14), 0.001)
	if not enabled("vida") or _hit_age >= duration:
		return 0.0
	return num("vida", "clarao_alfa", 0.55) * (1.0 - _hit_age / duration)


## Vida abaixo de baixa_abaixo (e ainda viva): o contorno vermelho pulsa devagar.
func is_low() -> bool:
	return enabled("vida") and life_ratio > 0.0 and life_ratio < num("vida", "baixa_abaixo", 0.25)


## A força (0 a pulso_alfa) do contorno que pulsa a cada pulso_s (1,2 s: menos de 1 vez por segundo).
func low_pulse() -> float:
	if not is_low():
		return 0.0
	var wave: float = 0.5 - 0.5 * cos(TAU * _clock / maxf(num("vida", "pulso_s", 1.2), 0.1))
	return num("vida", "pulso_alfa", 0.85) * wave


# ------------------------------------------------------------ especial

## Anda a Badalada: charge é 0 (acabou de usar) a 1 (pronta). Ao usar, a barra esvazia em esvazia_s; ao ficar pronta,
## uma varredura de brilho corre a barra em varredura_s.
func advance_special(delta: float, charge: float) -> void:
	charge = clampf(charge, 0.0, 1.0)
	_ready_age += delta
	var ready_now: bool = charge >= 1.0
	if ready_now and not _special_ready:
		_ready_age = 0.0
	_special_ready = ready_now
	_special_target = charge
	if not enabled("especial"):
		special_shown = charge
		return
	var fall_s: float = maxf(num("especial", "esvazia_s", 0.25), 0.001)
	if charge < special_shown - 0.00001 and _fall_t >= fall_s:
		_fall_from = special_shown
		_fall_t = 0.0
	if _fall_t < fall_s:
		_fall_t += delta
		var k: float = clampf(_fall_t / fall_s, 0.0, 1.0)
		special_shown = maxf(charge, lerpf(_fall_from, charge, OfferMotion.ease_in(k)))
		if _fall_t >= fall_s:
			special_shown = charge
	else:
		special_shown = charge


## Pronta agora?
func special_is_ready() -> bool:
	return _special_ready


## Onde a varredura de brilho está (0 = esquerda da barra, 1 = direita); -1 fora dos varredura_s depois de ficar pronta.
func special_sweep() -> float:
	if not enabled("especial") or not _special_ready:
		return -1.0
	var duration: float = maxf(num("especial", "varredura_s", 0.45), 0.001)
	return _ready_age / duration if _ready_age < duration else -1.0


## O brilho parado da barra pronta (0 a brilho_alfa): sobe com a varredura e fica num pulso lento.
func special_glow() -> float:
	if not enabled("especial") or not _special_ready:
		return 0.0
	var strength: float = num("especial", "brilho_alfa", 0.55)
	var duration: float = maxf(num("especial", "varredura_s", 0.45), 0.001)
	var rise: float = clampf(_ready_age / duration, 0.0, 1.0)
	var wave: float = 0.6 + 0.4 * sin(TAU * _clock / maxf(num("especial", "pulso_s", 1.6), 0.1))
	return strength * rise * wave


## O pulso do contorno de vida baixa de 0 a 1 (sem o alfa): 0 fora da vida baixa.
func low_wave() -> float:
	if not is_low():
		return 0.0
	return 0.5 - 0.5 * cos(TAU * _clock / maxf(num("vida", "pulso_s", 1.2), 0.1))


## O ponteiro do minuto do relógio: o tranco de -pronta_tranco_graus e volta em pronta_tranco_s no instante de ficar pronta.
func special_kick_degrees() -> float:
	var duration: float = maxf(num("relogio", "pronta_tranco_s", 0.12), 0.001)
	if not enabled("especial") or not _special_ready or _ready_age >= duration:
		return 0.0
	return -num("relogio", "pronta_tranco_graus", 3.0) * sin(PI * _ready_age / duration)


## O anel de ouro em volta do mostrador quando a Badalada está pronta: acende e some em pronta_brilho_s (de 1 a 0,25),
## depois respira devagar (pronta_pulso_s, de 0,25 a 0,5). 0 fora de pronta.
func ready_ring_alpha() -> float:
	if not enabled("especial") or not _special_ready:
		return 0.0
	var flash_s: float = maxf(num("relogio", "pronta_brilho_s", 0.45), 0.001)
	if _ready_age < flash_s:
		return lerpf(1.0, 0.25, OfferMotion.smooth(_ready_age / flash_s))
	var wave: float = 0.5 - 0.5 * cos(TAU * (_ready_age - flash_s) / maxf(num("relogio", "pronta_pulso_s", 1.6), 0.1))
	return 0.25 + 0.25 * wave


## A opacidade da cunha: cunha_alfa (0,38) enquanto carrega; pronta, respira junto com o anel de ouro entre cunha_pronta_min
## (0,30) e cunha_pronta_max (0,42) no ciclo de pronta_pulso_s (1,6 s).
func wedge_alpha() -> float:
	var base: float = num("relogio", "cunha_alfa", 0.38)
	if not enabled("especial") or not _special_ready:
		return base
	var flash_s: float = maxf(num("relogio", "pronta_brilho_s", 0.45), 0.001)
	var wave: float = 0.0
	if _ready_age >= flash_s:
		wave = 0.5 - 0.5 * cos(TAU * (_ready_age - flash_s) / maxf(num("relogio", "pronta_pulso_s", 1.6), 0.1))
	return lerpf(num("relogio", "cunha_pronta_min", 0.30), num("relogio", "cunha_pronta_max", 0.42), wave)


## Quanto tempo faz que a Badalada ficou pronta (999 se já estava pronta ao ligar).
func ready_age() -> float:
	return _ready_age


# -------------------------------------------------------------- cargas

## Anda as cargas da Esquiva: max_charges no total, charges prontas e left segundos para a próxima voltar. A que carrega
## enche conforme a recarga corre; a que voltou ganha um estouro (pip_pop) e um brilho (pip_glow).
func advance_dodge(delta: float, max_charges: int, charges: int, left: float) -> void:
	max_charges = clampi(max_charges, 1, MAX_PIPS)
	charges = clampi(charges, 0, max_charges)
	while _pip_fill.size() < max_charges:
		_pip_fill.append(1.0)
		_pip_age.append(999.0)
	for index: int in _pip_age.size():
		_pip_age[index] += delta
	if _last_charges < 0:
		_last_charges = charges
		for index: int in max_charges:
			_pip_fill[index] = 1.0 if index < charges else 0.0
	if charges != _last_charges:
		if charges > _last_charges:
			pips_regained += charges - _last_charges
			for index: int in range(_last_charges, charges):
				if index < _pip_age.size():
					_pip_age[index] = 0.0
		_dodge_total = 0.0
		_last_charges = charges
	_dodge_total = maxf(_dodge_total, left)
	var fill_speed: float = num("cargas", "enche_por_s", 5.0)
	for index: int in max_charges:
		var target: float = 0.0
		if index < charges:
			target = 1.0
		elif index == charges and _dodge_total > 0.0:
			target = clampf(1.0 - left / _dodge_total, 0.0, 0.97)
		if not enabled("cargas"):
			_pip_fill[index] = 1.0 if index < charges else 0.0
		elif target > _pip_fill[index] and index == charges:
			_pip_fill[index] = target
		else:
			_pip_fill[index] = move_toward(_pip_fill[index], target, delta * fill_speed)


## Quanto da carga de índice index está cheia (0 a 1).
func pip_fill(index: int) -> float:
	return _pip_fill[index] if index >= 0 and index < _pip_fill.size() else 0.0


## O estouro da carga que voltou: a escala (1 = normal) em pop_s, subindo a pop_escala e voltando.
func pip_pop(index: int) -> float:
	if not enabled("cargas") or index < 0 or index >= _pip_age.size():
		return 1.0
	var duration: float = maxf(num("cargas", "pop_s", 0.28), 0.001)
	var age: float = _pip_age[index]
	if age >= duration:
		return 1.0
	return 1.0 + (num("cargas", "pop_escala", 1.3) - 1.0) * sin(PI * age / duration)


## O brilho ciano em volta da carga que acabou de voltar (1 ao voltar, apaga em brilho_s).
func pip_glow(index: int) -> float:
	if not enabled("cargas") or index < 0 or index >= _pip_age.size():
		return 0.0
	var duration: float = maxf(num("cargas", "brilho_s", 0.45), 0.001)
	return clampf(1.0 - _pip_age[index] / duration, 0.0, 1.0)


## Quantas cargas o HUD está mostrando.
func pip_count() -> int:
	return _pip_fill.size()


# --------------------------------------------------------------- vagas

## Recomeça a entrada das vagas de carta (uma sala nova).
func start_slots() -> void:
	_slots_age = 0.0


func advance_slots(delta: float) -> void:
	_slots_age += delta


## A entrada da vaga de índice index: 0 (ainda fora) a 1 (no lugar). Cada vaga entra escalona_s depois da anterior.
func slot_entry(index: int) -> float:
	if not enabled("vagas"):
		return 1.0
	var start: float = float(index) * num("vagas", "escalona_s", 0.08)
	return clampf((_slots_age - start) / maxf(num("vagas", "dura_s", 0.35), 0.001), 0.0, 1.0)


## Quanto tempo as vagas levam para entrar (a última chegando), em segundos; 0 com o bloco desligado.
static func slots_seconds(count: int) -> float:
	if not enabled("vagas"):
		return 0.0
	return num("vagas", "dura_s", 0.35) + float(maxi(0, count - 1)) * num("vagas", "escalona_s", 0.08)
