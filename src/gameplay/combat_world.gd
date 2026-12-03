class_name CombatWorld
extends Node2D
## O mundo de combate de uma sala: quem está nela, o relógio da simulação e as
## regras comuns (quem um golpe acerta, limites do piso, pilares, o que está na
## tela, pausa no acerto).
##
## Toda a simulação anda por step(delta), na ordem herói, inimigos, projéteis; a
## câmera anda por último, no mesmo passo. Os atores não usam _process: assim a
## pausa no acerto vale para todos e um teste pode avançar o combate quadro a
## quadro sem janela.
##
## O nó fica em (0, 0): a origem do mundo é o canto do topo do piso, e a sala é
## maior que a tela. Quem decide o que aparece é a câmera (RoomCamera), que segue
## o herói (production/TIME.md, item "Chão, mundo e câmera"; ADR-0002).
## Camadas, de trás para a frente: fundo com paralaxe e poço (CanvasLayers; na
## sala fechada só aparecem na cena de subida), cenário (massa do prédio,
## paredes do fundo, piso com o mapa de luz, pisos de elevador), piso do
## elevador em viagem, decalques (sombras e avisos), atores e pilares ordenados
## por Y, paredes da frente cortadas (recortadas onde cobrem alguém), lustres,
## efeitos; vigas do teto numa CanvasLayer abaixo do HUD (ADR-0002 revisão 1).

## Um inimigo morreu (já saiu da lista enemies).
signal enemy_died(enemy: Enemy)
## Um inimigo entrou na sala (já está em enemies e na árvore).
signal enemy_added(enemy: Enemy)

## Maior passo de simulação, para um quadro lento não atravessar paredes.
const MAX_STEP: float = 1.0 / 30.0
## Folga entre um corpo e um pilar quando o inimigo contorna.
const STEER_SKIN: float = 0.2
const NOT_BLOCKED: float = 2.0

var hero: Hero = null
var enemies: Array[Enemy] = []
var projectiles: Array[Projectile] = []
var pillars: Array[Pillar] = []
var tokens: AttackTokens = AttackTokens.new()
var fx: CombatFx = null
var camera: RoomCamera = null
var backdrop: TowerBackdrop = null
var shaft: TowerShaft = null
## Piso do elevador de saída e de chegada; null se a sala não tem.
var elevator: ElevatorPad = null
var arrival_pad: ElevatorPad = null
## Números do retorno de impacto (combat_hero.json, "hit_feedback").
var feel: Dictionary = {}
## Números de percepção dos inimigos (bloco "perception" da sala).
var perception: Dictionary = {}
## Tamanho do piso em U (largura ao longo de gx, fundo ao longo de gy).
var size: Vector2 = Vector2(20.0, 12.0)
## Onde os corpos podem estar, em U: o piso todo; na subida, só o elevador.
var walk_rect: Rect2 = Rect2(0.0, 0.0, 20.0, 12.0)
## Avisos de surgimento no chão. Cada um: "at" (U), "left" e "total" (s),
## "radius" (U) e o que mais a sala quiser guardar. Quem cria e tira é a sala.
var spawn_marks: Array[Dictionary] = []
## Deslocamento vertical do cenário da sala, em px (cena de subida): positivo =
## a sala já desceu; negativo = ainda vem de cima. 0 fora da subida.
var scenery_drop: float = 0.0
## Mostra o estado de cada inimigo e registra as transições no console.
var debug_ai: bool = false
## Ligue antes do setup quando a sala chega na cena de subida: o cenário monta os
## mecanismos de parede aos poucos (RoomScenery.spread_build).
var spread_scenery: bool = false
## Tempo de simulação decorrido, sem contar as pausas no acerto.
var sim_time: float = 0.0
# [B] Hora Parada
## A Hora Parada da sala (production/hora-parada-e-vigia-espec.md). Nasce em setup().
var time_stop: HoraParada = null
# [/B]

var _scenery: Node2D = null
var _floor: RoomFloor = null
var _kit_scenery: RoomScenery = null
var _props: Array[SceneryProp] = []
# Tudo o que tem corpo no chão e não anda: pilares e objetos em pé com
# "solid_radius_u". x, y = posição em U; z = raio em U.
var _solids: Array[Vector3] = []
var _ride: Node2D = null
var _decals: GroundLayer = null
var _actors: Node2D = null
## Paredes da frente da sala fechada; null fora dela.
var front_walls: FrontWalls = null
var _chandeliers: Chandeliers = null
## Buracos macios dos pilares em volta de quem está atrás deles.
var _pillar_holes: HoleSet = null
var _light_strength: float = 0.55
var _room_tint: Color = Color.WHITE
var _static_lit: bool = false
var _dying: Array[Enemy] = []
var _scheduled: Array[Dictionary] = []
var _clock: float = 0.0
var _clock_started: bool = false
var _clock_over: bool = false
const _SCHEDULED_ALL: int = 0
const _SCHEDULED_FREE: int = 1
const _SCHEDULED_WAITING: int = 2
var _camera_cfg: Dictionary = {}
var _hitstop_left: float = 0.0
var _hold_left: float = 0.0
# [L] Preso pela Oferta da Porta (pin_enemies): hold_enemies não solta enquanto estiver preso.
var _hold_pinned: bool = false
var _tower_height: float = 0.0
var _riding: bool = false
var _drop_shown: bool = false
var _mouse_view: Vector2 = Vector2.ZERO
var _has_mouse_event: bool = false


## Monta as camadas. room_cfg é a sala de combat_rooms.json (GameData.room);
## feel_cfg é "hit_feedback" de combat_hero.json; token_limits é "attack_tokens"
## de combat_enemies.json (a sala pode ter o seu). inherited traz o fundo e o
## poço da sala anterior ("backdrop", "shaft") na cena de subida.
func setup(room_cfg: Dictionary, feel_cfg: Dictionary, token_limits: Dictionary,
		inherited: Dictionary = {}) -> void:
	size = GameData.vec2(room_cfg, "size_u", size)
	walk_rect = Rect2(Vector2.ZERO, size)
	feel = feel_cfg
	perception = room_cfg.get("perception", {})
	var limits: Dictionary = room_cfg.get("attack_tokens", token_limits)
	tokens = AttackTokens.new(limits, GameData.num(room_cfg, "token_rest", 0.0))
	position = Vector2.ZERO
	var view_size: Vector2 = _base_view_size()
	backdrop = inherited.get("backdrop", null)
	if backdrop == null:
		backdrop = TowerBackdrop.new()
		backdrop.name = "Backdrop"
		backdrop.setup(view_size, str(room_cfg.get("kit", "")))
	add_child(backdrop)
	backdrop.set_room(size, Iso.to_screen(size * 0.5))
	shaft = inherited.get("shaft", null)
	if shaft == null:
		shaft = TowerShaft.new()
		shaft.name = "Shaft"
		shaft.setup(view_size, str(room_cfg.get("kit", "")))
	add_child(shaft)
	var tint: Color = Color(str(room_cfg.get("tint", "ffffff")))
	_room_tint = tint
	_static_lit = false
	_scenery = Node2D.new()
	_scenery.name = "Scenery"
	_scenery.modulate = tint
	add_child(_scenery)
	# Com o kit do andar, a sala é montada com as peças de arte; sem ele, vale o
	# piso desenhado pela engine.
	if RoomScenery.kit_available(str(room_cfg.get("kit", ""))):
		_kit_scenery = RoomScenery.new()
		_kit_scenery.name = "KitScenery"
		_kit_scenery.spread_build = spread_scenery
		_kit_scenery.setup(room_cfg, size, int(GameData.num(room_cfg, "seed", 1.0)))
		_scenery.add_child(_kit_scenery)
	else:
		_floor = RoomFloor.new()
		_floor.name = "Floor"
		_floor.setup(size, GameData.num(room_cfg, "grid_step_u", 2.0),
				GameData.num(room_cfg, "wall_height_px", 256.0))
		_scenery.add_child(_floor)
	arrival_pad = _make_pad(room_cfg, "arrival_pad", "ArrivalPad")
	elevator = _make_pad(room_cfg, "elevator", "Elevator")
	_ride = Node2D.new()
	_ride.name = "Ride"
	_ride.modulate = tint
	add_child(_ride)
	_decals = GroundLayer.new()
	_decals.name = "Decals"
	_decals.world = self
	add_child(_decals)
	_actors = Node2D.new()
	_actors.name = "Actors"
	_actors.y_sort_enabled = true
	add_child(_actors)
	var pillar_radius: float = GameData.num(room_cfg, "pillar_radius", 0.8)
	var pillar_list: Array = room_cfg.get("pillars", [])
	var pillar_art: Dictionary = _kit_scenery.pillar_art() if _kit_scenery != null else {}
	var hole_cfg: Dictionary = _kit_scenery.interior_cfg().get("pillar_hole", {}) if _kit_scenery != null else {}
	_pillar_holes = HoleSet.new(GameData.num(hole_cfg, "min_alpha", 0.1), GameData.num(hole_cfg, "softness", 0.55),
			GameData.num(hole_cfg, "pad_px", 14.0), GameData.num(hole_cfg, "open_seconds", 0.12))
	# Relevo de luz (desligado por padrão): o mapa de normais do pilar vai no material dos buracos.
	if _kit_scenery != null and _kit_scenery.relief_enabled() and pillar_art.get("normal") != null:
		_kit_scenery.relief().attach_upright(_pillar_holes.material, pillar_art["normal"])
	for value: Variant in pillar_list:
		var pillar: Pillar = Pillar.new()
		pillar.setup(GameData.pair(value), pillar_radius)
		pillar.set_tint(tint)
		pillar.set_hole_material(_pillar_holes.material)
		if not pillar_art.is_empty():
			pillar.set_art(pillar_art["texture"], pillar_art["pivot"])
		pillar.cast = light_cast(pillar.ground_pos) * 1.6
		pillars.append(pillar)
		_solids.append(Vector3(pillar.ground_pos.x, pillar.ground_pos.y, pillar.radius))
		_actors.add_child(pillar)
	if _kit_scenery != null:
		for prop: SceneryProp in _kit_scenery.make_props():
			prop.modulate = tint
			prop.cast = light_cast(prop.ground_pos) * 1.1
			prop.shadow_strength = shadow_strength(prop.ground_pos)
			_props.append(prop)
			_actors.add_child(prop)
			if prop.solid_radius > 0.0:
				_solids.append(Vector3(prop.ground_pos.x, prop.ground_pos.y, prop.solid_radius))
	if _kit_scenery != null and _kit_scenery.is_interior():
		_build_interior(room_cfg)
	fx = CombatFx.new()
	fx.name = "Fx"
	add_child(fx)
	# [B] Hora Parada
	time_stop = HoraParada.new()
	time_stop.name = "TimeStop"
	add_child(time_stop)
	time_stop.setup(self)
	# [/B]
	_camera_cfg = room_cfg.get("camera", {})
	camera = RoomCamera.new()
	camera.name = "Camera"
	camera.setup(_camera_cfg, view_size, size)
	if front_walls != null:
		camera.set_front_wall(front_walls.band_end_px())
	add_child(camera)
	camera.snap_to(Iso.to_screen(size * 0.5))
	camera.make_current()
	backdrop.set_view(camera.center, _tower_height)
	if _kit_scenery != null:
		_kit_scenery.set_view_center(camera.center)
	_show_backdrop()


## Coloca o herói na sala.
func add_hero(new_hero: Hero, at: Vector2) -> void:
	hero = new_hero
	hero.world = self
	hero.ground_pos = at
	_actors.add_child(hero)
	fx.watch_hero(hero)
	camera.snap_to(hero.position)
	backdrop.set_view(camera.center, _tower_height)
	if _kit_scenery != null:
		_kit_scenery.set_view_center(camera.center)


## Coloca um inimigo na sala.
func add_enemy(enemy: Enemy, at: Vector2) -> void:
	enemy.world = self
	enemy.ground_pos = at
	enemies.append(enemy)
	_actors.add_child(enemy)
	if scenery_drop != 0.0:
		enemy.position = Iso.to_screen(at) + Vector2(0.0, scenery_drop)
	enemy_added.emit(enemy)


## O ponto da tela (coordenada global) de um ponto do chão, em U: onde ele aparece, na
## altura do chão. Serve ao áudio posicional.
func ground_to_global(ground: Vector2) -> Vector2:
	return _actors.to_global(Iso.to_screen(ground) + Vector2(0.0, scenery_drop))


## Coloca um projétil na sala.
func add_projectile(projectile: Projectile, at: Vector2) -> void:
	projectile.world = self
	projectile.ground_pos = at
	projectiles.append(projectile)
	_actors.add_child(projectile)


func _process(delta: float) -> void:
	step(minf(delta, MAX_STEP))


## Avança a simulação em delta segundos.
func step(delta: float) -> void:
	fx.tick(delta)
	# câmera lenta curta quando cai o último inimigo da onda (ImpactFx; 1 no resto do tempo)
	delta *= fx.time_scale()
	# [B] Hora Parada
	if time_stop != null:
		time_stop.advance_vfx(delta)
		if time_stop.is_stopped():
			_step_stopped(delta)
			return
	# [/B]
	_tick_clock(delta)  # [L]
	if _hitstop_left > 0.0:
		_hitstop_left -= delta
		if hero != null:
			hero.capture_input()
		_after_step(delta)
		return
	sim_time += delta
	tokens.tick(delta)
	_hold_left = maxf(0.0, _hold_left - delta)
	if hero != null:
		# [B] Hora Parada
		if time_stop != null:
			time_stop.tick(delta)
		# [/B]
		hero.tick(delta)
	for enemy: Enemy in enemies.duplicate():
		enemy.tick(delta)
	_tick_dying(delta)
	_tick_projectiles(delta)
	_tick_scheduled(delta)
	_separate_bodies()
	_after_step(delta)


# [B] Hora Parada
# Um passo com o tempo parado: só o herói, os golpes agendados e o relógio da parada
# andam. Inimigos, fichas, projéteis, a morte e a separação de corpos esperam, e a
# pausa no acerto não vale. Se a parada acabou neste passo, a sobra do tempo anda
# como tempo normal para o resto do mundo (o herói já andou o passo inteiro).
func _step_stopped(delta: float) -> void:
	_hitstop_left = 0.0
	sim_time += delta
	if hero != null:
		hero.tick(delta)
	# Os golpes agendados que esperam a Hora Parada (os ecos das cartas) ficam parados com ela.
	_tick_scheduled(delta, _SCHEDULED_FREE)
	var rest: float = time_stop.tick(delta)
	if rest > HoraParada.TIME_EPS:
		_tick_scheduled(rest, _SCHEDULED_WAITING)
		tokens.tick(rest)
		_hold_left = maxf(0.0, _hold_left - rest)
		for enemy: Enemy in enemies.duplicate():
			enemy.tick(rest)
		_tick_dying(rest)
		_tick_projectiles(rest)
		_separate_bodies()
	_after_step(delta)
# [/B]


## Tudo que desenha algo no chão: pilares, objetos em pé, herói, inimigos e projéteis.
func ground_drawables() -> Array[Node2D]:
	var list: Array[Node2D] = []
	# fundo escurecido e onda de choque do impacto: antes de tudo, o aviso vermelho fica por cima
	if fx != null and fx.impact != null:
		list.append(fx.impact)
	for pillar: Pillar in pillars:
		list.append(pillar)
	for prop: SceneryProp in _props:
		list.append(prop)
	if hero != null:
		list.append(hero)
	# efeitos de chão das cartas: antes dos inimigos, para o aviso vermelho desenhar por cima
	if fx != null and fx.cards != null:
		list.append(fx.cards)
	for enemy: Enemy in enemies:
		list.append(enemy)
	for enemy: Enemy in _dying:
		list.append(enemy)
	for projectile: Projectile in projectiles:
		list.append(projectile)
	if fx != null:
		list.append(fx)
	return list


## Desenha os avisos de surgimento no chão: um anel de latão que se fecha até o
## tamanho do inimigo. Não é vermelho: vermelho é só golpe (direção de arte).
func draw_spawn_marks(canvas: CanvasItem) -> void:
	for mark: Dictionary in spawn_marks:
		var at: Vector2 = mark["at"]
		var radius: float = float(mark.get("radius", 0.45))
		var total: float = maxf(float(mark.get("total", 1.0)), 0.001)
		var progress: float = 1.0 - clampf(float(mark.get("left", 0.0)) / total, 0.0, 1.0)
		GroundDraw.fill_circle(canvas, at, radius * 1.3, Palette.alpha(Palette.INK, 0.35 + 0.3 * progress))
		GroundDraw.outline_circle(canvas, at, radius * lerpf(3.2, 1.3, progress),
				Palette.alpha(Palette.GOLD, 0.5 + 0.5 * progress), 4.0)
		GroundDraw.outline_circle(canvas, at, radius * 1.3, Palette.BRASS, 3.0)


## Posição do mouse no mundo (mesmo espaço de Actor.position).
## Vale a posição na tela do último evento de mouse (antes do primeiro, a do
## cursor), convertida agora: com a câmera andando, o mesmo ponto da tela aponta
## para outro ponto da sala a cada quadro. O zoom já entra nessa conta.
func mouse_screen() -> Vector2:
	if _has_mouse_event:
		return _actors.get_global_transform_with_canvas().affine_inverse() * _mouse_view
	return _actors.get_local_mouse_position()


## Posição do mouse na tela (px da janela de jogo), sem a câmera.
func mouse_view() -> Vector2:
	if _has_mouse_event:
		return _mouse_view
	return get_viewport().get_mouse_position()


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		var mouse: InputEventMouse = event
		_mouse_view = mouse.position
		_has_mouse_event = true


## Resolve um golpe contra os inimigos. Quem está em already_hit é ignorado, e
## quem for acertado entra nela (um golpe acerta cada inimigo uma vez só).
## Pilares não param golpes em área.
func strike_enemies(strike: Strike, already_hit: Array[Actor]) -> Array[Actor]:
	var victims: Array[Actor] = []
	for enemy: Enemy in enemies.duplicate():
		if enemy in already_hit or not strike.contains(enemy.ground_pos, enemy.body_radius):
			continue
		# [B] Hora Parada
		# Inimigo parado não leva o golpe: ele fica no caderno e conta como acerto
		# (combo e sons), sem dano, sem pausa e sem empurrão.
		if time_stop != null and time_stop.is_stopped() and time_stop.is_frozen(enemy):
			time_stop.note(enemy, strike)
			victims.append(enemy)
			already_hit.append(enemy)
			continue
		# [/B]
		if enemy.take_hit(strike):
			victims.append(enemy)
			already_hit.append(enemy)
			fx.spark(enemy.ground_pos, enemy.center_height_px(), strike.heavy)
	return victims


## Resolve um golpe contra o herói. Verdadeiro se causou dano.
func strike_hero(strike: Strike) -> bool:
	if hero == null or not hero.is_alive():
		return false
	# [B] Hora Parada
	if time_stop != null and time_stop.is_stopped():
		return false
	# [/B]
	if not strike.contains(hero.ground_pos, hero.area_hurt_radius):
		return false
	return hero.take_hit(strike)


## Agenda um golpe contra os inimigos para daqui a delay segundos (cartas de Eco). Com wait_for_time_stop, o atraso
## não anda durante a Hora Parada: o eco agendado antes dela cai o que faltava depois que ela termina (as
## cartas passam true). Com strike.card_id, avisa o Hero.card_effect: eco_agendado agora e eco_cai quando cair.
func schedule_strike(delay: float, strike: Strike, wait_for_time_stop: bool = false) -> void:
	_scheduled.append({"left": delay, "strike": strike, "wait": wait_for_time_stop})
	_announce_scheduled(strike, Hero.EFFECT_ECO_SCHEDULED, delay)


## Pausa curta e tremor de tela quando um golpe acerta.
func impact(heavy: bool) -> void:
	# [B] Hora Parada
	if time_stop != null and time_stop.is_stopped():
		return
	# [/B]
	request_hitstop(GameData.num(feel, "hitstop_heavy" if heavy else "hitstop"))
	shake(GameData.num(feel, "screen_shake_heavy_px" if heavy else "screen_shake_light_px"))


## Pede uma pausa da simulação (vale a maior). Nunca passa de "hitstop_max"
## (0,4 s), nem com pedidos em sequência: a ideia do teto veio do Whumpkit Lite.
func request_hitstop(seconds: float) -> void:
	# [B] Hora Parada
	if time_stop != null and time_stop.is_stopped():
		return
	# [/B]
	_hitstop_left = minf(maxf(_hitstop_left, seconds), GameData.num(feel, "hitstop_max", 0.4))


## Treme a imagem da sala (não o HUD): soma o trauma de um tremor de pixels px.
func shake(pixels: float) -> void:
	camera.shake(pixels)


## O ponto mais próximo, dentro da área onde se pode andar, para um corpo de
## raio dado.
func clamp_to_floor(point: Vector2, radius: float = 0.0) -> Vector2:
	var low: Vector2 = walk_rect.position + Vector2(radius, radius)
	var high: Vector2 = walk_rect.end - Vector2(radius, radius)
	return Vector2(clampf(point.x, low.x, maxf(low.x, high.x)), clampf(point.y, low.y, maxf(low.y, high.y)))


## Verdadeiro se o ponto está dentro do piso.
func is_inside_floor(point: Vector2) -> bool:
	return point.x >= 0.0 and point.y >= 0.0 and point.x <= size.x and point.y <= size.y


## Distância de um ponto do piso até a borda, ao longo de uma direção.
func distance_to_edge(origin: Vector2, direction: Vector2) -> float:
	var best: float = INF
	if direction.x > 0.0001:
		best = minf(best, (size.x - origin.x) / direction.x)
	elif direction.x < -0.0001:
		best = minf(best, -origin.x / direction.x)
	if direction.y > 0.0001:
		best = minf(best, (size.y - origin.y) / direction.y)
	elif direction.y < -0.0001:
		best = minf(best, -origin.y / direction.y)
	return maxf(0.0, best) if best != INF else 0.0


## Onde um corpo de raio dado, indo de from a to, bate no primeiro pilar: fração
## do trecho, de 0 a 1. NOT_BLOCKED se não bate. Pilares param projéteis.
func blocked_fraction(from: Vector2, to: Vector2, radius: float) -> float:
	var best: float = NOT_BLOCKED
	for pillar: Pillar in pillars:
		var hit: float = Geometry2D.segment_intersects_circle(from, to, pillar.ground_pos,
				pillar.radius + radius)
		if hit >= 0.0:
			best = minf(best, hit)
	return best


## Até onde um projétil de raio dado chega saindo de origin na direção dada:
## o menor entre max_length, a borda do piso e o primeiro pilar. Em U.
func ray_length(origin: Vector2, direction: Vector2, max_length: float, radius: float) -> float:
	var length: float = minf(max_length, distance_to_edge(origin, direction))
	var hit: float = blocked_fraction(origin, origin + direction * length, radius)
	return length * hit if hit <= 1.0 else length


## Direção para um corpo andar rumo a direction sem bater num pilar ou objeto em
## pé: se houver um no caminho, dentro de "steer_lookahead_u", desvia pelo lado
## mais curto. Eles não tapam a visão: o inimigo sabe onde o herói está e só
## contorna. Objetos em pé não param projéteis (são baixos); pilares param.
func steer(from: Vector2, direction: Vector2, radius: float) -> Vector2:
	if direction.length_squared() < 0.0001:
		return direction
	var forward: Vector2 = direction.normalized()
	var lookahead: float = GameData.num(perception, "steer_lookahead_u", 2.5)
	var nearest: Vector3 = Vector3.INF
	var nearest_along: float = INF
	for solid: Vector3 in _solids:
		var to_solid: Vector2 = Vector2(solid.x, solid.y) - from
		var along: float = to_solid.dot(forward)
		var reach: float = solid.z + radius + STEER_SKIN
		if along < -reach * 0.5 or along > lookahead + reach:
			continue
		if absf(to_solid.cross(forward)) >= reach:
			continue
		if along < nearest_along:
			nearest_along = along
			nearest = solid
	if not nearest.is_finite():
		return forward
	var away: Vector2 = from - Vector2(nearest.x, nearest.y)
	var clearance: float = nearest.z + radius + STEER_SKIN
	var side: float = signf(forward.cross(away))
	if side == 0.0:
		side = 1.0
	# Tangente ao círculo de folga, no lado em que o corpo já está.
	var tangent: Vector2 = away.normalized().orthogonal() * -side
	if tangent.dot(forward) < 0.0:
		tangent = -tangent
	var closeness: float = clampf(1.0 - (away.length() - clearance) / maxf(lookahead, 0.001), 0.0, 1.0)
	var steered: Vector2 = forward.lerp(tangent, 0.35 + 0.65 * closeness)
	if away.length() < clearance:
		steered += away.normalized() * 0.5
	return steered.normalized() if steered.length_squared() > 0.0001 else tangent


## Verdadeiro se o ponto do chão está na tela, com slack_u de folga para dentro.
## Usa o retângulo visível da câmera (já com o zoom).
func is_on_screen(ground: Vector2, slack_u: float = 0.0) -> bool:
	var inset: Vector2 = Iso.radius_to_screen(slack_u)
	var view: Rect2 = camera.visible_rect().grow_individual(-inset.x, -inset.y, -inset.x, -inset.y)
	return view.has_point(Iso.to_screen(ground))


## Um inimigo percebeu o herói: avisa os aliados a até "chain_distance" dele.
func alert_chain(source: Enemy) -> void:
	var reach: float = GameData.num(perception, "chain_distance", 6.0)
	for enemy: Enemy in enemies.duplicate():
		if enemy != source and not enemy.alerted \
				and enemy.ground_pos.distance_to(source.ground_pos) <= reach:
			enemy.alert()


# [L] Relógio "Na hora" da sala (design/versao-jam-dados.md 2.1). Conta a luta em tempo real, a partir do 1º passo com os
# inimigos soltos (depois do arrival_hold; a subida de elevador não conta). Só a Hora Parada o para: ela não passa por aqui
# (o passo parado sai antes). O Parado e o Lento de carta, a pausa do acerto e o aperto da câmera não o param.
## Segundos de luta da sala: 0 até os inimigos serem soltos; para de andar quando a sala acaba (stop_clock).
func clock_seconds() -> float:
	return _clock


## Verdadeiro enquanto o relógio anda (já começou e a sala não acabou). Na Hora Parada ele segue "rodando", só não soma.
func is_clock_running() -> bool:
	return _clock_started and not _clock_over


## Para o relógio (a sala acabou ou o herói caiu). O valor fica.
func stop_clock() -> void:
	_clock_over = true


func _tick_clock(delta: float) -> void:
	if _clock_over or _riding:
		return
	if not _clock_started:
		if enemies_held():
			return
		_clock_started = true
	_clock += delta
# [/L]


## Nenhum inimigo age pelos próximos seconds segundos (chegada do elevador). Presos por pin_enemies, não muda nada.
func hold_enemies(seconds: float) -> void:
	if _hold_pinned:
		return
	_hold_left = maxf(0.0, seconds)


# [L] A Oferta da Porta segura a sala 1 enquanto a tela espera: o fim da Hora Parada devolve uma pausa curta
# (hold_enemies) e apagava o hold infinito, e os inimigos andavam e o relógio "Na hora" começava antes da oferta.
## Segura os inimigos até release_pinned_enemies: nenhum hold_enemies os solta.
func pin_enemies() -> void:
	_hold_pinned = true
	_hold_left = INF


## Solta os inimigos presos por pin_enemies, com uma pausa de seconds segundos (0 = já).
func release_pinned_enemies(seconds: float) -> void:
	_hold_pinned = false
	_hold_left = maxf(0.0, seconds)
# [/L]


## Verdadeiro enquanto os inimigos estão segurados.
func enemies_held() -> bool:
	return _hold_left > 0.0


## Chamado pelo inimigo quando a vida dele chega a zero.
func notify_enemy_died(enemy: Enemy) -> void:
	tokens.release(enemy)
	enemies.erase(enemy)
	_dying.append(enemy)
	enemy_died.emit(enemy)


## Cena de subida: o herói passa a andar só em cima do piso dado, que fica parado
## no mundo enquanto o cenário desce. A câmera segue o herói sem os limites da sala.
func begin_ride(pad: ElevatorPad) -> void:
	_riding = true
	walk_rect = pad.rect
	camera.limits_enabled = false
	pad.active = false
	if pad.get_parent() != _ride:
		pad.get_parent().remove_child(pad)
		_ride.add_child(pad)


## Cena de subida, a cada quadro: drop é o deslocamento vertical do cenário em px,
## tower_height a altura na torre em px e strength a opacidade do poço (0 a 1).
func set_ride(drop: float, tower_height: float, strength: float) -> void:
	scenery_drop = drop
	_tower_height = tower_height
	shaft.set_ride(tower_height, strength)
	_show_scenery_drop()
	_show_backdrop()
	if _kit_scenery != null:
		_kit_scenery.set_mass_alpha(1.0 - strength)


## Fim da subida: o cenário está encaixado e a sala toda volta a valer.
func end_ride() -> void:
	_riding = false
	walk_rect = Rect2(Vector2.ZERO, size)
	camera.limits_enabled = true
	set_ride(0.0, _tower_height, 0.0)


## Sombra projetada de quem está no ponto do chão dado (U): o deslocamento, em U,
## para o lado oposto ao da luz mais próxima (lanterna ou braseiro). Sem o kit,
## uma sombra curta e fixa.
func light_cast(ground: Vector2) -> Vector2:
	if _kit_scenery == null:
		return Vector2(0.2, 0.2)
	return _kit_scenery.light_cast(ground)


## Luz do mapa da sala no ponto do chão (U), como multiplicador de cor; branco
## sem a sala fechada.
func light_at(ground: Vector2) -> Color:
	if _kit_scenery == null:
		return Color.WHITE
	return _kit_scenery.light_at(ground)


## Força da sombra projetada no ponto do chão (U): mais forte sob luz forte,
## mais fraca no escuro (0,5 a 1,3).
func shadow_strength(ground: Vector2) -> float:
	var lit: Color = light_at(ground)
	return clampf((lit.r + lit.g + lit.b) / 3.0 * 1.15, 0.5, 1.3)


## Sprites de cenário e decalques da sala, para conferir o orçamento:
## {"pecas", "machine_parts", "decals", "lights"}. Vazio sem o kit.
func scenery_budget() -> Dictionary:
	if _kit_scenery == null:
		return {}
	var result: Dictionary = _kit_scenery.budget()
	if front_walls != null:
		result["holes"] = front_walls.hole_count()
	return result


## O cenário de kit da sala (null sem kit), para testes e medição.
func kit_scenery() -> RoomScenery:
	return _kit_scenery


## Verdadeiro durante a cena de subida.
func is_riding() -> bool:
	return _riding


## Altura na torre, em px (soma das subidas).
func tower_height() -> float:
	return _tower_height


## Troca de origem (cena de subida): este mundo recebe a altura na torre do mundo
## anterior, para o fundo e o poço continuarem de onde estavam.
func adopt_tower_height(value: float) -> void:
	_tower_height = value


## Troca de origem (cena de subida): tira o herói deste mundo, sem apagá-lo.
func release_hero() -> Hero:
	var leaving: Hero = hero
	if leaving != null:
		_actors.remove_child(leaving)
		leaving.world = null
		hero = null
	return leaving


## Troca de origem (cena de subida): entrega o fundo e o poço para o mundo da
## sala seguinte. Devolve {"backdrop", "shaft"}, para o inherited de setup().
func release_backdrops() -> Dictionary:
	remove_child(backdrop)
	remove_child(shaft)
	var result: Dictionary = {"backdrop": backdrop, "shaft": shaft}
	backdrop = null
	shaft = null
	return result


func _make_pad(room_cfg: Dictionary, key: String, node_name: String) -> ElevatorPad:
	if not room_cfg.has(key):
		return null
	var pad: ElevatorPad = ElevatorPad.new()
	pad.name = node_name
	pad.setup(GameData.rect(room_cfg, key))
	if _kit_scenery != null:
		pad.set_plate(_kit_scenery.plate_texture(), _plate_turn(pad.rect))
		var grate: Dictionary = GameData.shaft().get("grate", {})
		pad.set_grate_art(RoomKit.shared(str(grate.get("tile", ""))), RoomKit.shared(str(grate.get("post", ""))),
				GameData.num(grate, "inset_u", 0.1))
	_scenery.add_child(pad)
	return pad


# Para onde a seta da placa aponta: para a parede em que o piso encosta; solto no
# meio do piso, para o lado do centro da sala. Sem giro, a seta aponta para -gy.
func _plate_turn(area: Rect2) -> float:
	if area.position.y <= 0.01:
		return 0.0
	if area.position.x <= 0.01:
		return -PI * 0.5
	var to_middle: Vector2 = size * 0.5 - area.get_center()
	if absf(to_middle.x) > absf(to_middle.y):
		return -PI * 0.5 if to_middle.x < 0.0 else PI * 0.5
	return 0.0 if to_middle.y < 0.0 else PI


func _tick_dying(delta: float) -> void:
	for enemy: Enemy in _dying.duplicate():
		enemy.tick(delta)
		if enemy.is_death_finished():
			_dying.erase(enemy)
			enemy.queue_free()


func _tick_projectiles(delta: float) -> void:
	for projectile: Projectile in projectiles.duplicate():
		projectile.tick(delta)
		if projectile.finished:
			projectiles.erase(projectile)
			projectile.queue_free()


# which: todos (passo normal), só os que não esperam a Hora Parada (passo parado) ou só os que esperam (a sobra de
# tempo do passo em que a parada acaba).
func _tick_scheduled(delta: float, which: int = _SCHEDULED_ALL) -> void:
	for entry: Dictionary in _scheduled.duplicate():
		var waits: bool = bool(entry.get("wait", false))
		if (which == _SCHEDULED_FREE and waits) or (which == _SCHEDULED_WAITING and not waits):
			continue
		entry["left"] = float(entry["left"]) - delta
		if float(entry["left"]) > 0.0:
			continue
		_scheduled.erase(entry)
		var strike: Strike = entry["strike"]
		var no_one: Array[Actor] = []
		_announce_scheduled(strike, Hero.EFFECT_ECO_LANDS, 0.0)
		fx.strike_shape(strike)
		if not strike_enemies(strike, no_one).is_empty():
			impact(strike.heavy)


# Avisa o Hero.card_effect de um golpe agendado por carta (strike.card_id): o desenho do aviso e o som leem daqui.
func _announce_scheduled(strike: Strike, kind: StringName, delay: float) -> void:
	if strike.card_id == &"" or hero == null:
		return
	var data: Dictionary = {
		"delay": delay,
		"seconds": delay,
		"shape": StringName(String(Strike.Shape.keys()[strike.shape]).to_lower()),
		"direction": strike.direction,
		"arc_degrees": strike.arc_degrees,
	}
	data["reach" if strike.shape == Strike.Shape.ARC else "radius"] = strike.reach
	hero.card_effect.emit(strike.card_id, kind, strike.origin, data)


# O que anda no tempo real, também durante a pausa do acerto, depois do combate:
# pisos de elevador, pilares de frente, cenário da subida e, por último, a câmera.
func _after_step(delta: float) -> void:
	if elevator != null:
		elevator.tick(delta)
	if arrival_pad != null:
		arrival_pad.tick(delta)
	_update_pillars(delta)
	if _drop_shown or scenery_drop != 0.0:
		_show_scenery_drop()
	_follow_hero(delta)
	_decals.queue_redraw()
	if front_walls != null:
		_update_interior(delta)


func _follow_hero(delta: float) -> void:
	if camera == null:
		return
	if hero == null:
		camera.follow(camera.center, Vector2.ZERO, delta)
	else:
		camera.follow(hero.position, _camera_look(), delta)
	if backdrop != null:
		backdrop.set_view(camera.center, _tower_height)
	if _kit_scenery != null:
		_kit_scenery.set_view_center(camera.center)


# Avanço da câmera na direção da mira, em px do mundo: uma fração da distância
# do herói ao cursor, medida no chão, até "look_max_u"; no controle, "look_pad_u"
# na direção do analógico de mira.
func _camera_look() -> Vector2:
	if not hero.is_alive():
		return Vector2.ZERO
	var cursor: Vector2 = hero.input_source.cursor_ground_offset(hero)
	var look: Vector2 = Vector2.ZERO
	if cursor.is_finite():
		look = (cursor * GameData.num(_camera_cfg, "look_factor", 0.2)).limit_length(
				GameData.num(_camera_cfg, "look_max_u", 3.0))
	else:
		look = hero.input_source.stick_aim(hero) * GameData.num(_camera_cfg, "look_pad_u", 2.5)
	return Iso.to_screen(look)


# Pilar de frente continua opaco e abre um buraco macio em volta do herói ou do
# inimigo que ele cobre (o herói primeiro, depois os inimigos do mais perto ao mais
# longe). Os tamanhos das figuras são os mesmos dos buracos das paredes da frente.
func _update_pillars(delta: float) -> void:
	if _pillar_holes == null:
		return
	var cfg: Dictionary = _kit_scenery.interior_cfg().get("holes", {}) if _kit_scenery != null else {}
	var hero_box: Vector2 = GameData.vec2(cfg, "hero_size_px", Vector2(90.0, 150.0))
	var enemy_box: Vector2 = GameData.vec2(cfg, "enemy_size_px", Vector2(90.0, 140.0))
	var items: Array[Dictionary] = []
	if hero != null and _covered_by_pillar(hero.position, hero.body_height_px()):
		items.append({"id": hero.get_instance_id(),
				"rect": Rect2(hero.global_position + Vector2(-hero_box.x * 0.5, -hero_box.y), hero_box)})
	var behind: Array[Dictionary] = []
	for enemy: Enemy in enemies:
		if _covered_by_pillar(enemy.position, enemy.center_height_px() * 2.0):
			behind.append({"id": enemy.get_instance_id(), "d": enemy.ground_pos.distance_to(hero.ground_pos) if hero != null else 0.0,
					"rect": Rect2(enemy.global_position + Vector2(-enemy_box.x * 0.5, -enemy_box.y), enemy_box)})
	behind.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["d"]) < float(b["d"]))
	items.append_array(behind)
	_pillar_holes.watch(items, delta)


func _covered_by_pillar(feet: Vector2, height_px: float) -> bool:
	for pillar: Pillar in pillars:
		if pillar.covers(feet, height_px):
			return true
	return false


## Buracos abertos nos pilares agora (para os testes).
func pillar_hole_count() -> int:
	return _pillar_holes.count() if _pillar_holes != null else 0


# Cena de subida: o cenário, os pilares e os inimigos da sala aparecem deslocados
# na vertical; o herói, o piso do elevador e os efeitos ficam onde estão.
func _show_scenery_drop() -> void:
	var drop: Vector2 = Vector2(0.0, scenery_drop)
	_scenery.position = drop
	for pillar: Pillar in pillars:
		pillar.position = Iso.to_screen(pillar.ground_pos) + drop
	for prop: SceneryProp in _props:
		prop.position = Iso.to_screen(prop.ground_pos) + drop
	for enemy: Enemy in enemies:
		enemy.position = Iso.to_screen(enemy.ground_pos) + drop
	if front_walls != null:
		front_walls.position = drop
		_chandeliers.position = drop
		# A sala que chega de cima fica sem as paredes da frente até encaixar.
		if scenery_drop < -1.0:
			front_walls.modulate.a = 0.0
			front_walls.visible = false
	_drop_shown = scenery_drop != 0.0


# Sala fechada: paredes da frente e lustres (ADR-0002 revisão 1). As vigas do
# teto presas à tela saíram em 30/11/2026 (TIME.md: nada acima do piso fica
# preso à tela).
func _build_interior(room_cfg: Dictionary) -> void:
	var cfg: Dictionary = _kit_scenery.interior_cfg()
	var kit: String = str(room_cfg.get("kit", ""))
	var tint: Color = Color(str(room_cfg.get("tint", "ffffff")))
	_light_strength = GameData.num(cfg.get("light_map", {}), "actor_strength", 0.55)
	front_walls = FrontWalls.new()
	front_walls.name = "FrontWalls"
	front_walls.modulate = tint
	front_walls.setup(cfg, size, kit, RoomKit.texture(kit, "parede_lisa_tile"))
	add_child(front_walls)
	var lamps: Dictionary = cfg.get("chandeliers", {})
	_chandeliers = Chandeliers.new()
	_chandeliers.name = "Chandeliers"
	_chandeliers.setup(lamps, _kit_scenery.chandelier_spots(), RoomKit.texture(kit, str(lamps.get("piece", ""))),
			_kit_scenery.glow_texture(), _kit_scenery.additive_material())
	add_child(_chandeliers)


# O fundo com paralaxe só aparece na cena de subida quando a sala é fechada.
func _show_backdrop() -> void:
	if backdrop == null or front_walls == null:
		return
	backdrop.visible = _riding or scenery_drop != 0.0 or shaft.strength() > 0.001


# A cada quadro, na sala fechada: buracos nas paredes da frente, lustres, luz do
# mapa no corpo de cada personagem e a volta das paredes da frente na chegada.
func _update_interior(delta: float) -> void:
	var drop: Vector2 = Vector2(0.0, scenery_drop)
	var cfg: Dictionary = _kit_scenery.interior_cfg().get("holes", {})
	var hero_box: Vector2 = GameData.vec2(cfg, "hero_size_px", Vector2(90.0, 150.0))
	var enemy_box: Vector2 = GameData.vec2(cfg, "enemy_size_px", Vector2(90.0, 140.0))
	var shot_box: Vector2 = GameData.vec2(cfg, "projectile_size_px", Vector2(40.0, 40.0))
	var items: Array[Dictionary] = []
	var bodies: Array[Rect2] = []
	var hero_at: Vector2 = Vector2.ZERO
	if hero != null:
		hero_at = hero.ground_pos
		var area: Rect2 = Rect2(hero.global_position + Vector2(-hero_box.x * 0.5, -hero_box.y), hero_box)
		items.append({"id": hero.get_instance_id(), "rect": area})
		bodies.append(area)
	# Avisos de golpe, inimigos e projéteis, do mais perto do herói ao mais longe.
	var warnings: Array[Dictionary] = []
	var others: Array[Dictionary] = []
	for enemy: Enemy in enemies:
		var distance: float = enemy.ground_pos.distance_to(hero_at)
		var points: PackedVector2Array = enemy.warning_points()
		if not points.is_empty():
			var box: Rect2 = Rect2(points[0], Vector2.ZERO)
			for point: Vector2 in points:
				box = box.expand(point)
			box.position += global_position + drop
			warnings.append({"id": -enemy.get_instance_id(), "rect": box, "d": distance})
			# Lustre na frente de um aviso de área fica translúcido (regra do TD).
			bodies.append(box)
		var body: Rect2 = Rect2(enemy.global_position + Vector2(-enemy_box.x * 0.5, -enemy_box.y), enemy_box)
		others.append({"id": enemy.get_instance_id(), "rect": body, "d": distance})
	for projectile: Projectile in projectiles:
		var center: Vector2 = projectile.global_position + Vector2(0.0, -24.0)
		others.append({"id": projectile.get_instance_id(), "rect": Rect2(center - shot_box * 0.5, shot_box),
				"d": projectile.ground_pos.distance_to(hero_at) + 0.01})
	var by_distance: Callable = func(a: Dictionary, b: Dictionary) -> bool: return float(a["d"]) < float(b["d"])
	warnings.sort_custom(by_distance)
	others.sort_custom(by_distance)
	items.append_array(warnings)
	items.append_array(others)
	front_walls.watch(items, delta)
	if scenery_drop >= -1.0:
		front_walls.fade_towards(true, delta)
	_chandeliers.tick(delta, camera.center, bodies)
	# A luz do chão no corpo: o mapa, misturado com o branco por actor_strength.
	# O herói já recebe a luz das lanternas e dos lustres pelo mapa de normais (o
	# próprio herói busca as fontes, ActorLighting); do mapa de luz do chão ele
	# fica só com "map_tint" (actor_sprites.json), para a luz não entrar dobrada.
	if hero != null:
		var keep: float = ActorLighting.map_tint("heroi")
		hero.modulate = _body_light(hero.ground_pos, keep if keep >= 0.0 else _light_strength)
		if _kit_scenery != null:
			_kit_scenery.set_hero_light(hero.ground_pos)
	# Inimigo com luz própria (bloco "lighting", hoje só o Tique 3D): como o herói, fica só com o "map_tint".
	for enemy: Enemy in enemies:
		var enemy_keep: float = ActorLighting.map_tint_of(enemy._sprite)
		enemy.modulate = _body_light(enemy.ground_pos, enemy_keep if enemy_keep >= 0.0 else _light_strength)
	if not _static_lit and _kit_scenery != null and _kit_scenery.light_ready():
		_static_lit = true
		for pillar: Pillar in pillars:
			pillar.set_tint(_room_tint * _body_light(pillar.ground_pos, _light_strength * 0.72))
		for prop: SceneryProp in _props:
			prop.modulate = _room_tint * _body_light(prop.ground_pos, _light_strength * 0.85)
			prop.shadow_strength = shadow_strength(prop.ground_pos)


func _body_light(ground: Vector2, strength: float) -> Color:
	var lit: Color = Color.WHITE.lerp(light_at(ground), strength)
	return Color(minf(lit.r, 1.3), minf(lit.g, 1.3), minf(lit.b, 1.3))


# Tamanho da tela base do projeto (a imagem inteira escala a partir dele).
func _base_view_size() -> Vector2:
	return Vector2(
			float(ProjectSettings.get_setting("display/window/size/viewport_width", 1920)),
			float(ProjectSettings.get_setting("display/window/size/viewport_height", 1080)))


# Corpos não se atravessam: cada par que se sobrepõe é afastado meio a meio.
# A esquiva do herói atravessa inimigos, mas não pilares nem objetos em pé.
# Ninguém sai do piso.
func _separate_bodies() -> void:
	var count: int = enemies.size()
	for i: int in count:
		for j: int in range(i + 1, count):
			_push_apart(enemies[i], enemies[j])
	if hero != null and hero.is_alive() and not hero.passes_through_bodies():
		for enemy: Enemy in enemies:
			_push_apart(hero, enemy)
	for solid: Vector3 in _solids:
		if hero != null:
			_push_out(hero, solid)
		for enemy: Enemy in enemies:
			_push_out(enemy, solid)
	if hero != null:
		hero.ground_pos = clamp_to_floor(hero.ground_pos, hero.body_radius)
	for enemy: Enemy in enemies:
		enemy.ground_pos = clamp_to_floor(enemy.ground_pos, enemy.body_radius)


func _push_apart(a: Actor, b: Actor) -> void:
	var offset: Vector2 = b.ground_pos - a.ground_pos
	var distance: float = offset.length()
	var minimum: float = a.body_radius + b.body_radius
	if distance >= minimum:
		return
	var direction: Vector2 = offset / distance if distance > 0.001 \
			else Vector2.from_angle(randf() * TAU)
	var push: float = (minimum - distance) * 0.5
	# [B] Vigia
	# Quem não é empurrável (o chefe) fica onde está: o outro corpo recua a distância inteira.
	var a_fixed: bool = a is Enemy and not (a as Enemy).pushable
	var b_fixed: bool = b is Enemy and not (b as Enemy).pushable
	if a_fixed and b_fixed:
		return
	if a_fixed:
		b.ground_pos += direction * push * 2.0
		return
	if b_fixed:
		a.ground_pos -= direction * push * 2.0
		return
	# [/B]
	a.ground_pos -= direction * push
	b.ground_pos += direction * push


# Tira um corpo de dentro de um pilar ou objeto em pé (x, y em U; z = raio),
# pelo caminho mais curto.
func _push_out(actor: Actor, solid: Vector3) -> void:
	var center: Vector2 = Vector2(solid.x, solid.y)
	var offset: Vector2 = actor.ground_pos - center
	var distance: float = offset.length()
	var minimum: float = solid.z + actor.body_radius
	if distance >= minimum:
		return
	var direction: Vector2 = offset / distance if distance > 0.001 else Vector2.RIGHT
	actor.ground_pos = center + direction * minimum
