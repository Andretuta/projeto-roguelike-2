class_name MeleeEnemy
extends Enemy
## Inimigo de perto (Corda-Curta): chega a attack_distance do herói, para e dá
## uma patada em arco (design/combate-e-cartas.md, seção 2).
## Sem ficha de ataque livre, espera a vez rodeando o herói a wait_distance.
## Arte: as tiras "cordacurta" (ver Enemy). Sem elas, o placeholder: gota cobre
## de 72x112 px com um ponto vermelho no olho.

const _BODY_RADIUS_PX: float = 36.0
const _BODY_HEIGHT: float = 112.0

var _strafe_sign: float = 1.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _seeded: bool = false


func _ready() -> void:
	if not _seeded:
		var qx: int = int(roundf(ground_pos.x * 100.0))
		var qy: int = int(roundf(ground_pos.y * 100.0))
		var base: int = int(GameData.num(config, "seed", 1.0))
		_rng.seed = (base * 1103515245) ^ (qx * 73856093) ^ (qy * 19349663)
		_strafe_sign = 1.0 if _rng.randf() < 0.5 else -1.0


## Troca a semente do sorteio de lado (a sala pode passar a de spawn_rng, como no Vigia).
func reseed(value: int) -> void:
	_rng.seed = value
	_seeded = true
	_strafe_sign = 1.0 if _rng.randf() < 0.5 else -1.0


func _tick_moving(delta: float) -> void:
	var offset: Vector2 = to_hero()
	var distance: float = offset.length()
	var direction: Vector2 = offset / distance if distance > 0.001 else aim_dir
	aim_dir = direction
	facing = direction
	if distance <= _num("attack_distance"):
		if not _try_begin_telegraph():
			_strafe(direction, delta)
		return
	if world.tokens.available(_token()) <= 0 and distance <= _num("wait_distance"):
		_strafe(direction, delta)
		return
	_walk(direction, _num("move_speed"), delta)


func _perform_strike() -> void:
	world.strike_hero(_build_strike())


func warning_points() -> PackedVector2Array:
	if state != State.TELEGRAPH:
		return PackedVector2Array()
	return Iso.sector_points(ground_pos, aim_dir, _num("reach"), _num("arc_degrees"), 0.0, 8)


func _draw_telegraph(canvas: CanvasItem) -> void:
	var reach: float = _num("reach")
	var arc: float = _num("arc_degrees")
	var locked: bool = is_aim_locked()
	GroundDraw.fill_sector(canvas, ground_pos, aim_dir, reach, arc,
			Palette.alpha(Palette.DANGER, 0.16))
	GroundDraw.fill_sector(canvas, ground_pos, aim_dir, reach * telegraph_progress(), arc,
			Palette.alpha(Palette.DANGER, 0.5))
	var edge: Color = Palette.WHITE if locked and _telegraph_blink_on() else Palette.DANGER
	GroundDraw.outline_sector(canvas, ground_pos, aim_dir, reach, arc, edge, 4.0 if locked else 3.0)


func _draw_strike_flash(canvas: CanvasItem) -> void:
	var fade: float = 1.0 - clampf(_state_time / maxf(_num("strike_time"), 0.001), 0.0, 1.0)
	GroundDraw.fill_sector(canvas, ground_pos, aim_dir, _num("reach"), _num("arc_degrees"),
			Palette.alpha(Palette.DANGER, 0.85 * fade))


func _draw_body(color: Color, opacity: float) -> void:
	var points: PackedVector2Array = PackedVector2Array([Vector2(0.0, -_BODY_HEIGHT)])
	var center: Vector2 = Vector2(0.0, -_BODY_RADIUS_PX)
	var start: float = deg_to_rad(-28.0)
	var end: float = deg_to_rad(208.0)
	for i: int in 25:
		var angle: float = lerpf(start, end, float(i) / 24.0)
		points.append(center + Vector2.from_angle(angle) * _BODY_RADIUS_PX)
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, Palette.alpha(Palette.INK, opacity), 4.0)
	var look: Vector2 = Iso.ground_dir_to_screen(facing)
	draw_circle(center + Vector2(look.x * 16.0, -6.0 + look.y * 8.0), 7.0,
			Palette.alpha(Palette.DANGER, opacity))


func _base_color() -> Color:
	return Palette.COPPER


func _body_height_px() -> float:
	return body_height_px if body_height_px > 0.0 else _BODY_HEIGHT


func _build_strike() -> Strike:
	var strike: Strike = Strike.new()
	strike.kind = Strike.KIND_ENEMY_MELEE
	strike.shape = Strike.Shape.ARC
	strike.source = self
	strike.origin = ground_pos
	strike.direction = aim_dir
	strike.reach = _num("reach")
	strike.arc_degrees = _num("arc_degrees")
	strike.damage = roundf(_num("damage"))
	return strike


# Rodeia o herói devagar enquanto espera a vez de atacar.
func _strafe(direction: Vector2, delta: float) -> void:
	var speed: float = _num("move_speed") * _num("strafe_speed_factor", 0.5)
	_walk(direction.orthogonal() * _strafe_sign, speed, delta)
