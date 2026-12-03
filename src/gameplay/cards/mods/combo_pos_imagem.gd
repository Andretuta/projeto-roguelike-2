extends CombatModifier
## Pós-imagem (combo_pos_imagem, Pressa + Eco; 4ª vaga): depois de começar uma esquiva (fora da Hora Parada), o PRÓXIMO
## golpe de Ataque em até window_after_dodge segundos agenda um eco repeat_delay segundos depois, no mesmo ponto e
## direção, com repeat_damage_fraction do dano (100%: 20 / 20 / 35), is_echo e sem cancelar o aviso do inimigo. Um eco por
## esquiva: o golpe usa a janela. Acumula separado do Golpe em Eco (cadências de 0,35 s e 0,60 s). A janela corre no relógio
## do herói e fica parada na Hora Parada (que também não arma nem dispara). O eco espera a Hora Parada (schedule_strike
## com espera). Números em cards.json. Emite Hero.card_effect (janela_armada, seconds) quando a janela arma.

var _window: float = 0.0
var _delay: float = 0.0
var _fraction: float = 1.0
var _cancels_telegraph: bool = false
var _window_left: float = 0.0


func setup(_level: int, cfg: Dictionary) -> void:
	_window = float(cfg.get("window_after_dodge", 0.0))
	_delay = float(cfg.get("repeat_delay", 0.0))
	_fraction = float(cfg.get("repeat_damage_fraction", 1.0))
	_cancels_telegraph = bool(cfg.get("echo_cancels_telegraph", false))
	_window_left = 0.0


## Segundos que faltam da janela (0,0 = desarmada). Para a tela e os testes.
func window_left() -> float:
	return _window_left


func on_dodge_started(hero: Hero, _origin: Vector2, _direction: Vector2) -> void:
	if _stopped(hero):
		return
	_window_left = _window
	# Um canal só: janela_armada com seconds = duração total (o HUD e o som leem daqui).
	hero.card_effect.emit(card_id, Hero.EFFECT_WINDOW_ARMED, hero.ground_pos, {"seconds": _window})


func tick(hero: Hero, delta: float) -> void:
	if _window_left <= 0.0 or _stopped(hero):
		return
	_window_left = maxf(0.0, _window_left - delta)


func on_strike_started(hero: Hero, strike: Strike) -> void:
	if strike.kind != Strike.KIND_ATTACK or strike.is_echo or _window_left <= 0.0:
		return
	if hero.world == null or _stopped(hero):
		return
	_window_left = 0.0
	var echo: Strike = strike.duplicate_strike()
	echo.is_echo = true
	echo.damage = roundf(strike.damage * _fraction)
	echo.cancels_telegraph = _cancels_telegraph
	echo.card_id = card_id
	hero.world.schedule_strike(_delay, echo, true)


static func _stopped(hero: Hero) -> bool:
	var world: CombatWorld = hero.world
	return world != null and world.time_stop != null and world.time_stop.is_stopped()
