extends CombatModifier
## Estilhaço (combo_estilhaco, Pausa + Ferrugem; 4ª vaga): um golpe real do herói (Ataque ou Badalada, não eco) em
## inimigo Lento ou Parado consome todas as pilhas de Ferrugem dele e causa damage_per_rust_stack de dano por pilha, de
## uma vez (15 x até 5 = 75). O herói roda o combo por último (Hero.modifiers), então a Badalada Muda ou o Golpe Arrastado
## que acabaram de parar ou frear o alvo, e a Oxidante que acabou de enferrujá-lo, já valem no mesmo golpe.
## Sem Lento ou Parado, ou sem pilhas, não estilhaça (a ferrugem fica). Na Hora Parada não estilhaça. O dano sai como
## KIND_DOT marcado "estilhaco" (sem som de acerto nem empurrão, e não dispara cartas). Números em cards.json.
## Emite Hero.card_effect (combo) com as pilhas e o dano.

const TAG: StringName = &"estilhaco"

var _damage_per_stack: float = 0.0
var _requires_slow_or_stop: bool = true


func setup(_level: int, cfg: Dictionary) -> void:
	_damage_per_stack = float(cfg.get("damage_per_rust_stack", 0.0))
	_requires_slow_or_stop = bool(cfg.get("requires_slow_or_stop", true))


func on_strike_hit(hero: Hero, strike: Strike, victims: Array[Actor]) -> void:
	if strike.is_echo or (strike.kind != Strike.KIND_ATTACK and strike.kind != Strike.KIND_SPECIAL):
		return
	var world: CombatWorld = hero.world
	if world != null and world.time_stop != null and world.time_stop.is_stopped():
		return
	for victim: Actor in victims:
		var enemy: Enemy = victim as Enemy
		if enemy == null or not enemy.is_alive():
			continue
		if enemy.status.stacks(EnemyStatus.FERRUGEM) <= 0:
			continue
		if _requires_slow_or_stop and not enemy.status.is_slowed_or_stopped():
			continue
		var stacks: int = enemy.status.consume_rust()
		if stacks <= 0:
			continue
		var damage: float = _damage_per_stack * float(stacks)
		var shatter: Strike = Strike.new()
		shatter.kind = Strike.KIND_DOT
		shatter.tag = TAG
		shatter.shape = Strike.Shape.CIRCLE
		shatter.origin = enemy.ground_pos
		shatter.reach = 0.0
		shatter.damage = damage
		shatter.knockback = 0.0
		shatter.cancels_telegraph = false
		shatter.is_echo = true
		shatter.card_id = card_id
		shatter.source = hero
		enemy.take_hit(shatter)
		hero.card_effect.emit(card_id, Hero.EFFECT_COMBO, enemy.ground_pos, {"stacks": stacks, "damage": damage})
