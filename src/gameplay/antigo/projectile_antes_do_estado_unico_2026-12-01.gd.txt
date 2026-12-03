class_name Projectile
extends Node2D
## Projétil reto de inimigo (o ponteiro do Atirador). Voa no chão em linha reta,
## fere o herói ao encostar e some no alcance máximo, na borda da sala ou num pilar.
## A esquiva atravessa: se o herói estava invencível, o projétil segue e não
## volta a acertá-lo. Placeholder: traço vermelho de 56x16 px.

const _DASH_SIZE_PX: Vector2 = Vector2(56.0, 16.0)

var world: CombatWorld = null
## Verdadeiro quando o projétil acabou e o mundo pode tirá-lo.
var finished: bool = false
## Posição no chão, em U.
var ground_pos: Vector2 = Vector2.ZERO:
	set(value):
		ground_pos = value
		position = Iso.to_screen(value)

var _velocity: Vector2 = Vector2.ZERO
var _radius: float = 0.25
var _damage: float = 0.0
var _range_left: float = 0.0
var _height_px: float = 80.0
var _source: Actor = null
var _spent: bool = false


## velocity em U/s no chão; radius e max_range em U; height_px é a altura do voo.
func setup(velocity: Vector2, radius: float, damage: float, max_range: float,
		height_px: float, source: Actor) -> void:
	_velocity = velocity
	_radius = radius
	_damage = damage
	_range_left = max_range
	_height_px = height_px
	_source = source


## Avança o projétil. Chamado pelo CombatWorld.
func tick(delta: float) -> void:
	if finished:
		return
	var from: Vector2 = ground_pos
	var to: Vector2 = from + _velocity * delta
	var blocked: float = world.blocked_fraction(from, to, _radius)
	if blocked <= 1.0:
		to = from.lerp(to, blocked)
	if _try_hit_hero(from, to):
		return
	ground_pos = to
	_range_left -= _velocity.length() * delta
	if blocked <= 1.0 or _range_left <= 0.0 or not world.is_inside_floor(to):
		_finish()


func draw_ground(canvas: CanvasItem) -> void:
	GroundDraw.contact_shadow(canvas, ground_pos, _radius, 0.4)


func _draw() -> void:
	var direction: Vector2 = Iso.ground_dir_to_screen(_velocity)
	var size: Vector2 = _DASH_SIZE_PX
	draw_set_transform(Vector2(0.0, -_height_px), direction.angle(), Vector2.ONE)
	draw_rect(Rect2(-size.x * 0.5 - 3.0, -size.y * 0.5 - 3.0, size.x + 6.0, size.y + 6.0), Palette.INK)
	draw_rect(Rect2(-size * 0.5, size), Palette.DANGER)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# Testa o trecho percorrido neste passo, para não atravessar o herói em quadro lento.
func _try_hit_hero(from: Vector2, to: Vector2) -> bool:
	var hero: Hero = world.hero
	if _spent or hero == null or not hero.is_alive():
		return false
	var closest: Vector2 = Geometry2D.get_closest_point_to_segment(hero.ground_pos, from, to)
	if closest.distance_to(hero.ground_pos) > _radius + hero.area_hurt_radius:
		return false
	var strike: Strike = Strike.new()
	strike.kind = Strike.KIND_ENEMY_PROJECTILE
	strike.shape = Strike.Shape.CIRCLE
	strike.source = _source
	strike.origin = closest
	strike.direction = _velocity.normalized()
	strike.reach = _radius
	strike.damage = _damage
	if hero.take_hit(strike):
		ground_pos = closest
		_finish()
		return true
	_spent = true
	return false


func _finish() -> void:
	finished = true
	world.fx.burst(ground_pos, _height_px, Palette.DANGER, 22.0)
