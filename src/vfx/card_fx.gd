class_name CardFx
extends Node2D
## Efeitos das cartas no jogo ([2] Artista Técnico, 01/12/2026; direção em design/cartas-arte.md, c).
## Só desenho, sem arquivo novo, sem textura: triângulos (VfxTris), 1 chamada no chão e 1 no ar.
## Números e cores em assets/data/vfx_jam.json, bloco "cartas" ("enabled": false desliga tudo).
## Regra do naipe: muda só cor e forma, nunca tamanho nem tempo do golpe (são do Game Designer).
##   - Mão Ligeira (Pressa, ataque): fio laranja no corte, 2 cópias finas atrás, riscos de velocidade;
##   - Passo Duplo (Pressa, esquiva): faixa laranja no chão; na 2ª esquiva, faixa dupla e 2 pinos;
##   - Badalada Dupla (Eco, especial): anel roxo fino que se fecha até o eco e o contorno do eco;
##   - Lâmina Corroída (Ferrugem, ataque): pinos verdes sobre a cabeça, clarão, mancha e número a cada pulso;
##   - Badalada Muda (Pausa, especial): verniz ciano na borda e ícone de pausa num aro sobre o inimigo parado;
##   - Rastro de Ferrugem (Ferrugem, esquiva): a faixa que a carta guarda (strips()): chapa escura de borda verde dura,
##     manchas de ferrugem que borbulham e fiapos de vapor. Só triângulos no chão: sem material, sem shader, sem aquecimento.
## Chão limpo: o que fica no chão tem alfa até "chao_alfa_max", vai para o chão ANTES dos inimigos
## (o aviso vermelho dos inimigos fica por cima) e cai à metade perto de um aviso. Nada em vermelho nem ouro.
## Lê o herói (modifiers(), sinais, card_effect), o CombatFx (strike_shape) e o EnemyStatus de cada inimigo
## (Ferrugem: stacks, seconds_left e o sinal pulsed; Parado: is_stopped). Nada de estado guardado nas cartas.

const VFX_PATH: String = "res://assets/data/vfx_jam.json"
const MOD_MAO: String = "card_mao_ligeira"
const MOD_PASSO: String = "card_passo_duplo"
const MOD_DUPLA: String = "card_badalada_dupla"
const MOD_LAMINA: String = "card_lamina_corroida"
const MOD_MUDA: String = "card_badalada_muda"
const MOD_RASTRO: String = "card_rastro_ferrugem"

enum Kind { MAO, ECO_FECHA, ECO_BATE, PASSO, MANCHA, CLARAO, NUMERO, GOTAS }

static var _cache: Dictionary = {}
## Microssegundos gastos pelo CardFx (tick + desenho), somados; as medidas de quadro leem a diferença.
static var cost_usec: int = 0

var cfg: Dictionary = {}
var _world: CombatWorld = null
var _hero: Hero = null
var _mods: Dictionary = {}
var _items: Array[Dictionary] = []
var _air: VfxTris = VfxTris.new()
var _ground: VfxTris = VfxTris.new()
var _slash_cfg: Dictionary = {}
var _rust_seen: Dictionary = {}
var _rim_enemies: Dictionary = {}
var _trail: Dictionary = {}
var _clock: float = 0.0
## Relógio do borbulhar do Rastro: para junto com a Hora Parada (a faixa congela).
var _rust_clock: float = 0.0
## Sorteio só das sementes dos desenhos: fluxo próprio, para o efeito visual não gastar o randi() global que o jogo usa.
var _seeds: RandomNumberGenerator = _new_seeds()
## Aura da escolha de carta ([2] Artista Técnico, 02/12/2026): {} sem aura; {"color", "age"} com.
var _aura: Dictionary = {}
## A cor da última aura: a sala seguinte (CardFx novo) já começa com a aura baixa, enquanto o herói tiver carta.
static var _aura_kept: Color = Color(0, 0, 0, 0)
const HALO_SHADER: Shader = preload("res://src/vfx/aura_halo.gdshader")
## Clarão da chegada: 2 cópias do quadro do herói, filhas dele e desenhadas ANTES do corpo (halo borrado e contorno).
var _halo: Sprite2D = null
var _rim: Sprite2D = null


static func _new_seeds() -> RandomNumberGenerator:
	var stream: RandomNumberGenerator = RandomNumberGenerator.new()
	stream.seed = 1
	return stream


## O bloco "cartas" do vfx_jam.json (guardado), ou {} se não houver.
static func load_cfg() -> Dictionary:
	if _cache.is_empty():
		var data: Dictionary = GameData.load_json(VFX_PATH)
		_cache = {"cartas": data.get("cartas", {}), "slash": data.get("combat_fx_suave", {}).get("slash", {})}
	return _cache["cartas"]


## Cor do naipe (pressa, pausa, eco, ferrugem): a de Palette.suit. O naipe que não existe volta o latão.
static func suit_color(suit: String) -> Color:
	return Palette.suit(suit)


## O CardFx, ou null se o bloco estiver desligado.
static func create() -> CardFx:
	var block: Dictionary = load_cfg()
	if block.is_empty() or not bool(block.get("enabled", true)):
		return null
	var fx: CardFx = CardFx.new()
	fx.name = "CardFx"
	fx.cfg = block
	fx._slash_cfg = _cache.get("slash", {})
	return fx


## Liga ao mundo e ao herói (o CombatFx chama no watch_hero).
func attach(world: CombatWorld, hero: Hero) -> void:
	_world = world
	_hero = hero
	if hero == null:
		return
	if not hero.dodged.is_connected(_on_dodged):
		hero.dodged.connect(_on_dodged)
	if not hero.dodge_ended.is_connected(_on_dodge_ended):
		hero.dodge_ended.connect(_on_dodge_ended)
	if not hero.card_effect.is_connected(_on_card_effect):
		hero.card_effect.connect(_on_card_effect)


## A luz da carta escolhida chegou no herói (chamado pela CardOfferScreen do Programador de UI, se o método existir).
## Anel de luz no chão e fiapos subindo, na cor do naipe, ATRÁS do corpo (camada do chão, abaixo dos bonecos):
## entra em "entra_s", assenta em "assenta_s" e fica baixa ("repouso_alfa") enquanto o herói tiver carta.
## Bloco "cartas"."aura" do vfx_jam.json; "enabled": false desliga. Nunca passa por cima do herói.
func aura_da_escolha(cor: Color) -> void:
	if not _aura_cfg_on():
		return
	_aura = {"color": Color(cor, 1.0), "age": 0.0}
	_aura_kept = Color(cor, 1.0)


## Força do clarão agora: [halo, contorno], 0 a 1 cada (já com o alfa do dado).
## Halo: sobe em entra_s até "alfa", desce em "sai_s". Contorno: "contorno_s" centrado no pico.
func flash_levels() -> Vector2:
	var a: Dictionary = cfg.get("aura", {})
	var c: Dictionary = a.get("clarao", {})
	if _aura.is_empty() or not bool(c.get("enabled", false)):
		return Vector2.ZERO
	var age: float = float(_aura["age"])
	var rise: float = maxf(GameData.num(a, "entra_s", 0.25), 0.001)
	var fall: float = maxf(GameData.num(c, "sai_s", 0.3), 0.001)
	var halo: float = 0.0
	if age < rise:
		halo = 1.0 - pow(1.0 - age / rise, 2.0)
	elif age < rise + fall:
		halo = 1.0 - smoothstep(0.0, 1.0, (age - rise) / fall)
	var half: float = GameData.num(c, "contorno_s", 0.12) * 0.5
	var rim: float = GameData.num(c, "contorno_alfa", 0.9) if absf(age - rise) <= half else 0.0
	return Vector2(halo * GameData.num(c, "alfa", 0.6), rim)


func _flash_sprite(hero: Node2D, mode: float) -> Sprite2D:
	var copy: Sprite2D = Sprite2D.new()
	copy.name = "AuraHalo" if mode < 0.5 else "AuraContorno"
	copy.centered = false
	copy.region_enabled = true
	copy.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = HALO_SHADER
	material.set_shader_parameter("mode", mode)
	copy.material = material
	hero.add_child(copy)
	hero.move_child(copy, 0)  # antes do corpo: fica atrás dele
	return copy


# Copia o quadro de agora do herói para o halo e o contorno (margem para o borrão não ser cortado na borda do quadro).
func _update_flash() -> void:
	var levels: Vector2 = flash_levels()
	var body: Sprite2D = _hero.get_node_or_null(^"Sprite") as Sprite2D
	if levels == Vector2.ZERO or body == null or body.texture == null:
		for copy: Sprite2D in [_halo, _rim]:
			if copy != null and is_instance_valid(copy):
				copy.visible = false
		return
	var c: Dictionary = cfg.get("aura", {}).get("clarao", {})
	if _halo == null or not is_instance_valid(_halo):
		_halo = _flash_sprite(_hero, 0.0)
	if _rim == null or not is_instance_valid(_rim):
		_rim = _flash_sprite(_hero, 1.0)
	var size: Vector2 = body.texture.get_size()
	var area: Rect2 = body.region_rect
	var screen_scale: float = maxf(absf(body.scale.x), 0.01)
	var blur: float = GameData.num(c, "borrao_px", 8.0) / screen_scale
	var rim_px: float = GameData.num(c, "contorno_px", 2.0) / screen_scale
	var grow: float = 1.0 + GameData.num(c, "aumenta", 0.12)
	var region_uv: Vector4 = Vector4(area.position.x / size.x, area.position.y / size.y, area.end.x / size.x, area.end.y / size.y)
	var color: Color = _aura["color"]
	for pair: Array in [[_halo, levels.x, blur * 1.6, grow], [_rim, levels.y, rim_px + 1.0, 1.0]]:
		var copy: Sprite2D = pair[0]
		var margin: float = ceilf(float(pair[2]))
		copy.visible = float(pair[1]) > 0.001
		copy.texture = body.texture
		copy.region_rect = area.grow(margin)
		copy.offset = body.offset - Vector2(margin, margin)
		copy.flip_h = body.flip_h
		copy.position = body.position
		copy.scale = body.scale * float(pair[3])
		var material: ShaderMaterial = copy.material as ShaderMaterial
		material.set_shader_parameter("tint", color)
		material.set_shader_parameter("frame_tex", body.texture)
		material.set_shader_parameter("strength", float(pair[1]))
		material.set_shader_parameter("blur_px", blur)
		material.set_shader_parameter("rim_px", rim_px)
		material.set_shader_parameter("region_uv", region_uv)


func _aura_cfg_on() -> bool:
	return bool(cfg.get("aura", {}).get("enabled", false))


## Força da aura agora (0 a 1): sobe em entra_s, desce até o repouso em assenta_s e fica (ou some, se "fica" for false).
func aura_level() -> float:
	if _aura.is_empty():
		return 0.0
	var a: Dictionary = cfg.get("aura", {})
	var age: float = float(_aura["age"])
	var rise: float = maxf(GameData.num(a, "entra_s", 0.25), 0.001)
	var settle: float = maxf(GameData.num(a, "assenta_s", 0.55), 0.001)
	var rest: float = GameData.num(a, "repouso_alfa", 0.3) if bool(a.get("fica", true)) else 0.0
	if age < rise:
		return 1.0 - pow(1.0 - age / rise, 2.0)  # ease-out
	if age < rise + settle:
		return lerpf(1.0, rest, smoothstep(0.0, 1.0, (age - rise) / settle))
	return rest


## Hero.card_effect: o eco agendado (de qualquer carta de Eco) ganha o anel que se fecha até cair.
## O anel espera a Hora Parada junto com o eco (CombatWorld.schedule_strike das cartas espera).
func _on_card_effect(card_id: StringName, kind: StringName, at: Vector2, data: Dictionary) -> void:
	if kind != Hero.EFFECT_ECO_SCHEDULED:
		return
	var delay: float = float(data.get("delay", 0.0))
	if delay <= 0.0:
		return
	_limit_ghosts()
	_items.append({"kind": Kind.ECO_FECHA, "age": 0.0, "time": delay, "origin": at, "card": card_id,
			"reach": float(data.get("reach", data.get("radius", 1.0)))})


## O CombatFx chama quando um golpe do herói (ou o eco dele) ganha forma. Verdadeiro se o CardFx
## desenhou o golpe no lugar do desenho de sempre (só o eco da Badalada Dupla).
func on_strike(strike: Strike) -> bool:
	if _hero == null:
		return false
	_find_mods()
	if strike.kind == Strike.KIND_ATTACK and not strike.is_echo and _mods.has(MOD_MAO):
		_items.append({"kind": Kind.MAO, "age": 0.0, "time": _slash_time() + 0.14, "origin": strike.origin,
				"direction": strike.direction, "reach": strike.reach, "arc": strike.arc_degrees,
				"seed": _seeds.randi()})
	# O anel que se fecha até o eco nasce do Hero.card_effect (eco_agendado), não daqui.
	if strike.kind == Strike.KIND_SPECIAL and _mods.has(MOD_DUPLA) and strike.is_echo:
		_items.append({"kind": Kind.ECO_BATE, "age": 0.0, "time": 0.45, "origin": strike.origin,
				"reach": strike.reach, "seed": _seeds.randi()})
		return true
	return false


## Envelhece os efeitos, olha as marcas de Lâmina e Muda e se redesenha. Tempo real, como o CombatFx.
func tick(delta: float) -> void:
	var t0: int = Time.get_ticks_usec()
	_tick(delta)
	cost_usec += Time.get_ticks_usec() - t0


func _tick(delta: float) -> void:
	_clock += delta
	var stopped: bool = _world != null and _world.time_stop != null and _world.time_stop.is_stopped()
	if not stopped:
		_rust_clock += delta
	if _hero == null or not is_instance_valid(_hero):
		return
	_find_mods()
	# sala nova (CardFx novo): a aura volta já baixa, assim que o herói estiver com carta (a vaga liga depois do attach)
	if _aura.is_empty() and _aura_kept.a > 0.0 and not _mods.is_empty() and _aura_cfg_on():
		_aura = {"color": _aura_kept, "age": 999.0}
	if not _aura.is_empty():
		_aura["age"] = float(_aura["age"]) + delta
		if aura_level() <= 0.0 and float(_aura["age"]) > 1.0:
			_aura = {}
	_update_flash()
	for item: Dictionary in _items:
		# O anel do eco agendado para na Hora Parada, como o eco (que espera ela acabar).
		if stopped and int(item["kind"]) == Kind.ECO_FECHA:
			continue
		item["age"] = float(item["age"]) + delta
	_items = _items.filter(func(item: Dictionary) -> bool: return float(item["age"]) < float(item["time"]))
	if not _trail.is_empty():
		_trail_step(delta)
	_watch_rust()
	_watch_muda()
	# cor por vaga: as poças da esquiva do herói ganham a cor do naipe da carta da esquiva
	if "trail_color" in _hero:
		_hero.set(&"trail_color", _c("pressa") if _mods.has(MOD_PASSO) else Palette.TIME_CYAN)
	queue_redraw()


## O chão, chamado pelo GroundLayer ANTES dos inimigos: o aviso vermelho desenha por cima.
func draw_ground(canvas: CanvasItem) -> void:
	var t0: int = Time.get_ticks_usec()
	_ground.clear()
	for item: Dictionary in _items:
		match int(item["kind"]):
			Kind.ECO_FECHA:
				_g_eco_fecha(item)
			Kind.ECO_BATE:
				_g_eco_bate(item)
			Kind.PASSO:
				_g_passo(item)
			Kind.MANCHA:
				_g_mancha(item)
	if not _trail.is_empty():
		_g_passo(_trail)
	_g_rastros()
	_g_lentos()
	_g_aura()
	_ground.commit(canvas)
	cost_usec += Time.get_ticks_usec() - t0


func _draw() -> void:
	var t0: int = Time.get_ticks_usec()
	_air.clear()
	for item: Dictionary in _items:
		match int(item["kind"]):
			Kind.MAO:
				_a_mao(item)
			Kind.CLARAO:
				_a_clarao(item)
			Kind.GOTAS:
				_a_gotas(item)
			Kind.ECO_BATE:
				_a_eco_estilhacos(item)
	_a_marks()
	_air.commit(self)
	for item: Dictionary in _items:
		if int(item["kind"]) == Kind.NUMERO:
			_a_numero(item)
	cost_usec += Time.get_ticks_usec() - t0


# --- achados -------------------------------------------------------------------------

func _find_mods() -> void:
	_mods.clear()
	if _hero == null:
		return
	for modifier: CombatModifier in _hero.modifiers():
		var script: Script = modifier.get_script() as Script
		if script != null:
			_mods[script.resource_path.get_file().get_basename()] = modifier


# Cores: os naipes vêm de Palette.suit (fonte única); as outras (lento, números, tinta) do bloco "cores".
func _c(key: String) -> Color:
	if Palette.SUIT_IDS.has(key):
		return Palette.suit(key)
	return Color(str(cfg.get("cores", {}).get(key, "ffffff")))


func _n(section: String, key: String, fallback: float) -> float:
	return GameData.num(cfg.get(section, {}), key, fallback)


func _lim(key: String, fallback: float) -> float:
	return GameData.num(cfg.get("limites", {}), key, fallback)


func _slash_time() -> float:
	return GameData.num(_slash_cfg, "time_s", 0.22)


func _echo_delay() -> float:
	var card: Dictionary = CardFactory.card_cfg(&"eco_especial")
	return float(card.get("repeat_delay", 0.8))


func _limit_ghosts() -> void:
	var ghosts: Array[Dictionary] = _items.filter(func(item: Dictionary) -> bool:
		return int(item["kind"]) == Kind.ECO_FECHA)
	var most: int = int(_lim("fantasmas_eco_max", 2))
	while ghosts.size() >= most and not ghosts.is_empty():
		_items.erase(ghosts.pop_front())


# Metade do alfa onde um aviso vermelho está perto (o aviso fica legível por cima de tudo).
func _warning_scale(ground: Vector2) -> float:
	if _world == null:
		return 1.0
	var radius: float = _lim("aviso_raio_u", 3.2)
	for enemy: Enemy in _world.enemies:
		if enemy.state == Enemy.State.TELEGRAPH and enemy.ground_pos.distance_to(ground) < radius:
			return _lim("aviso_alfa", 0.5)
	return 1.0


func _ground_alpha(alpha: float, ground: Vector2) -> float:
	return minf(alpha, _lim("chao_alfa_max", 0.45)) * _warning_scale(ground)


func _head_top(enemy: Actor) -> Vector2:
	return Iso.to_screen(enemy.ground_pos) - Vector2(0.0, enemy.center_height_px() * 2.0)


# --- Mão Ligeira ---------------------------------------------------------------------

func _a_mao(item: Dictionary) -> void:
	var age: float = float(item["age"])
	var origin: Vector2 = item["origin"]
	var direction: Vector2 = item["direction"]
	var reach: float = float(item["reach"])
	var color: Color = _c("pressa")
	var width: float = _n("mao_ligeira", "fio_px", 3.0)
	_edge(origin, direction, reach, float(item["arc"]), age, color, width, _n("mao_ligeira", "fio_alfa", 0.95))
	for copy: Dictionary in cfg.get("mao_ligeira", {}).get("copias", []):
		_edge(origin, direction, reach, float(item["arc"]), age - float(copy.get("atraso_s", 0.06)), color,
				width * 0.55, float(copy.get("alfa", 0.3)))
	# riscos de velocidade: atrás do herói, contra a direção do golpe
	var streaks: int = int(_n("mao_ligeira", "riscos", 4))
	var life: float = _n("mao_ligeira", "risco_s", 0.16)
	if age < life:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = int(item["seed"])
		var side: Vector2 = direction.orthogonal()
		var length: float = _n("mao_ligeira", "risco_comp_u", 0.9)
		var fade: float = 1.0 - age / life
		for i: int in streaks:
			var lateral: float = (float(i) - float(streaks - 1) * 0.5) * 0.28 + rng.randf_range(-0.06, 0.06)
			var start: Vector2 = origin - direction * rng.randf_range(0.1, 0.4) + side * lateral
			var shift: float = age / life * 0.5
			var a: Vector2 = Iso.to_screen(start - direction * shift * length)
			var b: Vector2 = Iso.to_screen(start - direction * (shift * length + length * rng.randf_range(0.5, 0.9)))
			var col: Color = Color(color, _n("mao_ligeira", "risco_alfa", 0.8) * fade)
			_air.line(a, b, _n("mao_ligeira", "risco_larg_px", 2.5), col)


# O fio varre o arco como o corte de CombatFxSuave (mesma cabeça e mesma cauda), só na borda de fora.
func _edge(origin: Vector2, direction: Vector2, reach: float, arc_degrees: float, age: float, color: Color,
		width: float, alpha: float) -> void:
	if age <= 0.0:
		return
	var time: float = _slash_time()
	var sweep: float = GameData.num(_slash_cfg, "sweep_s", 0.09)
	var lag: float = GameData.num(_slash_cfg, "tail_lag_s", 0.04)
	var head: float = 1.0 - pow(1.0 - clampf(age / sweep, 0.0, 1.0), 3.0)
	var tail_x: float = clampf((age - lag) / maxf(time - lag, 0.001), 0.0, 1.0)
	var tail: float = tail_x * tail_x * (3.0 - 2.0 * tail_x)
	if head - tail < 0.002:
		return
	var half: float = deg_to_rad(arc_degrees) * 0.5
	var base: float = direction.angle()
	var fade: float = 1.0 - clampf((age - time * 0.7) / (time * 0.3), 0.0, 1.0)
	var path: PackedVector2Array = PackedVector2Array()
	var segments: int = 16
	for j: int in segments + 1:
		var u: float = lerpf(tail, head, float(j) / float(segments))
		var angle: float = lerpf(base - half, base + half, u)
		path.append(Iso.to_screen(origin + Vector2.from_angle(angle) * reach))
	_air.strip(path, width, Color(color, alpha * fade))


# --- Passo Duplo ---------------------------------------------------------------------

func _on_dodged(origin: Vector2, _direction: Vector2) -> void:
	_find_mods()
	if not _mods.has(MOD_PASSO):
		return
	var used: int = maxi(_hero.max_dodge_charges() - _hero.dodge_charges(), 1)
	_trail = {"kind": Kind.PASSO, "age": 0.0, "time": 99.0, "points": PackedVector2Array([origin]),
			"second": used >= 2, "used": used, "open": true}


func _on_dodge_ended(_origin: Vector2, _direction: Vector2) -> void:
	if _trail.is_empty():
		return
	_trail["open"] = false
	if OS.has_feature("debug") and OS.get_cmdline_user_args().has("--cardfx-debug"):
		print("[CardFx] rastro fechado: %d pontos, segunda=%s" % [(_trail["points"] as PackedVector2Array).size(), _trail["second"]])
	_trail["age"] = 0.0
	_trail["time"] = _n("passo_duplo", "faixa_s", 0.32)
	_items.append(_trail)
	_trail = {}


func _trail_step(delta: float) -> void:
	var points: PackedVector2Array = _trail["points"]
	if points.is_empty() or points[points.size() - 1].distance_to(_hero.ground_pos) > 0.08:
		points.append(_hero.ground_pos)
		_trail["points"] = points
	if _hero.state != Hero.State.DODGE:
		_on_dodge_ended(_hero.ground_pos, Vector2.ZERO)
	else:
		_trail["age"] = float(_trail["age"]) + delta


func _g_passo(item: Dictionary) -> void:
	var points: PackedVector2Array = item["points"]
	if points.size() < 2:
		return
	var open: bool = bool(item.get("open", false))
	var fade: float = 1.0 if open else 1.0 - float(item["age"]) / float(item["time"])
	var color: Color = _c("pressa")
	var width: float = _n("passo_duplo", "faixa_px", 3.0)
	var sep: float = _n("passo_duplo", "faixa_sep_px", 9.0) * 0.5
	var lines: int = 2 if bool(item["second"]) else 1
	var alpha: float = _ground_alpha(_n("passo_duplo", "faixa_alfa", 0.45), points[points.size() - 1]) * fade
	for line_index: int in lines:
		var offset: float = 0.0 if lines == 1 else (-sep if line_index == 0 else sep)
		var path: PackedVector2Array = PackedVector2Array()
		for i: int in points.size():
			var here: Vector2 = Iso.to_screen(points[i])
			var ahead: Vector2 = Iso.to_screen(points[mini(i + 1, points.size() - 1)]) - Iso.to_screen(points[maxi(i - 1, 0)])
			var normal: Vector2 = ahead.orthogonal().normalized() if ahead.length() > 0.001 else Vector2.ZERO
			path.append(here + normal * offset)
		# afina para trás: o começo do rastro é o mais velho
		var count: int = path.size()
		# tinta por baixo (contraste no piso escuro), depois o risco laranja
		var ink: Color = _c("tinta")
		for i: int in count - 1:
			var t: float = float(i + 1) / float(count - 1)
			_ground.line(path[i], path[i + 1], width * (0.5 + 0.5 * t) + 2.0, Color(ink, alpha * 0.8 * (0.5 + 0.5 * t)))
		for i: int in count - 1:
			var t: float = float(i + 1) / float(count - 1)
			_ground.line(path[i], path[i + 1], width * (0.5 + 0.5 * t), Color(color, alpha * (0.5 + 0.5 * t)))
	if lines == 2:
		var pip: float = _n("passo_duplo", "pips_px", 6.0)
		var start: Vector2 = Iso.to_screen(points[0])
		for k: int in int(item["used"]):
			var at: Vector2 = start + Vector2((float(k) - float(int(item["used"]) - 1) * 0.5) * (pip + 4.0), 0.0)
			var h: float = pip * 0.5
			var col: Color = Color(color, alpha)
			_ground.quad4(at + Vector2(-h, 0.0), at + Vector2(0.0, -h * 0.5), at + Vector2(h, 0.0),
					at + Vector2(0.0, h * 0.5), col, col, col, col)


# --- Rastro de Ferrugem --------------------------------------------------------------

# As faixas vivas que a carta guarda (card_rastro_ferrugem.strips(): origin, end, width, seconds_left, total).
func _g_rastros() -> void:
	var mod: Object = _mods.get(MOD_RASTRO)
	if mod == null or not is_instance_valid(mod) or not bool(cfg.get("rastro_ferrugem", {}).get("enabled", true)):
		return
	var list: Array = mod.call(&"strips")
	for strip: Dictionary in list:
		_g_rastro(strip)


func _g_rastro(strip: Dictionary) -> void:
	var origin: Vector2 = strip["origin"]
	var end: Vector2 = strip["end"]
	var length: float = origin.distance_to(end)
	if length < 0.05:
		return
	var along: Vector2 = (end - origin) / length
	var side: Vector2 = along.orthogonal() * (float(strip["width"]) * 0.5)
	var left: float = float(strip["seconds_left"])
	var born: float = float(strip["total"]) - left
	var fade: float = clampf(born / maxf(_n("rastro_ferrugem", "entra_s", 0.15), 0.01), 0.0, 1.0) 			* clampf(left / maxf(_n("rastro_ferrugem", "sai_s", 0.6), 0.01), 0.0, 1.0)
	var alpha: float = _ground_alpha(_n("rastro_ferrugem", "alfa", 0.45), origin.lerp(end, 0.5)) * fade
	if alpha <= 0.002:
		return
	var green: Color = _c("ferrugem")
	var ink: Color = _c("tinta")
	var rim: Color = green.darkened(0.35)
	# a chapa: tinta por baixo (contraste no piso escuro) e a borda dura verde por fora
	var a: Vector2 = Iso.to_screen(origin - side)
	var b: Vector2 = Iso.to_screen(origin + side)
	var c: Vector2 = Iso.to_screen(end + side)
	var d: Vector2 = Iso.to_screen(end - side)
	var plate: Color = Color(ink.lerp(green, _n("rastro_ferrugem", "chapa_verde", 0.3)), alpha * _n("rastro_ferrugem", "chapa", 0.85))
	_ground.quad4(a, b, c, d, plate, plate, plate, plate)
	var edge: Color = Color(green.darkened(0.25), alpha)
	var edge_px: float = _n("rastro_ferrugem", "borda_px", 2.0)
	_ground.line(a, d, edge_px, edge)
	_ground.line(b, c, edge_px, edge)
	_ground.line(a, b, edge_px, edge)
	_ground.line(d, c, edge_px, edge)
	# o desenho das manchas é fixo por faixa (sai da origem dela) e cresce junto com a esquiva
	var salt: int = (int(origin.x * 100.0) * 73856093) ^ (int(origin.y * 100.0) * 19349663)
	var per_u: float = _n("rastro_ferrugem", "manchas_por_u", 3.0)
	var hz: float = _n("rastro_ferrugem", "bolha_hz", 1.2)
	var r_min: float = _n("rastro_ferrugem", "mancha_u_min", 0.12)
	var r_max: float = _n("rastro_ferrugem", "mancha_u_max", 0.26)
	for i: int in int(floor(length * per_u)):
		var distance: float = (float(i) + 0.2 + 0.6 * _hash01(salt, i)) / per_u
		if distance > length:
			continue
		var lateral: float = (_hash01(salt, i + 100) * 2.0 - 1.0) * 0.55
		var spot: Vector2 = Iso.to_screen(origin + along * distance + side * lateral)
		var pulse: float = 0.88 + 0.12 * sin(_rust_clock * TAU * hz + _hash01(salt, i + 200) * TAU)
		var radius: float = lerpf(r_min, r_max, _hash01(salt, i + 300)) * Iso.UNIT_PX * pulse
		# borda dura barata: um disco escuro de 7 lados um pouco maior por baixo do disco verde
		_ground.disc(spot, radius + 1.5, Color(rim, alpha), 7, 0.5)
		_ground.disc(spot, radius, Color(green, alpha * 0.9), 7, 0.5)
	# vapor: poucos fiapos verdes que sobem das manchas e somem (a Hora Parada congela o relógio)
	var wisps: int = int(_n("rastro_ferrugem", "vapor", 6.0))
	var cycle: float = maxf(_n("rastro_ferrugem", "vapor_s", 1.6), 0.2)
	var rise: float = _n("rastro_ferrugem", "vapor_sobe_px", 26.0)
	var fog: Color = green.lightened(0.18)
	for j: int in wisps:
		var clock: float = _rust_clock / cycle + _hash01(salt, j + 400)
		var phase: float = clock - floor(clock)
		var round_index: int = int(floor(clock))
		var distance: float = _hash01(salt, j * 7 + round_index * 13 + 500) * length
		var lateral: float = (_hash01(salt, j * 11 + round_index * 17 + 600) * 2.0 - 1.0) * 0.6
		var base: Vector2 = Iso.to_screen(origin + along * distance + side * lateral)
		var sway: float = sin(phase * TAU + float(j)) * 3.0
		var mist: float = _n("rastro_ferrugem", "vapor_alfa", 0.22) * sin(phase * PI) * fade
		_ground.soft_disc(base + Vector2(sway, -phase * rise), 5.0 + phase * 5.0, Color(fog, mist), 6, 0.8)


# Número entre 0 e 1 que só depende de (salt, index): o mesmo desenho em todo quadro.
static func _hash01(salt: int, index: int) -> float:
	return fposmod(sin(float(absi(salt) % 9973) * 12.9898 + float(index) * 78.233) * 43758.5453, 1.0)


# --- Badalada Dupla ------------------------------------------------------------------

# O anel roxo que se fecha: um arco de 2 px que completa a volta até a hora do eco, no raio do golpe.
func _g_eco_fecha(item: Dictionary) -> void:
	var origin: Vector2 = item["origin"]
	var reach: float = float(item["reach"])
	var p: float = clampf(float(item["age"]) / float(item["time"]), 0.0, 1.0)
	var color: Color = _c("eco")
	var width: float = _n("badalada_dupla", "fio_px", 2.0)
	var alpha: float = _ground_alpha(_n("badalada_dupla", "alfa", 0.45), origin)
	_ring_path(origin, reach, 0.0, 1.0, width, Color(color, alpha * 0.35), 48)
	_ring_path(origin, reach, 0.0, p, width * 1.4, Color(color, alpha * _n("badalada_dupla", "fecha_alfa", 0.7) / 0.45), 48)


func _g_eco_bate(item: Dictionary) -> void:
	var origin: Vector2 = item["origin"]
	var reach: float = float(item["reach"])
	var p: float = clampf(float(item["age"]) / float(item["time"]), 0.0, 1.0)
	var color: Color = _c("eco")
	var fade: float = pow(1.0 - p, 1.5)
	var alpha: float = _ground_alpha(_n("badalada_dupla", "alfa", 0.45) * 1.4 * fade, origin)
	_ring_path(origin, reach * (0.9 + 0.1 * p), 0.0, 1.0, _n("badalada_dupla", "fio_px", 2.0), Color(color, alpha), 48)


func _a_eco_estilhacos(item: Dictionary) -> void:
	var origin: Vector2 = item["origin"]
	var reach: float = float(item["reach"])
	var p: float = clampf(float(item["age"]) / float(item["time"]), 0.0, 1.0)
	var count: int = int(_n("badalada_dupla", "estilhacos", 6))
	var size: float = _n("badalada_dupla", "estilhaco_px", 6.0)
	var color: Color = _c("eco")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(item["seed"])
	for i: int in count:
		var angle: float = TAU * float(i) / float(count) + rng.randf_range(-0.3, 0.3)
		var dir: Vector2 = Vector2.from_angle(angle)
		var at: Vector2 = Iso.to_screen(origin + dir * reach * (0.95 + 0.25 * p))
		var rise: float = 14.0 * p
		var a: float = (1.0 - p) * 0.9
		var tip: Vector2 = at - Vector2(0.0, rise)
		_air.tri(tip + Vector2(-size * 0.4, 0.0), tip + Vector2(0.0, -size), tip + Vector2(size * 0.4, 0.0), Color(color, a))


# --- Lento ------------------------------------------------------------------------------
# Anel tracejado de marcas de relógio sob cada inimigo Lento (de qualquer carta), lido do EnemyStatus. Parado vence:
# sem anel no chão. Entra e sai pelo tempo do próprio estado (total - restante), sem guardar nada aqui.
# Aura: anel no chão em volta dos pés + fiapos que sobem. Desenhada na camada do chão, então o corpo do herói
# a cobre onde os dois se cruzam: fica atrás, e o casaco não ganha luz nenhuma.
func _g_aura() -> void:
	var level: float = aura_level()
	if level <= 0.001 or _hero == null or not is_instance_valid(_hero):
		return
	var a: Dictionary = cfg.get("aura", {})
	var color: Color = _aura["color"]
	var age: float = float(_aura["age"])
	var feet: Vector2 = _hero.position
	var radius: float = GameData.num(a, "raio_u", 0.65) * Iso.UNIT_PX
	var peak: float = GameData.num(a, "pico_alfa", 0.8)
	var alpha: float = peak * level
	_ground.soft_disc(feet, radius * 1.15, Color(color, alpha * GameData.num(a, "brilho_chao", 0.5)), 24, 0.5)
	_ground.ring(feet, radius, GameData.num(a, "aro_px", 4.0), Color(color, alpha), 32, 0.5)
	_ground.ring(feet, radius + 3.0, 1.5, Color(Color("f4ead5"), alpha * 0.5), 32, 0.5)
	# fiapos: sobem do anel até "fio_altura_px", em laço; no repouso andam mais devagar ("quase parada")
	var wisps: int = int(GameData.num(a, "fios", 7.0))
	var height: float = GameData.num(a, "fio_altura_px", 120.0)
	var length: float = GameData.num(a, "fio_comprimento_px", 28.0)
	var width: float = GameData.num(a, "fio_px", 3.0)
	var burst: float = clampf(1.0 - (age - GameData.num(a, "entra_s", 0.25)) / maxf(GameData.num(a, "assenta_s", 0.55), 0.001), 0.0, 1.0)
	var period: float = lerpf(GameData.num(a, "fio_volta_repouso_s", 2.6), GameData.num(a, "fio_volta_s", 0.9), burst)
	for i: int in wisps:
		var spot: float = TAU * (float(i) + 0.5) / float(wisps)
		var base: Vector2 = feet + Vector2(cos(spot) * radius * 0.9, sin(spot) * radius * 0.45)
		var phase: float = fmod(_clock / maxf(period, 0.05) + float(i) * 0.37, 1.0)
		var y0: float = phase * height
		var sway: float = sin(_clock * 2.0 + float(i) * 1.7) * 3.0
		var tip: Vector2 = base + Vector2(sway, -y0 - length)
		var tail: Vector2 = base + Vector2(sway * 0.5, -y0)
		var fade: float = alpha * sin(phase * PI)
		var side: Vector2 = Vector2(width * 0.5, 0.0)
		# cauda (embaixo) transparente, cabeça (em cima) acesa: luz que sobe, não um risco chapado
		_ground.quad4(tail - side, tail + side, tip + side * 0.6, tip - side * 0.6,
				Color(color, 0.0), Color(color, 0.0), Color(color, fade), Color(color, fade))


func _g_lentos() -> void:
	var block: Dictionary = cfg.get("lento", {})
	if _world == null or not bool(block.get("enabled", true)):
		return
	var marks: int = maxi(int(_n("lento", "marcas", 12.0)), 1)
	var dash: float = clampf(_n("lento", "traco", 0.5), 0.05, 0.95) / float(marks)
	var spin: float = fmod(_rust_clock * _n("lento", "gira_voltas_s", 0.06), 1.0)
	var color: Color = _c("lento")
	for enemy: Enemy in _world.enemies:
		if not is_instance_valid(enemy) or not enemy.is_alive() or enemy.status == null:
			continue
		var status: EnemyStatus = enemy.status
		if not status.is_active(EnemyStatus.LENTO) or status.is_stopped():
			continue
		var left: float = status.seconds_left(EnemyStatus.LENTO)
		var gone: float = status.total(EnemyStatus.LENTO) - left
		var fade: float = clampf(gone / maxf(_n("lento", "entra_s", 0.15), 0.001), 0.0, 1.0) \
				* clampf(left / maxf(_n("lento", "sai_s", 0.3), 0.001), 0.0, 1.0)
		var alpha: float = _ground_alpha(_n("lento", "alfa", 0.45) * fade, enemy.ground_pos)
		if alpha <= 0.01:
			continue
		var reach: float = enemy.body_radius + _n("lento", "raio_extra_u", 0.35)
		for i: int in marks:
			var start: float = spin + float(i) / float(marks) - dash * 0.5
			var strong: bool = i % maxi(marks / 4, 1) == 0
			var width: float = _n("lento", "marca_forte_px", 3.0) if strong else _n("lento", "px", 2.0)
			_ring_path(enemy.ground_pos, reach, start, start + dash, width, Color(color, alpha), 48)


# Anel no chão (elipse 2:1 pela projeção): de from a to voltas, começando em cima.
func _ring_path(origin: Vector2, reach: float, from: float, to: float, width: float, color: Color, segments: int) -> void:
	var path: PackedVector2Array = PackedVector2Array()
	var steps: int = maxi(int(float(segments) * (to - from)), 2)
	for i: int in steps + 1:
		var u: float = lerpf(from, to, float(i) / float(steps))
		path.append(Iso.to_screen(origin + Vector2.from_angle(-PI * 0.5 + TAU * u) * reach))
	_ground.strip(path, width, color)


# --- Lâmina Corroída -----------------------------------------------------------------

## Liga o EnemyStatus.pulsed de cada inimigo vivo uma vez (_rust_seen: id -> inimigo ligado). O pulso vale para
## qualquer Ferrugem (Lâmina Corroída, Badalada Oxidante, Rastro de Ferrugem): o estado é do inimigo, não da carta.
func _watch_rust() -> void:
	if _world == null:
		return
	for enemy: Enemy in _world.enemies:
		if not is_instance_valid(enemy) or enemy.status == null:
			continue
		var id: int = enemy.get_instance_id()
		if not _rust_seen.has(id):
			enemy.status.pulsed.connect(_on_rust_pulsed.bind(enemy))
			_rust_seen[id] = enemy
	for id: Variant in _rust_seen.keys():
		if not is_instance_valid(_rust_seen[id]):
			_rust_seen.erase(id)


func _on_rust_pulsed(stacks: int, damage: float, enemy: Enemy) -> void:
	if is_instance_valid(enemy) and enemy.is_alive():
		_rust_pulse(enemy, stacks, damage)


func _rust_pulse(enemy: Actor, stacks: int, damage: float) -> void:
	var gap: float = _n("lamina_corroida", "clarao_s", 0.12)
	_items.append({"kind": Kind.CLARAO, "age": 0.0, "time": gap, "enemy": enemy})
	_items.append({"kind": Kind.MANCHA, "age": 0.0, "time": 0.5, "origin": enemy.ground_pos, "stacks": stacks})
	_items.append({"kind": Kind.GOTAS, "age": 0.0, "time": 0.4, "enemy": enemy, "seed": _seeds.randi(),
			"from": Iso.to_screen(enemy.ground_pos) - Vector2(0.0, enemy.center_height_px())})
	if bool(cfg.get("lamina_corroida", {}).get("numero", true)):
		_items.append({"kind": Kind.NUMERO, "age": 0.0, "time": _n("lamina_corroida", "numero_s", 0.7),
				"at": _head_top(enemy), "text": str(maxi(roundi(damage), 1)), "color": _c("ferrugem_numero"),
				"size": int(_n("lamina_corroida", "numero_px", 18.0))})


func _a_clarao(item: Dictionary) -> void:
	var enemy: Actor = item["enemy"]
	if not is_instance_valid(enemy):
		return
	var p: float = clampf(float(item["age"]) / float(item["time"]), 0.0, 1.0)
	var center: Vector2 = Iso.to_screen(enemy.ground_pos) - Vector2(0.0, enemy.center_height_px())
	var a: float = _n("lamina_corroida", "clarao_alfa", 0.55) * (1.0 - p)
	_air.soft_disc(center, enemy.center_height_px() * (0.9 + 0.3 * p), Color(_c("ferrugem"), a), 18)


func _a_gotas(item: Dictionary) -> void:
	var p: float = clampf(float(item["age"]) / float(item["time"]), 0.0, 1.0)
	var from: Vector2 = item["from"]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(item["seed"])
	for i: int in int(_n("lamina_corroida", "gotas", 2)):
		var dx: float = rng.randf_range(-14.0, 14.0)
		var drop: Vector2 = from + Vector2(dx, 34.0 * p * p + 4.0 * p)
		var a: float = (1.0 - p) * 0.9
		_air.disc(drop, 2.6, Color(_c("ferrugem"), a), 8)


func _g_mancha(item: Dictionary) -> void:
	var origin: Vector2 = item["origin"]
	var p: float = clampf(float(item["age"]) / float(item["time"]), 0.0, 1.0)
	var alpha: float = _ground_alpha(_n("lamina_corroida", "mancha_alfa", 0.4) * (1.0 - p), origin)
	var radius: float = _n("lamina_corroida", "mancha_u", 0.5) * Iso.UNIT_PX * (0.7 + 0.3 * p)
	# borda dura: miolo cheio e um anel mais escuro por fora
	_ground.disc(Iso.to_screen(origin), radius, Color(_c("ferrugem"), alpha), 18, 0.5)
	_ground.ring(Iso.to_screen(origin), radius, 2.5, Color(_c("ferrugem").darkened(0.3), alpha), 18, 0.5)


func _a_numero(item: Dictionary) -> void:
	var p: float = clampf(float(item["age"]) / float(item["time"]), 0.0, 1.0)
	var rise: float = _n("lamina_corroida", "numero_sobe_px", 26.0) * (1.0 - pow(1.0 - p, 2.0))
	var at: Vector2 = Vector2(item["at"]) - Vector2(0.0, rise + 10.0)
	var font: Font = UiFonts.text_bold()
	var size: int = int(item["size"])
	var color: Color = item["color"]
	var fade: float = 1.0 - clampf((p - 0.6) / 0.4, 0.0, 1.0)
	var text: String = str(item["text"])
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var ink: Color = Color(_c("tinta"), fade)
	draw_string_outline(font, at - Vector2(width * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, ink)
	draw_string(font, at - Vector2(width * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(color, fade))


# --- marcas de estado sobre o inimigo ------------------------------------------------

# Pinos de ferrugem (até 5, quadrados de 6 px em arco sobre a cabeça) e o ícone de pausa do Parado.
# Ficam acima da cabeça, nunca no corpo nem no chão: o aviso vermelho do inimigo não é coberto.
func _a_marks() -> void:
	# "marca.enabled": false desliga os pinos e o ícone de pausa (a UI do Programador Líder fica com os ícones de estado).
	if not bool(cfg.get("marca", {}).get("enabled", true)):
		return
	if _world == null:
		return
	for enemy: Enemy in _world.enemies:
		if not is_instance_valid(enemy) or not enemy.is_alive() or enemy.status == null:
			continue
		var stacks: int = enemy.status.stacks(EnemyStatus.FERRUGEM)
		if stacks > 0:
			var lift: float = _n("lamina_corroida", "acima_cabeca_px", 44.0)
			if _is_parado(enemy):
				lift += _n("badalada_muda", "icone_px", 18.0) + 10.0
			_pins(_head_top(enemy) - Vector2(0.0, lift), stacks, enemy.status.seconds_left(EnemyStatus.FERRUGEM))
		if _is_parado(enemy):
			_pause_icon(_head_top(enemy) - Vector2(0.0, _n("badalada_muda", "acima_barra_px", 14.0) + 16.0))


func _is_parado(enemy: Actor) -> bool:
	var foe: Enemy = enemy as Enemy
	return foe != null and foe.status != null and foe.status.is_stopped()


# Rebites quadrados verdes em arco; o último pisca quando a pilha está para acabar.
func _pins(center: Vector2, stacks: int, time_left: float) -> void:
	var size: float = _n("lamina_corroida", "pino_px", 6.0)
	var radius: float = _n("lamina_corroida", "pino_raio_px", 24.0)
	var arc: float = deg_to_rad(_n("lamina_corroida", "pino_arco_graus", 110.0))
	var color: Color = _c("ferrugem")
	var ink: Color = _c("tinta")
	var blink: float = 1.0 if time_left > 0.8 or fmod(_clock, 0.2) < 0.1 else 0.35
	for i: int in clampi(stacks, 0, 5):
		var u: float = 0.5 if stacks == 1 else float(i) / float(stacks - 1)
		var angle: float = -PI * 0.5 + (u - 0.5) * arc
		var at: Vector2 = center + Vector2(cos(angle), sin(angle) * 0.55) * radius + Vector2(0.0, radius * 0.5)
		var half: float = size * 0.5
		_air.quad4(at + Vector2(-half - 1.5, -half - 1.5), at + Vector2(half + 1.5, -half - 1.5),
				at + Vector2(half + 1.5, half + 1.5), at + Vector2(-half - 1.5, half + 1.5),
				Color(ink, 0.9), Color(ink, 0.9), Color(ink, 0.9), Color(ink, 0.9))
		var fill: Color = Color(color, blink if i == stacks - 1 else 1.0)
		_air.quad4(at + Vector2(-half, -half), at + Vector2(half, -half), at + Vector2(half, half),
				at + Vector2(-half, half), fill, fill, fill, fill)


# Ícone de pausa num aro, 18 px: o ponteiro parou. Sem anel no chão.
func _pause_icon(center: Vector2) -> void:
	var size: float = _n("badalada_muda", "icone_px", 18.0)
	var color: Color = _c("pausa")
	var ink: Color = _c("tinta")
	_air.disc(center, size * 0.5 + 2.0, Color(ink, 0.85), 20)
	_air.ring(center, size * 0.5, _n("badalada_muda", "aro_px", 2.0), color, 20)
	var bar: float = size * 0.13
	var tall: float = size * 0.5
	for dx: float in [-size * 0.14, size * 0.14]:
		_air.quad4(center + Vector2(dx - bar, -tall * 0.5), center + Vector2(dx + bar, -tall * 0.5),
				center + Vector2(dx + bar, tall * 0.5), center + Vector2(dx - bar, tall * 0.5),
				color, color, color, color)


# Verniz ciano na borda do corpo parado: o mesmo parâmetro do actor_sprite.gdshader da Hora Parada.
func _watch_muda() -> void:
	# Todo inimigo Parado (Badalada Muda ou Golpe Arrastado), lido do EnemyStatus.
	var now: Dictionary = {}
	if _world != null:
		for enemy: Enemy in _world.enemies:
			if is_instance_valid(enemy) and enemy.is_alive() and _is_parado(enemy):
				now[enemy.get_instance_id()] = enemy
	for key: Variant in now.keys():
		if not _rim_enemies.has(key):
			_set_rim(now[key], true)
	for key: Variant in _rim_enemies.keys():
		if not now.has(key):
			var enemy: Enemy = _rim_enemies[key]
			if is_instance_valid(enemy):
				_set_rim(enemy, false)
	_rim_enemies = now


func _set_rim(enemy: Node2D, on: bool) -> void:
	var sprite: ActorSprite = enemy.get_node_or_null("Sprite") as ActorSprite
	if sprite == null:
		return
	var material: ShaderMaterial = sprite.material as ShaderMaterial
	if material == null:
		return
	var color: Color = _c("pausa")
	color.a = _n("badalada_muda", "borda_alfa", 0.9) if on else 0.0
	material.set_shader_parameter("mark_color", color)
	material.set_shader_parameter("mark_glaze", _n("badalada_muda", "vernizamento", 0.12) if on else 0.0)
