extends CombatModifier
## Instante Perfeito (pausa_esquiva, Pausa · Esquiva): quando um golpe ou projétil inimigo atravessa o herói
## invencível pela esquiva (on_hit_avoided), todos os inimigos vivos da sala ficam Lentos (o relógio anda a
## 1 - slow_fraction) por slow_duration segundos (por nível). Recarga interna de cooldown segundos, no relógio
## do herói (um enxame não dispara várias vezes). Não congela projétil já no ar. Lento mora no EnemyStatus
## (vale a maior lentidão e a maior duração; elite e guardião a 100%). Na Hora Parada nada dispara.
## Emite Hero.card_effect (janela_armada) quando dispara. Números em cards.json.

var _slow_factor: float = 1.0
var _slow_seconds: float = 0.0
var _cooldown: float = 0.0
var _cooldown_left: float = 0.0


func setup(level: int, cfg: Dictionary) -> void:
	var index: int = clampi(level, 1, 3) - 1
	var durations: Array = cfg.get("slow_duration", [0.0])
	_slow_factor = 1.0 - float(cfg.get("slow_fraction", 0.0))
	_slow_seconds = float(durations[mini(index, durations.size() - 1)])
	_cooldown = float(cfg.get("cooldown", 0.0))
	_cooldown_left = 0.0


## Segundos que faltam da recarga interna (0,0 = pronta). Para a tela e os testes.
func cooldown_left() -> float:
	return _cooldown_left


func tick(_hero: Hero, delta: float) -> void:
	_cooldown_left = maxf(0.0, _cooldown_left - delta)


func on_hit_avoided(hero: Hero, _strike: Strike) -> void:
	if _cooldown_left > 0.0 or hero.world == null:
		return
	if hero.world.time_stop != null and hero.world.time_stop.is_stopped():
		return
	_cooldown_left = _cooldown
	var slowed: int = 0
	for enemy: Enemy in hero.world.enemies:
		if enemy.is_alive() and enemy.status.apply_slow(_slow_factor, _slow_seconds):
			slowed += 1
	hero.card_effect.emit(card_id, Hero.EFFECT_WINDOW_ARMED, hero.ground_pos, {
		"seconds": _slow_seconds,
		"factor": _slow_factor,
		"enemies": slowed,
	})
	# A recarga interna começa agora: o HUD lê "seconds" (a duração total) para o anel sob a barra da Esquiva.
	hero.card_effect.emit(card_id, Hero.EFFECT_RECHARGE, hero.ground_pos, {"seconds": _cooldown})
