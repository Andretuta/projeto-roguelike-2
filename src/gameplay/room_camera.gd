# O tremor por trauma (add_trauma, _shake_sample, _shake_step) foi adaptado do
# WhumpkitLiteShake2D (addons/whumpkit_lite/whumpkit_shake_2d.gd) do Whumpkit
# Lite, https://github.com/pnscripts/godot-whumpkit-lite, sob esta licença:
#
# MIT License
#
# Copyright (c) 2026 ПН СКРИПТС ЕООД (PN Scripts)
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.
class_name RoomCamera
extends Camera2D
## Câmera da sala: segue o herói. Regra em production/TIME.md, item "Chão, mundo
## e câmera" (ADR-0002). Passos, na ordem em que são aplicados; o último vence:
##   1. alvo = corpo do herói + avanço da mira (suavizado à parte);
##   2. limites no alvo (revistos em 30/11/2026 para a sala fechada):
##      - fundo: o ponto do chão no centro fica a edge_margin_back_u ou mais das
##        bordas gx = 0 e gy = 0;
##      - frente, em px da tela (só com paredes da frente, set_front_wall): na
##        coluna do centro, a borda de baixo da tela fica no máximo front_slack_px
##        abaixo do fim da faixa da parede da frente (tampo + face escura);
##      - lados: a borda da tela não passa das quinas da esquerda e da direita;
##      - sem paredes da frente, vale edge_margin_u nas bordas da frente;
##      - sala menor que a tela num eixo fica centrada nesse eixo;
##   3. suavização exponencial até o alvo (follow_speed por segundo);
##   4. herói primeiro: o corpo do herói nunca fica a mais de hero_box_px do
##      centro. Na direção de um limite da frente ou do lado que segura a câmera,
##      a caixa cresce até hero_box_edge_px (para baixo e para os lados; para cima
##      nunca). Se o herói passa até da caixa grande, ele vence o limite.
## O tremor de impacto é um deslocamento da câmera por cima do centro; o HUD fica
## em CanvasLayer. É por "trauma" (Whumpkit Lite, MIT, aviso no topo): cada
## impacto soma trauma (até 1), o tremor visível é trauma ^ power, então golpe
## fraco treme pouco e forte treme muito, e o trauma cai em linha reta (decay por
## segundo). O deslocamento vem de ruído suave com semente fixa, no relógio da
## simulação: a mesma luta treme igual toda vez. Números no bloco "camera"."shake".
## Soco de zoom e empurrão ([2] Artista Técnico, 02/12/2026, pedido 4c506df4): punch() aproxima a imagem
## um pouco e volta; kick() empurra a câmera na direção do golpe e volta. Quem chama é o ImpactFx
## (src/vfx/impact_fx.gd, bloco "impacto" do vfx_jam.json), que também dá a escala de movimento (opção
## "reduzir tremor") e o teto do empurrão somado ao tremor (set_impact_limits).
##
## Não usa a suavização nem os limites do Camera2D: quem a move é o CombatWorld,
## por follow(), no relógio da simulação. Assim um teste sem janela vê a mesma
## câmera que o jogo. Números no bloco "camera" da sala (combat_rooms.json).

## Centro da câmera sem o tremor, em px do mundo.
var center: Vector2 = Vector2.ZERO
## Falso durante a cena de subida: o herói está no elevador e a sala não vale.
var limits_enabled: bool = true

var _floor_size: Vector2 = Vector2(20.0, 12.0)
var _view_size: Vector2 = Vector2(1920.0, 1080.0)
var _zoom: float = 1.0
var _follow_speed: float = 8.3
var _look_time: float = 0.25
var _edge_margin: float = 7.0
var _hero_box: Vector2 = Vector2(384.0, 216.0)
var _hero_box_edge: Vector2 = Vector2(672.0, 378.0)
var _back_margin: float = 3.0
var _front_slack: float = 20.0
# Fim da faixa da parede da frente, em px abaixo da linha do chão da borda
# (negativo = acima); NAN = sala sem paredes da frente.
var _front_band_end: float = NAN
var _body_height: float = 72.0
var _look: Vector2 = Vector2.ZERO
var _trauma: float = 0.0
var _shake_max: Vector2 = Vector2(20.0, 14.0)
var _shake_power: float = 2.0
var _shake_decay: float = 3.0
var _shake_frequency: float = 22.0
var _shake_gain: float = 2.5
var _shake_time: float = 0.0
var _noise: FastNoiseLite = FastNoiseLite.new()
var _motion_scale: float = 1.0
var _kick_cap: float = 0.0
var _kick: Vector2 = Vector2.ZERO
var _kick_age: float = 0.0
var _kick_time: float = 0.0
var _punch_peak: float = 0.0
var _punch_age: float = 0.0
var _punch_in: float = 0.03
var _punch_out: float = 0.14


## cfg é o bloco "camera" da sala; view_size é o tamanho da tela base em px;
## floor_size é o tamanho do piso em U.
func setup(cfg: Dictionary, view_size: Vector2, floor_size: Vector2) -> void:
	_view_size = view_size
	_floor_size = floor_size
	_zoom = clampf(GameData.num(cfg, "zoom", 1.0), 0.5, 1.0)
	_follow_speed = GameData.num(cfg, "follow_speed", _follow_speed)
	_look_time = GameData.num(cfg, "look_time", _look_time)
	_edge_margin = GameData.num(cfg, "edge_margin_u", _edge_margin)
	_hero_box = GameData.vec2(cfg, "hero_box_px", _hero_box)
	_hero_box_edge = GameData.vec2(cfg, "hero_box_edge_px", _hero_box_edge)
	_back_margin = GameData.num(cfg, "edge_margin_back_u", _back_margin)
	_front_slack = GameData.num(cfg, "front_slack_px", _front_slack)
	_body_height = GameData.num(cfg, "body_height_px", _body_height)
	var shake_cfg: Dictionary = cfg.get("shake", {})
	_shake_max = GameData.vec2(shake_cfg, "max_offset_px", _shake_max)
	_shake_power = clampf(GameData.num(shake_cfg, "power", _shake_power), 1.0, 4.0)
	_shake_decay = maxf(GameData.num(shake_cfg, "decay", _shake_decay), 0.01)
	_shake_frequency = GameData.num(shake_cfg, "frequency", _shake_frequency)
	_shake_gain = GameData.num(shake_cfg, "px_gain", _shake_gain)
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.frequency = 1.0
	_noise.seed = int(GameData.num(shake_cfg, "seed", 1.0))
	zoom = Vector2(_zoom, _zoom)


## Sala fechada: liga o limite da frente. band_end_px é onde acaba a faixa da
## parede da frente (tampo + face escura), em px abaixo da linha do chão da borda.
func set_front_wall(band_end_px: float) -> void:
	_front_band_end = band_end_px


## Leva a câmera direto ao herói, sem suavização (começo da sala). feet é o pivô
## dos pés do herói, em px do mundo.
func snap_to(feet: Vector2) -> void:
	_look = Vector2.ZERO
	var body: Vector2 = _body_of(feet)
	center = _keep_hero(_limit(body), body)
	_apply(Vector2.ZERO)


## Troca de origem (cena de subida): põe a câmera à mesma distância do herói que
## a câmera antiga tinha, com o mesmo avanço de mira, para nada pular na tela.
func adopt(other: RoomCamera, old_feet: Vector2, new_feet: Vector2) -> void:
	center = new_feet + (other.center - old_feet)
	_look = other._look
	_apply(Vector2.ZERO)


## Aproxima a câmera do herói. feet é o pivô dos pés em px do mundo; look é o
## avanço da mira pedido, em px do mundo.
func follow(feet: Vector2, look: Vector2, delta: float) -> void:
	var body: Vector2 = _body_of(feet)
	_look = _look.lerp(look, 1.0 - exp(-delta / maxf(_look_time, 0.001)))
	var target: Vector2 = _limit(body + _look)
	center = center.lerp(target, 1.0 - exp(-_follow_speed * delta))
	center = _keep_hero(center, body)
	_apply(_shake_step(delta), delta)


## Treme a imagem: soma o trauma que, sozinho, daria um tremor de pixels px no
## pico (pixels é o número de hoje nos dados de sensação). Golpes seguidos se
## somam, até trauma 1 (max_offset_px).
# O ruído quase nunca passa de 40% do máximo: "px_gain" leva o pico visível para
# perto dos px pedidos.
func shake(pixels: float) -> void:
	var full: float = maxf(_shake_max.x, 0.001)
	add_trauma(pow(clampf(pixels * _motion_scale * _shake_gain / full, 0.0, 1.0), 1.0 / _shake_power))


## motion_scale (0 a 1) multiplica tremor, soco de zoom e empurrão; cap_px é o teto do tremor somado ao
## empurrão, em px (regra do Diretor de Arte: nunca acima de 8; 0 = sem teto).
func set_impact_limits(motion_scale: float, cap_px: float) -> void:
	_motion_scale = clampf(motion_scale, 0.0, 1.0)
	_kick_cap = maxf(cap_px, 0.0)


## Soco de zoom: aproxima a imagem amount (0,03 = 3%) em in_s e volta em out_s. Vale o mais forte.
func punch(amount: float, in_s: float, out_s: float) -> void:
	var wanted: float = amount * _motion_scale
	if wanted <= 0.0 or wanted < punch_amount():
		return
	_punch_peak = wanted
	_punch_age = 0.0
	_punch_in = maxf(in_s, 0.001)
	_punch_out = maxf(out_s, 0.001)


## Empurrão: desloca a imagem offset_px (px da tela) e volta em seconds. Vale o mais forte.
func kick(offset_px: Vector2, seconds: float) -> void:
	var wanted: Vector2 = offset_px * _motion_scale
	if wanted.length() < 0.01 or wanted.length() < kick_offset().length():
		return
	_kick = wanted
	_kick_age = 0.0
	_kick_time = maxf(seconds, 0.001)


## Aproximação do soco de zoom agora (0 = nenhuma).
func punch_amount() -> float:
	if _punch_peak <= 0.0:
		return 0.0
	if _punch_age < _punch_in:
		return _punch_peak * _punch_age / _punch_in
	return _punch_peak * pow(1.0 - clampf((_punch_age - _punch_in) / _punch_out, 0.0, 1.0), 2.0)


## Deslocamento do empurrão agora, em px: chega em 1/4 do tempo e volta suave.
func kick_offset() -> Vector2:
	if _kick_time <= 0.0:
		return Vector2.ZERO
	var t: float = _kick_age / _kick_time
	if t >= 1.0:
		return Vector2.ZERO
	var k: float = t / 0.25 if t < 0.25 else pow(1.0 - (t - 0.25) / 0.75, 2.0)
	return _kick * k


## Soma trauma (0 a 1).
func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


## Trauma de agora (0 a 1), para os testes.
func trauma() -> float:
	return _trauma


## Deslocamento do tremor agora, em px, sem avançar o relógio.
func shake_offset() -> Vector2:
	return _shake_sample()


## O retângulo do mundo, em px, que a câmera mostra agora (sem o tremor). Já
## conta o zoom. Serve às setas de borda e à regra "inimigo fora da tela não ataca".
func visible_rect() -> Rect2:
	var size: Vector2 = _view_size / _zoom
	return Rect2(center - size * 0.5, size)


## Ponto do mundo (px) para a tela base (px do HUD), sem o tremor.
func to_view(world_point: Vector2) -> Vector2:
	return (world_point - center) * _zoom + _view_size * 0.5


## Zoom da sala (1,0 = sem zoom; menor que 1 mostra mais).
func zoom_level() -> float:
	return _zoom


func _body_of(feet: Vector2) -> Vector2:
	return feet - Vector2(0.0, _body_height)


# Passo 2: limites da sala aplicados ao alvo.
func _limit(target: Vector2) -> Vector2:
	if not limits_enabled:
		return target
	var walled: bool = not is_nan(_front_band_end)
	var ground: Vector2 = Iso.to_ground(target)
	ground.x = _limit_axis(ground.x, _floor_size.x, walled)
	ground.y = _limit_axis(ground.y, _floor_size.y, walled)
	return _screen_limit(Iso.to_screen(ground))


# Frente e lados em px da tela (sala fechada) e a sala menor que a tela.
func _screen_limit(point: Vector2) -> Vector2:
	if not limits_enabled:
		return point
	var result: Vector2 = point
	var left: float = Iso.to_screen(Vector2(0.0, _floor_size.y)).x
	var right: float = Iso.to_screen(Vector2(_floor_size.x, 0.0)).x
	var bottom: float = Iso.to_screen(_floor_size).y
	var view: Vector2 = _view_size / _zoom
	if not is_nan(_front_band_end):
		result.x = clampf(result.x, left + view.x * 0.5, maxf(right - view.x * 0.5, left + view.x * 0.5))
		result.y = minf(result.y, _front_edge_y(result.x) + _front_band_end + _front_slack - view.y * 0.5)
	if right - left <= view.x:
		result.x = (left + right) * 0.5
	if bottom <= view.y:
		result.y = bottom * 0.5
	return result


# Linha do chão da borda da frente (px do mundo) na coluna x da tela: a mais
# alta das duas bordas (gy = fundo e gx = largura).
func _front_edge_y(x: float) -> float:
	var half: float = Iso.AXIS_PX.y / Iso.AXIS_PX.x
	var along_gx: float = x * half + 2.0 * _floor_size.y * Iso.AXIS_PX.y
	var along_gy: float = 2.0 * _floor_size.x * Iso.AXIS_PX.y - x * half
	return minf(along_gx, along_gy)


# Fundo: back_margin. Frente: edge_margin, só sem paredes da frente (com elas
# vale o limite em px da tela).
func _limit_axis(value: float, length: float, walled: bool) -> float:
	var far: float = 0.0 if walled else _edge_margin
	if length <= _back_margin + far:
		return length * 0.5
	return clampf(value, _back_margin, length - far)


# Passo 4: o herói nunca fica a mais de hero_box_px (px da tela) do centro. Na
# direção em que a frente ou um lado segura a câmera, a caixa vai até
# hero_box_edge_px; para cima, nunca.
func _keep_hero(wanted: Vector2, body: Vector2) -> Vector2:
	var box: Vector2 = _hero_box / _zoom
	var held: Vector2 = Vector2(
			clampf(wanted.x, body.x - box.x, body.x + box.x),
			clampf(wanted.y, body.y - box.y, body.y + box.y))
	if is_nan(_front_band_end) or not limits_enabled:
		return held
	var limited: Vector2 = _screen_limit(held)
	var edge: Vector2 = _hero_box_edge / _zoom
	return Vector2(
			clampf(limited.x, body.x - maxf(edge.x, box.x), body.x + maxf(edge.x, box.x)),
			clampf(limited.y, body.y - maxf(edge.y, box.y), body.y + box.y))


# Tremor visível = trauma ^ power, em ruído suave com semente.
func _shake_sample() -> Vector2:
	var strength: float = pow(_trauma, _shake_power)
	var t: float = _shake_time * _shake_frequency
	return Vector2(_shake_max.x * strength * _noise.get_noise_2d(t, 0.0),
			_shake_max.y * strength * _noise.get_noise_2d(t, 1000.0))


# Avança o relógio do tremor, devolve o deslocamento e deixa o trauma cair.
func _shake_step(delta: float) -> Vector2:
	if _trauma <= 0.0:
		return Vector2.ZERO
	_shake_time += delta
	var offset: Vector2 = _shake_sample()
	_trauma = maxf(_trauma - _shake_decay * delta, 0.0)
	return offset


func _apply(offset: Vector2, delta: float = 0.0) -> void:
	if _punch_peak > 0.0:
		_punch_age += delta
		if _punch_age >= _punch_in + _punch_out:
			_punch_peak = 0.0
	if _kick_time > 0.0:
		_kick_age += delta
		if _kick_age >= _kick_time:
			_kick_time = 0.0
	var kicked: Vector2 = offset + kick_offset()
	if _kick_cap > 0.0:
		kicked = kicked.limit_length(_kick_cap)
	position = center + kicked
	var z: float = _zoom * (1.0 + punch_amount())
	zoom = Vector2(z, z)
