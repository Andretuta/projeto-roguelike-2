class_name WallMachine
extends Node2D
## Mecanismo de parede montado de partes soltas (design/direcao-de-arte.md,
## seção 5, "Mecanismos de parede em partes, com volume"): trem de engrenagens,
## guincho, painel de mostradores, volante. Cada parte é uma arte de frente que
## fica a uma distância da parede; a engine dá o volume (WallRelief) e o
## movimento. Fica como filho do nó da parede (Iso.wall_transform), com a origem
## no ponto do mecanismo: este nó só conhece px da parede.
##
## As partes vêm de assets/data/scenery_kits.json, na ordem de trás para a
## frente. Campos de cada parte:
##   "piece"        nome da peça do kit; "normal": peça do mapa de normais (opcional)
##   "at_px"        [ao longo da parede, para cima], a partir da origem do mecanismo
##   "pivot_px"     ponto de giro na imagem, em px (sem ele, o centro)
##   "depth_px"     distância da face até a parede; "thickness_px": espessura
##   "over_px"      a parte fica sobre outra: distância até ela, para a sombra
##                  curta. Sem ele, a sombra cai na parede.
##   "shadow_piece" outra peça para a silhueta da sombra (opcional)
##   "side"         material da borda, para a cor da lateral (chave de
##                  "relief_sides" do kit: "latao", "ferro"...)
##   "axle_px", "flange_px"  eixo e flange gerados entre a parede e a parte
##   "id"           nome para outra parte seguir
##   "turn_seconds" gira sozinha, uma volta nesse tempo (negativo: ao contrário)
##   "mesh_with"    id da engrenagem em que esta engrena (as duas com "teeth")
##   "turn_with"    id da parte com que esta gira junto
##   "rest_deg"     ângulo parado
##   "sway_seconds" vai e volta nesse tempo: "sway_turn_deg" (giro), "sway_lift_px"
##                  (sobe e desce) e "sway_scroll_px" (rola a textura);
##                  "sway_phase" e "sway_jitter" (tremor do ponteiro) opcionais
##   "strip_px"     [largura, altura]: faixa de textura repetida, sem volume
##                  (corrente); "strip_scale" e "hang" (pendurada pelo topo: o
##                  comprimento acompanha o "sway_lift_px")
## Quem é seguido tem de vir antes de quem segue.

## A partir desta distância da parede a parte projeta sombra num passe próprio,
## desenhado antes de todas as partes afastadas.
const SHADOW_PASS_MIN_DEPTH: float = 12.0

## Fase da tremulação da lanterna, para os mecanismos não piscarem juntos.
var lamp_phase: float = 0.0


class Part:
	var id: String = ""
	var relief: WallRelief = null
	var twin: WallRelief = null
	var strip: Polygon2D = null
	var rest: Vector2 = Vector2.ZERO
	var depth: float = 0.0
	var angle: float = 0.0
	var rest_angle: float = 0.0
	var turn_speed: float = 0.0
	var teeth: float = 0.0
	var driver: Part = null
	var meshed: bool = false
	var ratio: float = 1.0
	var phase: float = 0.0
	var sway_speed: float = 0.0
	var sway_phase: float = 0.0
	var sway_jitter: float = 0.0
	var sway_turn: float = 0.0
	var sway_lift: float = 0.0
	var sway_scroll: float = 0.0
	var strip_size: Vector2 = Vector2.ZERO
	var strip_scale: float = 1.0
	var hang: bool = false
	var moving: bool = false


var _parts: Array[Part] = []
var _clock: float = 0.0
var _lean: Vector2 = Vector2.ZERO


## Monta as partes. bright é o brilho da parede (a da esquerda é mais escura);
## mirrored: parede da esquerda. Devolve quantas partes entraram.
func setup(kit: String, parts: Array, bright: float, mirrored: bool) -> int:
	var by_id: Dictionary = {}
	var nodes: Array[Node2D] = []
	var twins: Array[WallRelief] = []
	var twins_at: int = -1
	for value: Variant in parts:
		var cfg: Dictionary = value
		var art: Texture2D = RoomKit.texture(kit, str(cfg.get("piece", "")))
		if art == null:
			continue
		var part: Part = Part.new()
		part.id = str(cfg.get("id", ""))
		var at: Vector2 = GameData.vec2(cfg, "at_px")
		part.rest = Vector2(at.x, -at.y)
		part.depth = GameData.num(cfg, "depth_px", 8.0)
		if part.depth >= SHADOW_PASS_MIN_DEPTH and twins_at < 0:
			twins_at = nodes.size()
		if cfg.has("strip_px"):
			_make_strip(part, cfg, art, bright)
			nodes.append(part.strip)
		else:
			_make_relief(part, cfg, kit, art, bright, mirrored)
			nodes.append(part.relief)
			if not cfg.has("over_px") and part.depth >= SHADOW_PASS_MIN_DEPTH:
				part.twin = part.relief.make_shadow(RoomKit.texture(kit, str(cfg.get("shadow_piece", ""))))
				twins.append(part.twin)
		_read_motion(part, cfg, by_id)
		_parts.append(part)
		if part.id != "":
			by_id[part.id] = part
	for i: int in nodes.size():
		if i == twins_at:
			for twin: WallRelief in twins:
				add_child(twin)
		add_child(nodes[i])
	_apply(true)
	return _parts.size()


## Onde fica a lanterna mais próxima, em px da parede a partir da origem do
## mecanismo, e a força da luz dela.
func set_lamp(at: Vector2, power: float, reach: float) -> void:
	for part: Part in _parts:
		if part.relief != null:
			part.relief.set_lamp(at - part.rest, power, reach)


## Tremulação da lanterna: flicker perto de 1.
func set_flicker(flicker: float) -> void:
	for part: Part in _parts:
		if part.relief != null:
			part.relief.set_flicker(flicker)


## Paralaxe leve: desvio somado à direção da normal da parede. As partes mais
## afastadas andam mais.
func set_lean(value: Vector2) -> void:
	_lean = value
	for part: Part in _parts:
		if part.relief != null:
			part.relief.set_lean(value)
		elif part.strip != null:
			part.strip.position = part.rest + (WallRelief.out_dir + _lean) * part.depth


func _process(delta: float) -> void:
	_clock += delta
	_apply(false)


func _apply(all: bool) -> void:
	for part: Part in _parts:
		if not (all or part.moving):
			continue
		var sway: float = 0.0
		if part.sway_speed > 0.0:
			var at: float = _clock * part.sway_speed + part.sway_phase
			sway = sin(at)
			if part.sway_jitter > 0.0:
				sway += part.sway_jitter * sin(at * 2.63 + 1.3)
		if part.meshed:
			part.angle = part.phase - part.driver.angle * part.ratio
		elif part.driver != null:
			part.angle = part.rest_angle + part.driver.angle * part.ratio
		else:
			part.angle = part.rest_angle + part.turn_speed * _clock + part.sway_turn * sway
		var lift: float = part.sway_lift * sway
		if part.relief != null:
			part.relief.set_angle(part.angle)
			part.relief.position = part.rest + Vector2(0.0, -lift)
			if part.twin != null:
				part.twin.position = part.relief.position
		elif part.strip != null:
			_place_strip(part, lift, part.sway_scroll * sway)


func _make_relief(part: Part, cfg: Dictionary, kit: String, art: Texture2D, bright: float,
		mirrored: bool) -> void:
	var relief: WallRelief = WallRelief.new()
	var pivot: Vector2 = GameData.vec2(cfg, "pivot_px", art.get_size() * 0.5)
	relief.setup_part(art, RoomKit.texture(kit, str(cfg.get("normal", ""))), pivot, part.depth,
			GameData.num(cfg, "thickness_px", minf(part.depth, 6.0)), bright, mirrored)
	relief.set_side(str(cfg.get("side", "")))
	if cfg.has("over_px"):
		relief.set_shadow(GameData.num(cfg, "over_px", 4.0), 0.42)
	if cfg.has("axle_px"):
		relief.set_axle(GameData.num(cfg, "axle_px", 8.0), GameData.num(cfg, "flange_px", 0.0))
	relief.position = part.rest
	part.relief = relief


func _make_strip(part: Part, cfg: Dictionary, art: Texture2D, bright: float) -> void:
	var strip: Polygon2D = Polygon2D.new()
	strip.texture = art
	strip.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	strip.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	strip.color = Color(bright, bright, bright)
	strip.position = part.rest + WallRelief.out_dir * part.depth
	part.strip = strip
	part.strip_size = GameData.vec2(cfg, "strip_px", art.get_size())
	part.strip_scale = maxf(GameData.num(cfg, "strip_scale", 1.0), 0.01)
	part.hang = bool(cfg.get("hang", false))


# A faixa: centrada no ponto da parte ou pendurada pelo topo. Pendurada, a ponta
# de baixo sobe com o peso e a textura fica presa nela (os elos andam com o peso).
func _place_strip(part: Part, lift: float, scroll: float) -> void:
	var half: float = part.strip_size.x * 0.5
	var top: float = 0.0 if part.hang else -part.strip_size.y * 0.5
	var bottom: float = part.strip_size.y - lift if part.hang else part.strip_size.y * 0.5
	var per_px: float = 1.0 / part.strip_scale
	var v_bottom: float = 0.0 if part.hang else (part.strip_size.y + scroll) * per_px
	var v_top: float = v_bottom - (bottom - top) * per_px
	part.strip.polygon = PackedVector2Array([
			Vector2(-half, top), Vector2(half, top), Vector2(half, bottom), Vector2(-half, bottom)])
	part.strip.uv = PackedVector2Array([
			Vector2(0.0, v_top), Vector2(part.strip_size.x * per_px, v_top),
			Vector2(part.strip_size.x * per_px, v_bottom), Vector2(0.0, v_bottom)])


func _read_motion(part: Part, cfg: Dictionary, by_id: Dictionary) -> void:
	part.rest_angle = deg_to_rad(GameData.num(cfg, "rest_deg", 0.0))
	part.teeth = GameData.num(cfg, "teeth", 0.0)
	var turn_seconds: float = GameData.num(cfg, "turn_seconds", 0.0)
	if not is_zero_approx(turn_seconds):
		part.turn_speed = TAU / turn_seconds
		part.moving = true
	var mesh_id: String = str(cfg.get("mesh_with", ""))
	var turn_id: String = str(cfg.get("turn_with", ""))
	if mesh_id != "" and by_id.has(mesh_id):
		# Engrena: sentido oposto, velocidade pela razão de dentes e a fase em que
		# um dente desta cai no vão da outra (fórmula combinada com a arte).
		part.driver = by_id[mesh_id]
		part.meshed = true
		part.moving = true
		var across: float = (part.rest - part.driver.rest).angle()
		var count: float = maxf(part.teeth, 1.0)
		part.ratio = part.driver.teeth / count
		part.phase = across + PI - PI / count + across * part.ratio
	elif turn_id != "" and by_id.has(turn_id):
		part.driver = by_id[turn_id]
		part.ratio = GameData.num(cfg, "turn_ratio", 1.0)
		part.moving = true
	var sway_seconds: float = GameData.num(cfg, "sway_seconds", 0.0)
	if sway_seconds > 0.0:
		part.sway_speed = TAU / sway_seconds
		part.sway_phase = GameData.num(cfg, "sway_phase", 0.0)
		part.sway_jitter = GameData.num(cfg, "sway_jitter", 0.0)
		part.sway_turn = deg_to_rad(GameData.num(cfg, "sway_turn_deg", 0.0))
		part.sway_lift = GameData.num(cfg, "sway_lift_px", 0.0)
		part.sway_scroll = GameData.num(cfg, "sway_scroll_px", 0.0)
		part.moving = true
