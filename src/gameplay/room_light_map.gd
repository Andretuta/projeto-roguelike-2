class_name RoomLightMap
extends RefCounted
## Mapa de luz da sala fechada (TIME.md, "Sala fechada", "Luz feita pelo
## código"; ADR-0002 revisão 1): uma imagem pequena, "px_per_u" px por U,
## calculada em GDScript ao montar a sala. O piso a lê no shader floor_lit
## (multiplica a cor do piso) e o mundo a lê na CPU no pé de cada personagem
## (cor do corpo e força da sombra).
##
## O que entra, tudo em U do chão:
## - luz ambiente da sala;
## - poças quentes das lanternas, braseiros e lustres (somam; tremem no shader);
## - fachos frios das janelas, inclinados;
## - sombra de contato no pé das quatro paredes, mais forte nos cantos;
## - sombra das vigas do teto, em faixas inclinadas;
## - sombra de contato sob pilares e objetos em pé.
## Números no bloco "interior"."light_map" do kit.
##
## O cálculo anda "rows_per_frame" linhas por chamada de step(): a sala que
## chega na cena de subida não estoura o tempo de montar. Até terminar, o mapa
## vale só a luz ambiente.

var texture: ImageTexture = null
var size_u: Vector2 = Vector2.ZERO

var _cfg: Dictionary = {}
var _px: int = 4
var _w: int = 0
var _h: int = 0
var _row: int = 0
var _rows_per_step: int = 16
var _bytes: PackedByteArray = PackedByteArray()
# Luz final (multiplicador, de 0 a 2) por pixel, para a leitura na CPU.
var _values: PackedColorArray = PackedColorArray()
var _ambient: Color = Color(0.8, 0.8, 0.8)
var _warm: Color = Color("ffcf87")
var _cold: Color = Color("8fb8ff")
# Fontes: {"at", "radius", "power", "warm"}.
var _lights: Array[Dictionary] = []
# Fachos de janela: {"at", "inward", "side", "half", "reach", "slant", "power"}.
var _shafts: Array[Dictionary] = []
# Sombras de objetos: (x, y, raio) em U.
var _solids: Array[Vector3] = []
var _col_ao: PackedFloat32Array = PackedFloat32Array()
var _row_ao: PackedFloat32Array = PackedFloat32Array()


## Prepara o mapa (só a luz ambiente). As fontes entram com add_light,
## add_window e add_solid antes do primeiro step().
func setup(cfg: Dictionary, room_size: Vector2) -> void:
	_cfg = cfg
	size_u = room_size
	_px = clampi(int(GameData.num(cfg, "px_per_u", 4.0)), 1, 8)
	_rows_per_step = maxi(1, int(GameData.num(cfg, "rows_per_frame", 16.0)))
	_w = maxi(1, int(ceil(room_size.x * float(_px))))
	_h = maxi(1, int(ceil(room_size.y * float(_px))))
	var amount: float = GameData.num(cfg, "ambient", 0.8)
	var tone: Color = Color(str(cfg.get("ambient_color", "ffffff")))
	_ambient = Color(tone.r * amount, tone.g * amount, tone.b * amount)
	_warm = Color(str(cfg.get("warm_color", "ffcf87")))
	_cold = Color(str(cfg.get("cold_color", "8fb8ff")))
	_bytes.resize(_w * _h * 4)
	_values.resize(_w * _h)
	var r: int = _to_byte(_ambient.r * 0.5)
	var g: int = _to_byte(_ambient.g * 0.5)
	var b: int = _to_byte(_ambient.b * 0.5)
	for i: int in _w * _h:
		_bytes[i * 4] = r
		_bytes[i * 4 + 1] = g
		_bytes[i * 4 + 2] = b
		_bytes[i * 4 + 3] = 0
		_values[i] = _ambient
	texture = ImageTexture.create_from_image(Image.create_from_data(_w, _h, false, Image.FORMAT_RGBA8, _bytes))
	_row = 0


## Poça de luz no chão (U). warm: chama (quente e treme); senão luz fria.
func add_light(at: Vector2, radius: float, power: float, warm: bool = true) -> void:
	if radius > 0.0 and power > 0.0:
		_lights.append({"at": at, "radius": radius, "power": power, "warm": warm})


## Facho de uma janela: entra pelo pé da parede em "at", para dentro ("inward"),
## com meia largura half, comprimento reach e o desvio lateral slant (U) no fim.
func add_window(at: Vector2, inward: Vector2, half: float, reach: float, slant: float) -> void:
	_shafts.append({"at": at, "inward": inward, "side": Vector2(inward.y, inward.x), "half": half,
			"reach": maxf(reach, 0.1), "slant": slant, "power": GameData.num(_cfg, "window_power", 0.35)})


## Sombra de contato sob algo em pé no ponto dado (U), de raio radius (U).
func add_solid(at: Vector2, radius: float) -> void:
	_solids.append(Vector3(at.x, at.y, radius))


## Verdadeiro quando o mapa todo já foi calculado.
func is_done() -> bool:
	return _row >= _h


## Calcula as próximas linhas. Devolve verdadeiro se acabou agora.
func step() -> bool:
	if is_done():
		return false
	if _row == 0:
		_prepare_ao()
	var last: int = mini(_h, _row + _rows_per_step)
	for y: int in range(_row, last):
		_fill_row(y)
	_row = last
	if is_done():
		# Textura nova (e não update): quem usa o mapa troca o uniform ao ver true.
		texture = ImageTexture.create_from_image(Image.create_from_data(_w, _h, false, Image.FORMAT_RGBA8, _bytes))
		return true
	return false


## Calcula tudo de uma vez (testes e salas fora da subida).
func finish() -> void:
	while not is_done():
		step()


## Luz no ponto do chão (U), como multiplicador de cor (1 = sem mudança).
func light_at(ground: Vector2) -> Color:
	var x: int = clampi(int(ground.x * float(_px)), 0, _w - 1)
	var y: int = clampi(int(ground.y * float(_px)), 0, _h - 1)
	return _values[y * _w + x]


# Sombras de contato das paredes, separáveis: uma conta por coluna (paredes ao
# longo de gy) e uma por linha (paredes ao longo de gx).
func _prepare_ao() -> void:
	var wall: float = GameData.num(_cfg, "wall_ao", 0.42)
	var wall_u: float = GameData.num(_cfg, "wall_ao_u", 1.6)
	var front: float = GameData.num(_cfg, "front_ao", 0.3)
	var front_u: float = GameData.num(_cfg, "front_ao_u", 1.2)
	_col_ao.resize(_w)
	for x: int in _w:
		var gx: float = (float(x) + 0.5) / float(_px)
		_col_ao[x] = (1.0 - wall * (1.0 - smoothstep(0.0, wall_u, gx))) \
				* (1.0 - front * (1.0 - smoothstep(0.0, front_u, size_u.x - gx)))
	_row_ao.resize(_h)
	for y: int in _h:
		var gy: float = (float(y) + 0.5) / float(_px)
		_row_ao[y] = (1.0 - wall * (1.0 - smoothstep(0.0, wall_u, gy))) \
				* (1.0 - front * (1.0 - smoothstep(0.0, front_u, size_u.y - gy)))


func _fill_row(y: int) -> void:
	var px: float = float(_px)
	var gy: float = (float(y) + 0.5) / px
	# Luz somada na linha: rgb e quanto dela é chama.
	var add_r: PackedFloat32Array = PackedFloat32Array()
	var add_g: PackedFloat32Array = PackedFloat32Array()
	var add_b: PackedFloat32Array = PackedFloat32Array()
	var flame: PackedFloat32Array = PackedFloat32Array()
	add_r.resize(_w)
	add_g.resize(_w)
	add_b.resize(_w)
	flame.resize(_w)
	for light: Dictionary in _lights:
		var at: Vector2 = light["at"]
		var radius: float = light["radius"]
		var dy: float = gy - at.y
		if absf(dy) >= radius:
			continue
		var power: float = light["power"]
		var warm: bool = light["warm"]
		var tone: Color = _warm if warm else _cold
		var x0: int = maxi(0, int((at.x - radius) * px))
		var x1: int = mini(_w - 1, int((at.x + radius) * px))
		for x: int in range(x0, x1 + 1):
			var dx: float = (float(x) + 0.5) / px - at.x
			var t: float = 1.0 - sqrt(dx * dx + dy * dy) / radius
			if t <= 0.0:
				continue
			var amount: float = power * t * t
			add_r[x] += tone.r * amount
			add_g[x] += tone.g * amount
			add_b[x] += tone.b * amount
			if warm:
				flame[x] += amount
	for shaft: Dictionary in _shafts:
		_add_shaft(shaft, gy, add_r, add_g, add_b)
	# Sombras: cantos, vigas do teto e objetos em pé.
	var corner: float = GameData.num(_cfg, "corner_ao", 0.25)
	var corner_u: float = GameData.num(_cfg, "corner_ao_u", 4.0)
	var every: float = GameData.num(_cfg, "beam_every_u", 8.0)
	var beam_w: float = GameData.num(_cfg, "beam_width_u", 1.8)
	var beam_a: float = GameData.num(_cfg, "beam_alpha", 0.13)
	var slant: float = GameData.num(_cfg, "beam_slant", 0.35)
	var solid_ao: float = GameData.num(_cfg, "solid_ao", 0.4)
	var near_y: float = minf(gy, size_u.y - gy)
	var row_solids: Array[Vector3] = []
	for solid: Vector3 in _solids:
		if absf(gy - solid.y) < solid.z * 2.2:
			row_solids.append(solid)
	for x: int in _w:
		var gx: float = (float(x) + 0.5) / px
		var shade: float = _col_ao[x] * _row_ao[y]
		var near_x: float = minf(gx, size_u.x - gx)
		if near_x < corner_u and near_y < corner_u:
			var reach: float = sqrt(near_x * near_x + near_y * near_y)
			shade *= 1.0 - corner * (1.0 - smoothstep(0.0, corner_u, reach))
		if every > 0.0:
			var along: float = fposmod(gx + gy * slant, every)
			var gap: float = minf(along, every - along)
			shade *= 1.0 - beam_a * (1.0 - smoothstep(beam_w * 0.3, beam_w * 0.5, gap))
		for solid: Vector3 in row_solids:
			var dx: float = gx - solid.x
			var dy: float = gy - solid.y
			var reach_s: float = sqrt(dx * dx + dy * dy)
			shade *= 1.0 - solid_ao * (1.0 - smoothstep(solid.z * 0.8, solid.z * 2.2, reach_s))
		var lit: Color = Color((_ambient.r + add_r[x]) * shade, (_ambient.g + add_g[x]) * shade,
				(_ambient.b + add_b[x]) * shade)
		var index: int = y * _w + x
		_values[index] = lit
		_bytes[index * 4] = _to_byte(lit.r * 0.5)
		_bytes[index * 4 + 1] = _to_byte(lit.g * 0.5)
		_bytes[index * 4 + 2] = _to_byte(lit.b * 0.5)
		var total: float = _ambient.r + add_r[x] + 0.001
		_bytes[index * 4 + 3] = _to_byte(flame[x] / total)


# Facho de janela na linha gy: um losango inclinado que enfraquece para dentro.
func _add_shaft(shaft: Dictionary, gy: float, add_r: PackedFloat32Array, add_g: PackedFloat32Array,
		add_b: PackedFloat32Array) -> void:
	var at: Vector2 = shaft["at"]
	var inward: Vector2 = shaft["inward"]
	var side: Vector2 = shaft["side"]
	var half: float = shaft["half"]
	var reach: float = shaft["reach"]
	var slant: float = shaft["slant"]
	var power: float = shaft["power"]
	var px: float = float(_px)
	# Caixa do facho no chão, para não visitar a linha inteira.
	var corners: Array[Vector2] = [at - side * half, at + side * half,
			at + inward * reach + side * (slant - half), at + inward * reach + side * (slant + half)]
	var low: Vector2 = corners[0]
	var high: Vector2 = corners[0]
	for corner: Vector2 in corners:
		low = low.min(corner)
		high = high.max(corner)
	if gy < low.y or gy > high.y:
		return
	var x0: int = maxi(0, int(low.x * px))
	var x1: int = mini(_w - 1, int(high.x * px))
	for x: int in range(x0, x1 + 1):
		var point: Vector2 = Vector2((float(x) + 0.5) / px, gy) - at
		var depth: float = point.dot(inward)
		if depth < 0.0 or depth > reach:
			continue
		var across: float = absf(point.dot(side) - slant * depth / reach)
		if across > half:
			continue
		var amount: float = power * (1.0 - depth / reach) * (1.0 - smoothstep(half * 0.6, half, across))
		add_r[x] += _cold.r * amount
		add_g[x] += _cold.g * amount
		add_b[x] += _cold.b * amount


static func _to_byte(value: float) -> int:
	return clampi(int(value * 255.0 + 0.5), 0, 255)
