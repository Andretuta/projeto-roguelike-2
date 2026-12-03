extends CombatModifier
## Badalada Oxidante (ferrugem_especial, Ferrugem · Especial): quem a Badalada acerta recebe stacks_on_hit pilhas
## de Ferrugem (3 / 4 / 5 por nível). A ferrugem mora no inimigo, no EnemyStatus (src/ai/enemy_status.gd): teto
## de pilhas, duração, pulso e pausa na Hora Parada são dele (assets/data/enemy_status.json). O dano por pilha é o
## MAIOR entre as cartas de Ferrugem equipadas (Hero.rust_damage_per_stack: com a Lâmina Corroída N3 vira 6),
## nunca a soma. Só o golpe do herói (não o eco), nunca dentro da Hora Parada. Emite Hero.card_effect (pilha).
## Números em cards.json.

var _stacks_on_hit: int = 0
var _damage_per_stack: float = 0.0


func setup(level: int, cfg: Dictionary) -> void:
	var index: int = clampi(level, 1, 3) - 1
	var stacks: Array = cfg.get("stacks_on_hit", [0])
	_stacks_on_hit = int(stacks[mini(index, stacks.size() - 1)])
	_damage_per_stack = float(cfg.get("base_damage_per_stack_per_second", 0.0))


func rust_dps() -> float:
	return _damage_per_stack


func on_strike_hit(hero: Hero, strike: Strike, victims: Array[Actor]) -> void:
	if strike.kind != Strike.KIND_SPECIAL or strike.is_echo:
		return
	var world: CombatWorld = hero.world
	if world != null and world.time_stop != null and world.time_stop.is_stopped():
		return
	var dps: float = hero.rust_damage_per_stack()
	for victim: Actor in victims:
		var enemy: Enemy = victim as Enemy
		if enemy == null or not enemy.is_alive():
			continue
		var stacks: int = enemy.status.apply_rust(_stacks_on_hit, hero, dps)
		hero.card_effect.emit(card_id, Hero.EFFECT_STACK, enemy.ground_pos, {"stacks": stacks})
