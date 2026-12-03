class_name Projectile
extends Node2D
## Projétil reto de inimigo (o ponteiro do Atirador). Voa no chão em linha reta e fere o herói ao
## encostar. A esquiva atravessa: se o herói estava invencível, o projétil segue e não volta a
## acertá-lo. Placeholder: traço vermelho de 56x16 px.
##
## Estado único (`phase`): FLYING -> (HIT | STUCK | FALLING | VANISHED) -> `finished`. SÓ no voo ele
## fere: cravado no pilar ou caído no chão não fere (design/inimigos-tiros.md, seção 2.3).
## Como o voo termina vem do tipo do tiro (`configure`, assets/data/enemy_projectiles.json):
##   - no pilar: "stick" crava por `seconds` e some; sem tipo (ou "vanish"), some na hora (o de antes);
##   - no fim do alcance e na borda da sala: "fall" cai por `seconds` e some; sem tipo, some na hora.
## O tipo também traz o rastro: um fio vermelho de até `length_u` atrás da ponta, que vive no
## máximo `max_seconds`.
##
## Tempo: tudo anda só dentro de tick(delta), chamado pelo CombatWorld; com a Hora Parada o mundo
## não chama tick() e o projétil, o rastro, o tempo cravado e a queda congelam juntos. O nascimento
## do tiro é o sinal Enemy.projectile_fired; os sinais daqui são o voo (a posição) e o fim.

## O projétil cravou num pilar (ele não fere mais). Quem escuta: áudio (som de cravar) e efeito.
signal stuck(projectile: Projectile, at: Vector2)
## O projétil chegou ao fim do alcance ou da sala e começou a cair (não fere mais).
signal landed(projectile: Projectile, at: Vector2)
## O projétil acertou o herói (o golpe já foi entregue).
signal hit_hero(projectile: Projectile, strike: Strike)
## O projétil saiu da sala. reason: &"hit", &"range", &"floor" ou &"pillar" (o que terminou o voo).
signal expired(projectile: Projectile, at: Vector2, reason: StringName)

enum Phase { FLYING, STUCK, FALLING, DONE }

const KINDS_PATH: String = "res://assets/data/enemy_projectiles.json"
const REASON_HIT: StringName = &"hit"
const REASON_RANGE: StringName = &"range"
const REASON_FLOOR: StringName = &"floor"
const REASON_PILLAR: StringName = &"pillar"
const _DASH_SIZE_PX: Vector2 = Vector2(56.0, 16.0)

var world: CombatWorld = null
## Verdadeiro quando o projétil acabou e o mundo pode tirá-lo.
var finished: bool = false
var phase: Phase = Phase.FLYING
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
# Tipo do tiro (enemy_projectiles.json); {} = o projétil de antes (some na hora, sem rastro).
var _kind: Dictionary = {}
var _phase_time: float = 0.0
var _phase_total: float = 0.0
var _end_reason: StringName = &""
# Rastro: pontos no chão, do mais velho ao mais novo, cada um com a idade em segundos.
var _trail: Array[Dictionary] = []
var _trail_length: float = 0.0
var _trail_seconds: float = 0.0
var _trail_width: float = 3.0
var _trail_color: Color = Palette.DANGER
# O desenho 3D em 16 direções ({} = o traço vermelho de hoje).
var _model: Dictionary = {}
# Saída pela ponta da arma (só desenho): o deslocamento na tela, em px, da posição real do tiro até a ponta; some ao longo
# de _muzzle_blend_u U de voo. O acerto e o alcance seguem a posição real (ground_pos); isto só move o desenho e o rastro.
var _muzzle_px: Vector2 = Vector2.ZERO
var _muzzle_inset_px: float = 0.0
var _muzzle_blend_u: float = 0.0
var _travelled_u: float = 0.0

static var _kinds: Dictionary = {}
# Desenhos 3D já procurados, por nome do atlas: {"color": Texture2D, "frames": {"d00": {"region", "origin"}}}
# ou {} se não há arquivo (então vale o traço vermelho).
static var _models: Dictionary = {}
const _MODEL_DIRECTIONS: int = 16


## velocity em U/s no chão; radius e max_range em U; height_px é a altura do voo.
func setup(velocity: Vector2, radius: float, damage: float, max_range: float,
		height_px: float, source: Actor) -> void:
	_velocity = velocity
	_radius = radius
	_damage = damage
	_range_left = max_range
	_height_px = height_px
	_source = source


## Aplica o tipo do tiro (a chave de "kinds" em enemy_projectiles.json). Chamar depois do setup().
## Tipo que não existe deixa o projétil como era. Devolve verdadeiro se o tipo existe.
func configure(kind: StringName) -> bool:
	var found: Dictionary = kind_data(kind)
	if found.is_empty():
		return false
	_kind = found
	_height_px = GameData.num(found, "height_px", _height_px)
	var trail: Dictionary = found.get("trail", {})
	_trail_length = GameData.num(trail, "length_u", 0.0)
	_trail_seconds = GameData.num(trail, "max_seconds", 0.0)
	_trail_width = GameData.num(trail, "width_px", 3.0)
	_trail_color = _color_of(str(trail.get("color", "danger")))
	var model: Dictionary = found.get("model", {})
	if model.has("atlas"):
		_model = model_of(str(model["atlas"]), str(model.get("dir", "res://assets/art/projectiles/")))
	var muzzle: Dictionary = found.get("muzzle", {})
	_muzzle_inset_px = GameData.num(muzzle, "inset_px", 0.0)
	_muzzle_blend_u = GameData.num(muzzle, "blend_u", 0.0)
	return true


## Põe a saída do desenho na ponta da arma: tip_px é o deslocamento, na tela e em px, do ponto de voo (o eixo do corpo, na
## altura do tiro) até a ponta da arma. Chamar depois do configure() (o tipo diz o recuo da cabeça do desenho e a distância
## em que ele se junta à trajetória). Só o desenho muda: ground_pos, alcance e acerto ficam como estavam.
func set_muzzle(tip_px: Vector2) -> void:
	_muzzle_px = tip_px
	queue_redraw()


## Deslocamento do desenho agora, em px na tela: a cabeça do ponteiro na ponta da arma no início e zero depois de blend_u U.
func muzzle_now() -> Vector2:
	if _muzzle_px == Vector2.ZERO or _muzzle_blend_u <= 0.0:
		return Vector2.ZERO
	var fade: float = 1.0 - clampf(_travelled_u / _muzzle_blend_u, 0.0, 1.0)
	if fade <= 0.0:
		return Vector2.ZERO
	var head_to_center: Vector2 = Iso.ground_dir_to_screen(_velocity).normalized() * _muzzle_inset_px
	return (_muzzle_px - head_to_center) * fade


## O bloco de um tipo de tiro em enemy_projectiles.json, ou {} se não existe.
static func kind_data(kind: StringName) -> Dictionary:
	if _kinds.is_empty():
		var all: Dictionary = GameData.load_json(KINDS_PATH)
		_kinds = all.get("kinds", {})
	var found: Dictionary = _kinds.get(str(kind), {})
	return found


## O desenho 3D do tiro em 16 direções (atlas "trimmed_atlas_v1" com animations.voo.d00..d15, quadro de 256 px e
## pivô no centro: o centro do ponteiro é a posição de voo), ou {} se o arquivo não existe ou não é válido.
static func model_of(atlas_name: String, dir: String) -> Dictionary:
	if _models.has(atlas_name):
		var known: Dictionary = _models[atlas_name]
		return known
	var found: Dictionary = {}
	var base: String = dir + atlas_name
	if FileAccess.file_exists(base + ".json") and ResourceLoader.exists(base + ".png"):
		var data: Dictionary = GameData.load_json(base + ".json")
		var color: Texture2D = load(base + ".png") as Texture2D
		var listed: Dictionary = EnemyAtlas.parse_animations(data).get("voo", {})
		var frames: Dictionary = {}
		for i: int in _MODEL_DIRECTIONS:
			var list: Array = listed.get("d%02d" % i, [])
			if not list.is_empty():
				frames[i] = list[0]
		if color != null and frames.size() == _MODEL_DIRECTIONS and str(data.get("schema", "")) == EnemyAtlas.SCHEMA:
			var pivot: Array = data.get("pivot_px", [128, 128])
			found = {"color": color, "frames": frames, "pivot": Vector2(float(pivot[0]), float(pivot[1]))}
	_models[atlas_name] = found
	return found


## Libera da memória os desenhos 3D de tiro guardados (a arena do Vigia não usa o ponteiro do Atirador). O próximo
## tiro relê do disco. Devolve quantos saíram.
static func release_models() -> int:
	var count: int = _models.size()
	_models.clear()
	return count


## Qual dos 16 quadros mostra o ponteiro voando para a direção dada no chão: NN = round(ângulo / 22,5°) mod 16.
static func model_frame(ground_direction: Vector2) -> int:
	return posmod(int(roundf(ground_direction.angle() / (TAU / float(_MODEL_DIRECTIONS)))), _MODEL_DIRECTIONS)


## Verdadeiro só enquanto o projétil voa: é o único estado em que ele fere.
func is_dangerous() -> bool:
	return phase == Phase.FLYING and not finished


## Avança o projétil. Chamado pelo CombatWorld.
func tick(delta: float) -> void:
	if finished:
		return
	_age_trail(delta)
	match phase:
		Phase.FLYING:
			_tick_flying(delta)
		Phase.STUCK, Phase.FALLING:
			_phase_time += delta
			if phase == Phase.FALLING:
				modulate.a = 1.0 - clampf(_phase_time / maxf(_phase_total, 0.001), 0.0, 1.0)
			if _phase_time >= _phase_total:
				_leave(_end_reason)
	if _needs_redraw():
		queue_redraw()


func draw_ground(canvas: CanvasItem) -> void:
	GroundDraw.contact_shadow(canvas, ground_pos, _radius, 0.4)


func _draw() -> void:
	var height: float = _height_now()
	_draw_trail(height)
	var muzzle: Vector2 = muzzle_now()
	if not _model.is_empty():
		_draw_model(height, muzzle)
		return
	var direction: Vector2 = Iso.ground_dir_to_screen(_velocity)
	var size: Vector2 = _DASH_SIZE_PX
	draw_set_transform(Vector2(0.0, -height) + muzzle, direction.angle(), Vector2.ONE)
	draw_rect(Rect2(-size.x * 0.5 - 3.0, -size.y * 0.5 - 3.0, size.x + 6.0, size.y + 6.0), Palette.INK)
	var body: Color = Palette.DANGER if phase == Phase.FLYING else Palette.IRON
	draw_rect(Rect2(-size * 0.5, size), body)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# O ponteiro 3D: o quadro da direção do voo, com o centro dele na altura do voo. Cravado, o quadro fica
# na direção em que bateu (a velocidade não muda).
func _draw_model(height: float, muzzle: Vector2 = Vector2.ZERO) -> void:
	var rec: Dictionary = (_model["frames"] as Dictionary)[model_frame(_velocity)]
	var area: Rect2 = rec["region"]
	var origin: Vector2 = rec["origin"]
	var pivot: Vector2 = _model["pivot"]
	var at: Vector2 = Vector2(0.0, -height) + muzzle + origin - pivot
	draw_texture_rect_region(_model["color"] as Texture2D, Rect2(at, area.size), area)


func _tick_flying(delta: float) -> void:
	var from: Vector2 = ground_pos
	var to: Vector2 = from + _velocity * delta
	var blocked: float = world.blocked_fraction(from, to, _radius)
	if blocked <= 1.0:
		to = from.lerp(to, blocked)
	if _try_hit_hero(from, to):
		return
	_travelled_u += from.distance_to(to)
	ground_pos = to
	_range_left -= _velocity.length() * delta
	_add_trail_point()
	if blocked <= 1.0:
		_end_flight(REASON_PILLAR, "on_pillar")
	elif _range_left <= 0.0:
		_end_flight(REASON_RANGE, "on_range_end")
	elif not world.is_inside_floor(to):
		_end_flight(REASON_FLOOR, "on_range_end")


# O voo acabou: cada tipo diz se crava, cai ou some na hora.
func _end_flight(reason: StringName, key: String) -> void:
	var rule: Dictionary = _kind.get(key, {})
	var action: String = str(rule.get("action", "vanish"))
	var seconds: float = GameData.num(rule, "seconds", 0.0)
	_end_reason = reason
	_travelled_u = maxf(_travelled_u, _muzzle_blend_u)  # parado ou caindo, o desenho já está no ponto real
	if action == "stick" and seconds > 0.0:
		phase = Phase.STUCK
		_phase_time = 0.0
		_phase_total = seconds
		# Metal, não vermelho: cravado não fere (regra 2 de design/inimigos-tiros.md).
		world.fx.burst(ground_pos, _height_px, Palette.IRON, 12.0)
		stuck.emit(self, ground_pos)
	elif action == "fall" and seconds > 0.0:
		phase = Phase.FALLING
		_phase_time = 0.0
		_phase_total = seconds
		landed.emit(self, ground_pos)
	else:
		world.fx.burst(ground_pos, _height_px, Palette.DANGER, 22.0)
		_leave(reason)


func _leave(reason: StringName) -> void:
	phase = Phase.DONE
	finished = true
	expired.emit(self, ground_pos, reason)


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
		world.fx.burst(ground_pos, _height_px, Palette.DANGER, 22.0)
		hit_hero.emit(self, strike)
		phase = Phase.DONE
		finished = true
		expired.emit(self, ground_pos, REASON_HIT)
		return true
	_spent = true
	return false


# --- rastro ---

func _add_trail_point() -> void:
	if _trail_length <= 0.0 or _trail_seconds <= 0.0:
		return
	_trail.append({"at": ground_pos, "age": 0.0, "off": muzzle_now()})
	# Corta o que passa de length_u (medido no chão, do ponto mais novo para trás).
	var total: float = 0.0
	var keep_from: int = 0
	for i: int in range(_trail.size() - 1, 0, -1):
		var here: Vector2 = _trail[i]["at"]
		var before: Vector2 = _trail[i - 1]["at"]
		total += here.distance_to(before)
		if total > _trail_length:
			keep_from = i
			break
	if keep_from > 0:
		_trail = _trail.slice(keep_from)


func _age_trail(delta: float) -> void:
	if _trail.is_empty():
		return
	for point: Dictionary in _trail:
		point["age"] = float(point["age"]) + delta
	while not _trail.is_empty() and float(_trail[0]["age"]) > _trail_seconds:
		_trail.pop_front()


func _draw_trail(height: float) -> void:
	if _trail.size() < 2:
		return
	var lift: Vector2 = Vector2(0.0, -height)
	for i: int in range(1, _trail.size()):
		var a: Vector2 = Iso.to_screen(_trail[i - 1]["at"]) - position + lift + (_trail[i - 1].get("off", Vector2.ZERO) as Vector2)
		var b: Vector2 = Iso.to_screen(_trail[i]["at"]) - position + lift + (_trail[i].get("off", Vector2.ZERO) as Vector2)
		var fade: float = 1.0 - clampf(float(_trail[i - 1]["age"]) / maxf(_trail_seconds, 0.001), 0.0, 1.0)
		draw_line(a, b, Palette.alpha(_trail_color, 0.75 * fade), _trail_width)


func _needs_redraw() -> bool:
	return not _trail.is_empty() or phase == Phase.FALLING or (phase == Phase.FLYING and _muzzle_px != Vector2.ZERO
			and _travelled_u < _muzzle_blend_u)


# Altura do desenho agora: a do voo, e na queda desce até o chão.
func _height_now() -> float:
	if phase == Phase.FALLING:
		return _height_px * (1.0 - clampf(_phase_time / maxf(_phase_total, 0.001), 0.0, 1.0))
	return _height_px


func _color_of(text: String) -> Color:
	if text == "danger":
		return Palette.DANGER
	return Color(text)
