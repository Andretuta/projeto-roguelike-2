extends CombatModifier
## Lâmina Corroída (Ferrugem, Ataque): cada golpe de ATAQUE que acerta põe pilhas de ferrugem em cada inimigo
## atingido (a Badalada e os ecos não põem: regra do Game Designer, 02/12/2026). A ferrugem mora no inimigo, no
## EnemyStatus (src/ai/enemy_status.gd): ele guarda as pilhas, renova a duração a cada pilha, pulsa e pausa na Hora
## Parada. A carta só aplica as pilhas e diz o dano por pilha por segundo (damage_per_stack_per_second, por nível);
## o dano de cada pulso (DOT, sem som de acerto, sem empurrão, não cria pilha) e os limites (5 pilhas, 4 s, 0,5 s) são
## do status (assets/data/enemy_status.json). Nenhum golpe dentro da Hora Parada põe pilha. Números em cards.json.

var _stacks_per_hit: int = 1
var _damage_per_stack: float = 0.0
## Intervalo entre pulsos (do EnemyStatus). Só leitura, para o CardFx.
var _pulse: float = 0.5
# O herói que equipou a carta, visto no último gancho (só para a vista provisória _rust).
var _hero: Hero = null

## Vista provisória {id do inimigo: {enemy, stacks, time_left, pulse_left}} do que o CardFx lia da carta. Sai quando o
## CardFx passar a ler EnemyStatus.changed e pulsed (Artista Técnico, até 04/12). Montada na hora, a partir do status.
var _rust: Dictionary:
	get:
		return _rust_view()


func setup(level: int, cfg: Dictionary) -> void:
	var index: int = clampi(level, 1, 3) - 1
	var damages: Array = cfg.get("damage_per_stack_per_second", [0.0])
	_damage_per_stack = float(damages[mini(index, damages.size() - 1)])
	_stacks_per_hit = int(cfg.get("stacks_per_hit", 1))
	var rust_cfg: Dictionary = EnemyStatus.table().get("ferrugem", {})
	_pulse = GameData.num(rust_cfg, "pulse_interval", 0.5)


func rust_dps() -> float:
	return _damage_per_stack


func on_strike_hit(hero: Hero, strike: Strike, victims: Array[Actor]) -> void:
	_hero = hero
	if strike.kind != Strike.KIND_ATTACK or strike.is_echo or _world_stopped(hero):
		return
	for victim: Actor in victims:
		var enemy: Enemy = victim as Enemy
		if enemy == null or not enemy.is_alive():
			continue
		var stacks: int = enemy.status.apply_rust(_stacks_per_hit, hero, _damage_per_stack)
		hero.card_effect.emit(card_id, Hero.EFFECT_STACK, enemy.ground_pos, {"stacks": stacks})


func _rust_view() -> Dictionary:
	var view: Dictionary = {}
	if _hero == null or not is_instance_valid(_hero) or _hero.world == null:
		return view
	for enemy: Enemy in _hero.world.enemies:
		var status: EnemyStatus = enemy.status
		if status.stacks(EnemyStatus.FERRUGEM) <= 0:
			continue
		view[enemy.get_instance_id()] = {
			"enemy": enemy,
			"stacks": status.stacks(EnemyStatus.FERRUGEM),
			"time_left": status.seconds_left(EnemyStatus.FERRUGEM),
			"pulse_left": status.rust_pulse_left(),
		}
	return view


static func _world_stopped(hero: Hero) -> bool:
	var world: CombatWorld = hero.world
	return world != null and world.time_stop != null and world.time_stop.is_stopped()
