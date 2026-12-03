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
## Dois formatos de arte (o mesmo código de animação para os dois):
##   - tiras: uma tira horizontal por animação e direção (o dos inimigos);
##   - atlas recortado ("trimmed_atlas_v1", o do herói 3D, rodada 5 de 01/12/2026): UMA imagem
##     com todos os quadros recortados, "char_<arte>_atlas_unico.png" (cor), "..._unico_n.png" (relevo
##     em METADE da resolução) e "..._unico.json" (o retângulo de cada quadro na imagem e onde ele
##     fica dentro do quadro de 256 px: x, y, w, h, ox, oy). Se o .json existe, ele manda; sem ele
##     vale a tira. O shader é o mesmo: o relevo lê a mesma UV normalizada, em qualquer resolução.
##
## O que cada personagem tem está em assets/data/actor_sprites.json. Personagem
## sem entrada ou sem a tira "idle" (ou sem o quadro "idle" do atlas) não ganha este nó: o ator
## continua com o placeholder. Trocar o placeholder pela arte é só pôr os arquivos na pasta.

const ART_DIR: String = "res://assets/art/characters/"
const SHADER: Shader = preload("res://src/shaders/actor_sprite.gdshader")
const ATLAS_SCHEMA: String = "trimmed_atlas_v1"
## Olhando quase reto para cima ou para baixo, o lado não troca: evita piscar.
const _SIDE_DEADZONE: float = 0.12
## O herói não passa pela conferência do atlas de inimigo (EnemyAtlas): ele não tem tiras de reserva, e atlas recusado o deixaria sem desenho.
const HERO_ID: String = "heroi"
## Sufixo do atlas opcional do golpe em 8 direções (char_<art>preparo_atlas_unico.*). Começou só com o
## preparo (G5); agora pode ter o golpe inteiro (preparo + ativo + recuperação). O nome ficou o mesmo.
const PREP_SUFFIX: String = "preparo"
## Setores de 45° na tela (a = round(atan2(look.y, look.x) / 45°) mod 8): 5 vistas + 3 espelhos.
const _PREP_SECTORS: Array[Dictionary] = [
	{"side": "e", "flip": false},
	{"side": "se", "flip": false},
	{"side": "s", "flip": false},
	{"side": "se", "flip": true},
	{"side": "e", "flip": true},
	{"side": "ne", "flip": true},
	{"side": "norte", "flip": false},
	{"side": "ne", "flip": false},
]

static var _strips: Dictionary = {}
# Atlas já procurados, por arte: o dicionário do atlas ou {} se a arte não tem atlas.
static var _atlases: Dictionary = {}

var _cfg: Dictionary = {}
var _animations: Dictionary = {}
var _art: String = ""
var _frame_px: int = 256
var _pivot: Vector2 = Vector2(128.0, 224.0)
var _material: ShaderMaterial = null
var _faces_left: bool = false
# Luz da sala (bloco "lighting" do personagem em actor_sprites.json).
var _lighting: Dictionary = {}
var _lit: bool = false
var _normal_shown: Texture2D = null
# O atlas desta arte ({} = a arte é em tiras), o atlas opcional de preparo em 8 direções (G5),
# o atlas usado no quadro atual e a tira ou lista de quadros apontada pela última escolha.
var _atlas: Dictionary = {}
var _prep_atlas: Dictionary = {}
var _atlas_now: Dictionary = {}
var _strip_now: Texture2D = null
var _frames_now: Array = []
var _shown_index: int = 0
# O nome da animação pedido no último play_* (o dos dados, mesmo quando a arte é a de reserva).
var _asked: String = ""
# O que o último _select mostra de fato: o nome da animação com arte (a de reserva, se for o caso) e a
# vista ("se", "ne" ou, no atlas de 8 direções, "s", "e", "norte"). Serve às camadas (follow).
var _real_now: String = "idle"
var _side_now: String = "se"
# [Chefe 02/12] Roda de vistas (bloco "roda" do personagem em actor_sprites.json): para as animações
# listadas, a vista sai do setor de 45° para onde o ator anda, como o jogador vê (teclado: 8 setores
# exatos), e não só de se/ne + espelho. _wheel_sector guarda o setor atual (-1 = nenhum ainda), para a
# troca ter margem e não piscar. _nudge é o ajuste fino do desenho (px) que prende o pé de apoio.
var _wheel: Dictionary = {}
var _wheel_sector: int = -1
var _nudge: Vector2 = Vector2.ZERO


## O desenho do personagem com a chave dada em actor_sprites.json, ou null se
## ele ainda não tem arte.
static func make(actor_id: String) -> ActorSprite:
	if not art_available(actor_id):
		return null
	var cfg: Dictionary = GameData.actor_sprite(actor_id)
	var art: String = str(cfg.get("art", actor_id))
	var frame_px: int = int(GameData.num(cfg, "frame_px", 256.0))
	var sprite: ActorSprite = ActorSprite.new()
	sprite._begin(cfg, art, frame_px)
	return sprite


## Verdadeiro se make(actor_id) devolveria um desenho: o ator tem entrada em actor_sprites.json e a
## arte dele (atlas que passou na conferência, ou a tira "idle") existe. Quem tem arte de reserva
## (o corpo provisório do Vigia) pergunta isto antes de escolher qual usar.
static func art_available(actor_id: String) -> bool:
	var cfg: Dictionary = GameData.actor_sprite(actor_id)
	if cfg.is_empty():
		return false
	var art: String = str(cfg.get("art", actor_id))
	var frame_px: int = int(GameData.num(cfg, "frame_px", 256.0))
	var atlas: Dictionary = _atlas_of(art)
	if actor_id != HERO_ID:
		atlas = _vetted(art, atlas, cfg)
	if atlas.is_empty():
		return _strip(art, "idle", "se", frame_px) != null
	return not _atlas_frames(atlas, "idle", "se").is_empty()


## Verdadeiro se a animação tem arte (a própria ou a de reserva, "fallback").
func has(animation: String) -> bool:
	return _has_front(_resolved(animation))


## Verdadeiro só se a animação tem arte PRÓPRIA (sem contar a de reserva dos dados): quem escolhe
## entre "aviso_b" e o "aviso" genérico pergunta isto (Enemy._anim).
func has_own(animation: String) -> bool:
	return _has_front(animation)


## A animação com arte que está na tela (a de reserva, se a pedida não tem arte) e a vista dela.
func shown_animation() -> String:
	return _real_now


func shown_side() -> String:
	return _side_now


## O quadro que está na tela (0 é o primeiro da animação). Serve ao robô de teste e às conferências.
func frame_index() -> int:
	return _shown_index


## A animação pedida da última vez ("idle", "ataque2"...), pelo nome dos dados. Serve às conferências:
## por exemplo, que o combo emendado não mostra "idle" entre dois golpes.
func animation_name() -> String:
	return _asked


## Quantos quadros a animação tem (de frente, "se"; vale a de reserva se ela ainda não tem
## arte); 0 se não há arte. Quem casa tempo com o desenho (o passo da corrida) lê daqui.
func frame_count(animation: String) -> int:
	var real: String = _resolved(animation)
	if not _atlas.is_empty():
		return _atlas_frames(_atlas, real, "se").size()
	var strip: Texture2D = _strip(_art, real, "se", _frame_px)
	return 0 if strip == null else _count(strip)


## Duração de um ciclo da animação em laço, em segundos: quadros / "fps" dos dados.
## 0 se ela não tem arte ou não diz "fps".
func cycle_seconds(animation: String) -> float:
	var count: int = frame_count(animation)
	var fps: float = spec_num(animation, "fps", 0.0)
	if count <= 0 or fps <= 0.0:
		return 0.0
	return float(count) / fps


## Animação em laço (ou tocada uma vez, sem "loop"): clock em segundos.
func play_clock(animation: String, clock: float, toward: Vector2) -> void:
	var count: int = _select(animation, toward)
	if count == 0:
		return
	var spec: Dictionary = _animations.get(animation, {})
	var index: int = int(floor(maxf(clock, 0.0) * GameData.num(spec, "fps", 12.0)))
	if bool(spec.get("loop", false)):
		index = index % count
	_present(mini(index, count - 1))


## [Chefe 02/12] Animação em laço guiada pela FASE do ciclo (phase em ciclos; só a parte fracionária
## conta), não pelo relógio: quem anda pela distância (a corrida do herói) passa aqui quanto do ciclo já
## andou. Se a vista escolhida tem "centros" (a fase em que cada quadro fica centrado, medida na sola de
## apoio do desenho), vale o quadro de centro mais próximo: quadro com passada longa fica mais tempo na
## tela e o pé não patina. Com "inicios" (a fase em que cada quadro entra) a janela de cada quadro é a
## dos dados: os quadros de apoio ficam justos em volta do centro e os do ar ficam com a sobra. Sem
## "centros" nem "inicios", os quadros se repartem por igual no ciclo. "trava_pe" (0 a 1)
## puxa o desenho para trás enquanto o quadro de apoio dura, até "trava_max_px", e segura a sola no chão.
func play_phase(animation: String, phase: float, toward: Vector2) -> void:
	var count: int = _select(animation, toward)
	if count == 0:
		return
	var view: Dictionary = view_spec(animation, _side_now)
	var at: float = fposmod(phase, 1.0)
	var centers: Array = view.get("centros", [])
	var starts: Array = view.get("inicios", [])
	var index: int = 0
	if starts.size() == count:
		# "inicios": a fase em que cada quadro entra, em ordem (o quadro 0 pode entrar antes da fase 0).
		var origin: float = float(starts[0])
		var since: float = fposmod(at - origin, 1.0)
		for i: int in count:
			if since >= fposmod(float(starts[i]) - origin, 1.0):
				index = i
	elif centers.size() == count:
		var nearest: float = 1.0
		for i: int in count:
			var gap: float = absf(fposmod(at - float(centers[i]) + 0.5, 1.0) - 0.5)
			if gap < nearest:
				nearest = gap
				index = i
	else:
		_present(mini(int(floor(at * float(count))), count - 1))
		return
	var past: float = 0.0
	if centers.size() == count:
		past = fposmod(at - float(centers[index]) + 0.5, 1.0) - 0.5
	var lock: float = GameData.num(view, "trava_pe", 0.0)
	var planted: Array = view.get("apoio", [])
	if lock > 0.0 and (planted.has(index) or planted.has(float(index))):
		var axis: Vector2 = GameData.vec2(view, "eixo", Vector2.RIGHT)
		if flip_h:
			axis.x = -axis.x
		var back: Vector2 = -axis.normalized() * past * GameData.num(view, "passada_px", 0.0) * lock
		_nudge = back.limit_length(GameData.num(view, "trava_max_px", 5.0)).round()
	_present(index)


## [Chefe 02/12] Quanto do ciclo da animação o ator andou ao se deslocar screen_delta (px de tela)
## olhando para toward: deslocamento projetado no "eixo" da vista (para onde o desenho dá a passada)
## dividido pela "passada_px" dela (px de tela por ciclo). Escolhe a vista como o play_phase seguinte
## vai escolher. -1 se a vista não tem "passada_px": quem chama usa o relógio (quadros / fps).
func stride_cycles(animation: String, toward: Vector2, screen_delta: Vector2) -> float:
	if _select(animation, toward) == 0:
		return -1.0
	var view: Dictionary = view_spec(animation, _side_now)
	var stride: float = GameData.num(view, "passada_px", 0.0)
	if stride <= 0.0:
		return -1.0
	var moved: float = screen_delta.length()
	var axis: Vector2 = GameData.vec2(view, "eixo", Vector2.ZERO)
	if axis != Vector2.ZERO:
		# [Chefe 02/12] Figura espelhada = eixo espelhado (a diagonal de baixo-esquerda usa a tira da de baixo-direita).
		if flip_h:
			axis.x = -axis.x
		# Nunca menos de 60% do que andou: vista de reserva fora do eixo dela não congela as pernas.
		moved = maxf(absf(screen_delta.dot(axis.normalized())), moved * 0.6)
	return moved / stride


## [Chefe 02/12] Quantos pés tocaram o chão entre duas fases do ciclo (from < to, em ciclos), pela
## vista que está na tela: "contatos" da vista (fases de 0 a 1), ou 0 e 0,5 (dois pés por ciclo).
func contacts_between(animation: String, from: float, to: float) -> int:
	var contacts: Array = view_spec(animation, _side_now).get("contatos", [0.0, 0.5])
	var total: int = 0
	for contact: Variant in contacts:
		total += maxi(floori(to - float(contact)) - floori(from - float(contact)), 0)
	return total


## Os dados de uma vista da animação ("vistas" em actor_sprites.json); {} se não há.
func view_spec(animation: String, side: String) -> Dictionary:
	var spec: Dictionary = _animations.get(animation, {})
	var views: Dictionary = spec.get("vistas", {})
	var found: Dictionary = views.get(side, {})
	return found


## Animação esticada num intervalo: ratio de 0 (primeiro quadro) a 1 (o último,
## que fica parado depois).
func play_span(animation: String, ratio: float, toward: Vector2) -> void:
	var count: int = _select(animation, toward)
	if count == 0:
		return
	_present(clampi(int(floor(clampf(ratio, 0.0, 1.0) * float(count))), 0, count - 1))


## Vista de preparo em 8 direções (G5) para a direção da mira no chão: {"side": "s"|"se"|"e"|"ne"|"norte",
## "flip": bool}, ou {} se toward é nulo. Setores de 45° na tela, como em LEIA_ME_G5.md.
static func prep_view(toward: Vector2) -> Dictionary:
	var look: Vector2 = Iso.ground_dir_to_screen(toward)
	if look.length_squared() <= 0.000001:
		return {}
	var sector: int = posmod(int(roundf(look.angle() / (PI * 0.25))), 8)
	return _PREP_SECTORS[sector]


## Golpe em três fases (preparo, ativo, recuperação), nos tempos do jogo, em
## segundos. "phases" da animação diz quantos quadros cada fase tem; os quadros
## de cada fase se repartem por igual no tempo dela. Em TODAS as fases, se existe o atlas de
## 8 direções do golpe (char_<art>preparo_atlas_unico.*, o nome antigo ficou) e ele tem a vista do
## setor de 45° da mira e o quadro de número `index` desta animação, o quadro vem dele; senão, quadro a
## quadro, vem do atlas oficial (se/ne + espelho). Atlas só de preparo (3, 3 e 4 quadros) = preparo
## nele e o resto no oficial; atlas completo (12, 12 e 16 quadros) = golpe inteiro sem trocar de atlas.
func play_phases(animation: String, windup: float, active: float, recovery: float, time: float,
		toward: Vector2) -> void:
	var count: int = _select(animation, toward)
	if count == 0:
		return
	var spec: Dictionary = _animations.get(animation, {})
	var phases: Array = view_spec(animation, _side_now).get(
		"phases", spec.get("phases", [1, 1, maxi(count - 2, 1)]))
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
	var clamped: int = clampi(index, 0, count - 1)
	if not _prep_atlas.is_empty():
		_try_select_prep(animation, toward, clamped)
	_present(clamped)


## Um número da animação em actor_sprites.json ("seconds", "tail"...).
func spec_num(animation: String, key: String, fallback: float) -> float:
	return GameData.num(_animations.get(animation, {}), key, fallback)


## Um sim/não da animação em actor_sprites.json (por exemplo "span": o golpe inteiro num intervalo só).
func spec_flag(animation: String, key: String) -> bool:
	return bool(_animations.get(animation, {}).get(key, false))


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
	_wheel = cfg.get("roda", {})
	_atlas = _atlas_of(art)
	_prep_atlas = {} if _atlas.is_empty() else _atlas_of(art + PREP_SUFFIX)
	_atlas_now = _atlas
	centered = false
	_pivot = GameData.vec2(cfg, "pivot_px", Vector2(float(frame_px) * 0.5, float(frame_px) * 0.875))
	offset = -_pivot
	region_enabled = true
	# No atlas os quadros ficam colados na imagem: o filtro linear não pode puxar a cor do vizinho.
	region_filter_clip_enabled = not _atlas.is_empty()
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
		_material.set_shader_parameter("signature_red", GameData.num(_lighting, "signature_red", 0.0))
		_material.set_shader_parameter("signature_amber", GameData.num(_lighting, "signature_amber", 0.0))
	material = _material
	if _atlas.is_empty():
		_strip_now = _strip(art, "idle", "se", frame_px)
	else:
		_frames_now = _atlas_frames(_atlas, "idle", "se")
	_present(0)


# Escolhe o que mostrar para a animação e o lado em que o ator olha (e vira o espelho): a tira
# ou a lista de quadros do atlas. Devolve quantos quadros ela tem, 0 se não há arte.
func _select(animation: String, toward: Vector2) -> int:
	_asked = animation
	_nudge = Vector2.ZERO
	var look: Vector2 = Iso.ground_dir_to_screen(toward)
	if absf(look.x) > _SIDE_DEADZONE:
		_faces_left = look.x < 0.0
	flip_h = _faces_left
	var real: String = _resolved(animation)
	var from_behind: bool = look.y < -_SIDE_DEADZONE
	_real_now = real
	_side_now = "se"
	if _atlas.is_empty() and _on_wheel(animation):
		var wheel_strip: Texture2D = _wheel_pick(animation, toward)
		if wheel_strip == null and real != animation:
			wheel_strip = _wheel_pick(real, toward)
		elif wheel_strip != null:
			_real_now = animation
		if wheel_strip != null:
			_strip_now = wheel_strip
			return _count(wheel_strip)
	if not _atlas.is_empty():
		_atlas_now = _atlas
		var list: Array = []
		if from_behind:
			list = _atlas_frames(_atlas, real, "ne")
			if not list.is_empty():
				_side_now = "ne"
		if list.is_empty():
			list = _atlas_frames(_atlas, real, "se")
		_frames_now = list
		return list.size()
	var strip: Texture2D = null
	if from_behind:
		# Uma tira NE pode chegar antes da SE. A SE segue na animação de reserva.
		if real != animation and spec_flag(animation, "fallback_by_side"):
			strip = _strip(_art, animation, "ne", _frame_px)
			if strip != null:
				_real_now = animation
		if strip == null:
			strip = _strip(_art, real, "ne", _frame_px)
		if strip != null:
			_side_now = "ne"
	if strip == null:
		strip = _strip(_art, real, "se", _frame_px)
	_strip_now = strip
	return 0 if strip == null else _count(strip)


# A animação usa a roda de vistas? ("roda.animacoes" do personagem.)
func _on_wheel(animation: String) -> bool:
	if _wheel.is_empty():
		return false
	var listed: Array = _wheel.get("animacoes", [])
	return listed.has(animation)


# O setor de 45° da direção, como o jogador a vê (0 = direita, depois em sentido horário na tela:
# 1 = direita-baixo, 2 = baixo ... 7 = direita-cima). As 8 direções do teclado caem no centro de um
# setor. O setor atual só troca quando a direção passa da borda dele em "margem_graus".
func _wheel_next_sector(toward: Vector2, previous: int) -> int:
	var seen: Vector2 = Iso.ground_to_input(toward)
	if seen.length_squared() <= 0.000001:
		return previous
	var step: float = PI * 0.25
	var angle: float = seen.angle()
	var raw: int = posmod(int(roundf(angle / step)), 8)
	if previous < 0 or raw == previous:
		return raw
	var margin: float = deg_to_rad(GameData.num(_wheel, "margem_graus", 6.0))
	if absf(angle_difference(float(previous) * step, angle)) <= step * 0.5 + margin:
		return previous
	return raw


# Procura a lista do setor primeiro e depois os vizinhos pela distância angular.
func _wheel_pick(real: String, toward: Vector2) -> Texture2D:
	var sectors: Array = _wheel.get("setores", [])
	if sectors.size() != 8:
		return null
	# Golpes usam vistas novas apenas nos setores liberados, sem herdar o setor da corrida.
	var exact_by_animation: Dictionary = _wheel.get("setores_exatos", {})
	if exact_by_animation.has(real):
		var exact: int = _wheel_next_sector(toward, -1)
		var allowed: Array = exact_by_animation[real]
		return _wheel_pick_sector(real, sectors[exact]) if exact >= 0 and allowed.any(func(sector: Variant) -> bool: return int(sector) == exact) else null
	_wheel_sector = _wheel_next_sector(toward, _wheel_sector)
	if _wheel_sector < 0:
		return null
	var candidates: Array[int] = [_wheel_sector]
	for distance: int in range(1, 4):
		candidates.append(posmod(_wheel_sector + distance, 8))
		candidates.append(posmod(_wheel_sector - distance, 8))
	candidates.append(posmod(_wheel_sector + 4, 8))
	for candidate: int in candidates:
		var strip: Texture2D = _wheel_pick_sector(real, sectors[candidate])
		if strip != null:
			return strip
	return null


# "vistas_fora" da roda: {animação: [vistas]} = vistas que esta animação NÃO usa mesmo tendo arquivo (o parado
# se/ne do herói é do desenho antigo; enquanto o novo não chega, vale a vista nova vizinha: ordem do Diretor de
# Arte, 02/12/2026). Apagar a chave nos dados volta a usar todas.
func _wheel_pick_sector(real: String, options: Array) -> Texture2D:
	var skipped_by_animation: Dictionary = _wheel.get("vistas_fora", {})
	var skipped: Array = skipped_by_animation.get(real, [])
	for raw: Variant in options:
		var option: Dictionary = raw
		var side: String = str(option.get("vista", ""))
		if skipped.has(side):
			continue
		var strip: Texture2D = _strip(_art, real, side, _frame_px)
		if strip == null:
			continue
		_side_now = side
		var mirror: Variant = option.get("espelho", false)
		if mirror is bool:
			_faces_left = mirror
		flip_h = _faces_left
		return strip
	return null


# Mostra o quadro index do que o último _select apontou.
func _present(index: int) -> void:
	_shown_index = index
	if _atlas.is_empty():
		_show(_strip_now, index)
	else:
		_show_atlas(index)


## Libera da memória os atlas e as tiras guardados nos caches estáticos (_atlases e _strips), menos os do herói e os
## dos atores em keep_actor_ids (ids de actor_sprites.json). Hoje o cache só crescia: cada arte ficava viva até o fim
## do jogo. A arena do Vigia chama isto (VigiaArena.release) antes de o chefe aparecer, para sair o que a sala não usa
## (Corda-Curta, Atirador, Tique) e a memória de vídeo caber no teto (production/orcamento-cenario-3d.md, 3.1).
## O HERÓI NUNCA SAI (o atlas dele e o de preparo). Quem ainda tem um sprite vivo com a textura a segura até o nó
## sair da cena; o que sai daqui some da memória quando o último nó o solta. Ao voltar a uma sala comum o ActorSprite
## relê do disco, sem erro. Devolve {"atlases": n, "strips": n, "kept": [artes que ficaram]}.
static func release_unused(keep_actor_ids: Array = []) -> Dictionary:
	var keep: Array[String] = []
	var wanted: Array = [HERO_ID]
	wanted.append_array(keep_actor_ids)
	for actor_id: Variant in wanted:
		var cfg: Dictionary = GameData.actor_sprite(str(actor_id))
		var art: String = str(cfg.get("art", str(actor_id)))
		for kept_art: String in [art, art + PREP_SUFFIX]:
			if not keep.has(kept_art):
				keep.append(kept_art)
	var freed_atlases: int = 0
	for art: Variant in _atlases.keys():
		if not keep.has(str(art)):
			_atlases.erase(art)
			freed_atlases += 1
	var freed_strips: int = 0
	for path: Variant in _strips.keys():
		var kept: bool = false
		for kept_art: String in keep:
			if str(path).begins_with("%schar_%s_" % [ART_DIR, kept_art]):
				kept = true
				break
		if not kept:
			_strips.erase(path)
			freed_strips += 1
	return {"atlases": freed_atlases, "strips": freed_strips, "kept": keep}


## Os arquivos de imagem (cor e relevo) que a arte do ator usa, para pedir em segundo plano antes de montar a sala
## (ResourceLoader.load_threaded_request). Só os que existem: sem atlas, lista vazia.
static func art_paths(actor_id: String) -> Array[String]:
	var found: Array[String] = []
	var cfg: Dictionary = GameData.actor_sprite(actor_id)
	if cfg.is_empty():
		return found
	var base: String = "%schar_%s_atlas_unico" % [ART_DIR, str(cfg.get("art", actor_id))]
	for suffix: String in [".png", "_n.png"]:
		if ResourceLoader.exists(base + suffix):
			found.append(base + suffix)
	return found


# A animação pedida ou, se ela ainda não tem arte, a de reserva dos dados.
func _resolved(animation: String) -> String:
	if _has_front(animation):
		return animation
	var spec: Dictionary = _animations.get(animation, {})
	return str(spec.get("fallback", animation))


# A animação tem arte de frente ("se")? Em tira, o arquivo; em atlas, a lista de quadros.
func _has_front(animation: String) -> bool:
	if not _atlas.is_empty():
		return not _atlas_frames(_atlas, animation, "se").is_empty()
	return _strip(_art, animation, "se", _frame_px) != null


func _count(strip: Texture2D) -> int:
	return maxi(1, strip.get_width() / _frame_px)


# Troca para o atlas de 8 direções do golpe (G5) se a vista e o quadro existem nele;
# senão mantém o atlas oficial escolhido por _select (reserva automática).
func _try_select_prep(animation: String, toward: Vector2, index: int) -> void:
	var view: Dictionary = prep_view(toward)
	if view.is_empty():
		return
	var list: Array = _atlas_frames(_prep_atlas, _resolved(animation), str(view["side"]))
	if index < 0 or index >= list.size():
		return
	_atlas_now = _prep_atlas
	_frames_now = list
	_side_now = str(view["side"])
	flip_h = bool(view["flip"])


# Um quadro do atlas recortado. O retângulo da imagem vira a região do sprite e o deslocamento põe
# o quadro onde ele estaria dentro do quadro de 256 px, com o pé no pivô. Com o espelho
# (flip_h) o quadro de 256 px inteiro é espelhado, como na tira: o recorte vai para
# frame_px - ox - w. frame_uv diz ao shader onde fica o quadro na imagem (borda e luz).
func _show_atlas(index: int) -> void:
	if _frames_now.is_empty() or _atlas_now.is_empty():
		return
	var rec: Dictionary = _frames_now[clampi(index, 0, _frames_now.size() - 1)]
	var area: Rect2 = rec["region"]
	var origin: Vector2 = rec["origin"]
	var color: Texture2D = _atlas_now["color"]
	var changed_tex: bool = texture != color
	texture = color
	if _lit:
		_material.set_shader_parameter("normal_flip", -1.0 if flip_h else 1.0)
		var normal: Texture2D = _atlas_now["normal"]
		if normal != _normal_shown:
			_normal_shown = normal
			_material.set_shader_parameter("normal_tex", normal)
			_material.set_shader_parameter("use_normals", 1.0 if normal != null else 0.0)
	var left: float = origin.x - _pivot.x
	if flip_h:
		left = float(_frame_px) - origin.x - area.size.x - _pivot.x
	offset = Vector2(left, origin.y - _pivot.y)
	if region_rect == area and not changed_tex:
		return
	region_rect = area
	var size: Vector2 = _atlas_now["size"]
	_material.set_shader_parameter("frame_uv", Vector4(area.position.x / size.x, area.position.y / size.y,
			area.end.x / size.x, area.end.y / size.y))


func _show(strip: Texture2D, index: int) -> void:
	if strip == null:
		return
	var changed_strip: bool = texture != strip
	texture = strip
	offset = -_pivot + _nudge
	if _lit:
		_material.set_shader_parameter("normal_flip", -1.0 if flip_h else 1.0)
		var normal: Texture2D = _normal_for(strip)
		if normal != _normal_shown:
			_normal_shown = normal
			_material.set_shader_parameter("normal_tex", normal)
			_material.set_shader_parameter("use_normals", 1.0 if normal != null else 0.0)
	var area: Rect2 = Rect2(float(index * _frame_px), 0.0, float(_frame_px), float(_frame_px))
	if not changed_strip and region_rect == area:
		return
	region_rect = area
	var size: Vector2 = strip.get_size()
	_material.set_shader_parameter("frame_uv", Vector4(area.position.x / size.x, 0.0,
			area.end.x / size.x, area.size.y / size.y))


## Camada por cima de outro ActorSprite (a cabeça trincada do Vigia na fase 2): mostra o quadro do mesmo
## número, da mesma animação e da mesma vista do corpo, com o mesmo espelho, posição, escala, piscar e
## brilho. Devolve falso (e se esconde) se esta camada não tem o quadro: sem o arquivo ou fora das vistas
## que ela cobre, nada é desenhado. Com atlas ou, sem ele, com tiras (char_<art>_<animação>_<vista>_<px>.png
## com os mesmos quadros da tira do corpo: a rachadura do mostrador do Vigia 2D, chefe, 02/12/2026).
func follow(body: ActorSprite) -> bool:
	var list: Array = []
	var strip: Texture2D = null
	if not _atlas.is_empty():
		list = _atlas_frames(_atlas, body.shown_animation(), body.shown_side())
	else:
		strip = _strip(_art, body.shown_animation(), body.shown_side(), _frame_px)
	visible = (not list.is_empty() or strip != null) and body.visible
	if not visible:
		return false
	_asked = body.animation_name()
	_real_now = body.shown_animation()
	_side_now = body.shown_side()
	_atlas_now = _atlas
	_frames_now = list
	_strip_now = strip
	flip_h = body.flip_h
	position = body.position
	scale = body.scale
	rotation = body.rotation
	for key: String in ["flash", "glow", "opacity"]:
		_material.set_shader_parameter(key, body._material.get_shader_parameter(key))
	var count: int = list.size() if strip == null else _count(strip)
	_present(clampi(body.frame_index(), 0, count - 1))
	return true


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


# O atlas de um inimigo só vale se bate com o actor_sprites.json (EnemyAtlas.problems): a soma de "phases" é
# o que casa o desenho com o tempo do golpe. Se não bate, o atlas é descartado para esta arte (a decisão
# fica guardada, o aviso sai uma vez) e o inimigo segue nas tiras de hoje, ou no placeholder se não há tiras.
static func _vetted(art: String, atlas: Dictionary, cfg: Dictionary) -> Dictionary:
	if atlas.is_empty():
		return atlas
	var problems: Array[String] = EnemyAtlas.problems(atlas, cfg)
	if problems.is_empty():
		return atlas
	push_warning("ActorSprite: atlas de %s recusado (%s); a arte fica em tiras" % [art, "; ".join(problems)])
	_atlases[art] = {}
	return {}


# O atlas recortado da arte, ou {} se ela é em tiras (ou o atlas está incompleto). Procurado uma vez.
# {"color": Texture2D, "normal": Texture2D ou null, "size": Vector2,
#  "animations": {nome: {"se": [{"region": Rect2, "origin": Vector2}], "ne": [...]}}}
static func _atlas_of(art: String) -> Dictionary:
	if _atlases.has(art):
		var known: Dictionary = _atlases[art]
		return known
	var found: Dictionary = _load_atlas(art)
	_atlases[art] = found
	return found


static func _load_atlas(art: String) -> Dictionary:
	var base: String = "%schar_%s_atlas_unico" % [ART_DIR, art]
	if not FileAccess.file_exists(base + ".json"):
		return {}
	var data: Dictionary = GameData.load_json(base + ".json")
	if str(data.get("schema", "")) != ATLAS_SCHEMA:
		push_warning("ActorSprite: %s.json não é %s; a arte fica em tiras" % [base, ATLAS_SCHEMA])
		return {}
	var color: Texture2D = null
	if ResourceLoader.exists(base + ".png"):
		color = load(base + ".png") as Texture2D
	if color == null:
		push_warning("ActorSprite: atlas %s.png não carregou; a arte fica em tiras" % base)
		return {}
	var normal: Texture2D = null
	if ResourceLoader.exists(base + "_n.png"):
		normal = load(base + "_n.png") as Texture2D
	var animations: Dictionary = {}
	var listed: Dictionary = data.get("animations", {})
	for animation: Variant in listed:
		var sides: Dictionary = {}
		var side_lists: Dictionary = listed[animation]
		for side: Variant in side_lists:
			var frames: Array = []
			for raw: Variant in side_lists[side]:
				var rec: Dictionary = raw
				frames.append({
					"region": Rect2(GameData.num(rec, "x"), GameData.num(rec, "y"), GameData.num(rec, "w"), GameData.num(rec, "h")),
					"origin": Vector2(GameData.num(rec, "ox"), GameData.num(rec, "oy")),
				})
			sides[str(side)] = frames
		animations[str(animation)] = sides
	return {"color": color, "normal": normal, "size": color.get_size(), "animations": animations}


# Os quadros de uma animação e lado do atlas; [] se não existem.
static func _atlas_frames(atlas: Dictionary, animation: String, side: String) -> Array:
	var animations: Dictionary = atlas["animations"]
	if not animations.has(animation):
		return []
	var sides: Dictionary = animations[animation]
	var frames: Array = sides.get(side, [])
	return frames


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
