class_name Hero
extends Actor
## O herói: movimento, combo de 3 golpes, especial "Badalada" e esquiva.
##
## Implementa design/combate-e-cartas.md, seção 1. Todos os números vêm de
## assets/data/combat_hero.json. As cartas de poder entram por equip_modifier()
## (veja CombatModifier): elas mudam os números de cada ação e reagem aos golpes.
##
## Estados e transições:
##   FREE    -> ATTACK  (comando de ataque, ou botão segurado)
##   FREE    -> SPECIAL (comando do especial, com a recarga zerada)
##   FREE, ATTACK, SPECIAL -> DODGE (comando de esquiva com carga; corta qualquer fase)
##   ATTACK, SPECIAL, DODGE -> FREE (fim da ação)
##   qualquer -> DEAD   (vida em zero)
## Um comando dado até input_buffer segundos antes de poder ser usado fica guardado.

## Um golpe atravessou o herói durante a invencibilidade da esquiva.
signal hit_avoided(strike: Strike)
## O herói começou uma esquiva em origin, na direção dada.
signal dodged(origin: Vector2, direction: Vector2)

enum State { FREE, ATTACK, SPECIAL, DODGE, DEAD }

const _BUFFER_NONE: StringName = &""
const _BUFFER_ATTACK: StringName = &"attack"
const _BUFFER_SPECIAL: StringName = &"special"
const _BUFFER_DODGE: StringName = &"dodge"
const _MOVE_DEADZONE: float = 0.1
const _TRAIL_TIME: float = 0.28
const _TRAIL_SPACING: float = 0.03
const _BODY_HEIGHT_PX: float = 144.0
const _BODY_HALF_WIDTH_PX: float = 24.0
const _OUTLINE_PX: float = 4.0
## Duração da tira "morte", quando ela existir.
const _DEATH_ANIM_TIME: float = 0.8

## De onde vêm os comandos. O jogo usa PlayerInputSource.
var input_source: HeroInputSource = HeroInputSource.new()
var state: State = State.FREE
## Folga do herói contra áreas de golpe dos inimigos.
var area_hurt_radius: float = 0.1

var _hero_cfg: Dictionary = {}
var _attack_cfg: Dictionary = {}
var _special_cfg: Dictionary = {}
var _dodge_cfg: Dictionary = {}
var _slots: Dictionary = {}
var _action: Dictionary = {}
var _action_time: float = 0.0
var _strike: Strike = null
var _struck: Array[Actor] = []
var _combo_index: int = 0
var _combo_left: float = 0.0
var _buffer: StringName = _BUFFER_NONE
var _buffer_left: float = 0.0
var _special_cd_left: float = 0.0
var _special_cd_total: float = 1.0
var _dodge_charges: int = 1
var _dodge_recharge_left: float = 0.0
var _dodge_dir: Vector2 = Vector2.ZERO
var _hurt_invulnerable_left: float = 0.0
var _trail: Array[Dictionary] = []
var _trail_gap: float = 0.0
var _dead_time: float = 0.0
var _is_moving: bool = false
# O desenho com a arte do herói; null enquanto ela não existe (vale a cápsula).
var _sprite: ActorSprite = null
static var _shadow_texture: GradientTexture2D = null
var _anim_clock: float = 0.0
var _run_clock: float = 0.0
# Luz da sala no desenho (ActorLighting), lida uma vez por sala.
var _room_lights: Array[Dictionary] = []
var _lights_room_id: int = 0


## Carrega os números do herói. cfg é o conteúdo de combat_hero.json.
func setup(cfg: Dictionary) -> void:
	_hero_cfg = cfg.get("hero", {})
	_attack_cfg = cfg.get("attack", {})
	_special_cfg = cfg.get("special", {})
	_dodge_cfg = cfg.get("dodge", {})
	max_health = GameData.num(_hero_cfg, "max_health", 100.0)
	health = max_health
	body_radius = GameData.num(_hero_cfg, "body_radius", 0.35)
	area_hurt_radius = GameData.num(_hero_cfg, "area_hurt_radius", 0.1)
	_dodge_charges = max_dodge_charges()


func _ready() -> void:
	_sprite = ActorSprite.make("heroi")
	if _sprite != null:
		_sprite.name = "Sprite"
		add_child(_sprite)
		_update_sprite()


## Equipa uma carta numa vaga (CombatModifier.SLOT_*). A carta antiga da vaga sai.
## Com null, a vaga fica vazia.
func equip_modifier(slot: StringName, modifier: CombatModifier) -> void:
	if modifier == null:
		_slots.erase(slot)
	else:
		_slots[slot] = modifier
	_dodge_charges = mini(_dodge_charges, max_dodge_charges())


## Tira todas as cartas (morrer zera as cartas).
func clear_modifiers() -> void:
	_slots.clear()
	_dodge_charges = mini(_dodge_charges, max_dodge_charges())


## As cartas equipadas.
func modifiers() -> Array[CombatModifier]:
	var list: Array[CombatModifier] = []
	for slot: Variant in _slots:
		var modifier: CombatModifier = _slots[slot]
		list.append(modifier)
	return list


## Recarga do especial: 0 = pronto, 1 = acabou de usar.
func special_cooldown_ratio() -> float:
	return clampf(_special_cd_left / maxf(_special_cd_total, 0.001), 0.0, 1.0)


## Segundos que faltam para o especial.
func special_cooldown_left() -> float:
	return _special_cd_left


## Tira segundos da recarga do especial (carta Corda Cheia).
func reduce_special_cooldown(seconds: float) -> void:
	_special_cd_left = maxf(0.0, _special_cd_left - seconds)


## Cargas de esquiva prontas agora.
func dodge_charges() -> int:
	return _dodge_charges


## Máximo de cargas de esquiva, já com as cartas.
func max_dodge_charges() -> int:
	return maxi(1, int(GameData.num(_spec_for(Strike.KIND_DODGE, _dodge_cfg), "charges", 1.0)))


## Verdadeiro se nenhum golpe pode ferir o herói agora.
func is_invulnerable() -> bool:
	return _hurt_invulnerable_left > 0.0 or _is_dodge_invulnerable()


## Verdadeiro durante a esquiva: o herói atravessa inimigos.
func passes_through_bodies() -> bool:
	return state == State.DODGE


func center_height_px() -> float:
	return _BODY_HEIGHT_PX * 0.5


## Altura do corpo em px (para saber se um objeto de frente cobre o herói).
func body_height_px() -> float:
	return _BODY_HEIGHT_PX


## Troca de origem (cena de subida): o herói passa a estar em new_ground e o
## rastro da esquiva vai junto pelo mesmo vetor, para nada pular na tela.
func move_origin(new_ground: Vector2) -> void:
	var offset: Vector2 = new_ground - ground_pos
	for ghost: Dictionary in _trail:
		var at: Vector2 = ghost["at"]
		ghost["at"] = at + offset
	ground_pos = new_ground


## Lê os comandos sem avançar o herói. O mundo chama isto na pausa do acerto,
## para um clique dado durante a pausa não se perder.
func capture_input() -> void:
	if state != State.DEAD:
		_update_buffer(input_source.read(self))


func tick(delta: float) -> void:
	_tick_feedback(delta)
	_tick_trail(delta)
	queue_redraw()
	_anim_clock += delta
	if state == State.DEAD:
		_dead_time += delta
		_update_sprite()
		_light_from_room()
		return
	var command: HeroInput = input_source.read(self)
	_tick_timers(delta)
	_update_buffer(command)
	if _buffer == _BUFFER_DODGE and state != State.DODGE and _dodge_charges > 0:
		_start_dodge(command)
	match state:
		State.FREE:
			_tick_free(command, delta)
		State.ATTACK, State.SPECIAL:
			_tick_action(delta)
		State.DODGE:
			_tick_dodge(delta)
	_run_clock = _run_clock + delta if state == State.FREE and _is_moving else 0.0
	_update_sprite()
	_light_from_room()


func draw_ground(canvas: CanvasItem) -> void:
	for ghost: Dictionary in _trail:
		var fade: float = 1.0 - float(ghost["age"]) / _TRAIL_TIME
		var at: Vector2 = ghost["at"]
		GroundDraw.fill_circle(canvas, at, body_radius * 1.2,
				Palette.alpha(Palette.TIME_CYAN, 0.45 * fade))
	if _sprite != null and _sprite.is_lit():
		# Sombra de contato macia (degradê), mais escura logo sob os pés, e a
		# projetada também macia, para o lado oposto ao da luz.
		var strength: float = world.shadow_strength(ground_pos) if world != null else 1.0
		_soft_shadow(canvas, ground_pos, body_radius * 2.0, 0.7)
		_soft_shadow(canvas, ground_pos, body_radius * 1.0, 0.75)
		if world != null:
			var cast: Vector2 = world.light_cast(ground_pos)
			_soft_shadow(canvas, ground_pos + cast * 0.55, body_radius * 1.5, 0.28 * strength)
			_soft_shadow(canvas, ground_pos + cast, body_radius * 1.1, 0.16 * strength)
	else:
		GroundDraw.contact_shadow(canvas, ground_pos, body_radius * 1.25)
		if world != null:
			GroundDraw.cast_shadow(canvas, ground_pos, body_radius * 1.25, world.light_cast(ground_pos),
					0.3 * world.shadow_strength(ground_pos))
	if state == State.SPECIAL and _strike == null:
		var radius: float = GameData.num(_action, "radius")
		var progress: float = _action_time / maxf(GameData.num(_action, "windup"), 0.001)
		GroundDraw.fill_circle(canvas, ground_pos, radius * clampf(progress, 0.0, 1.0),
				Palette.alpha(Palette.IVORY, 0.18))
		GroundDraw.outline_circle(canvas, ground_pos, radius, Palette.alpha(Palette.TIME_CYAN, 0.7))


## Luz da sala no desenho do herói a partir de uma lista de fontes já pronta
## (o formato de ActorLighting.collect).
func light_from(sources: Array[Dictionary]) -> void:
	if _sprite != null:
		_sprite.set_lights(sources, ground_pos)


# A cada quadro: as luzes da sala atual (ActorLighting, só o que o cenário tem de
# público) no mapa de normais do herói. O herói busca sozinho; o CombatWorld não
# precisa chamar nada.
func _light_from_room() -> void:
	if _sprite == null or not _sprite.is_lit() or world == null:
		return
	var scenery: RoomScenery = world.kit_scenery()
	var room_id: int = scenery.get_instance_id() if scenery != null else 0
	if room_id != _lights_room_id:
		_lights_room_id = room_id
		_room_lights = ActorLighting.collect(scenery)
	_sprite.set_lights(_room_lights, ground_pos)


# Mancha de sombra macia no chão: elipse 2:1 de raio radius (U), tinta com borda
# em degradê, uma chamada de desenho.
func _soft_shadow(canvas: CanvasItem, at: Vector2, radius: float, opacity: float) -> void:
	if _shadow_texture == null:
		var gradient: Gradient = Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		_shadow_texture = GradientTexture2D.new()
		_shadow_texture.gradient = gradient
		_shadow_texture.fill = GradientTexture2D.FILL_RADIAL
		_shadow_texture.fill_from = Vector2(0.5, 0.5)
		_shadow_texture.fill_to = Vector2(1.0, 0.5)
		_shadow_texture.width = 64
		_shadow_texture.height = 64
	var size: Vector2 = Vector2(radius * Iso.UNIT_PX * 2.0, radius * Iso.UNIT_PX)
	canvas.draw_texture_rect(_shadow_texture, Rect2(Iso.to_screen(at) - size * 0.5, size), false,
			Palette.alpha(Palette.INK, clampf(opacity, 0.0, 1.0)))


func _draw() -> void:
	if _sprite != null:
		# Com a arte, este nó só desenha a marca da mira no chão, por baixo dela.
		if state != State.DEAD:
			_draw_aim_marker()
		return
	if state == State.DEAD:
		_draw_dead()
		return
	_draw_aim_marker()
	var lean: float = 0.0
	var stretch: Vector2 = Vector2.ONE
	var top: Color = Palette.IVORY
	var bottom: Color = Palette.NAVY
	if state == State.DODGE:
		lean = 0.45 * signf(Iso.ground_dir_to_screen(_dodge_dir).x)
		stretch = Vector2(1.1, 0.8)
		top = Palette.TIME_GLOW
	elif state == State.ATTACK or state == State.SPECIAL:
		var screen_dir: Vector2 = Iso.ground_dir_to_screen(facing)
		lean = 0.18 * screen_dir.x
		stretch = Vector2(1.05, 0.96)
	elif _is_moving:
		stretch = Vector2(1.0, 1.0 + 0.03 * sin(world.sim_time * 18.0))
	if is_flashing():
		top = Palette.WHITE
		bottom = Palette.WHITE
	var blink: bool = _hurt_invulnerable_left > 0.0 and fmod(_hurt_invulnerable_left, 0.1) > 0.05
	var opacity: float = 0.45 if blink else 1.0
	draw_set_transform(shake_offset(), lean, stretch)
	_draw_capsule(Palette.alpha(top, opacity), Palette.alpha(bottom, opacity))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# Escolhe a animação e o quadro pelo estado do herói. Os golpes e a esquiva
# seguem os tempos dos dados (preparo, ativo, recuperação; duração): o quadro
# "ativo" da arte aparece exatamente enquanto o golpe acerta.
func _update_sprite() -> void:
	if _sprite == null:
		return
	_sprite.position = shake_offset()
	_sprite.rotation = 0.0
	_sprite.set_flash(is_flashing())
	var blink: bool = _hurt_invulnerable_left > 0.0 and fmod(_hurt_invulnerable_left, 0.1) > 0.05
	_sprite.set_opacity(0.45 if blink else 1.0)
	_sprite.set_glow(Palette.TIME_GLOW, 0.3 if _is_dodge_invulnerable() else 0.0)
	match state:
		State.DEAD:
			if _sprite.has("morte"):
				_sprite.play_span("morte", _dead_time / _DEATH_ANIM_TIME, facing)
			else:
				# Sem a tira "morte": a pose parada tomba e apaga, como o placeholder.
				var fall: float = clampf(_dead_time / 0.35, 0.0, 1.0)
				_sprite.play_span("idle", 0.0, facing)
				_sprite.rotation = fall * PI * 0.5 * (-1.0 if _sprite.flip_h else 1.0)
				_sprite.set_opacity(lerpf(1.0, 0.55, fall))
		State.DODGE:
			_sprite.play_span("esquiva", _action_time / maxf(GameData.num(_action, "duration"), 0.001),
					_dodge_dir)
		State.ATTACK:
			_sprite.play_phases("ataque%d" % (int(GameData.num(_action, "combo_index")) + 1),
					GameData.num(_action, "windup"), GameData.num(_action, "active"),
					GameData.num(_action, "recovery"), _action_time, facing)
		State.SPECIAL:
			_sprite.play_phases("especial", GameData.num(_action, "windup"),
					GameData.num(_action, "active"), GameData.num(_action, "recovery"), _action_time, facing)
		_:
			if _is_moving:
				_sprite.play_clock("corrida", _run_clock, facing)
			else:
				_sprite.play_clock("idle", _anim_clock, facing)


# Triângulo ciano no chão, apontando para onde o herói olha.
func _draw_aim_marker() -> void:
	var side: Vector2 = facing.orthogonal() * 0.22
	var tip: Vector2 = Iso.to_screen(facing * 1.25)
	var base_a: Vector2 = Iso.to_screen(facing * 0.8 + side)
	var base_b: Vector2 = Iso.to_screen(facing * 0.8 - side)
	draw_colored_polygon(PackedVector2Array([tip, base_a, base_b]), Palette.TIME_CYAN)
	draw_polyline(PackedVector2Array([tip, base_a, base_b, tip]), Palette.INK, 2.0)


# Cápsula de 48x144 px: metade de cima marfim, metade de baixo azul-marinho.
func _draw_capsule(top: Color, bottom: Color) -> void:
	var r: float = _BODY_HALF_WIDTH_PX
	var h: float = _BODY_HEIGHT_PX
	var o: float = _OUTLINE_PX
	var ink: Color = Palette.alpha(Palette.INK, top.a)
	draw_circle(Vector2(0.0, -h + r), r + o, ink)
	draw_circle(Vector2(0.0, -r), r + o, ink)
	draw_rect(Rect2(-r - o, -h + r, (r + o) * 2.0, h - r * 2.0), ink)
	draw_circle(Vector2(0.0, -r), r, bottom)
	draw_rect(Rect2(-r, -h * 0.5, r * 2.0, h * 0.5 - r), bottom)
	draw_circle(Vector2(0.0, -h + r), r, top)
	draw_rect(Rect2(-r, -h + r, r * 2.0, h * 0.5 - r), top)


func _draw_dead() -> void:
	var fall: float = clampf(_dead_time / 0.35, 0.0, 1.0)
	draw_set_transform(Vector2.ZERO, fall * PI * 0.5, Vector2(1.0, lerpf(1.0, 0.7, fall)))
	var fade: float = lerpf(1.0, 0.55, fall)
	_draw_capsule(Palette.alpha(Palette.IVORY, fade), Palette.alpha(Palette.NAVY, fade))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _can_be_hit(strike: Strike) -> bool:
	if _is_dodge_invulnerable():
		hit_avoided.emit(strike)
		for modifier: CombatModifier in modifiers():
			modifier.on_hit_avoided(self, strike)
		return false
	return _hurt_invulnerable_left <= 0.0


func _on_damaged(_strike: Strike) -> void:
	_hurt_invulnerable_left = GameData.num(_hero_cfg, "hurt_invulnerability", 0.4)
	world.request_hitstop(_feel("hitstop_hero_hurt"))
	world.shake(_feel("screen_shake_hurt_px"))


func _on_died(_strike: Strike) -> void:
	state = State.DEAD
	_dead_time = 0.0
	_strike = null


func _is_dodge_invulnerable() -> bool:
	return state == State.DODGE and _action_time < GameData.num(_action, "invulnerable_time")


func _tick_timers(delta: float) -> void:
	_buffer_left = maxf(0.0, _buffer_left - delta)
	if _buffer_left <= 0.0:
		_buffer = _BUFFER_NONE
	_special_cd_left = maxf(0.0, _special_cd_left - delta)
	_hurt_invulnerable_left = maxf(0.0, _hurt_invulnerable_left - delta)
	if state != State.ATTACK and _combo_left > 0.0:
		_combo_left -= delta
		if _combo_left <= 0.0:
			_combo_index = 0
	if state != State.DODGE and _dodge_charges < max_dodge_charges():
		_dodge_recharge_left -= delta
		if _dodge_recharge_left <= 0.0:
			_dodge_charges += 1
			_dodge_recharge_left = GameData.num(_spec_for(Strike.KIND_DODGE, _dodge_cfg), "cooldown")


func _update_buffer(command: HeroInput) -> void:
	var pressed: StringName = _BUFFER_NONE
	if command.dodge_pressed:
		pressed = _BUFFER_DODGE
	elif command.special_pressed:
		pressed = _BUFFER_SPECIAL
	elif command.attack_pressed:
		pressed = _BUFFER_ATTACK
	if pressed != _BUFFER_NONE:
		_buffer = pressed
		_buffer_left = GameData.num(_attack_cfg, "input_buffer", 0.15)


func _clear_buffer() -> void:
	_buffer = _BUFFER_NONE
	_buffer_left = 0.0


func _tick_free(command: HeroInput, delta: float) -> void:
	facing = _aim_direction(command)
	if _buffer == _BUFFER_SPECIAL and _special_cd_left <= 0.0:
		_start_special()
		return
	if _buffer == _BUFFER_ATTACK or command.attack_held:
		_start_attack()
		return
	_is_moving = command.move.length() > _MOVE_DEADZONE
	if _is_moving:
		ground_pos += command.move.limit_length(1.0) * GameData.num(_hero_cfg, "move_speed") * delta


# A mira do comando; sem mira (controle sem analógico direito), a do movimento.
func _aim_direction(command: HeroInput) -> Vector2:
	if command.aim.length_squared() > 0.0:
		return command.aim.normalized()
	if command.move.length() > _MOVE_DEADZONE:
		return command.move.normalized()
	return facing


# Cópia dos dados de uma ação, já mudada pelas cartas equipadas.
func _spec_for(kind: StringName, base: Dictionary) -> Dictionary:
	var spec: Dictionary = base.duplicate(true)
	for modifier: CombatModifier in modifiers():
		modifier.modify_spec(kind, spec, self)
	return spec


func _start_attack() -> void:
	var steps: Array = _attack_cfg.get("steps", [])
	if steps.is_empty():
		return
	var index: int = _combo_index % steps.size()
	var base: Dictionary = steps[index]
	base = base.duplicate(true)
	base["combo_index"] = index
	base["lunge_distance"] = GameData.num(_attack_cfg, "lunge_distance")
	_action = _spec_for(Strike.KIND_ATTACK, base)
	_combo_index = (index + 1) % steps.size()
	_begin_action(State.ATTACK)


func _start_special() -> void:
	_action = _spec_for(Strike.KIND_SPECIAL, _special_cfg)
	_special_cd_total = GameData.num(_action, "cooldown", 4.0)
	_special_cd_left = _special_cd_total
	_begin_action(State.SPECIAL)


func _begin_action(new_state: State) -> void:
	state = new_state
	_action_time = 0.0
	_strike = null
	_struck.clear()
	_is_moving = false
	_clear_buffer()


# Ataque e especial: preparo, ativo (acerta) e recuperação, nos tempos dos dados.
func _tick_action(delta: float) -> void:
	var windup: float = GameData.num(_action, "windup")
	var active: float = GameData.num(_action, "active")
	var before: float = _action_time
	_action_time += delta
	var lunge: float = GameData.num(_action, "lunge_distance")
	var lunge_time: float = windup + active
	if lunge > 0.0 and lunge_time > 0.0 and before < lunge_time:
		ground_pos += facing * (lunge / lunge_time) * (minf(_action_time, lunge_time) - before)
	if _action_time >= windup and before < windup + active:
		if _strike == null:
			_strike = _build_strike()
			world.fx.strike_shape(_strike)
			for modifier: CombatModifier in modifiers():
				modifier.on_strike_started(self, _strike)
		_strike.origin = ground_pos
		_resolve_strike()
	if _action_time >= windup + active + GameData.num(_action, "recovery"):
		_end_action()


func _build_strike() -> Strike:
	var strike: Strike = Strike.new()
	strike.source = self
	strike.origin = ground_pos
	strike.direction = facing
	strike.damage = roundf(GameData.num(_action, "damage"))
	strike.knockback = GameData.num(_action, "knockback")
	strike.cancels_telegraph = bool(_action.get("cancels_telegraph", false))
	strike.heavy = bool(_action.get("heavy", false))
	if state == State.SPECIAL:
		strike.kind = Strike.KIND_SPECIAL
		strike.shape = Strike.Shape.CIRCLE
		strike.reach = GameData.num(_action, "radius")
	else:
		strike.kind = Strike.KIND_ATTACK
		strike.shape = Strike.Shape.ARC
		strike.reach = GameData.num(_action, "reach")
		strike.arc_degrees = GameData.num(_action, "arc_degrees", 120.0)
		strike.combo_index = int(GameData.num(_action, "combo_index"))
	return strike


func _resolve_strike() -> void:
	var victims: Array[Actor] = world.strike_enemies(_strike, _struck)
	if victims.is_empty():
		return
	world.impact(_strike.heavy)
	for modifier: CombatModifier in modifiers():
		modifier.on_strike_hit(self, _strike, victims)


func _end_action() -> void:
	if state == State.ATTACK:
		_combo_left = GameData.num(_attack_cfg, "combo_window", 0.4)
	state = State.FREE
	_strike = null


func _start_dodge(command: HeroInput) -> void:
	if state == State.ATTACK:
		_combo_left = GameData.num(_attack_cfg, "combo_window", 0.4)
	_action = _spec_for(Strike.KIND_DODGE, _dodge_cfg)
	_dodge_dir = command.move.normalized() if command.move.length() > _MOVE_DEADZONE \
			else _aim_direction(command)
	state = State.DODGE
	_action_time = 0.0
	_strike = null
	_dodge_charges -= 1
	_trail_gap = 0.0
	_clear_buffer()
	dodged.emit(ground_pos, _dodge_dir)
	for modifier: CombatModifier in modifiers():
		modifier.on_dodge_started(self, ground_pos, _dodge_dir)


func _tick_dodge(delta: float) -> void:
	var duration: float = maxf(GameData.num(_action, "duration"), 0.001)
	var before: float = _action_time
	_action_time += delta
	var moved: float = minf(_action_time, duration) - before
	ground_pos += _dodge_dir * (GameData.num(_action, "distance") / duration) * moved
	_trail_gap -= delta
	if _trail_gap <= 0.0:
		_trail_gap = _TRAIL_SPACING
		_trail.append({"at": ground_pos, "age": 0.0})
	if _action_time >= duration:
		state = State.FREE
		if _dodge_recharge_left <= 0.0:
			_dodge_recharge_left = GameData.num(_action, "cooldown")


func _tick_trail(delta: float) -> void:
	if _trail.is_empty():
		return
	for ghost: Dictionary in _trail:
		ghost["age"] = float(ghost["age"]) + delta
	_trail = _trail.filter(func(ghost: Dictionary) -> bool:
		return float(ghost["age"]) < _TRAIL_TIME)
