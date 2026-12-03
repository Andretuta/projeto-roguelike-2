extends CombatModifier

## Badalada Rápida (pressa_especial, Pressa · Especial): cada golpe de Ataque que acerta pelo menos 1 inimigo
## tira cooldown_reduction_per_attack_hit segundos da recarga do Especial, uma vez por golpe (não por inimigo).
## Não conta eco nem golpe na Hora Parada. Emite Hero.card_effect (recarga) com os segundos tirados e o que
## sobrou da recarga, só quando a Badalada estava em recarga. Números em cards.json.

var _reduction: float = 0.0
var _once_per_strike: bool = true
var _last_strike: Strike = null


func setup(level: int, cfg: Dictionary) -> void:
	var index: int = clampi(level, 1, 3) - 1
	var reductions: Array = cfg.get("cooldown_reduction_per_attack_hit", [0.0])
	_reduction = float(reductions[mini(index, reductions.size() - 1)])
	_once_per_strike = bool(cfg.get("once_per_strike", true))
	_last_strike = null


func on_strike_hit(hero: Hero, strike: Strike, victims: Array[Actor]) -> void:
	if strike.kind != Strike.KIND_ATTACK or strike.is_echo or victims.is_empty():
		return
	if hero.world != null and hero.world.time_stop != null and hero.world.time_stop.is_stopped():
		return
	if _once_per_strike and strike == _last_strike:
		return
	_last_strike = strike
	var before: float = hero.special_cooldown_left()
	hero.reduce_special_cooldown(_reduction)
	var taken: float = before - hero.special_cooldown_left()
	if taken > 0.0:
		hero.card_effect.emit(card_id, Hero.EFFECT_RECHARGE, hero.ground_pos, {
			"seconds": taken,
			"cooldown_left": hero.special_cooldown_left(),
		})
