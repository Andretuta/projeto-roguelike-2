class_name SpriteFx
extends Node2D
## Efeitos de combate com arte livre CC0 ([2] Artista Técnico, 02/12/2026; pedido do chefe 08e92126).
## Põe sprites no lugar do desenho por código, por dado e com chave para desligar (vfx_jam.json, bloco "vfx_livres"):
##   - corte do herói (corte): arco do Kenney deitado no chão (varre o arco) ou o corte em pixel do PVFX;
##   - faísca do acerto (impacto): estouro do Kenney (aditivo) ou metal-clang / hit-spark do PVFX;
##   - poeira do passo (poeira): fumaça do Kenney saindo para trás de look_dir(), no chão (abaixo dos bonecos);
##   - rastro da esquiva (esquiva): risco de luz do Kenney do ponto de partida até o herói;
##   - morte do inimigo (morte): fumaça, clarão e terra do Kenney na cor do inimigo, ou death-poof do PVFX.
## Cada efeito tem "enabled" e "fonte" ("kenney", "pvfx" ou "codigo" = o desenho de antes). Atlas em assets/art/vfx/livres/
## (tools/vfx_livres/monta_atlas.py): 3 texturas de no máximo 512 px; o PVFX sem filtro (pixel), o Kenney com filtro.
## Três camadas filhas, uma chamada de desenho cada (mesma textura seguida): soma (aditivo), mistura e pixel.
## Sorteios num fluxo próprio, sem gastar o randf() global da luta.

const VFX_PATH: String = "res://assets/data/vfx_jam.json"
const DIR: String = "res://assets/art/vfx/livres/"
const MAX_ITEMS: int = 48

## Troca a fonte de um efeito só em memória (provas lado a lado): {"corte": "pvfx"} ou {"*": "codigo"}.
static var fonte_override: Dictionary = {}
## Microssegundos gastos pelo SpriteFx (tick + desenho); as medidas leem a diferença.
static var cost_usec: int = 0

static var _loaded: bool = false
static var _tex_corte: Texture2D = null
static var _tex_part: Texture2D = null
static var _tex_pvfx: Texture2D = null
static var _cells: Dictionary = {}
static var _pvfx: Dictionary = {}

var cfg: Dictionary = {}
var _items: Array[Dictionary] = []
var _seeds: RandomNumberGenerator = RandomNumberGenerator.new()
var _layers: Array[FxLayer] = []
var _dirty: bool = false
## [02/12] Camada aditiva ATRÁS do herói: mora no nó dos bonecos (y_sort) logo antes do herói, para o corpo cobrir o
## arco do golpe forte quando ele vai para cima (o aditivo por cima estourava o tronco para branco). Sem nó y_sort
## (testes sem mundo), fica filha do SpriteFx e desenha como a soma.
var _behind: FxLayer = null


## Uma camada de desenho filha: o SpriteFx pede a cada uma o que é dela (soma, mistura, pixel ou atras).
class FxLayer:
	extends Node2D
	var fx: SpriteFx = null
	var kind: StringName = &"soma"
	## Desfaz a posição da camada (a de trás anda no y do herói para o y_sort): o desenho segue em coordenadas do mundo.
	var shift: Transform2D = Transform2D.IDENTITY

	func _draw() -> void:
		if fx != null:
			fx._draw_layer(self, kind)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _behind != null and is_instance_valid(_behind) and _behind.get_parent() != self:
		_behind.queue_free()


## O SpriteFx, ou null se o bloco estiver desligado ou as texturas não existirem.
static func create() -> SpriteFx:
	var block: Dictionary = GameData.load_json(VFX_PATH).get("vfx_livres", {})
	if block.is_empty() or not bool(block.get("enabled", true)) or String(fonte_override.get("*", "")) == "codigo":
		return null
	if not _load_assets():
		return null
	var fx: SpriteFx = SpriteFx.new()
	fx.name = "SpriteFx"
	fx.cfg = block
	fx._seeds.seed = 1
	fx._build()
	return fx


static func _load_assets() -> bool:
	if _loaded:
		return _tex_part != null
	_loaded = true
	_tex_corte = load(DIR + "kenney_corte.png") as Texture2D
	_tex_part = load(DIR + "kenney_part.png") as Texture2D
	_tex_pvfx = load(DIR + "pvfx_atlas.png") as Texture2D
	if _tex_corte == null or _tex_part == null or _tex_pvfx == null:
		push_warning("SpriteFx: faltam as texturas de assets/art/vfx/livres/ (abra o projeto uma vez no editor para importar)")
		_tex_part = null
		return false
	for key: String in ["kenney_corte", "kenney_part"]:
		var atlas: Dictionary = GameData.load_json(DIR + key + "_atlas.json")
		for cell_name: String in atlas.get("cells", {}):
			var r: Array = atlas["cells"][cell_name]
			_cells[cell_name] = Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
	_pvfx = GameData.load_json(DIR + "pvfx_atlas.json").get("effects", {})
	return true


func _build() -> void:
	for kind: StringName in [&"soma", &"mistura", &"pixel"]:
		var layer: FxLayer = FxLayer.new()
		layer.fx = self
		layer.kind = kind
		layer.name = String(kind)
		if kind == &"soma":
			var mat: CanvasItemMaterial = CanvasItemMaterial.new()
			mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			layer.material = mat
		if kind == &"pixel":
			layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(layer)
		_layers.append(layer)
	_behind = FxLayer.new()
	_behind.fx = self
	_behind.kind = &"atras"
	_behind.name = "SpriteFxAtras"
	var add: CanvasItemMaterial = CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_behind.material = add
	add_child(_behind)
	_layers.append(_behind)


# Põe a camada de trás no nó dos bonecos, logo antes do herói no y_sort (meio px acima do pé dele).
func _place_behind(hero: Hero) -> void:
	if _behind == null or hero == null or not is_instance_valid(hero):
		return
	var actors: Node2D = hero.get_parent() as Node2D
	if actors == null or not actors.y_sort_enabled:
		return
	if _behind.get_parent() != actors:
		_behind.get_parent().remove_child(_behind)
		actors.add_child(_behind)
	_behind.position = Vector2(0.0, hero.position.y - 0.5)
	_behind.shift = Transform2D(0.0, -_behind.position)


## Verdadeiro se o corte vai para trás do herói: golpe forte mirando para cima na tela (bloco kenney.atras_quando_sobe).
func _cut_goes_behind(direction: Vector2, heavy: bool) -> bool:
	var block: Variant = cfg.get("corte", {}).get("kenney", {}).get("atras_quando_sobe", {})
	if not (block is Dictionary) or not bool((block as Dictionary).get("enabled", false)):
		return false
	if bool((block as Dictionary).get("so_forte", true)) and not heavy:
		return false
	return Iso.ground_dir_to_screen(direction).normalized().y < -GameData.num(block, "limiar", 0.2)


# --- dados ---------------------------------------------------------------------------

## "kenney", "pvfx" ou "codigo" (o desenho de antes) para o efeito.
func style_of(effect: String) -> String:
	var section: Dictionary = cfg.get(effect, {})
	if not bool(section.get("enabled", true)):
		return "codigo"
	var forced: String = String(fonte_override.get(effect, fonte_override.get("*", "")))
	return forced if forced != "" else String(section.get("fonte", "kenney"))


func _p(effect: String, style: String, key: String, fallback: float) -> float:
	return GameData.num(cfg.get(effect, {}).get(style, {}), key, fallback)


func _s(effect: String, key: String, fallback: float) -> float:
	return GameData.num(cfg.get(effect, {}), key, fallback)


func _col(effect: String, style: String, key: String, fallback: String) -> Color:
	return Color(String(cfg.get(effect, {}).get(style, {}).get(key, fallback)))


func has_items() -> bool:
	return not _items.is_empty() or _dirty


# --- entradas (o CombatFx chama; verdadeiro = o SpriteFx desenha no lugar do código) ------

func add_slash(origin: Vector2, direction: Vector2, reach: float, arc_degrees: float, heavy: bool) -> bool:
	var style: String = style_of("corte")
	if style == "codigo":
		return false
	var time: float = _p("corte", style, "time_s", 0.26)
	if style == "pvfx":
		var name: String = "greatsword-sweep" if heavy else "quickdraw-slash"
		time = _frames_time(name, _p("corte", style, "de_heavy" if heavy else "de", 0.0), _p("corte", style, "ate_heavy" if heavy else "ate", 99.0), _p("corte", style, "ms", 35.0))
	_push({"fx": "corte", "style": style, "age": 0.0, "time": time, "origin": origin, "dir": direction,
			"reach": reach, "arc": arc_degrees, "heavy": heavy,
			"atras": style == "kenney" and _cut_goes_behind(direction, heavy)})
	return true


func add_spark(ground: Vector2, height_px: float, heavy: bool) -> bool:
	var style: String = style_of("impacto")
	if style == "codigo":
		return false
	var time: float = _p("impacto", style, "time_s", 0.2)
	if style == "pvfx":
		time = _frames_time("hit-spark" if heavy else "metal-clang", 0.0, 99.0, _p("impacto", style, "ms", 32.0))
	_push({"fx": "impacto", "style": style, "age": 0.0, "time": time, "origin": ground, "height": height_px,
			"heavy": heavy, "angle": _seeds.randf() * TAU, "flip": _seeds.randf() < 0.5})
	return true


func add_dust(ground: Vector2, direction: Vector2, strength: float) -> bool:
	var style: String = style_of("poeira")
	if style == "codigo":
		return false
	var dir: Vector2 = direction.normalized() if direction.length_squared() > 0.0001 else Vector2.from_angle(_seeds.randf() * TAU)
	var puffs: Array[Dictionary] = []
	for k: int in int(_s("poeira", "puffs", 3.0)) + (2 if strength > 1.5 else 0):
		puffs.append({"spread": _seeds.randf_range(-1.0, 1.0), "back": _seeds.randf(), "rot": _seeds.randf() * TAU,
				"size": _seeds.randf_range(0.7, 1.15), "lift": _seeds.randf()})
	_push({"fx": "poeira", "style": style, "age": 0.0, "time": _s("poeira", "time_s", 0.45), "origin": ground,
			"dir": dir, "strength": strength, "puffs": puffs})
	return true


## Começo da esquiva: o risco de luz nasce aqui e segue o herói até ele parar.
func begin_dodge(origin: Vector2, direction: Vector2) -> void:
	var style: String = style_of("esquiva")
	if style == "codigo":
		return
	_push({"fx": "esquiva", "style": style, "age": 0.0, "time": _s("esquiva", "time_s", 0.3), "origin": origin,
			"end": origin, "dir": direction, "active": true, "guard": 1.0})


## Morte de inimigo (só estouros acima do tamanho mínimo: o virote que some usa o mesmo estouro, pequeno).
func add_death(ground: Vector2, height_px: float, color: Color, size_px: float) -> bool:
	var style: String = style_of("morte")
	if style == "codigo" or size_px < _s("morte", "tamanho_min_px", 30.0):
		return false
	var time: float = _p("morte", style, "time_s", 0.6)
	if style == "pvfx":
		time = _frames_time("death-poof", 0.0, 99.0, _p("morte", style, "ms", 45.0))
	var flakes: Array[Dictionary] = []
	for k: int in int(_p("morte", "kenney", "terra", 3.0)):
		flakes.append({"angle": _seeds.randf() * TAU, "speed": _seeds.randf_range(0.6, 1.0), "rot": _seeds.randf() * TAU,
				"size": _seeds.randf_range(0.7, 1.1)})
	_push({"fx": "morte", "style": style, "age": 0.0, "time": time, "origin": ground, "height": height_px,
			"color": color, "size": size_px, "flakes": flakes, "angle": _seeds.randf() * TAU})
	return true


func _push(item: Dictionary) -> void:
	_items.append(item)
	if _items.size() > MAX_ITEMS:
		_items.remove_at(0)
	_dirty = true


# --- tempo ---------------------------------------------------------------------------

## Envelhece os efeitos e pede o redesenho. Tempo real, como o CombatFx.
func tick(delta: float, hero: Hero) -> void:
	var t0: int = Time.get_ticks_usec()
	_place_behind(hero)
	for item: Dictionary in _items:
		if String(item["fx"]) == "esquiva" and bool(item["active"]):
			item["guard"] = float(item["guard"]) - delta
			if hero != null and is_instance_valid(hero):
				item["end"] = hero.ground_pos
				if hero.state != Hero.State.DODGE:
					item["active"] = false
			if float(item["guard"]) <= 0.0:
				item["active"] = false
			continue
		item["age"] = float(item["age"]) + delta
	_items = _items.filter(func(item: Dictionary) -> bool: return float(item["age"]) < float(item["time"]))
	if not _items.is_empty() or _dirty:
		for layer: FxLayer in _layers:
			layer.queue_redraw()
		_dirty = not _items.is_empty()
	cost_usec += Time.get_ticks_usec() - t0


# --- desenho no ar (as 3 camadas) ------------------------------------------------------

func _draw_layer(layer: FxLayer, kind: StringName) -> void:
	var t0: int = Time.get_ticks_usec()
	for item: Dictionary in _items:
		var style: String = String(item["style"])
		match String(item["fx"]):
			"corte":
				var behind: bool = bool(item.get("atras", false))
				if style == "kenney" and ((kind == &"soma" and not behind) or (kind == &"atras" and behind)):
					_d_corte_kenney(layer, item)
				elif style == "pvfx" and kind == &"pixel":
					_d_corte_pvfx(layer, item)
			"impacto":
				if style == "kenney" and kind == &"soma":
					_d_impacto_kenney(layer, item)
				elif style == "pvfx" and kind == &"pixel":
					_d_impacto_pvfx(layer, item)
			"esquiva":
				if kind == &"soma":
					_d_esquiva(layer, item)
			"morte":
				if style == "kenney" and kind == &"soma":
					_d_morte_soma(layer, item)
				elif style == "kenney" and kind == &"mistura":
					_d_morte_mistura(layer, item)
				elif style == "pvfx" and kind == &"pixel":
					_d_morte_pvfx(layer, item)
	layer.draw_set_transform(Vector2.ZERO)
	cost_usec += Time.get_ticks_usec() - t0


func _ground_basis(origin_screen: Vector2) -> Transform2D:
	return Transform2D(Iso.to_screen(Vector2(1.0, 0.0)), Iso.to_screen(Vector2(0.0, 1.0)), origin_screen)


func _soft(layer: Node2D, tex: Texture2D, cell: String, center: Vector2, rot: float, size: Vector2, color: Color) -> void:
	layer.draw_set_transform(center, rot, Vector2.ONE)
	layer.draw_texture_rect_region(tex, Rect2(-size * 0.5, size), _cells[cell], color)


## Corte do Kenney: o arco deitado no chão, na frente do herói; a ponta varre o arco e apaga.
func _d_corte_kenney(layer: FxLayer, item: Dictionary) -> void:
	var p: float = clampf(float(item["age"]) / float(item["time"]), 0.0, 1.0)
	var heavy: bool = bool(item["heavy"])
	var dir: Vector2 = item["dir"]
	var reach: float = float(item["reach"])
	var half_arc: float = deg_to_rad(float(item["arc"])) * 0.5
	var chord: float = 2.0 * reach * sin(minf(half_arc, PI * 0.5))
	var size: float = chord / 0.6 * _p("corte", "kenney", "tam", 1.0) * (1.05 if heavy else 1.0)
	# [02/12] Golpes leves (1 e 2) com o bloco "leve": arco mais estreito ("largura", de lado), mais fino ("espessura",
	# para a frente), varredura e brilho menores. Com "alcance_exato", a borda de fora (com o aro) cai no alcance real
	# do golpe (o setor de dano não muda; antes ela passava uns 0,3 U). "borda_externa" é onde a borda do slash_01
	# fica no quadro (medida: 0,32 do lado). Sem o bloco, o corte leve fica como antes.
	var light: Dictionary = {} if heavy else _light_cut()
	var wide: float = GameData.num(light, "largura", 1.0)
	var thick: float = GameData.num(light, "espessura", 1.0)
	var sweep_deg: float = GameData.num(light, "varre_graus", _p("corte", "kenney", "varre_graus", 70.0))
	var sweep: float = deg_to_rad(sweep_deg) * (-1.0 if heavy else 1.0)
	var swing: float = (_ease_out(clampf(p / 0.55, 0.0, 1.0), 3.0) - 0.5) * sweep
	var phi: float = dir.angle() + swing - PI * 0.5
	var forward: float = reach - 0.25 * size
	if bool(light.get("alcance_exato", false)):
		forward = reach - GameData.num(light, "borda_externa", 0.32) * 1.14 * size * thick
	# A altura levanta o chão do arco inteiro na tela: mirando para baixo puxa a borda de volta para os pés, mirando para
	# cima empurra para longe. No leve, "altura_px" baixa para o arco cair no alcance em todas as direções.
	var lift: float = GameData.num(light, "altura_px", _p("corte", "kenney", "altura_px", 26.0))
	var origin_s: Vector2 = Iso.to_screen(Vector2(item["origin"])) - Vector2(0.0, lift)
	var alpha: float = clampf(p / 0.12, 0.0, 1.0) * pow(1.0 - p, 1.4) * GameData.num(light, "brilho", 1.0)
	var cell: String = "slash_02" if heavy else "slash_01"
	layer.draw_set_transform_matrix(layer.shift * _ground_basis(origin_s) * Transform2D(phi, Vector2.ZERO) * Transform2D(0.0, Vector2(0.0, forward))
			* Transform2D(0.0, Vector2(wide, thick), 0.0, Vector2.ZERO))
	var rect: Rect2 = Rect2(Vector2(-size, -size) * 0.5, Vector2(size, size))
	var rim: Color = _col("corte", "kenney", "borda", "3fe0e8")
	var core: Color = _col("corte", "kenney", "cor", "f4ead5")
	var rim_alpha: float = GameData.num(light, "borda_alfa", _p("corte", "kenney", "borda_alfa", 0.7))
	layer.draw_texture_rect_region(_tex_corte, rect.grow(size * 0.07), _cells[cell], Color(rim, alpha * rim_alpha))
	layer.draw_texture_rect_region(_tex_corte, rect, _cells[cell], Color(core, alpha))


func _light_cut() -> Dictionary:
	var block: Variant = cfg.get("corte", {}).get("kenney", {}).get("leve", {})
	if block is Dictionary and bool((block as Dictionary).get("enabled", true)):
		return block
	return {}


## Corte do PVFX: o clarão de espada em pixel (leve: quickdraw-slash de través; forte: greatsword-sweep).
func _d_corte_pvfx(layer: FxLayer, item: Dictionary) -> void:
	var heavy: bool = bool(item["heavy"])
	var name: String = "greatsword-sweep" if heavy else "quickdraw-slash"
	var dir: Vector2 = item["dir"]
	var reach: float = float(item["reach"])
	var screen_dir: Vector2 = Iso.ground_dir_to_screen(dir)
	var along: float = _p("corte", "pvfx", "frente", 0.75)
	var center: Vector2 = Iso.to_screen(Vector2(item["origin"]) + dir * reach * along) - Vector2(0.0, _p("corte", "pvfx", "altura_px", 26.0))
	var rot: float = screen_dir.angle() + (-PI * 0.5 if heavy else PI * 0.5)
	var scale: float = _p("corte", "pvfx", "escala_heavy" if heavy else "escala", 2.0)
	var de: float = _p("corte", "pvfx", "de_heavy" if heavy else "de", 0.0)
	var ate: float = _p("corte", "pvfx", "ate_heavy" if heavy else "ate", 99.0)
	_pvfx_frame(layer, name, float(item["age"]), de, ate, _p("corte", "pvfx", "ms", 35.0), center, rot, scale, Color.WHITE, false)


## Impacto do Kenney: clarão estrelado que abre rápido e esfria de marfim para ouro.
func _d_impacto_kenney(layer: FxLayer, item: Dictionary) -> void:
	var p: float = clampf(float(item["age"]) / float(item["time"]), 0.0, 1.0)
	var heavy: bool = bool(item["heavy"])
	var center: Vector2 = Iso.to_screen(Vector2(item["origin"])) - Vector2(0.0, float(item["height"]))
	var size: float = _p("impacto", "kenney", "tam_heavy_px" if heavy else "tam_px", 150.0 if heavy else 110.0)
	var grow: float = lerpf(0.45, 1.0, _ease_out(p, 3.0))
	var alpha: float = pow(1.0 - p, 1.3) * clampf(p / 0.06, 0.0, 1.0)
	var core: Color = _col("impacto", "kenney", "cor", "fffaf0")
	var hot: Color = _col("impacto", "kenney", "quente", "f2c94c")
	var color: Color = core.lerp(hot, clampf(p * 1.6, 0.0, 1.0))
	_soft(layer, _tex_part, "scorch_01", center, float(item["angle"]), Vector2(size, size) * grow, Color(color, alpha))
	_soft(layer, _tex_part, "star_01", center, float(item["angle"]) * 0.5, Vector2(size, size) * 1.5 * grow, Color(core, alpha * 0.8 * (1.0 - p)))


## Impacto do PVFX: metal-clang (leve) ou hit-spark (forte), em pixel, espelhado ao acaso.
func _d_impacto_pvfx(layer: FxLayer, item: Dictionary) -> void:
	var heavy: bool = bool(item["heavy"])
	var center: Vector2 = Iso.to_screen(Vector2(item["origin"])) - Vector2(0.0, float(item["height"]))
	var scale: float = _p("impacto", "pvfx", "escala_heavy" if heavy else "escala", 3.0 if heavy else 2.0)
	_pvfx_frame(layer, "hit-spark" if heavy else "metal-clang", float(item["age"]), 0.0, 99.0,
			_p("impacto", "pvfx", "ms", 32.0), center, 0.0, scale, Color.WHITE, bool(item["flip"]))


## Rastro da esquiva: um risco de luz ciano do ponto de partida até o herói; apaga depois que ele para.
func _d_esquiva(layer: FxLayer, item: Dictionary) -> void:
	var from: Vector2 = Iso.to_screen(Vector2(item["origin"]))
	var to: Vector2 = Iso.to_screen(Vector2(item["end"]))
	var span: Vector2 = to - from
	var length: float = span.length()
	if length < 4.0:
		return
	var fade: float = 1.0 - clampf(float(item["age"]) / float(item["time"]), 0.0, 1.0)
	var lift: float = _s("esquiva", "altura_px", 34.0)
	var width: float = _s("esquiva", "largura_px", 46.0)
	var color: Color = Color(String(cfg.get("esquiva", {}).get("cor", "3fe0e8")))
	var alpha: float = _s("esquiva", "alfa", 0.8) * fade * fade
	var center: Vector2 = (from + to) * 0.5 - Vector2(0.0, lift)
	var rot: float = span.angle() - PI * 0.5
	_soft(layer, _tex_part, "trace_01", center, rot, Vector2(width, length + width * 1.2), Color(color, alpha))
	_soft(layer, _tex_part, "flare_01", to - Vector2(0.0, lift), 0.0, Vector2(width, width) * 1.6, Color(Color.WHITE.lerp(color, 0.4), alpha * 0.9))


func _d_morte_soma(layer: FxLayer, item: Dictionary) -> void:
	var p: float = clampf(float(item["age"]) / float(item["time"]), 0.0, 1.0)
	var center: Vector2 = Iso.to_screen(Vector2(item["origin"])) - Vector2(0.0, float(item["height"]))
	var size: float = float(item["size"])
	var color: Color = item["color"]
	var flash: float = pow(1.0 - clampf(p / 0.35, 0.0, 1.0), 1.5)
	_soft(layer, _tex_part, "scorch_01", center, float(item["angle"]), Vector2.ONE * size * 3.2 * lerpf(0.5, 1.0, _ease_out(p, 3.0)),
			Color(Color.WHITE.lerp(color, 0.35), flash))
	_soft(layer, _tex_part, "flare_01", center, 0.0, Vector2.ONE * size * 3.0, Color(color.lightened(0.4), flash * 0.7))


## Fumaça e terra na cor do inimigo (mistura normal, escurece o fundo em vez de somar).
func _d_morte_mistura(layer: FxLayer, item: Dictionary) -> void:
	var p: float = clampf(float(item["age"]) / float(item["time"]), 0.0, 1.0)
	var center: Vector2 = Iso.to_screen(Vector2(item["origin"])) - Vector2(0.0, float(item["height"]))
	var size: float = float(item["size"])
	var color: Color = item["color"]
	var ease: float = _ease_out(p, 2.0)
	var smoke: Color = Color(color.darkened(0.25).lerp(Color("5a6078"), 0.5), 0.75 * pow(1.0 - p, 1.4))
	_soft(layer, _tex_part, "smoke_01", center - Vector2(0.0, 14.0 * ease), float(item["angle"]), Vector2.ONE * size * 4.2 * lerpf(0.4, 1.0, ease), smoke)
	for flake: Dictionary in item["flakes"]:
		var out: Vector2 = Vector2.from_angle(float(flake["angle"])) * Vector2(1.0, 0.6) * size * 1.5 * float(flake["speed"]) * ease
		var fall: float = 40.0 * p * p
		_soft(layer, _tex_part, "dirt_01", center + out + Vector2(0.0, fall - 18.0 * (1.0 - p) * ease), float(flake["rot"]) + p * 2.0,
				Vector2.ONE * size * 1.2 * float(flake["size"]), Color(color.darkened(0.35), 0.9 * (1.0 - p)))


func _d_morte_pvfx(layer: FxLayer, item: Dictionary) -> void:
	var center: Vector2 = Iso.to_screen(Vector2(item["origin"])) - Vector2(0.0, float(item["height"]))
	var color: Color = item["color"]
	var scale: float = clampf(roundf(float(item["size"]) * 2.4 / 48.0), 2.0, 4.0)
	_pvfx_frame(layer, "death-poof", float(item["age"]), 0.0, 99.0, _p("morte", "pvfx", "ms", 45.0), center, 0.0, scale,
			Color.WHITE.lerp(color.lightened(0.3), 0.45), false)


# --- poeira no chão (o CombatFx chama no draw_ground, abaixo dos bonecos) -------------------

func draw_ground(canvas: CanvasItem) -> void:
	var t0: int = Time.get_ticks_usec()
	var any: bool = false
	for item: Dictionary in _items:
		if String(item["fx"]) != "poeira":
			continue
		any = true
		var p: float = clampf(float(item["age"]) / float(item["time"]), 0.0, 1.0)
		var dir: Vector2 = item["dir"]
		var side: Vector2 = dir.orthogonal()
		var strength: float = float(item["strength"])
		var root: float = sqrt(strength)
		var ease: float = _ease_out(p, 2.0)
		var alpha: float = _s("poeira", "alfa", 0.34) * minf(1.0, root) * pow(1.0 - p, 1.5) * minf(1.0, float(item["age"]) / 0.04)
		var color: Color = Color(String(cfg.get("poeira", {}).get("cor", "a9b3d1")))
		var radius: float = _s("poeira", "raio_u", 0.28) * root * Iso.UNIT_PX
		var drift: float = _s("poeira", "recua_u", 0.45) * root
		var grow: float = _s("poeira", "cresce", 1.6)
		for puff: Dictionary in item["puffs"]:
			var spread: float = float(puff["spread"])
			var back: float = float(puff["back"])
			var start: Vector2 = Vector2(item["origin"]) - dir * 0.08 * back + side * 0.1 * spread
			var move: Vector2 = (-dir * (0.6 + 0.4 * back) + side * 0.7 * spread) * drift * ease
			var at: Vector2 = Iso.to_screen(start + move) - Vector2(0.0, 6.0 * ease * float(puff["lift"]))
			var r: float = radius * float(puff["size"]) * (1.0 + grow * ease)
			var flat: Transform2D = Transform2D(Vector2(1.0, 0.0), Vector2(0.0, 0.5), at) * Transform2D(float(puff["rot"]), Vector2.ZERO)
			canvas.draw_set_transform_matrix(flat)
			canvas.draw_texture_rect_region(_tex_part, Rect2(-r, -r, r * 2.0, r * 2.0), _cells["smoke_01"], Color(color, alpha))
	if any:
		canvas.draw_set_transform(Vector2.ZERO)
	cost_usec += Time.get_ticks_usec() - t0


# --- quadros do PVFX -----------------------------------------------------------------

## Duração, em segundos, dos quadros [de, ate] de um efeito do PVFX a ms por quadro.
func _frames_time(name: String, de: float, ate: float, ms: float) -> float:
	var frames: Array = _pvfx[name]["frames"]
	var last: int = mini(int(ate), frames.size() - 1)
	return float(last - int(de) + 1) * ms * 0.001


func _pvfx_frame(layer: Node2D, name: String, age: float, de: float, ate: float, ms: float, center: Vector2, rot: float,
		scale: float, color: Color, flip: bool) -> void:
	var effect: Dictionary = _pvfx[name]
	var frames: Array = effect["frames"]
	var first: int = int(de)
	var last: int = mini(int(ate), frames.size() - 1)
	var index: int = clampi(first + int(age / (ms * 0.001)), first, last)
	var frame: Dictionary = frames[index]
	if frame["rect"] == null:
		return
	var r: Array = frame["rect"]
	var off: Array = frame["off"]
	var pivot: Array = effect["pivot"]
	var origin: Vector2 = Vector2(float(off[0]) - float(pivot[0]), float(off[1]) - float(pivot[1]))
	var size: Vector2 = Vector2(float(r[2]), float(r[3]))
	var x_scale: float = -scale if flip else scale
	layer.draw_set_transform(center, rot, Vector2(x_scale, scale))
	layer.draw_texture_rect_region(_tex_pvfx, Rect2(origin, size), Rect2(float(r[0]), float(r[1]), size.x, size.y), color)


static func _ease_out(x: float, power: float) -> float:
	return 1.0 - pow(1.0 - x, power)
