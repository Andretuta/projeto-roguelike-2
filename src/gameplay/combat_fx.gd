class_name CombatFx
extends Node2D
## Efeitos placeholder do combate, desenhados acima dos personagens: corte do
## herói, anel da Badalada, faísca do acerto e estouro (morte, projétil).
## Formas em marfim com borda ciano (direção de arte, seção 5). Quando a arte
## existir, cada efeito vira uma tira animada no mesmo lugar e tamanho.
## Efeitos fluidos ([2] Artista Técnico, 01/12/2026, ok do Programador Líder): com
## vfx_jam.json "combat_fx_suave.enabled" ligado, o desenho e os tempos vêm de
## CombatFxSuave (src/vfx/combat_fx_suave.gd), 1 chamada de desenho no ar e 1 de
## poeira no chão; desligado, tudo fica como antes e não há poeira.

enum Kind { SLASH, RING, SPARK, BURST, DUST }

const SLASH_TIME: float = 0.16
const RING_TIME: float = 0.28
const SPARK_TIME: float = 0.14
const BURST_TIME: float = 0.3
const SLASH_INNER_RATIO: float = 0.55
## Teto de efeitos vivos (o Estalo em 20 inimigos solta muitos de uma vez):
## acima dele, o mais velho sai primeiro.
const MAX_ITEMS: int = 96

var _items: Array[Dictionary] = []
## O desenho suave, ou null (desligado no vfx_jam.json, ou trocado por teste).
var suave: CombatFxSuave = CombatFxSuave.create()
## Efeitos das cartas (CardFx), ou null se o bloco "cartas" do vfx_jam.json estiver desligado.
var cards: CardFx = CardFx.create()
## Efeitos com arte livre CC0 (Kenney, PVFX) no lugar do desenho por código, por dado; null se desligado (vfx_jam.json "vfx_livres").
var sprites: SpriteFx = SpriteFx.create()
## Peso do golpe ao bater e ao apanhar (zoom, empurrão, achatar, lascas, onda, vinheta), ou null se o bloco
## "impacto" do vfx_jam.json estiver desligado ([2] Artista Técnico, 02/12/2026).
var impact: ImpactFx = ImpactFx.create()
var _hero: Hero = null
## Sorteios dos desenhos num fluxo próprio: efeito visual nunca gasta o randf()/randi() global, que é o da luta.
var _seeds: RandomNumberGenerator = CombatFxSuave._new_seeds()


# O CardFx nasce filho do CombatFx: se o CombatFx for liberado sem entrar na árvore (testes), leva o CardFx junto.
func _init() -> void:
	if cards != null:
		add_child(cards)
	if sprites != null:
		add_child(sprites)
	if impact != null:
		add_child(impact)


## Duração do efeito: a do suave quando ligado, senão a de antes.
func _time(kind: Kind, old_time: float) -> float:
	return suave.time_of(kind) if suave != null else old_time


func _add(item: Dictionary) -> void:
	_items.append(item)
	if _items.size() > MAX_ITEMS:
		_items.remove_at(0)


## Corte em arco no chão.
func slash(origin: Vector2, direction: Vector2, reach: float, arc_degrees: float,
		heavy: bool) -> void:
	if sprites == null or not sprites.add_slash(origin, direction, reach, arc_degrees, heavy):
		_add({"kind": Kind.SLASH, "age": 0.0, "time": _time(Kind.SLASH, SLASH_TIME), "origin": origin,
				"direction": direction, "reach": reach, "arc": arc_degrees, "heavy": heavy})
	if heavy:
		dust(origin, direction, &"heavy")


## Anel que cresce até o raio dado.
func ring(origin: Vector2, radius: float) -> void:
	_add({"kind": Kind.RING, "age": 0.0, "time": _time(Kind.RING, RING_TIME), "origin": origin,
			"radius": radius})


## Faísca do acerto, a height_px acima do ponto do chão.
func spark(ground: Vector2, height_px: float, heavy: bool) -> void:
	if sprites != null and sprites.add_spark(ground, height_px, heavy):
		return
	_add({"kind": Kind.SPARK, "age": 0.0, "time": _time(Kind.SPARK, SPARK_TIME), "origin": ground,
			"height": height_px, "heavy": heavy, "angle": _seeds.randf() * TAU})


## Estouro simples na cor dada (morte de inimigo, projétil que some).
func burst(ground: Vector2, height_px: float, color: Color, size_px: float) -> void:
	if sprites != null and sprites.add_death(ground, height_px, color, size_px):
		return
	_add({"kind": Kind.BURST, "age": 0.0, "time": _time(Kind.BURST, BURST_TIME), "origin": ground,
			"height": height_px, "color": color, "size": size_px})


## Poeira deitada no chão. kind: &"step" (passo da corrida), &"dodge_start",
## &"dodge_end", &"heavy" (golpe forte) ou &"special" (Badalada); a força de cada
## um vem do vfx_jam.json. Só com o suave ligado; não nasce na cena de subida (o
## GroundLayer desloca o que não é do herói).
func dust(ground: Vector2, direction: Vector2, kind: StringName = &"step") -> void:
	if suave == null:
		return
	var strength: float = suave.dust_strength(kind)
	if strength <= 0.0:
		return
	var world: CombatWorld = get_parent() as CombatWorld
	if world != null and world.scenery_drop != 0.0:
		return
	if sprites != null and sprites.add_dust(ground, direction, strength):
		return
	_add({"kind": Kind.DUST, "age": 0.0, "time": suave.time_of(Kind.DUST), "origin": ground,
			"direction": direction, "strength": strength})


## Liga a poeira aos sinais do herói. O fx é novo a cada sala, então a ligação
## some com o fx velho; o is_connected cobre add_hero chamado duas vezes.
func watch_hero(hero: Hero) -> void:
	if hero == null:
		return
	_hero = hero
	if cards != null:
		if cards.get_parent() == null:
			add_child(cards)
		cards.attach(get_parent() as CombatWorld, hero)
	if impact != null:
		impact.attach(get_parent() as CombatWorld, hero)
	if not hero.stepped.is_connected(_on_hero_stepped):
		hero.stepped.connect(_on_hero_stepped)
	if not hero.dodged.is_connected(_on_hero_dodged):
		hero.dodged.connect(_on_hero_dodged)
	if not hero.dodge_ended.is_connected(_on_hero_dodge_ended):
		hero.dodge_ended.connect(_on_hero_dodge_ended)
	if not hero.special_started.is_connected(_on_hero_special):
		hero.special_started.connect(_on_hero_special)


func _on_hero_stepped(origin: Vector2, direction: Vector2) -> void:
	dust(origin, direction, &"step")


func _on_hero_dodged(origin: Vector2, direction: Vector2) -> void:
	if sprites != null:
		sprites.begin_dodge(origin, direction)
	dust(origin, direction, &"dodge_start")


func _on_hero_dodge_ended(origin: Vector2, direction: Vector2) -> void:
	dust(origin, -direction, &"dodge_end")


func _on_hero_special() -> void:
	if _hero != null:
		dust(_hero.ground_pos, Vector2.ZERO, &"special")


## Desenho no chão, chamado pelo GroundLayer (abaixo dos bonecos): a poeira.
func draw_ground(canvas: CanvasItem) -> void:
	if suave != null:
		suave.draw_ground(canvas, _items)
	if sprites != null:
		sprites.draw_ground(canvas)


## Escala do tempo da simulação pedida pelos efeitos (1 = normal; a câmera lenta do último inimigo da onda).
func time_scale() -> float:
	return impact.time_scale() if impact != null else 1.0


## Desenha a forma de um golpe (usado nos golpes repetidos pelas cartas de Eco).
func strike_shape(strike: Strike) -> void:
	if cards != null and cards.on_strike(strike):
		return  # o eco da Badalada Dupla é desenhado pelo CardFx (contorno roxo)
	if strike.shape == Strike.Shape.CIRCLE:
		ring(strike.origin, strike.reach)
	else:
		slash(strike.origin, strike.direction, strike.reach, strike.arc_degrees, strike.heavy)


## Envelhece os efeitos. Usa o tempo real: a pausa no acerto não congela efeitos.
func tick(delta: float) -> void:
	if cards != null:
		cards.tick(delta)
	if impact != null:
		impact.tick(delta)
	if sprites != null:
		sprites.tick(delta, _hero)
	if _items.is_empty():
		return
	for item: Dictionary in _items:
		item["age"] = float(item["age"]) + delta
	_items = _items.filter(func(item: Dictionary) -> bool:
		return float(item["age"]) < float(item["time"]))
	queue_redraw()


func _draw() -> void:
	if suave != null:
		suave.draw_air(self, _items)
		return
	for item: Dictionary in _items:
		var progress: float = clampf(float(item["age"]) / float(item["time"]), 0.0, 1.0)
		match int(item["kind"]):
			Kind.SLASH:
				_draw_slash(item, progress)
			Kind.RING:
				_draw_ring(item, progress)
			Kind.SPARK:
				_draw_spark(item, progress)
			Kind.BURST:
				_draw_burst(item, progress)


func _draw_slash(item: Dictionary, progress: float) -> void:
	var origin: Vector2 = item["origin"]
	var direction: Vector2 = item["direction"]
	var reach: float = item["reach"]
	var arc: float = item["arc"]
	var fade: float = 1.0 - progress
	var inner: float = reach * lerpf(SLASH_INNER_RATIO, 0.9, progress)
	var points: PackedVector2Array = Iso.sector_points(origin, direction, reach, arc, inner)
	draw_colored_polygon(points, Palette.alpha(Palette.IVORY, 0.85 * fade))
	points.append(points[0])
	draw_polyline(points, Palette.alpha(Palette.TIME_CYAN, fade), 5.0 if bool(item["heavy"]) else 3.0)


func _draw_ring(item: Dictionary, progress: float) -> void:
	var origin: Vector2 = item["origin"]
	var radius: float = float(item["radius"])
	var fade: float = 1.0 - progress
	var eased: float = 1.0 - pow(1.0 - progress, 3.0)
	var outer: float = radius * lerpf(0.35, 1.0, eased)
	var inner: float = outer * lerpf(0.5, 0.92, progress)
	var outer_points: PackedVector2Array = Iso.circle_points(origin, outer, 48)
	var inner_points: PackedVector2Array = Iso.circle_points(origin, inner, 48)
	var fill: Color = Palette.alpha(Palette.IVORY, 0.8 * fade)
	for i: int in 48:
		var next: int = (i + 1) % 48
		draw_colored_polygon(PackedVector2Array([
				outer_points[i], outer_points[next], inner_points[next], inner_points[i]]), fill)
	GroundDraw.outline_circle(self, origin, outer, Palette.alpha(Palette.TIME_CYAN, fade), 5.0)


func _draw_spark(item: Dictionary, progress: float) -> void:
	var ground: Vector2 = item["origin"]
	var center: Vector2 = Iso.to_screen(ground) - Vector2(0.0, float(item["height"]))
	var heavy: bool = item["heavy"]
	var length: float = (46.0 if heavy else 30.0) * lerpf(0.5, 1.0, progress)
	var color: Color = Palette.alpha(Palette.WHITE, 1.0 - progress)
	var base: float = float(item["angle"])
	for i: int in 4:
		var ray: Vector2 = Vector2.from_angle(base + float(i) * TAU / 8.0) * length
		draw_line(center - ray, center + ray, color, 6.0 if heavy else 4.0)


func _draw_burst(item: Dictionary, progress: float) -> void:
	var ground: Vector2 = item["origin"]
	var center: Vector2 = Iso.to_screen(ground) - Vector2(0.0, float(item["height"]))
	var color: Color = item["color"]
	var radius: float = float(item["size"]) * lerpf(0.4, 1.0, progress)
	draw_circle(center, radius, Palette.alpha(color, 0.7 * (1.0 - progress)))
	draw_arc(center, radius, 0.0, TAU, 24, Palette.alpha(Palette.INK, 1.0 - progress), 3.0)
