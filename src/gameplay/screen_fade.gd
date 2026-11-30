class_name ScreenFade
extends CanvasLayer
## Cortina de cor lisa por cima de tudo, HUD inclusive. Esconde o recomeço da
## tentativa: a tela escurece, a sala velha sai e a nova é montada atrás da
## cortina, e a cortina abre (TowerRun; picos de quadro, 30/11/2026).
##
## Cor lisa, sem ler a tela: não conta no "um só passe que lê a tela" do orçamento,
## e com alfa 0 nem entra no desenho.

const LAYER_INDEX: int = 40

var _rect: ColorRect = ColorRect.new()
var _alpha: float = 0.0
var _target: float = 0.0
var _speed: float = 1.0


func _init() -> void:
	layer = LAYER_INDEX
	_rect.color = Palette.NIGHT_DEEP
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.visible = false
	add_child(_rect)


func _process(delta: float) -> void:
	if is_equal_approx(_alpha, _target):
		return
	_alpha = move_toward(_alpha, _target, _speed * delta)
	_apply()


## Vai até a opacidade dada (0 a 1) em "seconds"; 0 s vale já.
func fade_to(target: float, seconds: float) -> void:
	_target = clampf(target, 0.0, 1.0)
	if seconds <= 0.0:
		_alpha = _target
		_apply()
		return
	_speed = absf(_target - _alpha) / seconds


## Opacidade já, sem animar.
func set_alpha(value: float) -> void:
	_alpha = clampf(value, 0.0, 1.0)
	_target = _alpha
	_apply()


## Opacidade de agora, de 0 (aberta) a 1 (tela escura).
func alpha() -> float:
	return _alpha


## Verdadeiro quando chegou onde foi mandada.
func is_settled() -> bool:
	return is_equal_approx(_alpha, _target)


func _apply() -> void:
	_rect.modulate.a = _alpha
	_rect.visible = _alpha > 0.001
