extends CombatModifier

## Golpe em Eco (eco_ataque, Eco · Ataque): cada golpe de Ataque agenda um eco no mesmo ponto
## (strike.origin), repeat_delay segundos depois, com uma fração do dano (repeat_damage_fraction, por nível).
## O eco é is_echo: não dispara cartas nem gera outro eco. Na Hora Parada não agenda eco. Números em cards.json.

var _repeat_delay: float = 0.0
var _fraction: float = 1.0
var _cancels_telegraph: bool = false


func setup(level: int, cfg: Dictionary) -> void:
	var index: int = clampi(level, 1, 3) - 1
	var fractions: Array = cfg.get("repeat_damage_fraction", [1.0])
	_repeat_delay = float(cfg.get("repeat_delay", 0.0))
	_fraction = float(fractions[mini(index, fractions.size() - 1)])
	_cancels_telegraph = bool(cfg.get("echo_cancels_telegraph", false))


func on_strike_started(hero: Hero, strike: Strike) -> void:
	if strike.kind != Strike.KIND_ATTACK or strike.is_echo:
		return
	if hero.world == null:
		return
	if hero.world.time_stop != null and hero.world.time_stop.is_stopped():
		return
	var echo: Strike = strike.duplicate_strike()
	echo.is_echo = true
	echo.damage = roundf(strike.damage * _fraction)
	echo.cancels_telegraph = _cancels_telegraph
	echo.card_id = card_id
	hero.world.schedule_strike(_repeat_delay, echo, true)
