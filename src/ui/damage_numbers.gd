class_name DamageNumbers
extends Node2D
## Números de dano flutuantes (design/cartas-pacote-2.md, 3): sobem 34 px em 0,55 s acima do inimigo que apanhou.
## Um nó só por sala (aceite de custo do Diretor Técnico): no máximo `max_ativos` números vivos (12), todos
## desenhados num canvas item como retângulos do atlas de dígitos (DigitAtlas: 1 chamada de desenho no total; sem
## janela, que não tem o atlas, cai no texto: contornos e depois preenchimentos), com uma fonte só. Os pulsos de Ferrugem do mesmo
## inimigo viram UM número a cada 0,5 s.
## Só mostra: lê Actor.damaged(actor, strike) e nunca muda o jogo. Estilos em assets/data/ui_numeros_dano.json.
## O dono é o [2] Programador de UI e HUD.

const CFG_PATH: String = "res://assets/data/ui_numeros_dano.json"
const Z: int = 8

static var _cfg: Dictionary = {}

var _live: Array[Dictionary] = []
var _dot: Dictionary = {}
var _watched: Array = []
var spawned_total: int = 0


func _init() -> void:
	z_index = Z
	name = "DamageNumbers"
	set_process(false)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	DigitAtlas.ensure(self)


## Cria o nó como filho de world e liga os inimigos que já estão nele e os que entrarem.
static func create(world: Node, enemies: Array) -> DamageNumbers:
	var numbers: DamageNumbers = DamageNumbers.new()
	world.add_child(numbers)
	for enemy: Variant in enemies:
		numbers.watch(enemy)
	if world.has_signal(&"enemy_added"):
		world.connect(&"enemy_added", numbers.watch)
	return numbers


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = GameData.load_json(CFG_PATH)
	return _cfg


static func clear_cache() -> void:
	_cfg = {}


static func _num(key: String, fallback: float) -> float:
	return GameData.num(cfg(), key, fallback)


## Passa a mostrar o dano que este inimigo leva.
func watch(enemy: Actor) -> void:
	if not is_instance_valid(enemy) or _watched.has(enemy):
		return
	_watched.append(enemy)
	enemy.damaged.connect(_on_damaged)


## O estilo de um golpe: {estilo, cor, cor2 ("" se não tem), px, alfa}.
static func style_for(strike: Strike) -> Dictionary:
	var key: String = "golpe"
	match strike.tag:
		&"estalo":
			key = "estalo"
		&"estilhaco":
			key = "estilhaco"
		&"tempo_guardado":
			key = "tempo_guardado"
		_:
			if strike.kind == Strike.KIND_DOT:
				key = "ferrugem"
			elif strike.is_echo:
				key = "eco"
			elif strike.heavy or strike.kind == Strike.KIND_SPECIAL or strike.combo_index == 2:
				key = "golpe_forte"
	return style_named(key)


static func style_named(key: String) -> Dictionary:
	var styles: Variant = cfg().get("estilos", {})
	var block: Variant = (styles as Dictionary).get(key, {}) if styles is Dictionary else {}
	var data: Dictionary = block if block is Dictionary else {}
	return {"estilo": key, "cor": Color(str(data.get("cor", "f4ead5"))), "cor2": str(data.get("cor2", "")),
			"px": int(GameData.num(data, "px", 22.0)), "alfa": GameData.num(data, "alfa", 1.0)}


## Um número no mundo: world_pos é onde nasce (no espaço deste nó, o do CombatWorld).
func spawn_text(world_pos: Vector2, text: String, style: Dictionary) -> void:
	while _live.size() >= int(_num("max_ativos", 12.0)):
		_live.remove_at(0)
	var spread: float = _num("espalha_px", 20.0)
	var jitter: float = (float(spawned_total % 5) - 2.0) * spread * 0.5
	spawned_total += 1
	_live.append({"pos": world_pos + Vector2(jitter, 0.0), "text": text, "style": style, "age": 0.0})
	set_process(true)
	queue_redraw()


## Quantos números estão vivos agora.
func live_count() -> int:
	return _live.size()


## Textos vivos, do mais antigo ao mais novo (para os testes).
func live_texts() -> Array[String]:
	var out: Array[String] = []
	for item: Dictionary in _live:
		out.append(str(item["text"]))
	return out


func _on_damaged(actor: Actor, strike: Strike) -> void:
	if actor == null or strike == null or not is_instance_valid(actor):
		return
	var amount: float = strike.damage * actor.damage_taken_scale
	if amount < 0.5:
		return
	if strike.kind == Strike.KIND_DOT:
		_on_dot(actor, amount, strike)
		return
	_spawn_for(actor, amount, style_for(strike))


# Ferrugem: o 1º pulso aparece na hora; os seguintes dentro de 0,5 s se somam e saem juntos.
func _on_dot(actor: Actor, amount: float, strike: Strike) -> void:
	var id: int = actor.get_instance_id()
	if _dot.has(id):
		(_dot[id] as Dictionary)["amount"] = float((_dot[id] as Dictionary)["amount"]) + amount
		return
	_spawn_for(actor, amount, style_for(strike))
	_dot[id] = {"actor": actor, "amount": 0.0, "left": _num("ferrugem_junta_s", 0.5), "style": style_for(strike), "at": _anchor(actor)}
	set_process(true)


func _spawn_for(actor: Actor, amount: float, style: Dictionary) -> void:
	spawn_text(_anchor(actor), UiFonts.integer(maxi(1, roundi(amount))), style)


# Onde o número nasce: no corpo do inimigo, abaixo da barra de vida e do "!" do aviso.
func _anchor(actor: Node2D) -> Vector2:
	var origin: Vector2 = EnemyStatusIcons.enemy_origin(actor)
	var body_height: float = -origin.y - EnemyStatusIcons.BAR_CENTER_ABOVE
	return actor.position + Vector2(0.0, -body_height * _num("comeca_em_corpo", 0.62))


func _process(delta: float) -> void:
	var duration: float = maxf(_num("duracao_s", 0.55), 0.01)
	var index: int = 0
	while index < _live.size():
		_live[index]["age"] = float(_live[index]["age"]) + delta
		if float(_live[index]["age"]) >= duration:
			_live.remove_at(index)
		else:
			index += 1
	for id: Variant in _dot.keys():
		var entry: Dictionary = _dot[id]
		entry["left"] = float(entry["left"]) - delta
		if float(entry["left"]) > 0.0:
			continue
		if float(entry["amount"]) >= 0.5:
			var actor: Variant = entry["actor"]
			var at: Vector2 = _anchor(actor) if is_instance_valid(actor) else entry["at"]
			spawn_text(at, UiFonts.integer(maxi(1, roundi(float(entry["amount"])))), entry["style"])
			entry["amount"] = 0.0
			entry["left"] = _num("ferrugem_junta_s", 0.5)
		else:
			_dot.erase(id)
	if _live.is_empty() and _dot.is_empty():
		set_process(false)
	queue_redraw()


## O deslocamento e a opacidade de um número com age segundos de vida.
static func motion(age: float) -> Dictionary:
	var duration: float = maxf(_num("duracao_s", 0.55), 0.01)
	var t: float = clampf(age / duration, 0.0, 1.0)
	var rise: float = _num("sobe_px", 34.0) * (1.0 - pow(1.0 - t, 2.0))
	var alpha: float = 1.0 if t < 0.6 else clampf((1.0 - t) / 0.4, 0.0, 1.0)
	return {"dy": -rise, "alpha": alpha}


## Microssegundos gastos no último _draw (a sonda de custo lê).
var last_draw_usec: int = 0


func _draw() -> void:
	if _live.is_empty():
		return
	var started: int = Time.get_ticks_usec()
	var font: Font = UiFonts.numbers_bold()
	var baked: bool = DigitAtlas.is_baked()
	var rows: Array[Dictionary] = []
	for item: Dictionary in _live:
		var style: Dictionary = item["style"]
		var move: Dictionary = motion(float(item["age"]))
		var px: int = int(style["px"])
		var width: float = DigitAtlas.text_width(str(item["text"]), px) if baked else font.get_string_size(str(item["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x
		var at: Vector2 = (item["pos"] as Vector2) + Vector2(-width * 0.5, float(move["dy"]))
		rows.append({"at": at, "text": item["text"], "style": style, "px": px, "alpha": float(move["alpha"]) * float(style["alfa"])})
	if baked:
		_draw_with_atlas(rows)
	else:
		_draw_with_text(font, rows)
	last_draw_usec = Time.get_ticks_usec() - started


# Todos os dígitos como retângulos da textura única do atlas: um bloco só, qualquer que seja a quantidade.
func _draw_with_atlas(rows: Array[Dictionary]) -> void:
	for row: Dictionary in rows:
		var style: Dictionary = row["style"]
		var alpha: float = float(row["alpha"])
		var first: Color = Color(style["cor"], alpha)
		var second_key: String = str(style["cor2"])
		var second: Color = Color(Color(second_key), alpha) if second_key != "" else Color(first, alpha)
		DigitAtlas.draw_text(self, str(row["text"]), row["at"], int(row["px"]), first, second)


# Sem o atlas (sem janela, ou antes de pronto): primeiro todos os contornos, depois todos os preenchimentos.
func _draw_with_text(font: Font, rows: Array[Dictionary]) -> void:
	var outline: int = int(_num("contorno_px", 5.0))
	for row: Dictionary in rows:
		draw_string_outline(font, row["at"], row["text"], HORIZONTAL_ALIGNMENT_LEFT, -1.0, row["px"], outline, Color(Palette.INK, float(row["alpha"])))
	for row: Dictionary in rows:
		var style: Dictionary = row["style"]
		var first: Color = style["cor"]
		var second_key: String = str(style["cor2"])
		if second_key == "":
			draw_string(font, row["at"], row["text"], HORIZONTAL_ALIGNMENT_LEFT, -1.0, row["px"], Color(first, float(row["alpha"])))
			continue
		var second: Color = Color(second_key)
		var cursor: Vector2 = row["at"]
		var text: String = str(row["text"])
		for i: int in text.length():
			var glyph: String = text[i]
			draw_string(font, cursor, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1.0, row["px"], Color(first if i % 2 == 0 else second, float(row["alpha"])))
			cursor.x += font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1.0, row["px"]).x
