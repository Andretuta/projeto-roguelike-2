class_name WallRelief
extends Polygon2D
## Peça de parede com volume: um quadrado no plano da parede desenhado com o
## shader src/shaders/wall_relief.gdshader, que faz a sombra projetada, o eixo,
## as laterais (espessura), a face girando no plano da parede, o chanfro
## iluminado e o cubo, tudo num desenho só.
##
## Fica como filho do nó da parede (Iso.wall_transform): este nó só conhece px da
## parede. Quem cria é o RoomScenery, com as medidas de scenery_kits.json. Serve
## a um enfeite parado feito de arte (setup_art) e à engrenagem gerada em código
## (setup_gear), que prova a técnica enquanto a arte em partes não chega.

const SHADER: Shader = preload("res://src/shaders/wall_relief.gdshader")
## Projeção da normal da parede no plano dela: 1 px de afastamento desloca a
## peça 1 px para trás ao longo da parede e 0,7071 px para baixo. Vale para as
## duas paredes (a da esquerda é espelhada pelo nó pai).
static var out_dir: Vector2 = Iso.wall_out_dir()
## Cópias da silhueta na lateral (4 a 8), de "relief_side_steps" do kit; quem
## monta a sala (RoomScenery) ajusta antes de criar as peças.
static var side_steps: int = 8
## Cor da lateral por material da borda, do bloco "relief_sides" do kit: nome ->
## {"band": Texture2D (faixa do Blender), "color": Color, "back_shade", "light"}.
## Quem monta a sala (RoomScenery) preenche antes de criar as peças; cada peça
## escolhe o seu com set_side.
static var sides: Dictionary = {}
## Os mesmos valores de shadow_reach e shadow_soft do shader, para o tamanho do
## retângulo desenhado.
const SHADOW_REACH: float = 0.9
const SHADOW_SOFT: float = 7.0

## Giro no plano da parede, em radianos.
var angle: float = 0.0
## Velocidade do giro, em radianos por segundo.
var spin_speed: float = 0.0
## Dentes (engrenagem gerada), para engrenar com a vizinha.
var teeth: float = 0.0
## Raio primitivo, em px: onde os dentes de duas engrenagens se encontram.
var pitch_radius: float = 0.0
## Força da luz da lanterna mais próxima, sem a tremulação.
var lamp_base: float = 0.0
## Fase da tremulação, para as peças não piscarem juntas.
var lamp_phase: float = 0.0

var _driver: WallRelief = null
var _ratio: float = 1.0
var _phase: float = 0.0
var _material: ShaderMaterial = null
var _depth: float = 0.0
var _twin: WallRelief = null
var _half: Vector2 = Vector2.ZERO
var _light: Vector2 = Vector2(-0.6, -0.8)
# Até onde a sombra desta peça cai, em px (0 = não desenha sombra).
var _fall: float = 0.0
var _shadow_only: bool = false


## Enfeite de arte, de frente, com o pivô no centro da imagem. depth e thickness
## em px (64 px = 1 U). bright é o brilho da parede (a da esquerda é mais escura).
func setup_art(art: Texture2D, depth: float, thickness: float, bright: float, mirrored: bool) -> void:
	var extent: Vector2 = art.get_size()
	_begin(extent * 0.5, depth, thickness, bright, mirrored)
	_material.set_shader_parameter("mode", 0)
	_material.set_shader_parameter("art", art)
	_material.set_shader_parameter("art_size", extent)
	_material.set_shader_parameter("art_scale", 1.0)


## Parte de um mecanismo (WallMachine): arte de frente que gira em volta do pivô
## (px na imagem), com mapa de normais opcional. Quem move é o mecanismo.
func setup_part(art: Texture2D, normal: Texture2D, pivot: Vector2, depth: float, thickness: float,
		bright: float, mirrored: bool) -> void:
	var extent: Vector2 = art.get_size()
	var reach: float = 0.0
	for corner: Vector2 in [Vector2.ZERO, Vector2(extent.x, 0.0), extent, Vector2(0.0, extent.y)]:
		reach = maxf(reach, (corner - pivot).length())
	_begin(Vector2(reach, reach), depth, thickness, bright, mirrored)
	_material.set_shader_parameter("mode", 0)
	_material.set_shader_parameter("art", art)
	_material.set_shader_parameter("art_size", extent)
	_material.set_shader_parameter("art_scale", 1.0)
	_material.set_shader_parameter("art_offset", pivot - extent * 0.5)
	if normal != null:
		_material.set_shader_parameter("art_normal", normal)
		_material.set_shader_parameter("use_normal", true)
	set_process(false)


## O material desta peça (o SceneryRelief liga nele o relevo de luz da face).
func relief_material() -> ShaderMaterial:
	return _material


## Lateral no material dado (chave de sides): faixa ou cor, mais escura ao fundo
## e com a luz da sala. Sem material conhecido, fica a lateral de sempre.
func set_side(side: String) -> void:
	if not sides.has(side):
		return
	var cfg: Dictionary = sides[side]
	var band: Texture2D = cfg.get("band", null)
	if band != null:
		_material.set_shader_parameter("side_band", band)
		_material.set_shader_parameter("use_band", true)
		# A faixa cabe um número inteiro de vezes na volta da peça (sem emenda).
		var around: float = maxf(_half.x, _half.y) * PI
		_material.set_shader_parameter("band_turns", maxf(1.0, roundf(around / maxf(band.get_width(), 1.0))))
	if cfg.has("color"):
		_material.set_shader_parameter("side_color", cfg["color"])
	_material.set_shader_parameter("side_back_shade", float(cfg.get("back_shade", 1.0)))
	_material.set_shader_parameter("side_light", float(cfg.get("light", 0.0)))


## Gira a peça para o ângulo dado, em radianos (e a sombra dela, se for à parte).
func set_angle(value: float) -> void:
	angle = value
	_material.set_shader_parameter("angle", angle)
	if _twin != null:
		_twin.set_angle(value)


## A peça fica sobre outra: a sombra cai a distance px dela, não na parede.
func set_shadow(distance: float, strength: float) -> void:
	_material.set_shader_parameter("shadow_depth", distance)
	_material.set_shader_parameter("shadow_strength", strength)
	_fall = distance
	_fit()


## Eixo e flange gerados entre a parede e a peça, em px de raio (0 = sem).
func set_axle(radius: float, flange: float) -> void:
	_material.set_shader_parameter("axle_radius", radius)
	_material.set_shader_parameter("flange_radius", flange)


## Tira a sombra desta peça e devolve um nó que só desenha a sombra, para entrar
## antes das outras partes do mecanismo. shadow_art troca a silhueta (do mesmo
## tamanho da arte).
func make_shadow(shadow_art: Texture2D = null) -> WallRelief:
	var twin: WallRelief = WallRelief.new()
	twin.position = position
	twin._depth = _depth
	twin._half = _half
	twin._light = _light
	twin._fall = _fall
	twin._shadow_only = true
	twin._fit()
	twin._material = _material.duplicate()
	twin._material.set_shader_parameter("shadow_only", true)
	if shadow_art != null:
		twin._material.set_shader_parameter("art", shadow_art)
	twin.material = twin._material
	twin.set_process(false)
	_material.set_shader_parameter("shadow_strength", 0.0)
	_fall = 0.0
	_fit()
	_twin = twin
	return twin


## Engrenagem gerada. cfg traz "radius_px" (até a ponta do dente), "teeth",
## "tooth_px", "rim_px", "spokes", "spoke_px", "depth_px", "thickness_px",
## "axle_px", "hub_px" e "flange_px".
func setup_gear(cfg: Dictionary, bright: float, mirrored: bool) -> void:
	var radius: float = GameData.num(cfg, "radius_px", 96.0)
	var tooth: float = GameData.num(cfg, "tooth_px", 13.0)
	teeth = GameData.num(cfg, "teeth", 16.0)
	pitch_radius = radius - tooth * 0.5
	_begin(Vector2(radius, radius), GameData.num(cfg, "depth_px", 34.0),
			GameData.num(cfg, "thickness_px", 14.0), bright, mirrored)
	_material.set_shader_parameter("mode", 1)
	_material.set_shader_parameter("gear_radius", radius)
	_material.set_shader_parameter("gear_teeth", teeth)
	_material.set_shader_parameter("gear_tooth", tooth)
	_material.set_shader_parameter("gear_rim", GameData.num(cfg, "rim_px", 15.0))
	_material.set_shader_parameter("gear_spokes", GameData.num(cfg, "spokes", 6.0))
	_material.set_shader_parameter("gear_spoke_width", GameData.num(cfg, "spoke_px", 6.5))
	_material.set_shader_parameter("axle_radius", GameData.num(cfg, "axle_px", 11.0))
	_material.set_shader_parameter("hub_radius", GameData.num(cfg, "hub_px", 18.0))
	_material.set_shader_parameter("flange_radius", GameData.num(cfg, "flange_px", 30.0))


## Gira sozinha: uma volta a cada seconds (negativo gira ao contrário).
func spin(seconds: float) -> void:
	_driver = null
	spin_speed = TAU / seconds if not is_zero_approx(seconds) else 0.0


## Engrena nesta outra: sentido oposto, velocidade pela razão de dentes e a fase
## em que um dente desta cai no vão da outra. mesh_angle é o ângulo, no plano da
## parede, da linha que vai do centro da outra ao centro desta.
func mesh_with(driver: WallRelief, mesh_angle: float) -> void:
	_driver = driver
	_ratio = driver.teeth / maxf(teeth, 1.0)
	_phase = mesh_angle + PI - PI / maxf(teeth, 1.0)
	_phase += mesh_angle * _ratio
	_follow()


## Onde fica a lanterna mais próxima, em px da parede relativos ao pivô, e a
## força da luz dela nesta peça.
func set_lamp(at: Vector2, power: float, reach: float) -> void:
	lamp_base = power
	_material.set_shader_parameter("lamp_pos", at)
	_material.set_shader_parameter("lamp_radius", reach)
	_material.set_shader_parameter("lamp_power", power)


## Tremulação da lanterna: flicker perto de 1.
func set_flicker(flicker: float) -> void:
	if lamp_base > 0.0:
		_material.set_shader_parameter("lamp_power", lamp_base * flicker)


## Paralaxe leve: desvio somado à direção da normal, em px da parede por px de
## afastamento.
func set_lean(value: Vector2) -> void:
	_material.set_shader_parameter("lean", value)


## Afastamento da face até a parede, em px.
func face_depth() -> float:
	return _depth


func _process(delta: float) -> void:
	if _driver != null:
		_follow()
	elif spin_speed != 0.0:
		set_angle(angle + spin_speed * delta)


func _follow() -> void:
	set_angle(_phase - _driver.angle * _ratio)


# mirrored: parede da esquerda, em que a luz principal vem do outro lado do plano.
func _begin(half: Vector2, depth_px: float, thickness: float, bright: float, mirrored: bool) -> void:
	_depth = depth_px
	_half = half
	_fall = depth_px
	_light = Vector2(0.6 if mirrored else -0.6, -0.8)
	_fit()
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter("depth", depth_px)
	_material.set_shader_parameter("thickness", thickness)
	_material.set_shader_parameter("side_steps", side_steps)
	_material.set_shader_parameter("out_dir", out_dir)
	_material.set_shader_parameter("light_dir", _light)
	_material.set_shader_parameter("brightness", bright)
	material = _material
	set_process(true)


# O retângulo desenhado: só o que a peça ocupa. A peça na parede, a face afastada
# (com folga para a paralaxe) e a sombra, se for desenhada aqui. Cada px a mais
# roda o shader inteiro à toa.
func _fit() -> void:
	var area: Rect2 = Rect2(-_half, _half * 2.0)
	var cover: Rect2 = area
	if not _shadow_only:
		var face: Rect2 = area
		face.position += out_dir * _depth
		cover = cover.merge(face.grow(_depth * 0.45 + 6.0))
	if _fall > 0.0:
		var shade: Rect2 = area
		shade.position += -_light * _fall * SHADOW_REACH
		cover = shade.grow(SHADOW_SOFT + 2.0) if _shadow_only else cover.merge(shade.grow(SHADOW_SOFT + 2.0))
	polygon = PackedVector2Array([
			cover.position, Vector2(cover.end.x, cover.position.y), cover.end,
			Vector2(cover.position.x, cover.end.y)])
