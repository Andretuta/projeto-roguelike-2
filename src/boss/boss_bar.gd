class_name BossBar
extends CanvasLayer
## A barra de vida do chefe e o letreiro dele ("O Vigia da Quarta Hora"), numa CanvasLayer própria,
## embaixo da tela: não anda, não treme e não sofre o zoom da câmera. Só mostra: lê o Vigia, nunca
## muda o jogo. Aparece quando o Vigia acorda (a "wake_delay" de 2,0 s acabou) e some quando ele
## cai. Uma marca na metade da barra mostra onde a virada de fase acontece.
## O texto vem de locales/narrativa.csv, chave "letreiro.vigia" ([2] Diretor de Narrativa).

const LAYER_INDEX: int = 19
const BAR: Rect2 = Rect2(460.0, 1000.0, 1000.0, 22.0)
const LABEL_AT: Vector2 = Vector2(460.0, 950.0)
const FONT_SIZE: int = 30
const OUTLINE: int = 5
const TITLE_KEY: String = "letreiro.vigia"
## Velocidade do rastro marfim do dano recém-sofrido, em fração da vida por segundo.
const TRAIL_SPEED: float = 0.35

var _boss: Enemy = null
var _root: Control = null
var _canvas: Control = null
var _label: Label = null
var _shown: float = 1.0
var _status_icons: EnemyStatusIcons = null


func _init() -> void:
	layer = LAYER_INDEX


## Liga a barra ao chefe.
func bind(boss: Enemy) -> void:
	_boss = boss
	_shown = 1.0
	_build()
	_apply_visibility()


## Verdadeiro se a barra está na tela agora.
func is_shown() -> bool:
	_apply_visibility()
	return _root != null and _root.visible


func _process(delta: float) -> void:
	if _boss == null:
		return
	_apply_visibility()
	if not _root.visible:
		return
	var ratio: float = _ratio()
	_shown = maxf(ratio, _shown - TRAIL_SPEED * delta)
	_label.text = tr(TITLE_KEY)
	_canvas.queue_redraw()


func _ratio() -> float:
	return clampf(_boss.health / maxf(_boss.max_health, 1.0), 0.0, 1.0)


func _apply_visibility() -> void:
	if _root == null:
		return
	var alive: bool = is_instance_valid(_boss) and _boss.is_alive()
	_root.visible = alive and _boss.state != Enemy.State.SPAWNING


func _build() -> void:
	if _root != null:
		return
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_canvas = Control.new()
	_canvas.name = "Bar"
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_bar)
	_root.add_child(_canvas)
	_label = Label.new()
	_label.name = "Title"
	_label.position = LABEL_AT
	_label.size = Vector2(BAR.size.x, 44.0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_override(&"font", UiFonts.title())
	_label.add_theme_font_size_override(&"font_size", FONT_SIZE)
	_label.add_theme_color_override(&"font_color", Palette.IVORY)
	_label.add_theme_color_override(&"font_outline_color", Palette.INK)
	_label.add_theme_constant_override(&"outline_size", OUTLINE)
	_root.add_child(_label)
	# Ícones de estado do Vigia (Parado, Lento, Ferrugem), à direita da barra: trecho do Programador de UI e HUD.
	var status: Variant = _boss.get(&"status") if _boss != null else null
	if status != null and status is Object:
		_status_icons = EnemyStatusIcons.new()
		_status_icons.name = "StatusIcons"
		_status_icons.position = Vector2(BAR.end.x + 28.0, BAR.position.y + BAR.size.y * 0.5)
		_root.add_child(_status_icons)
		_status_icons.bind(status, "chefe")


func _draw_bar() -> void:
	if _boss == null:
		return
	_canvas.draw_rect(BAR.grow(4.0), Palette.BRASS)
	_canvas.draw_rect(BAR, Palette.NIGHT_DEEP)
	if _shown > _ratio():
		_canvas.draw_rect(Rect2(BAR.position, Vector2(BAR.size.x * _shown, BAR.size.y)), Palette.IVORY)
	_canvas.draw_rect(Rect2(BAR.position, Vector2(BAR.size.x * _ratio(), BAR.size.y)), Palette.DANGER)
	# A marca da virada de fase, no meio.
	var middle: float = BAR.position.x + BAR.size.x * 0.5
	_canvas.draw_line(Vector2(middle, BAR.position.y - 4.0), Vector2(middle, BAR.end.y + 4.0), Palette.BRASS_DARK, 3.0)
