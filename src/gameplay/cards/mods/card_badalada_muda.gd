extends CombatModifier
## Badalada Muda (Pausa, Especial): quem a Badalada acerta fica Parado (o relógio dele para) por
## stop_duration segundos (1,5 / 2,0 / 2,5). O Parado mora no inimigo, no EnemyStatus (src/ai/enemy_status.gd):
## ele não acumula, vale x0,4 em elite e guardião, dá 2,0 s de imunidade quando acaba (a mesma da Golpe Arrastado) e
## pausa na Hora Parada; o aviso pausa, não cancela. A carta só diz quantos segundos (assets/data/enemy_status.json
## tem o resto). Números em cards.json.
## Usa world.time_stop.freeze_one. Sem Hora Parada na sala, não faz nada. Não age dentro da Hora Parada
## (regra do Game Designer, 02/12/2026) e o eco da Badalada Dupla não para ninguém (is_echo): só o golpe do herói.

var _stop_seconds: float = 0.0
# O herói que equipou a carta, visto no último gancho (só para a vista provisória _parados).
var _hero: Hero = null

## Vista provisória {id do inimigo: Enemy} dos que estão Parados, o que o CardFx lia da carta. Sai quando o CardFx passar
## a ler EnemyStatus.changed (Artista Técnico, até 04/12). Montada na hora, a partir do status.
var _parados: Dictionary:
	get:
		return _parados_view()


func setup(level: int, cfg: Dictionary) -> void:
	var index: int = clampi(level, 1, 3) - 1
	var stops: Array = cfg.get("stop_duration", [0.0])
	_stop_seconds = float(stops[mini(index, stops.size() - 1)])


func on_strike_hit(hero: Hero, strike: Strike, victims: Array[Actor]) -> void:
	_hero = hero
	if strike.kind != Strike.KIND_SPECIAL or strike.is_echo:
		return
	var stop: HoraParada = _stop(hero)
	if stop == null or stop.is_stopped():
		return
	for victim: Actor in victims:
		var enemy: Enemy = victim as Enemy
		if enemy == null or not enemy.is_alive():
			continue
		stop.freeze_one(enemy, _stop_seconds)


func _parados_view() -> Dictionary:
	var view: Dictionary = {}
	if _hero == null or not is_instance_valid(_hero) or _hero.world == null:
		return view
	for enemy: Enemy in _hero.world.enemies:
		if enemy.status.is_stopped():
			view[enemy.get_instance_id()] = enemy
	return view


static func _stop(hero: Hero) -> HoraParada:
	var world: CombatWorld = hero.world
	if world == null:
		return null
	return world.time_stop
