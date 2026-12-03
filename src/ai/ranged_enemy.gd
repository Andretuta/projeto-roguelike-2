class_name RangedEnemy
extends Enemy
## Inimigo de longe (Atirador de Ponteiros): fica entre keep_min e keep_max do
## herói, recua se ele chega a flee_distance e dispara um projétil reto, anunciado
## por uma linha vermelha que segue o herói e trava no fim
## (design/combate-e-cartas.md, seção 2). Fora da tela não atira: aproxima-se.
## Com um pilar na linha de tiro, anda de lado até a linha abrir (seção 6.3).
## Arte: as tiras "atirador" (ver Enemy). Sem elas, o placeholder: retângulo
## ferro de 48x136 px com um ponto vermelho no olho.

const _BODY_SIZE_PX: Vector2 = Vector2(48.0, 136.0)
const _MUZZLE_HEIGHT_PX: float = 84.0

var _shot_left: float = 0.0
var _fleeing: bool = false
var _side_sign: float = 1.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _seeded: bool = false


func _ready() -> void:
	if not _seeded:
		var qx: int = int(roundf(ground_pos.x * 100.0))
		var qy: int = int(roundf(ground_pos.y * 100.0))
		var base: int = int(GameData.num(config, "seed", 1.0))
		_rng.seed = (base * 1103515245) ^ (qx * 73856093) ^ (qy * 19349663)
		_side_sign = 1.0 if _rng.randf() < 0.5 else -1.0


func setup(id: StringName, cfg: Dictionary, spawn_delay: float, start_alerted: bool = true) -> void:
	super.setup(id, cfg, spawn_delay, start_alerted)
	_shot_left = spawn_delay + _num("first_shot_delay")


## Troca a semente do sorteio de lado (a sala pode passar a de spawn_rng, como no Vigia).
func reseed(value: int) -> void:
	_rng.seed = value
	_seeded = true
	_side_sign = 1.0 if _rng.randf() < 0.5 else -1.0


func _tick_always(delta: float) -> void:
	_shot_left = maxf(0.0, _shot_left - delta)


func _tick_moving(delta: float) -> void:
	var offset: Vector2 = to_hero()
	var distance: float = offset.length()
	var direction: Vector2 = offset / distance if distance > 0.001 else aim_dir
	aim_dir = direction
	facing = direction
	if not _is_on_screen():
		_fleeing = false
		_walk(direction, _num("move_speed"), delta)
		return
	var clear_shot: bool = world.ray_length(ground_pos, direction, distance,
			_num("projectile_radius")) >= distance - 0.05
	var in_range: bool = distance <= _num("projectile_range")
	if _shot_left <= 0.0 and clear_shot and in_range and _try_begin_telegraph():
		return
	if _fleeing and distance >= _num("keep_min"):
		_fleeing = false
	elif not _fleeing and distance <= _num("flee_distance"):
		_fleeing = true
	if _fleeing:
		_walk(-direction, _num("move_speed"), delta)
	elif distance > _num("keep_max"):
		_walk(direction, _num("move_speed"), delta)
	elif not clear_shot:
		_walk(direction.orthogonal() * _side_sign, _num("move_speed"), delta)


func _perform_strike() -> void:
	_shot_left = _num("shot_interval")
	var projectile: Projectile = Projectile.new()
	projectile.setup(aim_dir * _num("projectile_speed"), _num("projectile_radius"),
			roundf(_num("damage")), _num("projectile_range"), _MUZZLE_HEIGHT_PX, self)
	# O tipo do tiro (rastro, cravar no pilar, cair no fim): assets/data/enemy_projectiles.json.
	projectile.configure(StringName(str(config.get("projectile_kind", "ponteiro"))))
	# Só desenho: o ponteiro sai da ponta da besta (a posição real, o alcance e o acerto são os de sempre).
	projectile.set_muzzle(_muzzle_tip_px())
	world.add_projectile(projectile, ground_pos)
	projectile_fired.emit(projectile)


# Onde está a ponta da besta, na tela e em px, em relação ao ponto de voo do tiro (o eixo do corpo, a _MUZZLE_HEIGHT_PX de altura).
# Vem de "muzzle_px" do ator em actor_sprites.json (por vista, se e ne; espelhado com o flip e na escala da arte). Sem desenho
# (o retângulo provisório) ou sem o dado: (0, 0), o tiro nasce no eixo como antes.
func _muzzle_tip_px() -> Vector2:
	if _sprite == null:
		return Vector2.ZERO
	var art_pick: Dictionary = EnemyArt.resolve(config, String(enemy_id))
	var table: Dictionary = GameData.actor_sprite(str(art_pick["art"])).get("muzzle_px", {})
	var tip: Variant = table.get(_sprite.shown_side())
	if not (tip is Array) or (tip as Array).size() < 2:
		return Vector2.ZERO
	var from_pivot: Vector2 = Vector2(float((tip as Array)[0]), float((tip as Array)[1]))
	if _sprite.flip_h:
		from_pivot.x = -from_pivot.x
	return from_pivot * art_scale - Vector2(0.0, -_MUZZLE_HEIGHT_PX)


func warning_points() -> PackedVector2Array:
	if state != State.TELEGRAPH or world == null:
		return PackedVector2Array()
	var length: float = world.ray_length(ground_pos, aim_dir, _num("projectile_range"), _num("projectile_radius"))
	return Iso.strip_points(ground_pos, aim_dir, length, _num("projectile_radius"))


func _draw_telegraph(canvas: CanvasItem) -> void:
	var length: float = world.ray_length(ground_pos, aim_dir, _num("projectile_range"),
			_num("projectile_radius"))
	var half_width: float = _num("projectile_radius")
	var locked: bool = is_aim_locked()
	GroundDraw.fill_strip(canvas, ground_pos, aim_dir, length, half_width,
			Palette.alpha(Palette.DANGER, 0.16))
	GroundDraw.fill_strip(canvas, ground_pos, aim_dir, length * telegraph_progress(), half_width,
			Palette.alpha(Palette.DANGER, 0.5))
	var edge: Color = Palette.WHITE if locked and _telegraph_blink_on() else Palette.DANGER
	GroundDraw.outline_strip(canvas, ground_pos, aim_dir, length, half_width, edge,
			4.0 if locked else 3.0)


func _draw_body(color: Color, opacity: float) -> void:
	var size: Vector2 = _BODY_SIZE_PX
	var ink: Color = Palette.alpha(Palette.INK, opacity)
	draw_rect(Rect2(-size.x * 0.5 - 4.0, -size.y - 4.0, size.x + 8.0, size.y + 8.0), ink)
	draw_rect(Rect2(-size.x * 0.5, -size.y, size.x, size.y), color)
	var look: Vector2 = Iso.ground_dir_to_screen(facing)
	draw_circle(Vector2(look.x * 12.0, -size.y + 26.0 + look.y * 6.0), 7.0,
			Palette.alpha(Palette.DANGER, opacity))


func _base_color() -> Color:
	return Palette.IRON


func _body_height_px() -> float:
	return _BODY_SIZE_PX.y
