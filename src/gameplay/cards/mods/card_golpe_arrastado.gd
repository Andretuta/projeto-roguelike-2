extends CombatModifier
## Golpe Arrastado (pausa_ataque, Pausa · Ataque): cada golpe de Ataque que acerta deixa o inimigo Lento
## (o relógio dele anda a 1 - slow_fraction) por slow_duration segundos; o 3º golpe da sequência
## (combo_index 2) também o deixa Parado por third_hit_stop_duration segundos. O estado mora no inimigo, no
## EnemyStatus: Lento vale a maior lentidão e a maior duração (100% em elite e guardião); Parado vale x0,4 em
## elite e guardião e dá 2,0 s de imunidade quando acaba (a mesma da Badalada Muda). Eco não aplica, e dentro
## da Hora Parada nada é aplicado nem renovado. Números em cards.json.

var _slow_factor: float = 1.0
var _slow_seconds: float = 0.0
var _third_stop: float = 0.0


func setup(level: int, cfg: Dictionary) -> void:
	var index: int = clampi(level, 1, 3) - 1
	var fractions: Array = cfg.get("slow_fraction", [0.0])
	_slow_factor = 1.0 - float(fractions[mini(index, fractions.size() - 1)])
	_slow_seconds = float(cfg.get("slow_duration", 0.0))
	_third_stop = float(cfg.get("third_hit_stop_duration", 0.0))


func on_strike_hit(hero: Hero, strike: Strike, victims: Array[Actor]) -> void:
	if strike.kind != Strike.KIND_ATTACK or strike.is_echo:
		return
	var stop: HoraParada = hero.world.time_stop if hero.world != null else null
	if stop != null and stop.is_stopped():
		return
	var third: bool = strike.combo_index == 2
	for victim: Actor in victims:
		var enemy: Enemy = victim as Enemy
		if enemy == null or not enemy.is_alive():
			continue
		enemy.status.apply_slow(_slow_factor, _slow_seconds)
		if third and stop != null:
			stop.freeze_one(enemy, _third_stop)
