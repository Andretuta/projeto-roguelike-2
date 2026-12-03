extends CombatModifier
## Tempo Guardado (combo_tempo_guardado, Pausa + Eco; 4ª vaga):
##  (1) o dano real que um inimigo sofre ENQUANTO está Parado de carta (golpe do herói de Ataque ou Badalada, não eco, não
##      ferrugem) fica guardado; quando o Parado acaba, ele sofre de novo stopped_damage_echo_fraction desse total
##      (50%, arredondado), uma vez, como KIND_DOT marcado "tempo_guardado" (is_echo: sem som de acerto, sem empurrão, não
##      guarda de novo). Quem morre parado não leva a volta. O golpe que causa o Parado não conta (ele chega antes dele).
##  (2) o Estalo da Hora Parada causa estalo_damage_bonus_fraction a mais (25%), arredondado, antes do teto do Vigia
##      (a HoraParada pergunta ao herói por Hero.estalo_bonus_fraction).
## O Parado mora no EnemyStatus; esta carta só escuta Enemy.damaged e EnemyStatus.changed de cada inimigo da sala.
## Números em cards.json. Emite Hero.card_effect (combo) quando o dano guardado volta.

const TAG: StringName = &"tempo_guardado"

var _echo_fraction: float = 0.0
var _estalo_bonus: float = 0.0
# id do inimigo -> dano real guardado enquanto Parado
var _banked: Dictionary = {}
var _world: CombatWorld = null
var _hero: Hero = null


func setup(_level: int, cfg: Dictionary) -> void:
	_echo_fraction = float(cfg.get("stopped_damage_echo_fraction", 0.0))
	_estalo_bonus = float(cfg.get("estalo_damage_bonus_fraction", 0.0))
	_banked.clear()


func estalo_bonus_fraction() -> float:
	return _estalo_bonus


## Dano guardado agora neste inimigo (0 se nada). Para a tela e os testes.
func banked_damage(enemy: Enemy) -> float:
	return float(_banked.get(enemy.get_instance_id(), 0.0))


func tick(hero: Hero, _delta: float) -> void:
	_hero = hero
	if hero.world != null and hero.world != _world:
		_watch_world(hero.world)


func on_strike_hit(hero: Hero, _strike: Strike, _victims: Array[Actor]) -> void:
	# O combo se liga ao mundo no 1º gancho (o tick só chega no passo seguinte).
	_hero = hero
	if hero.world != null and hero.world != _world:
		_watch_world(hero.world)


func _watch_world(world: CombatWorld) -> void:
	_world = world
	_banked.clear()
	world.enemy_added.connect(_watch_enemy)
	for enemy: Enemy in world.enemies:
		_watch_enemy(enemy)


func _watch_enemy(enemy: Enemy) -> void:
	enemy.damaged.connect(_on_enemy_damaged.bind(enemy))
	enemy.status.changed.connect(_on_status_changed.bind(enemy))


# Esta instância ainda é a do herói? (o baralho cria cartas novas a cada bind; as velhas ficam ouvindo e se calam.)
func _equipped() -> bool:
	return _hero != null and is_instance_valid(_hero) and _hero.modifiers().has(self)


func _on_enemy_damaged(_actor: Actor, strike: Strike, enemy: Enemy) -> void:
	if _echo_fraction <= 0.0 or not _equipped():
		return
	if strike.is_echo or strike.tag == TAG:
		return
	if strike.kind != Strike.KIND_ATTACK and strike.kind != Strike.KIND_SPECIAL:
		return
	if not enemy.status.is_stopped():
		return
	var key: int = enemy.get_instance_id()
	_banked[key] = float(_banked.get(key, 0.0)) + strike.damage * enemy.damage_taken_scale


func _on_status_changed(kind: StringName, stacks: int, _seconds_left: float, enemy: Enemy) -> void:
	if kind != EnemyStatus.PARADO or stacks > 0:
		return
	var key: int = enemy.get_instance_id()
	var banked: float = float(_banked.get(key, 0.0))
	_banked.erase(key)
	if banked <= 0.0 or not _equipped() or not enemy.is_alive():
		return
	var damage: float = roundf(banked * _echo_fraction)
	if damage <= 0.0:
		return
	var back: Strike = Strike.new()
	back.kind = Strike.KIND_DOT
	back.tag = TAG
	back.shape = Strike.Shape.CIRCLE
	back.origin = enemy.ground_pos
	back.reach = 0.0
	back.damage = damage
	back.knockback = 0.0
	back.cancels_telegraph = false
	back.is_echo = true
	back.card_id = card_id
	back.source = _hero
	enemy.take_hit(back)
	_hero.card_effect.emit(card_id, Hero.EFFECT_COMBO, enemy.ground_pos, {"damage": damage, "banked": banked})
