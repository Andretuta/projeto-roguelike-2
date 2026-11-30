class_name ProvaCordaCurtaRig
extends Node2D
## PROVA (descartável), feita pelo [2] Diretor Técnico em 30/11/2026: o Corda-Curta
## animado com o esqueleto 2D da Godot (Skeleton2D + Bone2D). Cada parte é um
## Sprite2D preso a um osso, sem deformar malha. Não é usado pelo jogo.
##
## Arte: se existir assets/art/characters/rig/cordacurta/<osso>.png, a parte usa
## o arquivo, com o pivô de rig.json ({"<osso>": {"pivot": [x, y]}}, em px da
## imagem; sem pivô, o centro). Senão usa um retângulo provisório. Com
## use_atlas, os provisórios ficam todos numa textura só (o que a arte final
## também deveria fazer); sem ele, uma textura por parte.
##
## Tempos: os mesmos de assets/data/actor_sprites.json e combat_enemies.json.

const RIG_DIR: String = "res://assets/art/characters/rig/cordacurta/"
const IDLE_TIME: float = 4.0 / 6.0
const WALK_TIME: float = 4.0 / 8.0
const TELEGRAPH: float = 0.6
const AIM_LOCK: float = 0.15
const STRIKE: float = 0.12
const RECOVERY: float = 0.9
const HURT_TIME: float = 2.0 / 12.0
const DEATH_TIME: float = 0.28

## Ossos do autômato de corda (corpo redondo, chave nas costas, duas garras e
## pernas curtas), no tamanho das tiras (cerca de 115 px de altura): nome, pai,
## posição em relação ao pai (px), tamanho da parte provisória, centro da parte em
## relação ao osso, cor, z (atrás = -1).
const BONES: Array = [
	["quadril", "", Vector2(0, -30), Vector2(36, 14), Vector2(0, 0), Color("5a3524"), 0],
	["corpo", "quadril", Vector2(0, -6), Vector2(56, 52), Vector2(0, -24), Color("a4552f"), 0],
	["cabeca", "corpo", Vector2(12, -46), Vector2(30, 24), Vector2(4, -8), Color("8c4a2a"), 1],
	["chave", "corpo", Vector2(-24, -40), Vector2(28, 14), Vector2(-12, 0), Color("c9a24a"), -1],
	["braco_tras", "corpo", Vector2(-18, -28), Vector2(14, 26), Vector2(0, 11), Color("6e3a22"), -1],
	["garra_tras", "braco_tras", Vector2(0, 24), Vector2(20, 22), Vector2(0, 9), Color("4a2a1c"), -1],
	["coxa_tras", "quadril", Vector2(-10, 4), Vector2(12, 16), Vector2(0, 7), Color("4a2a1c"), -1],
	["canela_tras", "coxa_tras", Vector2(0, 14), Vector2(13, 17), Vector2(0, 7), Color("4a2a1c"), -1],
	["coxa_frente", "quadril", Vector2(10, 4), Vector2(12, 16), Vector2(0, 7), Color("7a4128"), 1],
	["canela_frente", "coxa_frente", Vector2(0, 14), Vector2(13, 17), Vector2(0, 7), Color("7a4128"), 1],
	["braco_frente", "corpo", Vector2(22, -30), Vector2(16, 28), Vector2(0, 12), Color("8c4a2a"), 2],
	["garra_frente", "braco_frente", Vector2(0, 26), Vector2(24, 24), Vector2(0, 10), Color("c0392b"), 2],
]

var use_atlas: bool = true
var player: AnimationPlayer = null
var skeleton: Skeleton2D = null
var parts: Array[Sprite2D] = []
var _bones: Dictionary = {}
var _uses_art: bool = false


func build() -> void:
	skeleton = Skeleton2D.new()
	skeleton.name = "Skeleton2D"
	add_child(skeleton)
	var atlas: Dictionary = _placeholder_atlas()
	var pivots: Dictionary = _rig_pivots()
	for spec: Array in BONES:
		var bone: Bone2D = Bone2D.new()
		bone.name = spec[0]
		bone.position = spec[2]
		bone.rest = Transform2D(0.0, spec[2])
		bone.set_autocalculate_length_and_angle(false)
		bone.set_length(maxf((spec[3] as Vector2).y, 8.0))
		var parent: Node = skeleton if str(spec[1]) == "" else _bones[spec[1]]
		parent.add_child(bone)
		_bones[spec[0]] = bone
		var part: Sprite2D = Sprite2D.new()
		part.name = "Parte"
		part.z_index = int(spec[6])
		part.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var file: String = RIG_DIR + str(spec[0]) + ".png"
		if ResourceLoader.exists(file):
			_uses_art = true
			part.texture = load(file)
			part.centered = false
			var size: Vector2 = part.texture.get_size()
			part.offset = -GameData.vec2(pivots.get(spec[0], {}), "pivot", size * 0.5)
		else:
			var region: Rect2 = atlas["regions"][spec[0]]
			if use_atlas:
				part.texture = atlas["texture"]
				part.region_enabled = true
				part.region_rect = region
			else:
				part.texture = ImageTexture.create_from_image((atlas["image"] as Image).get_region(Rect2i(region)))
			part.position = spec[4]
		bone.add_child(part)
		parts.append(part)
	player = AnimationPlayer.new()
	add_child(player)
	var library: AnimationLibrary = AnimationLibrary.new()
	library.add_animation(&"parado", _idle())
	library.add_animation(&"andar", _walk())
	library.add_animation(&"aviso", _telegraph())
	library.add_animation(&"ataque", _attack())
	library.add_animation(&"dano", _hurt())
	library.add_animation(&"morte", _death())
	player.add_animation_library(&"", library)


## Verdadeiro se pelo menos uma parte veio da arte (e não do provisório).
func uses_art() -> bool:
	return _uses_art


## Olhar para SO e NO é o mesmo desenho espelhado, como nas tiras.
func face_left(left: bool) -> void:
	scale.x = -1.0 if left else 1.0


## Mostra a pose da animação no instante dado (segundos), sem esperar o relógio.
func pose(animation: StringName, time: float) -> void:
	player.play(animation)
	player.seek(time, true)
	player.pause()


func _bone_path(bone: String) -> String:
	return String(get_path_to(_bones[bone])).trim_prefix("./")


# Cada animação é uma lista de trilhas: [osso, propriedade, [[tempo, valor], ...]].
func _make(length: float, loop: bool, tracks: Array) -> Animation:
	var animation: Animation = Animation.new()
	animation.length = length
	animation.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	for spec: Array in tracks:
		var index: int = animation.add_track(Animation.TYPE_VALUE)
		var target: String = str(spec[0])
		var path: String = "." if target == "" else _bone_path(target)
		animation.track_set_path(index, NodePath(path + ":" + str(spec[1])))
		# Cor e giro da chave: linear (cúbico passa do ponto e escurece o piscar).
		var linear: bool = str(spec[1]) == "modulate" or target == "chave"
		animation.track_set_interpolation_type(index,
				Animation.INTERPOLATION_LINEAR if linear else Animation.INTERPOLATION_CUBIC)
		for key: Array in spec[2]:
			animation.track_insert_key(index, float(key[0]), key[1])
	return animation


func _idle() -> Animation:
	var t: float = IDLE_TIME
	return _make(t, true, [
		["quadril", "position", [[0.0, Vector2(0, -30)], [t * 0.5, Vector2(0, -28)], [t, Vector2(0, -30)]]],
		["corpo", "rotation", [[0.0, 0.0], [t * 0.5, 0.05], [t, 0.0]]],
		["braco_frente", "rotation", [[0.0, -0.2], [t * 0.5, -0.32], [t, -0.2]]],
		["braco_tras", "rotation", [[0.0, 0.15], [t * 0.5, 0.25], [t, 0.15]]],
		["chave", "rotation", [[0.0, 0.0], [t, TAU * 0.5]]],
	])


func _walk() -> Animation:
	var t: float = WALK_TIME
	var h: float = t * 0.5
	return _make(t, true, [
		["quadril", "position", [[0.0, Vector2(0, -30)], [h * 0.5, Vector2(0, -34)], [h, Vector2(0, -30)],
				[h * 1.5, Vector2(0, -34)], [t, Vector2(0, -30)]]],
		["coxa_frente", "rotation", [[0.0, -0.6], [h, 0.55], [t, -0.6]]],
		["canela_frente", "rotation", [[0.0, 0.2], [h * 0.5, 0.8], [h, 0.1], [t, 0.2]]],
		["coxa_tras", "rotation", [[0.0, 0.55], [h, -0.6], [t, 0.55]]],
		["canela_tras", "rotation", [[0.0, 0.1], [h, 0.2], [h * 1.5, 0.8], [t, 0.1]]],
		["braco_frente", "rotation", [[0.0, 0.35], [h, -0.45], [t, 0.35]]],
		["braco_tras", "rotation", [[0.0, -0.4], [h, 0.35], [t, -0.4]]],
		["corpo", "rotation", [[0.0, 0.1], [h, 0.16], [t, 0.1]]],
		["chave", "rotation", [[0.0, 0.0], [t, TAU * 0.5]]],
	])


# Anúncio: ergue as duas garras; a trava cai em 0,45 s (0,6 − 0,15), como no
# som: um tranco curto e a garra pisca.
func _telegraph() -> Animation:
	var lock: float = TELEGRAPH - AIM_LOCK
	return _make(TELEGRAPH, false, [
		["corpo", "rotation", [[0.0, 0.0], [lock, -0.3], [lock + 0.04, -0.38], [TELEGRAPH, -0.38]]],
		["braco_frente", "rotation", [[0.0, -0.2], [lock, -2.6], [lock + 0.04, -2.8], [TELEGRAPH, -2.8]]],
		["garra_frente", "rotation", [[0.0, 0.0], [lock, -0.4], [TELEGRAPH, -0.5]]],
		["braco_tras", "rotation", [[0.0, 0.15], [lock, -2.2], [TELEGRAPH, -2.4]]],
		["quadril", "position", [[0.0, Vector2(0, -30)], [lock, Vector2(-3, -27)], [TELEGRAPH, Vector2(-4, -26)]]],
		["chave", "rotation", [[0.0, 0.0], [lock, TAU], [TELEGRAPH, TAU]]],
		["garra_frente", "modulate", [[0.0, Color.WHITE], [lock - 0.001, Color.WHITE], [lock, Color(2.4, 2.4, 2.4)],
				[lock + 0.08, Color.WHITE], [TELEGRAPH, Color.WHITE]]],
	])


# Golpe: 0,12 s de pancada com a garra e 0,9 s de recuperação (a brecha).
func _attack() -> Animation:
	var end: float = STRIKE + RECOVERY
	return _make(end, false, [
		["corpo", "rotation", [[0.0, -0.38], [STRIKE, 0.45], [STRIKE + 0.3, 0.35], [end, 0.0]]],
		["braco_frente", "rotation", [[0.0, -2.8], [STRIKE, 0.9], [STRIKE + 0.3, 0.7], [end, -0.2]]],
		["garra_frente", "rotation", [[0.0, -0.5], [STRIKE, 0.4], [end, 0.0]]],
		["braco_tras", "rotation", [[0.0, -2.4], [STRIKE, 0.6], [end, 0.15]]],
		["quadril", "position", [[0.0, Vector2(-4, -26)], [STRIKE, Vector2(8, -26)], [STRIKE + 0.3, Vector2(8, -24)],
				[end, Vector2(0, -30)]]],
		["cabeca", "rotation", [[0.0, 0.0], [STRIKE, 0.25], [end, 0.0]]],
	])


func _hurt() -> Animation:
	var t: float = HURT_TIME
	return _make(t, false, [
		["corpo", "rotation", [[0.0, 0.0], [t * 0.4, -0.35], [t, -0.1]]],
		["cabeca", "rotation", [[0.0, 0.0], [t * 0.4, -0.3], [t, -0.1]]],
		["quadril", "position", [[0.0, Vector2(0, -30)], [t * 0.4, Vector2(-6, -29)], [t, Vector2(-3, -30)]]],
		["", "modulate", [[0.0, Color(3, 3, 3)], [t * 0.5, Color(3, 3, 3)], [t * 0.51, Color.WHITE], [t, Color.WHITE]]],
	])


# Morte: tomba para trás, a chave voa e tudo apaga.
func _death() -> Animation:
	var t: float = DEATH_TIME
	return _make(t, false, [
		["quadril", "position", [[0.0, Vector2(0, -30)], [t, Vector2(-14, -12)]]],
		["quadril", "rotation", [[0.0, 0.0], [t, -1.3]]],
		["chave", "position", [[0.0, Vector2(-24, -40)], [t, Vector2(-60, -90)]]],
		["chave", "rotation", [[0.0, 0.0], [t, TAU]]],
		["braco_frente", "rotation", [[0.0, -0.2], [t, 1.4]]],
		["", "modulate", [[0.0, Color.WHITE], [t * 0.6, Color.WHITE], [t, Color(1, 1, 1, 0)]]],
	])


func _rig_pivots() -> Dictionary:
	var file: String = RIG_DIR + "rig.json"
	if not FileAccess.file_exists(file):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
	return parsed if parsed is Dictionary else {}


# Retângulos provisórios com contorno, todos numa imagem só.
func _placeholder_atlas() -> Dictionary:
	var image: Image = Image.create(256, 256, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var regions: Dictionary = {}
	var cursor: Vector2i = Vector2i(2, 2)
	var row_height: int = 0
	for spec: Array in BONES:
		var size: Vector2i = Vector2i(spec[3])
		if cursor.x + size.x + 2 > 256:
			cursor = Vector2i(2, cursor.y + row_height + 2)
			row_height = 0
		var rect: Rect2i = Rect2i(cursor, size)
		image.fill_rect(rect, Color("14151f"))
		image.fill_rect(rect.grow(-2), spec[5])
		image.fill_rect(Rect2i(rect.position + Vector2i(3, 3), Vector2i(maxi(size.x / 3, 2), size.y - 6)),
				(spec[5] as Color).lightened(0.25))
		regions[spec[0]] = Rect2(rect)
		cursor.x += size.x + 2
		row_height = maxi(row_height, size.y)
	return {"image": image, "texture": ImageTexture.create_from_image(image), "regions": regions}
