class_name HoraDaSalaHud
extends Control
## A Hora da Sala na tela (design/roguelike-variedade-jam.md, item 1; contrato production/FERRAMENTAS.md, 40):
##  - a faixa de chegada: nome da Hora (na cor do naipe, com o ícone dele) e a regra em 1 linha. Aparece quando o herói
##    chega na sala (fim da subida), some sozinha e nunca trava o jogo (não toca no tempo nem na entrada);
##  - a linha pequena fixa no HUD, abaixo do relógio, com o nome da Hora na cor do naipe.
## Só mostra: lê CombatRoom.hour_id e hour_suit(). Os textos vêm de locales/ui.csv ("hora.<id>.nome" e
## "hora.<id>.regra"), os números de assets/data/ui_hora_da_sala.json. O dono é o [2] Programador de UI e HUD.

const CFG_PATH: String = "res://assets/data/ui_hora_da_sala.json"
const VIEW: Vector2 = Vector2(1920.0, 1080.0)
const LINE_RIGHT: float = 1880.0
const LINE_WIDTH: float = 400.0

static var _cfg: Dictionary = {}

var _hour: StringName = &""
var _suit: StringName = &""
var _line: HudRichLabel = null
var _band: Control = null
var _veil: ColorRect = null
var _rule_top: ColorRect = null
var _rule_bottom: ColorRect = null
var _icon: TextureRect = null
var _name_label: Label = null
var _rule_label: Label = null
var _age: float = -1.0
var _played_for: int = 0
## Quantas faixas já foram mostradas (os testes conferem).
var banners_played: int = 0


static func create(parent: Control) -> HoraDaSalaHud:
	var hud: HoraDaSalaHud = HoraDaSalaHud.new()
	parent.add_child(hud)
	return hud


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = GameData.load_json(CFG_PATH)
	return _cfg


static func clear_cache() -> void:
	_cfg = {}


static func _num(block: String, key: String, fallback: float) -> float:
	var data: Variant = cfg().get(block, {})
	return GameData.num(data as Dictionary, key, fallback) if data is Dictionary else fallback


func _init() -> void:
	name = "HoraDaSala"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func _ready() -> void:
	_build()


func _build() -> void:
	_line = HudRichLabel.new()
	add_child(_line)
	_line.name = "Linha"
	_line.setup(Rect2(LINE_RIGHT - LINE_WIDTH, _num("linha", "topo_px", 160.0), LINE_WIDTH, 32.0), int(_num("linha", "px", 22.0)),
			CombatHud.OUTLINE_TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	_line.visible = false
	var top: float = _num("faixa", "topo_px", 300.0)
	var height: float = _num("faixa", "altura_px", 124.0)
	var rule: float = _num("faixa", "linha_px", 3.0)
	_band = Control.new()
	_band.name = "Faixa"
	var width: float = _num("faixa", "largura_px", 1000.0)
	_band.position = Vector2((VIEW.x - width) * 0.5, top)
	_band.size = Vector2(width, height)
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.visible = false
	add_child(_band)
	_veil = _rect(_band, "Fundo", Rect2(0.0, 0.0, width, height), Palette.alpha(Palette.INK, _num("faixa", "fundo_alfa", 0.74)))
	_rule_top = _rect(_band, "FioCima", Rect2(0.0, 0.0, width, rule), Palette.GOLD)
	_rule_bottom = _rect(_band, "FioBaixo", Rect2(0.0, height - rule, width, rule), Palette.GOLD)
	_icon = TextureRect.new()
	_icon.name = "Icone"
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_SCALE
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.add_child(_icon)
	_name_label = _label(_band, "Nome", Rect2(0.0, 14.0, width, 58.0), UiFonts.title(), int(_num("faixa", "nome_px", 46.0)))
	_rule_label = _label(_band, "Regra", Rect2(0.0, 74.0, width, 40.0), UiFonts.text_bold(), int(_num("faixa", "regra_px", 26.0)))
	_rule_label.add_theme_color_override(&"font_color", Palette.IVORY)


func _rect(parent: Control, node_name: String, rect: Rect2, color: Color) -> ColorRect:
	var node: ColorRect = ColorRect.new()
	node.name = node_name
	node.position = rect.position
	node.size = rect.size
	node.color = color
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node


func _label(parent: Control, node_name: String, rect: Rect2, font: Font, px: int) -> Label:
	var label: Label = Label.new()
	label.name = node_name
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override(&"font", font)
	label.add_theme_font_size_override(&"font_size", px)
	label.add_theme_color_override(&"font_color", Palette.IVORY)
	label.add_theme_color_override(&"font_outline_color", Palette.INK)
	label.add_theme_constant_override(&"outline_size", CombatHud.OUTLINE_TEXT)
	parent.add_child(label)
	return label


## Liga à sala: a linha do HUD mostra a Hora dela (some se a sala não tem).
func show_room(room: CombatRoom) -> void:
	if _line == null:
		_build()
	_hour = room.hour_id if room != null and is_instance_valid(room) else &""
	_suit = room.hour_suit() if _hour != &"" else &""
	_age = -1.0
	_band.visible = false
	set_process(false)
	_line.visible = _hour != &""
	if _hour != &"":
		_line.show_parts(hour_name().to_upper(), "", suit_color())


## Tira a faixa de chegada da tela na hora (a oferta de cartas abre por cima e ela não pode aparecer por baixo).
func hide_banner() -> void:
	_age = -1.0
	if _band != null:
		_band.visible = false
	set_process(false)


## A faixa de chegada, uma vez por sala (chamar de novo para a mesma sala não repete).
func play_banner(room: CombatRoom) -> void:
	if room == null or not is_instance_valid(room) or room.hour_id == &"":
		return
	if _hour != room.hour_id or _band == null:
		show_room(room)
	if _played_for == room.get_instance_id():
		return
	_played_for = room.get_instance_id()
	banners_played += 1
	_name_label.text = hour_name()
	_name_label.add_theme_color_override(&"font_color", suit_color())
	_rule_label.text = hour_rule()
	var color: Color = suit_color()
	_rule_top.color = color
	_rule_bottom.color = color
	var px: float = _num("faixa", "icone_px", 52.0)
	var texture: Texture2D = CardArt.suit_icon(String(_suit))
	_icon.texture = texture
	_icon.visible = texture != null
	_icon.size = Vector2.ONE * px
	var text_width: float = UiFonts.title().get_string_size(_name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(_num("faixa", "nome_px", 46.0))).x
	_icon.position = Vector2(_band.size.x * 0.5 - text_width * 0.5 - px - 18.0, 14.0 + (58.0 - px) * 0.5)
	_age = 0.0
	_apply_alpha()
	_band.visible = true
	set_process(true)


func _process(delta: float) -> void:
	if _age < 0.0:
		set_process(false)
		return
	_age += delta
	if _age >= total_seconds():
		_age = -1.0
		_band.visible = false
		set_process(false)
		return
	_apply_alpha()


func _apply_alpha() -> void:
	_band.modulate.a = alpha_at(_age)


## A duração da faixa, em segundos (entrada + parada + saída).
static func total_seconds() -> float:
	return _num("faixa", "dura_s", 2.6)


## A opacidade da faixa com age segundos de vida: entra em entrada_s, fica cheia, sai nos saida_s finais.
static func alpha_at(age: float) -> float:
	var fade_in: float = maxf(_num("faixa", "entrada_s", 0.25), 0.001)
	var fade_out: float = maxf(_num("faixa", "saida_s", 0.5), 0.001)
	var total: float = total_seconds()
	if age < 0.0 or age >= total:
		return 0.0
	return clampf(minf(age / fade_in, (total - age) / fade_out), 0.0, 1.0)


func is_banner_visible() -> bool:
	return _band != null and _band.visible


func is_line_visible() -> bool:
	return _line != null and _line.visible


func hour_id() -> StringName:
	return _hour


func hour_name() -> String:
	return tr("hora.%s.nome" % _hour)


func hour_rule() -> String:
	return tr("hora.%s.regra" % _hour)


func suit_color() -> Color:
	return Palette.suit(String(_suit))
