class_name EnemyStatusIcons
extends Node2D
## Ícones de estado de UM status (P7a; design/cartas-pacote-2.md, 3): Parado (pausa num aro), Lento (ampulheta e 12
## marcas) e Ferrugem (engrenagem rachada com o número 1 a 5), cada um com um arco que mostra quanto falta.
## Forma e cor, nunca só cor. Só mostra: lê o EnemyStatus e nunca muda o jogo.
##
## Usado na barra do Vigia (BossBar, ícones maiores) e como unidade dos testes. Os inimigos da sala são desenhados
## todos juntos por EnemyStatusLayer (um nó só), com as MESMAS funções estáticas daqui: entries_for() e paint().
## Custo (aceite do Diretor Técnico): todo o desenho sai da textura única StatusIconAtlas, num bloco só de retângulos,
## e os números vão por último, também num bloco; nada de círculo, arco ou polígono por ícone.
##
## Contrato (production/fase-2-ordem-de-trabalho.md 7.2b), lido do objeto status que se liga com bind():
##   signal changed(kind, stacks, seconds_left), signal pulsed(stacks, damage),
##   seconds_left(kind), total(kind), stacks(kind), is_paused().
## O dono é o [2] Programador de UI e HUD.

const KIND_PARADO: StringName = &"parado"
const KIND_LENTO: StringName = &"lento"
const KIND_FERRUGEM: StringName = &"ferrugem"
## A ordem da fila, da esquerda para a direita.
const ORDER: Array[StringName] = [KIND_PARADO, KIND_LENTO, KIND_FERRUGEM]
const CFG_PATH: String = "res://assets/data/ui_estados.json"
const DEFAULT_BODY_PX: float = 112.0
## Metade da barra de vida do inimigo (56 px) e a altura do meio dela acima do corpo.
const BAR_HALF_WIDTH: float = 28.0
const BAR_CENTER_ABOVE: float = 15.0
const GAP_FROM_BAR: float = 10.0

static var _cfg: Dictionary = {}
## Os números de cada seção, lidos uma vez (a leitura a cada quadro pesava): [icone_px, espaco_px, parada_alfa, pisca_s,
## pulso_escala, pulso_s, numero_px].
static var _numbers: Dictionary = {}

var _status: Object = null
var _section: String = "inimigo"
var _active: Array[StringName] = []
var _pulse_left: float = 0.0
var _clock: float = 0.0
var _enemy: Node2D = null


## Cria os ícones como filhos do inimigo, à direita da barra de vida. Devolve null se o inimigo não tem status.
## ATENÇÃO (Diretor Técnico): só para testes e para o Vigia (1 inimigo). Um nó por inimigo custa ~3 chamadas de
## desenho cada (14 inimigos: 14 -> 56). O jogo usa EnemyStatusLayer, que desenha todos juntos (14 -> 17).
static func attach_to_enemy(enemy: Node2D) -> EnemyStatusIcons:
	var status: Variant = enemy.get(&"status")
	if status == null or not (status is Object):
		return null
	var icons: EnemyStatusIcons = EnemyStatusIcons.new()
	icons.name = "StatusIcons"
	enemy.add_child(icons)
	icons.bind(status, "inimigo", enemy)
	return icons


## Liga a um status (o EnemyStatus do Programador Líder ou um dublê com a mesma assinatura).
## section: "inimigo" (pequeno) ou "chefe" (a barra do Vigia).
## enemy: o inimigo em cima do qual o nó fica (para achar a barra de vida); null no chefe.
func bind(status: Object, section: String = "inimigo", enemy: Node2D = null) -> void:
	_enemy = enemy
	if _status != null and is_instance_valid(_status):
		if _status.changed.is_connected(_on_changed):
			_status.changed.disconnect(_on_changed)
		if _status.pulsed.is_connected(_on_pulsed):
			_status.pulsed.disconnect(_on_pulsed)
	_status = status
	_section = section
	if _status != null:
		_status.changed.connect(_on_changed)
		_status.pulsed.connect(_on_pulsed)
	z_index = 5
	_refresh()


## Configuração (assets/data/ui_estados.json), lida uma vez.
static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = GameData.load_json(CFG_PATH)
	return _cfg


static func clear_cache() -> void:
	_cfg = {}
	_numbers = {}


## Um número da seção section da configuração.
static func num(section: String, key: String, fallback: float) -> float:
	var block: Variant = cfg().get(section, {})
	return GameData.num(block, key, fallback) if block is Dictionary else fallback


## Os estados que aparecem agora, na ordem da fila.
func active_kinds() -> Array[StringName]:
	return _active.duplicate()


## Onde o ícone do estado kind fica, em px, no espaço deste nó (os testes conferem que não cobre o "!").
func slot_center(kind: StringName) -> Vector2:
	var index: int = _active.find(kind)
	if index < 0:
		return Vector2.INF
	return slot_at(_origin(), index, _section)


## O centro do ícone de índice index na fila que começa em origin.
static func slot_at(origin: Vector2, index: int, section: String) -> Vector2:
	var size_px: float = num(section, "icone_px", 18.0)
	return origin + Vector2((size_px + num(section, "espaco_px", 6.0)) * float(index) + size_px * 0.5, 0.0)


## Onde a fila do inimigo começa, relativo a ele: à direita da barra de vida, na altura dela (o "!" do aviso fica
## em cima da barra, no meio, e não é coberto).
static func enemy_origin(enemy: Node2D) -> Vector2:
	var height: float = DEFAULT_BODY_PX
	if enemy.has_method(&"_body_height_px"):
		height = float(enemy.call(&"_body_height_px"))
	var scale_value: Variant = enemy.get(&"art_scale")
	var factor: float = float(scale_value) if scale_value != null else 1.0
	return Vector2(BAR_HALF_WIDTH + GAP_FROM_BAR, -height * factor - BAR_CENTER_ABOVE)


## Cada entrada do desenho são E_STRIDE números seguidos (sem dicionário por ícone, que pesava): centro x e y, célula do
## StatusIconAtlas, opacidade, ampliação do pulso, pilhas e 1.0 se é Ferrugem (leva o número).
const E_X: int = 0
const E_Y: int = 1
const E_CELL: int = 2
const E_ALPHA: int = 3
const E_POP: int = 4
const E_STACKS: int = 5
const E_RUST: int = 6
const E_STRIDE: int = 7


## Acrescenta a out as entradas de um status, na ordem da fila (ver E_*).
static func append_entries(out: PackedFloat32Array, status: Object, origin: Vector2, section: String, kinds: Array[StringName], clock: float, pulse: float) -> void:
	var n: PackedFloat32Array = _nums(section)
	var size_px: float = n[0]
	var step_x: float = size_px + n[1]
	var paused: bool = bool(status.is_paused())
	var alpha_base: float = n[2] if paused else 1.0
	var blink_off: bool = fmod(clock, 0.2) >= 0.1
	for index: int in kinds.size():
		var kind: StringName = kinds[index]
		var left: float = float(status.seconds_left(kind))
		var total: float = maxf(float(status.total(kind)), 0.001)
		var alpha: float = alpha_base
		var pop: float = 1.0
		var rust: float = 0.0
		var stacks: float = 1.0
		if kind == KIND_FERRUGEM:
			rust = 1.0
			stacks = float(status.stacks(kind))
			if left <= n[3] and not paused and blink_off:
				alpha *= 0.35
			if pulse > 0.0:
				pop = lerpf(1.0, n[4], pulse / n[5])
		out.append(origin.x + step_x * float(index) + size_px * 0.5)
		out.append(origin.y)
		out.append(float(StatusIconAtlas.icon_cell(kind, clampf(left / total, 0.0, 1.0))))
		out.append(alpha)
		out.append(pop)
		out.append(stacks)
		out.append(rust)


## As entradas (ver E_*) de um status.
static func entries_for(status: Object, origin: Vector2, section: String, kinds: Array[StringName], clock: float, pulse: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	append_entries(out, status, origin, section, kinds, clock, pulse)
	return out


## Desenha as entradas no canvas: cada ícone é UM retângulo da textura única do StatusIconAtlas (disco, símbolo e arco
## já juntos), todos num bloco; depois os números da Ferrugem (retângulos do DigitAtlas; sem ele, texto).
static func paint(canvas: CanvasItem, entries: PackedFloat32Array, section: String) -> void:
	var atlas: Texture2D = StatusIconAtlas.texture()
	var n: PackedFloat32Array = _nums(section)
	var size_px: float = n[0]
	var half_base: float = StatusIconAtlas.half_size(size_px)
	var any_number: bool = false
	var count: int = entries.size() / E_STRIDE
	for i: int in count:
		var o: int = i * E_STRIDE
		var half: float = half_base * entries[o + E_POP]
		var cx: float = entries[o + E_X]
		var cy: float = entries[o + E_Y]
		canvas.draw_texture_rect_region(atlas, Rect2(cx - half, cy - half, half * 2.0, half * 2.0),
				StatusIconAtlas.cell_rect(int(entries[o + E_CELL])), Color(1.0, 1.0, 1.0, entries[o + E_ALPHA]))
		any_number = any_number or entries[o + E_RUST] > 0.0
	if not any_number:
		return
	var font_px: int = int(n[6])
	var color: Color = Palette.suit("ferrugem")
	var baked: bool = DigitAtlas.is_baked()
	var font: Font = null if baked else UiFonts.numbers_bold()
	for pass_index: int in (1 if baked else 2):
		for i: int in count:
			var o: int = i * E_STRIDE
			if entries[o + E_RUST] <= 0.0:
				continue
			var at: Vector2 = Vector2(entries[o + E_X] + size_px * 0.5 + 4.0, entries[o + E_Y] + float(font_px) * 0.35)
			var text: String = str(clampi(int(entries[o + E_STACKS]), 0, 5))
			var alpha: float = entries[o + E_ALPHA]
			if baked:
				DigitAtlas.draw_text(canvas, text, at, font_px, Color(color, alpha))
			elif pass_index == 0:
				canvas.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_px, 5, Color(Palette.INK, alpha))
			else:
				canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_px, Color(color, alpha))


# A seção da configuração (inimigo ou chefe), sem cópia.
static func _section_cfg(section: String) -> Dictionary:
	var block: Variant = cfg().get(section, {})
	return block if block is Dictionary else {}


# Os números da seção em um vetor (lido uma vez): ver _numbers.
static func _nums(section: String) -> PackedFloat32Array:
	if _numbers.has(section):
		return _numbers[section]
	var block: Dictionary = _section_cfg(section)
	var packed: PackedFloat32Array = PackedFloat32Array([
		GameData.num(block, "icone_px", 18.0), GameData.num(block, "espaco_px", 6.0), GameData.num(block, "parada_alfa", 0.6),
		GameData.num(block, "ferrugem_pisca_s", 0.8), GameData.num(block, "pulso_escala", 1.35),
		maxf(GameData.num(block, "pulso_s", 0.14), 0.001), GameData.num(block, "numero_px", 16.0)])
	_numbers[section] = packed
	return packed


## A cor do Lento (assets/data/ui_estados.json, cores.lento).
static func lento_color() -> Color:
	var colors: Variant = cfg().get("cores", {})
	if colors is Dictionary:
		return Color(str((colors as Dictionary).get("lento", "8bebf0")))
	return Color("8bebf0")


func _process(delta: float) -> void:
	_clock += delta
	_pulse_left = maxf(0.0, _pulse_left - delta)
	queue_redraw()


func _draw() -> void:
	if _status == null or _active.is_empty():
		return
	paint(self, entries_for(_status, _origin(), _section, _active, _clock, _pulse_left), _section)


func _on_changed(_kind: StringName, _stacks: int, _seconds_left: float) -> void:
	_refresh()


func _on_pulsed(_stacks: int, _damage: float) -> void:
	_pulse_left = num(_section, "pulso_s", 0.14)


# Descobre quais estados estão ativos e liga o redesenho só enquanto houver algum.
func _refresh() -> void:
	_active = active_of(_status)
	set_process(not _active.is_empty())
	visible = not _active.is_empty()
	queue_redraw()


## Os estados ativos de um status, na ordem da fila.
static func active_of(status: Object) -> Array[StringName]:
	var found: Array[StringName] = []
	if status != null:
		for kind: StringName in ORDER:
			if int(status.stacks(kind)) > 0 or float(status.seconds_left(kind)) > 0.0:
				found.append(kind)
	return found


func _origin() -> Vector2:
	if _section == "chefe" or _enemy == null:
		return Vector2.ZERO
	return enemy_origin(_enemy)
