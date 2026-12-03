class_name Strike
extends RefCounted
## Um golpe: a área que acerta, o dano e o empurrão. Tudo medido no chão, em U.
##
## O herói, os inimigos e os projéteis criam um Strike e o mundo (CombatWorld)
## resolve quem foi acertado. As cartas mudam ou repetem um Strike sem conhecer
## quem o criou (design/combate-e-cartas.md, seções 1 e 3).

enum Shape { ARC, CIRCLE }

const KIND_ATTACK: StringName = &"attack"
const KIND_SPECIAL: StringName = &"special"
const KIND_DODGE: StringName = &"dodge"
const KIND_ENEMY_MELEE: StringName = &"enemy_melee"
const KIND_ENEMY_PROJECTILE: StringName = &"enemy_projectile"

## De onde veio: uma das constantes KIND_.
var kind: StringName = KIND_ATTACK
var shape: Shape = Shape.ARC
## Centro do golpe no chão.
var origin: Vector2 = Vector2.ZERO
## Direção unitária do golpe no chão.
var direction: Vector2 = Vector2.RIGHT
## Alcance do arco ou raio do círculo.
var reach: float = 1.0
var arc_degrees: float = 360.0
var damage: float = 0.0
## Distância que o alvo é empurrado.
var knockback: float = 0.0
## Cancela o anúncio de inimigos comuns.
var cancels_telegraph: bool = false
## Retorno de impacto forte (pausa e tremor maiores).
var heavy: bool = false
## Posição no combo (0, 1, 2) quando kind é KIND_ATTACK; senão -1.
var combo_index: int = -1
## Repetição atrasada: só causa dano e empurrão, não ativa efeitos de cartas.
var is_echo: bool = false
## Quem golpeou (pode ser null).
var source: Actor = null


## Verdadeiro se um alvo redondo de raio target_radius no ponto dado é acertado.
func contains(point: Vector2, target_radius: float = 0.0) -> bool:
	var offset: Vector2 = point - origin
	var distance: float = offset.length()
	if distance - target_radius > reach:
		return false
	if shape == Shape.CIRCLE or distance <= target_radius or arc_degrees >= 360.0:
		return true
	var angle: float = absf(direction.angle_to(offset))
	var slack: float = asin(clampf(target_radius / distance, 0.0, 1.0))
	return angle <= deg_to_rad(arc_degrees) * 0.5 + slack


## Direção do empurrão para um alvo no ponto dado.
func push_direction(point: Vector2) -> Vector2:
	var offset: Vector2 = point - origin
	if offset.length_squared() < 0.0001:
		return direction
	return offset.normalized()


## Cópia independente, para repetir o golpe (cartas de Eco).
func duplicate_strike() -> Strike:
	var copy: Strike = Strike.new()
	copy.kind = kind
	copy.shape = shape
	copy.origin = origin
	copy.direction = direction
	copy.reach = reach
	copy.arc_degrees = arc_degrees
	copy.damage = damage
	copy.knockback = knockback
	copy.cancels_telegraph = cancels_telegraph
	copy.heavy = heavy
	copy.combo_index = combo_index
	copy.is_echo = is_echo
	copy.source = source
	return copy
