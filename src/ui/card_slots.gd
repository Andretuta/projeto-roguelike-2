class_name CardSlots
extends Control
## As vagas de carta no HUD (design/fase-2-mecanicas-e-roguelike.md, 3.2; L3): Ataque, Especial,
## Esquiva e a 4ª, o Combo (design/cartas-pacote-2.md, 3), cada uma com a carta que o herói tem agora, o nível (pinos) e, se estiver vazia, o aviso.
## Cada vaga é uma carta em miniatura: a ilustração em 98 x 64 (o tamanho "da carta na mão" de
## design/cartas-arte.md) ou, sem o arquivo, a placa com o ícone do naipe; moldura na cor do naipe; ícone
## do naipe no canto; ícone da vaga ao lado do nome da vaga; pinos de nível da moldura.
## Só mostra: lê o baralho (CardDeck) da tentativa e nunca muda o jogo.
## O HUD cria com CardSlots.create(root) e liga o baralho com bind(run.deck).
## Todo texto vem de locales/ por chave. Letras: Cinzel Bold só na palavra curta da vaga, em caixa alta;
## Alegreya Sans no nome da carta; nada abaixo de 22 px (design/direcao-de-arte.md, seção 2).
## O dono é o [2] Programador de UI e HUD.

## Onde a primeira vaga fica, em px da tela de 1920 x 1080 (debaixo da barra da Corda, que termina em y 196).
const TOP_LEFT: Vector2 = Vector2(40.0, 232.0)
const ROW_HEIGHT: float = 72.0
const ROW_WIDTH: float = 340.0
const THUMB_SIZE: Vector2 = Vector2(98.0, 64.0)
const TEXT_LEFT: float = 108.0
const FONT_SLOT: int = 22
const FONT_CARD: int = 26
const OUTLINE: int = 5
const PIP_SIZE: float = 30.0
const PIP_GAP: float = 4.0
const SUIT_CORNER: float = 30.0
const SUIT_RESERVE: float = 46.0
const SLOT_ICON: float = 26.0
## A vaga do combo: altura da faixa bicolor de baixo da miniatura e a opacidade dela quando o combo está inativo
## (falta um dos 2 naipes nas vagas comuns): 40% (design/cartas-pacote-2.md, 3, item 3).
const STRIP_HEIGHT: float = 8.0
const INACTIVE_ALPHA: float = 0.4
## As vagas na ordem em que aparecem: vaga do baralho, chave do nome (locales/ui.csv) e vaga no cards.json.
const SLOTS: Array[Dictionary] = [
	{"slot": &"attack", "key": "vaga.ataque", "pt": "ataque"},
	{"slot": &"special", "key": "vaga.especial", "pt": "especial"},
	{"slot": &"dodge", "key": "vaga.esquiva", "pt": "esquiva"},
	{"slot": &"combo", "key": "vaga.combo", "pt": "combo"},
]
## A posição (índice) da vaga do combo em SLOTS.
const COMBO_INDEX: int = 3
## O fio da janela armada (Pós-imagem): altura e folga abaixo da miniatura do combo.
const THREAD_HEIGHT: float = 4.0
const THREAD_GAP: float = 3.0

## Uma vaga acendeu: ganhou carta nova, trocou de carta ou a carta subiu de nível (som ui_vaga_acende). Não sai
## ao ligar o baralho nem quando a vaga esvazia. slot é a vaga do baralho (&"attack", &"special", &"dodge").
signal slot_lit(slot: StringName, card_id: StringName, level: int)

var _deck: CardDeck = null
var _hero: Hero = null
# Por vaga, quanto falta da luz que acende quando a carta da vaga entra em ação (segundos).
var _lit_left: Array[float] = []
# Por vaga, a carta e o nível vistos da última vez, para saber quando a vaga acende.
var _seen: Dictionary = {}
var _slot_labels: Array[Label] = []
var _card_labels: Array[Label] = []
# Por vaga: a cor do naipe e o nível (0 = vazia).
var _colors: Array[Color] = []
var _levels: Array[int] = []
# Por vaga, os nós da miniatura: plate, art, suit, empty_icon, frame, slot_icon, pips.
var _rows: Array[Dictionary] = []
# A janela armada do combo (Pós-imagem): o mod que a conta (tem window_left()), o total em segundos e a fração que falta.
var _window_mod: Object = null
var _window_total: float = 0.0
var _window_fraction: float = 0.0
# A luz da escolha ainda está voando (CardOfferScreen.hold_lit_for): as vagas que acendem esperam a chegada.
var _lit_hold: float = 0.0
var _lit_pending: Array[Dictionary] = []
# A entrada animada (ui_hud_animado.json, "vagas"): cada vaga é um grupo de nós (Row0..Row3) que desliza e aparece.
var _motion: HudMotion = HudMotion.new()
var _holders: Array[Control] = []
var _holder: Control = null
var _top_offset: float = 0.0


## Cria as vagas como filhas de parent.
static func create(parent: Control) -> CardSlots:
	var slots: CardSlots = CardSlots.new()
	slots.name = "CardSlots"
	slots.set_anchors_preset(Control.PRESET_FULL_RECT)
	slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(slots)
	return slots


func _ready() -> void:
	for index: int in SLOTS.size():
		var top: float = TOP_LEFT.y + float(index) * ROW_HEIGHT
		_holder = Control.new()
		_holder.name = "Row%d" % index
		_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_holder)
		_holders.append(_holder)
		_rows.append(_build_row(index, top))
		_slot_labels.append(_make_label(Vector2(TOP_LEFT.x + TEXT_LEFT, top - 4.0), FONT_SLOT, UiFonts.title(), 230.0 if index == COMBO_INDEX else 150.0))
		_card_labels.append(_make_label(Vector2(TOP_LEFT.x + TEXT_LEFT, top + 24.0), FONT_CARD, UiFonts.text_bold(), ROW_WIDTH - TEXT_LEFT))
		_colors.append(Palette.BRASS)
		_levels.append(0)
		_lit_left.append(0.0)
	_holder = null
	set_process(false)
	_refresh()


## Liga ao baralho da tentativa (o anterior é solto).
func bind(deck: CardDeck) -> void:
	if _deck != null and _deck.changed.is_connected(_refresh):
		_deck.changed.disconnect(_refresh)
	_deck = deck
	if _deck != null:
		_deck.changed.connect(_refresh)
	_refresh(false)


## Liga ao herói: a vaga acende na cor do naipe quando a carta dela entra em ação (golpe, especial, esquiva).
## Tempo e força em vfx_jam.json, "cartas" > "hud" (proposta do Artista Técnico). O anterior é solto.
func bind_hero(hero: Hero) -> void:
	if _hero != null and is_instance_valid(_hero):
		_hero.attack_started.disconnect(_on_attack)
		_hero.special_started.disconnect(_on_special)
		_hero.dodged.disconnect(_on_dodge)
		if _hero.card_effect.is_connected(_on_card_effect):
			_hero.card_effect.disconnect(_on_card_effect)
	_hero = hero
	if _hero != null:
		_hero.attack_started.connect(_on_attack)
		_hero.special_started.connect(_on_special)
		_hero.dodged.connect(_on_dodge)
		_hero.card_effect.connect(_on_card_effect)


## Acende a vaga (slot do baralho: &"attack", &"special" ou &"dodge") se ela tem carta. Chamado pelos sinais do herói.
func light(slot: StringName) -> void:
	for index: int in SLOTS.size():
		if SLOTS[index]["slot"] == slot and _levels[index] > 0:
			_lit_left[index] = _lit_time()
			set_process(true)
	_update_lit()


## Quanto falta da luz da vaga de índice index, em segundos (0 = apagada).
func lit_left(index: int) -> float:
	return _lit_left[index] if index >= 0 and index < _lit_left.size() else 0.0


## Segura o acender das vagas por até seconds (a luz da carta escolhida voa até o herói; a vaga acende quando ela chega).
## release_lit() solta na hora; se a luz não chegar, solta sozinha depois de seconds.
func hold_lit_for(seconds: float) -> void:
	_lit_hold = maxf(seconds, 0.0)
	set_process(true)


## Solta as vagas seguradas: acendem agora (som e brilho).
func release_lit() -> void:
	_lit_hold = 0.0
	var pending: Array[Dictionary] = _lit_pending.duplicate()
	_lit_pending.clear()
	for item: Dictionary in pending:
		_emit_lit(item["slot"], item["id"], int(item["level"]))


## Há vagas esperando a luz chegar?
func lit_pending_count() -> int:
	return _lit_pending.size()


func _announce_lit(slot: StringName, id: StringName, level: int) -> void:
	if _lit_hold > 0.0:
		_lit_pending.append({"slot": slot, "id": id, "level": level})
		set_process(true)
		return
	_emit_lit(slot, id, level)


func _emit_lit(slot: StringName, id: StringName, level: int) -> void:
	slot_lit.emit(slot, id, level)
	light(slot)


func _process(delta: float) -> void:
	var any: bool = _update_thread()
	_motion.advance_slots(delta)
	_apply_entry()
	if _entering():
		any = true
	if _lit_hold > 0.0:
		_lit_hold = maxf(_lit_hold - delta, 0.0)
		any = true
		if _lit_hold <= 0.0:
			release_lit()
	for index: int in _lit_left.size():
		if _lit_left[index] > 0.0:
			_lit_left[index] = maxf(_lit_left[index] - delta, 0.0)
			any = true
	_update_lit()
	if not any:
		set_process(false)


func _lit_time() -> float:
	return maxf(GameData.num(CardArt.hud_cfg(), "vaga_acende_s", 0.35), 0.001)


# Faixa a 35% da força e barra de 4 px à esquerda, na cor do naipe, que somem aos poucos.
func _update_lit() -> void:
	var strength: float = GameData.num(CardArt.hud_cfg(), "vaga_alfa", 0.55)
	for index: int in _rows.size():
		var k: float = clampf(_lit_left[index] / _lit_time(), 0.0, 1.0)
		var band: ColorRect = _rows[index]["lit_band"]
		var bar: ColorRect = _rows[index]["lit_bar"]
		band.visible = k > 0.0
		bar.visible = k > 0.0
		band.color = Palette.alpha(_colors[index], strength * k * 0.35)
		bar.color = Palette.alpha(_colors[index], minf(strength * k * 1.5, 1.0))


# O combo armou a janela (contrato dos avisos, 02/12/2026: um canal por fato): Hero.EFFECT_WINDOW_ARMED de uma carta de
# combo, com data.seconds = a duração da janela. Acende a vaga e liga o fio, que lê o que falta direto do mod
# (window_left): ele para na Hora Parada e some quando o golpe usa a janela.
func _on_card_effect(card_id: StringName, kind: StringName, _at: Vector2, data: Dictionary) -> void:
	if kind != Hero.EFFECT_WINDOW_ARMED or _hero == null or not CardFactory.is_combo(card_id):
		return
	_window_mod = null
	for modifier: CombatModifier in _hero.modifiers():
		if modifier.card_id == card_id and modifier.has_method(&"window_left"):
			_window_mod = modifier
	_window_total = maxf(float(data.get("seconds", 0.0)), 0.001)
	light(CardDeck.COMBO_SLOT)
	set_process(true)
	_update_thread()


# O fio âmbar-violeta sob a vaga do combo: tão comprido quanto a fração que falta da janela. Devolve verdadeiro enquanto
# a janela está aberta (a vaga continua em _process).
func _update_thread() -> bool:
	if _rows.size() <= COMBO_INDEX:
		return false
	var thread: Control = _rows[COMBO_INDEX]["thread"]
	var left: float = 0.0
	if _window_mod != null and is_instance_valid(_window_mod):
		left = float(_window_mod.call(&"window_left"))
	_window_fraction = clampf(left / maxf(_window_total, 0.001), 0.0, 1.0)
	thread.visible = _window_fraction > 0.0
	if thread.visible:
		thread.size.x = THUMB_SIZE.x * _window_fraction
	return _window_fraction > 0.0


## Quanto da janela armada do combo ainda falta (0 a 1; 0 = fechada).
func window_fraction() -> float:
	return _window_fraction


func _on_attack(_combo_index: int) -> void:
	light(&"attack")


func _on_special() -> void:
	light(&"special")


func _on_dodge(_origin: Vector2, _direction: Vector2) -> void:
	light(&"dodge")


## O que a vaga de índice index mostra, para os testes: {art: bool, suits: Array, level: int, empty: bool}.
func row_info(index: int) -> Dictionary:
	if index < 0 or index >= _rows.size():
		return {}
	var row: Dictionary = _rows[index]
	return {"art": (row["art"] as TextureRect).visible, "suits": row["suits"], "level": _levels[index], "empty": _levels[index] == 0,
			"dim": float(row.get("dim", 1.0))}


## O combo equipado está ativo (os 2 naipes nas vagas comuns)? Sem combo, falso.
func combo_is_active() -> bool:
	return _deck != null and _deck.combo_active()


# Põe em cada vaga o nome da carta que está nela (ou o aviso de vazia), a miniatura e o nível.
func _refresh(announce: bool = true) -> void:
	if _slot_labels.is_empty():
		return
	for index: int in SLOTS.size():
		var slot: StringName = SLOTS[index]["slot"]
		_slot_labels[index].text = tr(str(SLOTS[index]["key"])).to_upper()
		var id: StringName = _deck.card_in(slot) if _deck != null else &""
		var row: Dictionary = _rows[index]
		var is_combo: bool = slot == CardDeck.COMBO_SLOT
		var dim: float = 1.0
		if is_combo and id != &"" and not _deck.combo_active():
			dim = INACTIVE_ALPHA
		if id == &"":
			_card_labels[index].text = tr("vaga.vazia")
			_card_labels[index].add_theme_color_override(&"font_color", Palette.IVORY.lerp(Palette.NIGHT_DEEP, 0.55))
			_colors[index] = Palette.BRASS
			_levels[index] = 0
			row["suits"] = []
			row["dim"] = 1.0
			_seen.erase(slot)
			_show_row(row, null, [], Palette.BRASS, 0, is_combo)
			_apply_dim(index, 1.0)
			continue
		var cfg: Dictionary = CardFactory.card_cfg(id)
		_card_labels[index].text = tr(str(cfg.get("name_key", "")))
		_card_labels[index].add_theme_color_override(&"font_color", Palette.IVORY)
		if is_combo:
			# Combo apagado: o nome da vaga diz por quê (falta um dos naipes).
			_slot_labels[index].text = ("%s · %s" % [tr("vaga.combo"), tr("vaga.combo_inativo")]).to_upper() if dim < 1.0 else tr("vaga.combo").to_upper()
		var suits: Array[String] = CardArt.suits_of_cfg(cfg)
		_colors[index] = Palette.suit(suits[0] if not suits.is_empty() else "")
		_levels[index] = _deck.level_of(id)
		var seen: Dictionary = _seen.get(slot, {})
		var lit: bool = announce and (seen.get("id", &"") != id or int(seen.get("level", 0)) < _levels[index])
		_seen[slot] = {"id": id, "level": _levels[index]}
		row["suits"] = suits
		row["dim"] = dim
		_show_row(row, CardArt.illustration(str(id)), suits, _colors[index], _levels[index], is_combo)
		_apply_dim(index, dim)
		if lit:
			_announce_lit(slot, id, _levels[index])


# Liga e desliga os nós da miniatura: ilustração ou placa, ícone do naipe, moldura e pinos.
func _show_row(row: Dictionary, art: Texture2D, suits: Array[String], color: Color, level: int, is_combo: bool = false) -> void:
	var art_node: TextureRect = row["art"]
	var plate: ColorRect = row["plate"]
	var suit_node: TextureRect = row["suit"]
	var empty_icon: TextureRect = row["empty_icon"]
	var frame: Panel = row["frame"]
	var empty: bool = suits.is_empty()
	art_node.visible = art != null
	art_node.texture = art
	plate.color = Palette.INK if empty else Palette.NIGHT_DEEP
	empty_icon.visible = empty
	suit_node.visible = not empty
	if not empty:
		var texture: Texture2D = CardArt.suit_icon(suits[0])
		suit_node.texture = texture
		suit_node.modulate = Palette.suit(suits[0]) if art != null else Palette.alpha(Palette.suit(suits[0]), 0.55)
		if art != null:
			suit_node.size = Vector2.ONE * SUIT_CORNER
			suit_node.position = (row["at"] as Vector2) + Vector2(2.0, 2.0)
		else:
			suit_node.size = Vector2.ONE * SUIT_RESERVE
			suit_node.position = (row["at"] as Vector2) + (THUMB_SIZE - suit_node.size) * 0.5
	var box: StyleBoxFlat = frame.get_theme_stylebox(&"panel") as StyleBoxFlat
	box.border_color = color if not empty else Palette.BRASS_DARK
	var pips: Array = row["pips"]
	for pip: int in pips.size():
		var node: TextureRect = pips[pip]
		# O combo tem nível único: sem pinos.
		node.visible = not empty and not is_combo
		node.modulate = Palette.GOLD if pip < level else Palette.alpha(Palette.IVORY, 0.18)
	# A faixa bicolor do combo (um naipe em cada metade) e o 2º ícone de naipe no outro canto.
	var strip_a: ColorRect = row["strip_a"]
	var strip_b: ColorRect = row["strip_b"]
	var suit_two: TextureRect = row["suit_two"]
	var two_suits: bool = is_combo and suits.size() >= 2
	strip_a.visible = two_suits
	strip_b.visible = two_suits
	suit_two.visible = two_suits
	if two_suits:
		strip_a.color = Palette.suit(suits[0])
		strip_b.color = Palette.suit(suits[1])
		suit_two.texture = CardArt.suit_icon(suits[1])
		suit_two.modulate = Palette.suit(suits[1])
		if art != null:
			suit_two.size = Vector2.ONE * SUIT_CORNER
			suit_two.position = (row["at"] as Vector2) + Vector2(THUMB_SIZE.x - SUIT_CORNER - 2.0, 2.0)
		else:
			# Sem ilustração: os 2 naipes lado a lado, no meio da placa.
			var icon_px: float = 38.0
			(row["suit"] as TextureRect).size = Vector2.ONE * icon_px
			(row["suit"] as TextureRect).position = (row["at"] as Vector2) + Vector2(THUMB_SIZE.x * 0.5 - icon_px - 3.0, (THUMB_SIZE.y - icon_px) * 0.5 - 3.0)
			suit_two.size = Vector2.ONE * icon_px
			suit_two.position = (row["at"] as Vector2) + Vector2(THUMB_SIZE.x * 0.5 + 3.0, (THUMB_SIZE.y - icon_px) * 0.5 - 3.0)
			suit_two.modulate = Palette.alpha(Palette.suit(suits[1]), 0.55)
			(row["suit"] as TextureRect).modulate = Palette.alpha(Palette.suit(suits[0]), 0.55)


# Apaga a vaga inteira (miniatura, faixa, nomes) a dim da opacidade: o combo inativo fica a 40%. Os nós de cor de
# naipe (ícones, pinos) já têm a cor própria: o alfa se multiplica depois de _show_row.
func _apply_dim(index: int, dim: float) -> void:
	var row: Dictionary = _rows[index]
	for key: String in ["art", "plate", "frame", "strip_a", "strip_b"]:
		(row[key] as CanvasItem).modulate.a = dim
	(row["empty_icon"] as CanvasItem).modulate = Palette.alpha(Palette.IVORY, 0.22 * dim)
	for key: String in ["suit", "suit_two"]:
		var node: CanvasItem = row[key]
		node.modulate.a *= dim
	for node: TextureRect in row["pips"]:
		node.modulate.a *= dim
	_slot_labels[index].modulate.a = dim
	_card_labels[index].modulate.a = dim


# O fio da janela: uma faixa fina que vai do âmbar da Pressa ao violeta do Eco (os naipes da Pós-imagem), de largura variável.
func _thread_node(at: Vector2) -> TextureRect:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Palette.suit("pressa"))
	gradient.set_color(1, Palette.suit("eco"))
	var texture: GradientTexture1D = GradientTexture1D.new()
	texture.gradient = gradient
	texture.width = int(THUMB_SIZE.x)
	var node: TextureRect = _texture(Rect2(at + Vector2(0.0, THUMB_SIZE.y + THREAD_GAP), Vector2(THUMB_SIZE.x, THREAD_HEIGHT)), texture)
	node.visible = false
	return node


func _build_row(index: int, top: float) -> Dictionary:
	var at: Vector2 = Vector2(TOP_LEFT.x, top)
	var lit_band: ColorRect = ColorRect.new()
	lit_band.position = Vector2(at.x - 10.0, top - 4.0)
	lit_band.size = Vector2(ROW_WIDTH + 12.0, ROW_HEIGHT - 4.0)
	lit_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lit_band.visible = false
	_target().add_child(lit_band)
	var lit_bar: ColorRect = ColorRect.new()
	lit_bar.position = lit_band.position
	lit_bar.size = Vector2(4.0, lit_band.size.y)
	lit_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lit_bar.visible = false
	_target().add_child(lit_bar)
	var plate: ColorRect = ColorRect.new()
	plate.position = at
	plate.size = THUMB_SIZE
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target().add_child(plate)
	var art_node: TextureRect = _texture(Rect2(at, THUMB_SIZE), null)
	art_node.visible = false
	var empty_icon: TextureRect = _texture(Rect2(at + (THUMB_SIZE - Vector2.ONE * 44.0) * 0.5, Vector2.ONE * 44.0),
			CardArt.slot_icon(str(SLOTS[index]["pt"])))
	empty_icon.modulate = Palette.alpha(Palette.IVORY, 0.22)
	var suit_node: TextureRect = _texture(Rect2(at + Vector2(2.0, 2.0), Vector2.ONE * SUIT_CORNER), null)
	var frame: Panel = Panel.new()
	frame.position = at - Vector2.ONE * 2.0
	frame.size = THUMB_SIZE + Vector2.ONE * 4.0
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	box.border_color = Palette.BRASS
	box.set_border_width_all(3)
	box.set_corner_radius_all(4)
	frame.add_theme_stylebox_override(&"panel", box)
	_target().add_child(frame)
	var pips: Array[TextureRect] = []
	var total: int = CardFactory.max_level()
	for pip: int in total:
		var x: float = at.x + ROW_WIDTH - float(total - pip) * PIP_SIZE - float(total - pip - 1) * PIP_GAP
		pips.append(_texture(Rect2(Vector2(x, top - 1.0), Vector2.ONE * PIP_SIZE), CardArt.pip()))
	var half: float = THUMB_SIZE.x * 0.5
	var strip_a: ColorRect = ColorRect.new()
	strip_a.position = Vector2(at.x, at.y + THUMB_SIZE.y - STRIP_HEIGHT)
	strip_a.size = Vector2(half, STRIP_HEIGHT)
	strip_a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip_a.visible = false
	_target().add_child(strip_a)
	var strip_b: ColorRect = ColorRect.new()
	strip_b.position = Vector2(at.x + half, at.y + THUMB_SIZE.y - STRIP_HEIGHT)
	strip_b.size = Vector2(THUMB_SIZE.x - half, STRIP_HEIGHT)
	strip_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip_b.visible = false
	_target().add_child(strip_b)
	var suit_two: TextureRect = _texture(Rect2(at + Vector2(THUMB_SIZE.x - SUIT_CORNER - 2.0, 2.0), Vector2.ONE * SUIT_CORNER), null)
	suit_two.visible = false
	var thread: TextureRect = _thread_node(at)
	return {"at": at, "strip_a": strip_a, "strip_b": strip_b, "suit_two": suit_two, "thread": thread, "dim": 1.0, "lit_band": lit_band, "lit_bar": lit_bar, "plate": plate, "art": art_node, "empty_icon": empty_icon, "suit": suit_node, "frame": frame, "pips": pips, "suits": []}


# Onde um nó novo da vaga entra: no grupo da vaga em construção (ou na própria tela).
func _target() -> Control:
	return _holder if _holder != null else self


## A entrada animada das vagas (uma sala nova): cada vaga desliza da esquerda e aparece, uma depois da outra.
func play_entry() -> void:
	if _holders.is_empty() or not HudMotion.enabled("vagas"):
		return
	_motion.start_slots()
	_apply_entry()
	set_process(true)


## Desce todas as vagas por pixels (o relógio de bolso do HUD pede espaço em cima); 0 = onde sempre ficaram.
func set_top_offset(pixels: float) -> void:
	_top_offset = pixels
	_apply_entry()


## O quanto as vagas estão descidas, em px.
func top_offset() -> float:
	return _top_offset


## A entrada da vaga de índice index (0 a 1); 1 com ela pronta.
func entry_progress(index: int) -> float:
	return _motion.slot_entry(index)


func _apply_entry() -> void:
	var slide: float = HudMotion.num("vagas", "desliza_px", 44.0)
	for index: int in _holders.size():
		var k: float = _motion.slot_entry(index)
		var eased: float = OfferMotion.ease_out(k)
		_holders[index].position = Vector2(-slide * (1.0 - eased), _top_offset)
		_holders[index].modulate.a = eased


func _entering() -> bool:
	return not _holders.is_empty() and _motion.slot_entry(_holders.size() - 1) < 1.0


func _texture(rect: Rect2, texture: Texture2D) -> TextureRect:
	var node: TextureRect = TextureRect.new()
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_SCALE
	node.texture = texture
	node.position = rect.position
	node.size = rect.size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target().add_child(node)
	return node


func _make_label(at: Vector2, size_px: int, font: Font, width: float) -> Label:
	var label: Label = Label.new()
	label.position = at
	label.size = Vector2(width, 30.0)
	label.add_theme_font_override(&"font", font)
	label.add_theme_font_size_override(&"font_size", size_px)
	label.add_theme_color_override(&"font_color", Palette.IVORY.lerp(Palette.NIGHT_DEEP, 0.15))
	label.add_theme_color_override(&"font_outline_color", Palette.INK)
	label.add_theme_constant_override(&"outline_size", OUTLINE)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target().add_child(label)
	return label
