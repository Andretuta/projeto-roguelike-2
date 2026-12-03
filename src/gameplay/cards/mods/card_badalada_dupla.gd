extends CombatModifier
## Badalada Dupla (Eco, Especial): a Badalada se repete repete_delay segundos depois, no mesmo
## centro (strike.origin, fixo no começo do ativo: decisão A6), com uma fração do dano.
## Só dano e empurrão no eco: não dispara cartas nem gera outro eco (is_echo). Números em cards.json.

var _repeat_delay: float = 0.0
var _fraction: float = 1.0


func setup(level: int, cfg: Dictionary) -> void:
	var index: int = clampi(level, 1, 3) - 1
	var fractions: Array = cfg.get("repeat_damage_fraction", [1.0])
	_repeat_delay = float(cfg.get("repeat_delay", 0.0))
	_fraction = float(fractions[mini(index, fractions.size() - 1)])


func on_strike_started(hero: Hero, strike: Strike) -> void:
	if strike.kind != Strike.KIND_SPECIAL or strike.is_echo:
		return
	# Nenhuma carta age dentro da Hora Parada (regra do Game Designer, 02/12/2026).
	if hero.world.time_stop != null and hero.world.time_stop.is_stopped():
		return
	var echo: Strike = strike.duplicate_strike()
	echo.is_echo = true
	echo.damage = roundf(strike.damage * _fraction)
	echo.card_id = card_id
	hero.world.schedule_strike(_repeat_delay, echo, true)
