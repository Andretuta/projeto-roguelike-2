class_name EnemyAtlas
extends RefCounted
## Confere o atlas 3D de um inimigo ("trimmed_atlas_v1", o mesmo formato do herói) contra o que
## o código de combate espera em assets/data/actor_sprites.json, ANTES de o ActorSprite usá-lo.
##
## Regra: o atlas novo não pode mudar o tempo de golpe. Quem casa tempo com o desenho é o
## "phases" de cada animação (quadros de preparo, ativo e recuperação): a soma tem de ser igual
## à quantidade de quadros do atlas. Se o atlas não passa, o ActorSprite o ignora e o inimigo
## continua com o desenho de hoje (tiras, ou o placeholder se também não há tiras).
##
## Só leitura de dados: nenhuma função aqui toca a árvore de cena nem a janela.

const SCHEMA: String = "trimmed_atlas_v1"
const SIDES: Array[String] = ["se", "ne"]
## Maior imagem aceita (limite de textura da web, production/TIME.md "Quadros dos bonecos").
const MAX_IMAGE_PX: float = 4096.0


## Os problemas do atlas ({"color", "normal", "size": Vector2, "animations": {nome: {lado: [{"region": Rect2,
## "origin": Vector2}]}}}, como o ActorSprite o monta) para o personagem cfg (a entrada dele em
## actor_sprites.json). Lista vazia = pode usar.
static func problems(atlas: Dictionary, cfg: Dictionary) -> Array[String]:
	var found: Array[String] = []
	var animations: Dictionary = atlas.get("animations", {})
	var size: Vector2 = atlas.get("size", Vector2.ZERO)
	var frame_px: float = GameData.num(cfg, "frame_px", 256.0)
	if animations.is_empty():
		found.append("atlas sem animações")
		return found
	if size.x <= 0.0 or size.y <= 0.0 or size.x > MAX_IMAGE_PX or size.y > MAX_IMAGE_PX:
		found.append("imagem de %dx%d fora de 1..%d px" % [int(size.x), int(size.y), int(MAX_IMAGE_PX)])
	if _count(animations, "idle", "se") == 0:
		found.append("falta o quadro idle de frente (se)")
	# 1) Cada quadro cabe na imagem e no quadro do personagem.
	for animation: Variant in animations:
		var sides: Dictionary = animations[animation]
		for side: Variant in sides:
			var list: Array = sides[side]
			for i: int in list.size():
				var rec: Dictionary = list[i]
				var area: Rect2 = rec["region"]
				var origin: Vector2 = rec["origin"]
				var where: String = "%s %s %d" % [animation, side, i]
				if area.size.x <= 0.0 or area.size.y <= 0.0:
					found.append("%s: recorte vazio" % where)
				elif size.x > 0.0 and not Rect2(Vector2.ZERO, size).encloses(area):
					found.append("%s: recorte fora da imagem" % where)
				if origin.x < 0.0 or origin.y < 0.0 or origin.x + area.size.x > frame_px \
						or origin.y + area.size.y > frame_px:
					found.append("%s: recorte não cabe no quadro de %d px" % [where, int(frame_px)])
	# 2) Cada animação dos dados tem arte (a própria ou a de reserva), com os quadros certos.
	var declared: Dictionary = cfg.get("animations", {})
	for animation: Variant in declared:
		var label: String = str(animation)
		var spec: Dictionary = declared[animation]
		var real: String = label
		if _count(animations, label, "se") == 0:
			real = str(spec.get("fallback", label))
		var front: int = _count(animations, real, "se")
		if front == 0:
			found.append("%s: sem arte (nem a de reserva)" % label)
			continue
		var back: int = _count(animations, real, "ne")
		if back != 0 and back != front:
			found.append("%s: %d quadros de frente e %d de costas (o tempo desencontra)" % [label, front, back])
		var want: int = expected_frames(spec)
		if want >= 0 and want != front:
			found.append("%s: as fases (%s) somam %d quadros e o atlas tem %d" % [label, str(spec["phases"]), want, front])
	return found


## Os mesmos testes sobre o JSON cru do atlas (char_<arte>_atlas_unico.json), sem carregar imagem.
static func problems_of_json(data: Dictionary, cfg: Dictionary) -> Array[String]:
	if str(data.get("schema", "")) != SCHEMA:
		var wrong: Array[String] = ["schema não é %s" % SCHEMA]
		return wrong
	var raw_size: Array = data.get("size", [0, 0])
	var atlas: Dictionary = {
		"size": Vector2(float(raw_size[0]), float(raw_size[1])),
		"animations": parse_animations(data),
	}
	return problems(atlas, cfg)


## As animações do JSON do atlas no formato do ActorSprite ({nome: {lado: [{"region", "origin"}]}}).
static func parse_animations(data: Dictionary) -> Dictionary:
	var out: Dictionary = {}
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
		out[str(animation)] = sides
	return out


## Quantos quadros as fases de uma animação pedem (a soma de "phases"); -1 se ela não tem fases
## (então o tempo vem de fps ou de segundos, e a quantidade de quadros é livre).
static func expected_frames(spec: Dictionary) -> int:
	if not spec.has("phases"):
		return -1
	var total: int = 0
	for part: Variant in spec["phases"]:
		total += int(part)
	return total


static func _count(animations: Dictionary, animation: String, side: String) -> int:
	if not animations.has(animation):
		return 0
	var sides: Dictionary = animations[animation]
	var list: Array = sides.get(side, [])
	return list.size()
