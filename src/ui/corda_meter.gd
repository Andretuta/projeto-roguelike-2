class_name CordaMeter
extends Control
## A barra da Corda da Hora Parada, debaixo da barra da Badalada (production/hora-parada-e-vigia-espec.md,
## seção 1). Só mostra: lê o HoraParada da sala, nunca muda o jogo. Sem texto (as letras do HUD
## vêm de locales/ui.csv, do [2] Líder de Localização; uma palavra "CORDA" entra quando a chave existir).
##   enchendo: latão; cheia: ciano, com um clarão curto ao completar (o "pronta" da Badalada);
##   parado: a barra mostra os segundos que faltam para o tempo voltar, em ciano claro.
## O HUD cria com CordaMeter.create(root) e liga a cada sala com bind(room.world.time_stop).

## Onde a barra fica, em px da tela de 1920 x 1080 (a de baixo da Badalada, que está em y 146).
const BAR: Rect2 = Rect2(40.0, 184.0, 300.0, 12.0)
const FLASH_SECONDS: float = 0.4

var _stop: HoraParada = null
var _flash_left: float = 0.0


## Cria a barra como filha de parent.
static func create(parent: Control) -> CordaMeter:
	var meter: CordaMeter = CordaMeter.new()
	meter.name = "CordaMeter"
	meter.set_anchors_preset(Control.PRESET_FULL_RECT)
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(meter)
	return meter


## Liga à Hora Parada de uma sala (a anterior é solta).
func bind(stop: HoraParada) -> void:
	if _stop != null and is_instance_valid(_stop) and _stop.corda_full.is_connected(_on_full):
		_stop.corda_full.disconnect(_on_full)
	_stop = stop
	_flash_left = 0.0
	if _stop != null:
		_stop.corda_full.connect(_on_full)
	queue_redraw()


func _on_full() -> void:
	_flash_left = FLASH_SECONDS


func _process(delta: float) -> void:
	_flash_left = maxf(0.0, _flash_left - delta)
	queue_redraw()


func _draw() -> void:
	if _stop == null or not is_instance_valid(_stop):
		return
	var ratio: float = _stop.corda / maxf(_stop.corda_max(), 0.001)
	var color: Color = Palette.BRASS
	if _stop.is_stopped():
		ratio = _stop.time_left() / maxf(_stop.duration(), 0.001)
		color = Palette.TIME_GLOW
	elif ratio >= 1.0:
		color = Palette.TIME_GLOW if _flash_left > 0.0 else Palette.TIME_CYAN
	draw_rect(BAR.grow(4.0), Palette.BRASS)
	draw_rect(BAR, Palette.NIGHT_DEEP)
	draw_rect(Rect2(BAR.position, Vector2(BAR.size.x * clampf(ratio, 0.0, 1.0), BAR.size.y)), color)
