class_name Actor
extends Node2D
## Base do herói e dos inimigos: posição no chão, vida, dano, empurrão e o
## retorno visual do acerto (piscar branco e tremor).
##
## A posição de jogo é ground_pos, em U. A posição do nó na tela é calculada a
## partir dela por Iso; o pivô do nó são os pés (direção de arte, seção 3).

## A vida mudou.
signal health_changed(current: float, maximum: float)
## O ator sofreu dano deste golpe.
signal damaged(actor: Actor, strike: Strike)
## A vida chegou a zero.
signal died(actor: Actor)

## Mundo de combate a que o ator pertence. Preenchido por CombatWorld.
var world: CombatWorld = null
## Raio do corpo no chão: colisão com outros corpos e com golpes do herói.
var body_radius: float = 0.4
var max_health: float = 1.0
var health: float = 1.0
## Piso de vida: enquanto for maior que zero, o dano não leva a vida abaixo dele (mas nunca cura: se a vida já está abaixo, fica onde está).
## A sala vencida põe 1 no herói (dano residual não mata depois da vitória); 0 = sem piso, o normal.
var health_floor: float = 0.0
## Multiplica todo dano que o ator leva. No herói do jam é a misericórdia
## escondida (1 − 0,07 × mortes, até 3 mortes; assets/data/jam.json); nunca
## aparece na tela. 1 = sem mudança.
var damage_taken_scale: float = 1.0
## Para onde o ator olha, no chão.
var facing: Vector2 = Vector2(1.0, 1.0).normalized()
## Posição no chão, em U.
var ground_pos: Vector2 = Vector2.ZERO:
	set(value):
		ground_pos = value
		position = Iso.to_screen(value)

var _flash_left: float = 0.0
var _shake_left: float = 0.0
var _knock_left: float = 0.0
var _knock_velocity: Vector2 = Vector2.ZERO


## Verdadeiro enquanto a vida é maior que zero.
func is_alive() -> bool:
	return health > 0.0


## Avança o ator em delta segundos. Chamado pelo CombatWorld, nunca por _process.
func tick(_delta: float) -> void:
	pass


## Desenha o que fica no chão, abaixo dos personagens: sombra e avisos de golpe.
func draw_ground(_canvas: CanvasItem) -> void:
	pass


## Aplica um golpe. Devolve verdadeiro se causou dano.
func take_hit(strike: Strike) -> bool:
	if not is_alive() or not _can_be_hit(strike):
		return false
	health = maxf(minf(health, health_floor), health - strike.damage * damage_taken_scale)
	_flash_left = _feel("flash_time")
	health_changed.emit(health, max_health)
	damaged.emit(self, strike)
	_on_damaged(strike)
	if health <= 0.0:
		_on_died(strike)
		died.emit(self)
	return true


## Devolve vida, sem passar do máximo.
func heal(amount: float) -> void:
	if amount <= 0.0 or not is_alive() or health >= max_health:
		return
	health = minf(max_health, health + amount)
	health_changed.emit(health, max_health)


## Empurra o ator por uma distância, ao longo de um tempo curto.
func apply_knockback(direction: Vector2, distance: float) -> void:
	var time: float = _feel("knockback_time")
	if distance <= 0.0 or time <= 0.0:
		return
	_knock_left = time
	_knock_velocity = direction.normalized() * (distance / time)


## Altura do meio do corpo acima dos pés, em px (onde nasce a faísca do acerto).
func center_height_px() -> float:
	return 60.0


## Verdadeiro durante o piscar branco do dano.
func is_flashing() -> bool:
	return _flash_left > 0.0


## Deslocamento do tremor do acerto, em px, para o desenho.
func shake_offset() -> Vector2:
	if _shake_left <= 0.0:
		return Vector2.ZERO
	return Vector2(randf_range(-4.0, 4.0), randf_range(-2.0, 2.0))


# Gancho: o golpe pode acertar agora? (invencibilidade)
func _can_be_hit(_strike: Strike) -> bool:
	return true


# Gancho: reação ao dano (empurrão, cancelar anúncio).
func _on_damaged(_strike: Strike) -> void:
	pass


# Gancho: a vida chegou a zero.
func _on_died(_strike: Strike) -> void:
	pass


# Avança os relógios do retorno visual e o empurrão. Usa o tempo real do mundo.
func _tick_feedback(delta: float) -> void:
	_flash_left = maxf(0.0, _flash_left - delta)
	_shake_left = maxf(0.0, _shake_left - delta)
	if _knock_left > 0.0:
		var step: float = minf(delta, _knock_left)
		ground_pos += _knock_velocity * step
		_knock_left -= step


func _feel(key: String) -> float:
	if world == null:
		return 0.0
	return GameData.num(world.feel, key)
