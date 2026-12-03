class_name ActorSprite
extends Sprite2D
## O desenho de um personagem a partir das tiras de animação da direção de arte
## (design/direcao-de-arte.md, seção 3): uma tira horizontal por animação e por
## direção, "char_<arte>_<animação>_<se|ne>_<quadro>.png" em
## assets/art/characters/. Fica como filho do ator, com o pivô nos pés.
##
## Este nó só mostra: quem decide a animação e o instante é o ator (herói ou
## inimigo), com os tempos do design. A animação segue o jogo, nunca o contrário:
## um golpe mostra o quadro "ativo" exatamente enquanto o golpe acerta.
##
## Direções: "se" é a arte de frente. "sw" é a "se" espelhada pela engine e "nw"
## é a "ne" espelhada; não há arquivo para elas. Enquanto a "ne" (de costas) não
## existe, vale a "se". O lado sai de para onde o ator olha.
##
## O que cada personagem tem está em assets/data/actor_sprites.json. Personagem
## sem entrada ou sem a tira "idle" não ganha este nó: o ator continua com o
## placeholder. Trocar o placeholder pela arte é só pôr os arquivos na pasta.

const ART_DIR: String = "res://assets/art/characters/"
const SHADER: Shader = preload("res://src/shaders/actor_sprite.gdshader")
## Olhando quase reto para cima ou para baixo, o lado não troca: evita piscar.
const _SIDE_DEADZONE: float = 0.12

static var _strips: Dictionary = {}

var _cfg: Dictionary = {}
var _animations: Dictionary = {}
var _art: String = ""
var _frame_px: int = 256
var _material: ShaderMaterial = null
var _faces_left: bool = false
# Luz da sala (bloco "lighting" do personagem em actor_sprites.json).
var _lighting: Dictionary = {}
var _lit: bool = false
var _normal_shown: Texture2D = null


## O desenho do personagem com a chave dada em actor_sprites.json, ou null se
## ele ainda não tem arte.
static func make(actor_id: String) -> ActorSprite:
	var cfg: Dictionary = GameData.actor_sprite(actor_id)
	if cfg.is_empty():
		return null
	var art: String = str(cfg.get("art", actor_id))
	var frame_px: int = int(GameData.num(cfg, "frame_px", 256.0))
	if _strip(art, "idle", "se", frame_px) == null:
		return null
	var sprite: ActorSprite = ActorSprite.new()
	sprite._begin(cfg, art, frame_px)
	return sprite


## Verdadeiro se a animação tem tira (a própria ou a de reserva, "fallback").
func has(animation: String) -> bool:
	return _strip(_art, _resolved(animation), "se", _frame_px) != null


## Animação em laço (ou tocada uma vez, sem "loop"): clock em segundos.
func play_clock(animation: String, clock: float, toward: Vector2) -> void:
	var texture_now: Texture2D = _pick(animation, toward)
	if texture_now == null:
		return
	var spec: Dictionary = _animations.get(animation, {})
	var count: int = _count(texture_now)
	var index: int = int(floor(maxf(clock, 0.0) * GameData.num(spec, "fps", 12.0)))
	if bool(spec.get("loop", false)):
		index = index % count
	_show(texture_now, mini(index, count - 1))


## Animação esticada num intervalo: ratio de 0 (primeiro quadro) a 1 (o último,
## que fica parado depois).
func play_span(animation: String, ratio: float, toward: Vector2) -> void:
	var texture_now: Texture2D = _pick(animation, toward)
	if texture_now == null:
		return
	var count: int = _count(texture_now)
	_show(texture_now, clampi(int(floor(clampf(ratio, 0.0, 1.0) * float(count))), 0, count - 1))


## Golpe em três fases (preparo, ativo, recuperação), nos tempos do jogo, em
## segundos. "phases" da animação diz quantos quadros cada fase tem; os quadros
## de cada fase se repartem por igual no tempo dela.
func play_phases(animation: String, windup: float, active: float, recovery: float, time: float,
		toward: Vector2) -> void:
	var texture_now: Texture2D = _pick(animation, toward)
	if texture_now == null:
		return
	var spec: Dictionary = _animations.get(animation, {})
	var count: int = _count(texture_now)
	var phases: Array = spec.get("phases", [1, 1, maxi(count - 2, 1)])
	var spans: Array[float] = [windup, active, recovery]
	var first: int = 0
	var left: float = maxf(time, 0.0)
	var index: int = count - 1
	for phase: int in 3:
		var frames: int = int(phases[phase]) if phase < phases.size() else 0
		var span: float = spans[phase]
		if frames > 0 and (left < span or phase == 2):
			var inside: float = clampf(left / maxf(span, 0.001), 0.0, 0.999)
			index = first + int(floor(inside * float(frames)))
			break
		left = maxf(left - span, 0.0)
		first += frames
	_show(texture_now, clampi(index, 0, count - 1))


## Um número da animação em actor_sprites.json ("seconds", "tail"...).
func spec_num(animation: String, key: String, fallback: float) -> float:
	return GameData.num(_animations.get(animation, {}), key, fallback)


## Piscar branco do dano.
func set_flash(on: bool) -> void:
	_material.set_shader_parameter("flash", 1.0 if on else 0.0)


## Brilho de cor por cima da arte: amount de 0 (nada) a 1 (só a cor).
func set_glow(color: Color, amount: float) -> void:
	_material.set_shader_parameter("glow", Color(color.r, color.g, color.b, clampf(amount, 0.0, 1.0)))


## Opacidade do personagem inteiro, com a luz de borda junto.
func set_opacity(value: float) -> void:
	_material.set_shader_parameter("opacity", clampf(value, 0.0, 1.0))


## Verdadeiro se o personagem recebe a luz da sala (bloco "lighting" ligado).
func is_lit() -> bool:
	return _lit


## Luz da sala no personagem (actor_sprite.gdshader). sources vem de
## RoomScenery.light_sources(): {"at" (chão, U), "height_px", "radius_u",
## "power", "color"}. ground é o pé do personagem (U). Entram as 4 mais fortes.
func set_lights(sources: Array[Dictionary], ground: Vector2) -> void:
	if not _lit:
		return
	var reach_scale: float = GameData.num(_lighting, "reach_scale", 1.8)
	var picked: Array[Dictionary] = []
	for source: Dictionary in sources:
		var at: Vector2 = source["at"]
		var reach: float = float(source["radius_u"]) * reach_scale
		var distance: float = at.distance_to(ground)
		if distance >= reach:
			continue
		var fade: float = 1.0 - distance / reach
		picked.append({"source": source, "strength": float(source["power"]) * pow(fade, 1.5)})
	picked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["strength"]) > float(b["strength"]))
	var positions: PackedVector4Array = PackedVector4Array()
	var colors: PackedVector4Array = PackedVector4Array()
	positions.resize(4)
	colors.resize(4)
	var count: int = mini(picked.size(), int(GameData.num(_lighting, "max_lights", 4.0)))
	var key: Vector2 = Vector2.ZERO
	var key_sum: Vector3 = Vector3.ZERO
	var key_weight: float = 0.0
	var feet: Vector2 = Iso.to_screen(ground)
	var body_px: float = GameData.num(_lighting, "body_center_px", 96.0)
	for i: int in mini(count, 4):
		var source: Dictionary = picked[i]["source"]
		var strength: float = picked[i]["strength"]
		var delta: Vector2 = Iso.to_screen(source["at"]) - feet
		var height: float = float(source["height_px"])
		positions[i] = Vector4(delta.x, height, delta.y * 2.0, 0.0)
		var color: Color = source["color"]
		colors[i] = Vector4(color.r, color.g, color.b, strength)
		# Luz principal para a borda de fora: direção na tela, do corpo para a luz.
		var toward: Vector2 = Vector2(delta.x, -(height - body_px) + delta.y)
		key += toward.normalized() * strength
		key_sum += Vector3(color.r, color.g, color.b) * strength
		key_weight += strength
	var key_rgb: Vector3 = key_sum / maxf(key_weight, 0.001)
	var key_color: Color = Color(key_rgb.x, key_rgb.y, key_rgb.z)
	_material.set_shader_parameter("light_count", mini(count, 4))
	_material.set_shader_parameter("light_pos", positions)
	_material.set_shader_parameter("light_col", colors)
	var key_strength: float = clampf(key.length(), 0.0, 1.0)
	_material.set_shader_parameter("key_dir", key.normalized() if key.length() > 0.001 else Vector2(0.0, -1.0))
	_material.set_shader_parameter("key_col", Color(key_color.r, key_color.g, key_color.b,
			key_strength * GameData.num(_lighting, "key_rim", 1.0)))


func _begin(cfg: Dictionary, art: String, frame_px: int) -> void:
	_cfg = cfg
	_art = art
	_frame_px = frame_px
	_animations = cfg.get("animations", {})
	centered = false
	offset = -GameData.vec2(cfg, "pivot_px", Vector2(float(frame_px) * 0.5, float(frame_px) * 0.875))
	region_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	var rim: Dictionary = cfg.get("rim", {})
	var rim_color: Color = Color(str(rim.get("color", "6fa8ff")))
	rim_color.a = GameData.num(rim, "alpha", 0.5)
	_material.set_shader_parameter("rim_color", rim_color)
	_material.set_shader_parameter("rim_px", GameData.num(rim, "width_px", 2.0))
	_lighting = cfg.get("lighting", {})
	_lit = bool(_lighting.get("enabled", false))
	if _lit:
		var ambient: Color = Color(str(_lighting.get("ambient", "9eaad8")))
		ambient.a = GameData.num(_lighting, "ambient_mix", 0.5)
		var ink: Color = Color(str(_lighting.get("ink", "0b0c16")))
		ink.a = GameData.num(_lighting, "ink_mix", 0.6)
		_material.set_shader_parameter("lighting", GameData.num(_lighting, "amount", 1.0))
		_material.set_shader_parameter("ambient", ambient)
		_material.set_shader_parameter("ink", ink)
		_material.set_shader_parameter("light_gain", GameData.num(_lighting, "light_gain", 0.9))
		_material.set_shader_parameter("rim_gain", GameData.num(_lighting, "rim_gain", 0.7))
		_material.set_shader_parameter("rim_dark", GameData.num(_lighting, "rim_dark", 0.5))
		_material.set_shader_parameter("shade_contrast", GameData.num(_lighting, "shade_contrast", 1.0))
		_material.set_shader_parameter("shade_desat", GameData.num(_lighting, "shade_desat", 0.0))
		_material.set_shader_parameter("light_band", GameData.vec2(_lighting, "light_band", Vector2(0.0, 1.0)))
		_material.set_shader_parameter("light_cap", GameData.num(_lighting, "light_cap", 1.08))
		_material.set_shader_parameter("head_px", GameData.vec2(_lighting, "head_px", Vector2(98.0, 110.0)))
		_material.set_shader_parameter("head_shade", GameData.num(_lighting, "head_shade", 1.0))
		_material.set_shader_parameter("shade_gain", GameData.num(_lighting, "shade_gain", 1.0))
		_material.set_shader_parameter("signature", GameData.num(_lighting, "signature", 0.0))
	material = _material
	_show(_strip(art, "idle", "se", frame_px), 0)


# A tira da animação para o lado em que o ator olha, e o espelho.
func _pick(animation: String, toward: Vector2) -> Texture2D:
	var look: Vector2 = Iso.ground_dir_to_screen(toward)
	if absf(look.x) > _SIDE_DEADZONE:
		_faces_left = look.x < 0.0
	flip_h = _faces_left
	var real: String = _resolved(animation)
	var strip: Texture2D = null
	if look.y < -_SIDE_DEADZONE:
		strip = _strip(_art, real, "ne", _frame_px)
	if strip == null:
		strip = _strip(_art, real, "se", _frame_px)
	return strip


# A animação pedida ou, se ela ainda não tem tira, a de reserva dos dados.
func _resolved(animation: String) -> String:
	if _strip(_art, animation, "se", _frame_px) != null:
		return animation
	var spec: Dictionary = _animations.get(animation, {})
	return str(spec.get("fallback", animation))


func _count(strip: Texture2D) -> int:
	return maxi(1, strip.get_width() / _frame_px)


func _show(strip: Texture2D, index: int) -> void:
	if strip == null:
		return
	texture = strip
	if _lit:
		_material.set_shader_parameter("normal_flip", -1.0 if flip_h else 1.0)
		var normal: Texture2D = _normal_for(strip)
		if normal != _normal_shown:
			_normal_shown = normal
			_material.set_shader_parameter("normal_tex", normal)
			_material.set_shader_parameter("use_normals", 1.0 if normal != null else 0.0)
	var area: Rect2 = Rect2(float(index * _frame_px), 0.0, float(_frame_px), float(_frame_px))
	if region_rect == area:
		return
	region_rect = area
	var size: Vector2 = strip.get_size()
	_material.set_shader_parameter("frame_uv", Vector4(area.position.x / size.x, 0.0,
			area.end.x / size.x, area.size.y / size.y))


# O mapa de normais da tira ("..._<px>.png" -> "..._n_<px>.png"), ou null.
func _normal_for(strip: Texture2D) -> Texture2D:
	var path: String = strip.resource_path
	var cut: int = path.rfind("_")
	if cut < 0:
		return null
	var normal_path: String = path.substr(0, cut) + "_n" + path.substr(cut)
	if _strips.has(normal_path):
		var known: Texture2D = _strips[normal_path]
		return known
	var found: Texture2D = null
	if ResourceLoader.exists(normal_path):
		found = load(normal_path) as Texture2D
	_strips[normal_path] = found
	return found


# A tira de uma animação e direção; null se o arquivo não existe. Guardada
# depois da primeira procura.
static func _strip(art: String, animation: String, direction: String, frame_px: int) -> Texture2D:
	var path: String = "%schar_%s_%s_%s_%d.png" % [ART_DIR, art, animation, direction, frame_px]
	if _strips.has(path):
		var known: Texture2D = _strips[path]
		return known
	var found: Texture2D = null
	if ResourceLoader.exists(path):
		found = load(path) as Texture2D
	_strips[path] = found
	return found
