class_name MarkSheet
extends RefCounted
## Folha de riscos de contagem da Casa dos Pesos (nível 1): junta, uma vez, na
## montagem da sala, muitos grupos de cinco riscos soltos numa textura só. A parede
## usa essa textura como um enfeite (1 peça do orçamento) em vez de 50 e tantos.
##
## Os grupos são as peças `decal_riscos_a` a `h` do kit, postos numa grade solta
## (colunas x linhas, com um sorteio de posição e de peça que repete o mesmo
## resultado a cada montagem, pela semente dos dados). Embaixo, uma fileira dos
## riscos frescos (`decal_risco_fresco_a` a `e`): o risco que nasce a cada tentativa.
## Números em scenery_kits.json, no enfeite da parede (chave "marks"):
##   groups, fresh      nomes das peças (RoomKit.texture)
##   cols, rows         grade dos grupos
##   step_px            [passo x, passo y] da grade, em px
##   jitter_px          [x, y] do sorteio de posição, em px (para mais e para menos)
##   fresh_count        quantos riscos frescos
##   fresh_step_px      passo dos riscos frescos, em px
##   fresh_gap_px       espaço entre a grade e a fileira dos frescos, em px
##   seed               semente do sorteio
##
## A folha pronta fica guardada (pelo kit e pelos números), porque montar custa uns
## 4 ms e a sala é montada de novo a cada recomeço.

static var _cache: Dictionary = {}


## A folha pronta, ou null se faltar alguma peça. Com cached falso, monta de novo
## (os testes).
static func compose(kit: String, cfg: Dictionary, cached: bool = true) -> ImageTexture:
	var key: String = kit + "|" + JSON.stringify(cfg)
	if cached and _cache.has(key):
		return _cache[key]
	var groups: Array[Image] = _images(kit, cfg.get("groups", []))
	if groups.is_empty():
		return null
	var fresh: Array[Image] = _images(kit, cfg.get("fresh", []))
	var cols: int = maxi(1, int(GameData.num(cfg, "cols", 9.0)))
	var rows: int = maxi(1, int(GameData.num(cfg, "rows", 6.0)))
	var step: Vector2 = GameData.vec2(cfg, "step_px", Vector2(70.0, 62.0))
	var jitter: Vector2 = GameData.vec2(cfg, "jitter_px", Vector2(6.0, 5.0))
	var fresh_count: int = int(GameData.num(cfg, "fresh_count", 0.0)) if not fresh.is_empty() else 0
	var fresh_step: float = GameData.num(cfg, "fresh_step_px", 75.0)
	var gap: float = GameData.num(cfg, "fresh_gap_px", 8.0)
	var group_size: Vector2i = _largest(groups)
	var fresh_size: Vector2i = _largest(fresh) if fresh_count > 0 else Vector2i.ZERO
	var margin: Vector2 = jitter.ceil()
	var width: int = int(margin.x * 2.0 + step.x * float(cols - 1)) + group_size.x
	var fresh_width: int = int(margin.x * 2.0 + fresh_step * float(fresh_count - 1)) + fresh_size.x
	var height: int = int(margin.y * 2.0 + step.y * float(rows - 1)) + group_size.y
	var fresh_top: int = height + int(gap)
	if fresh_count > 0:
		height = fresh_top + fresh_size.y + int(margin.y)
	var sheet: Image = Image.create_empty(maxi(width, fresh_width), height, false, Image.FORMAT_RGBA8)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = int(GameData.num(cfg, "seed", 1.0))
	for row: int in rows:
		for col: int in cols:
			var piece: Image = groups[random.randi() % groups.size()]
			var at: Vector2 = margin + Vector2(step.x * float(col), step.y * float(row)) \
					+ Vector2(random.randf_range(-jitter.x, jitter.x), random.randf_range(-jitter.y, jitter.y))
			sheet.blend_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()), Vector2i(at))
	for index: int in fresh_count:
		var piece: Image = fresh[index % fresh.size()]
		var at: Vector2 = Vector2(margin.x + fresh_step * float(index),
				float(fresh_top) + random.randf_range(0.0, margin.y))
		sheet.blend_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()), Vector2i(at))
	sheet.generate_mipmaps()
	var texture: ImageTexture = ImageTexture.create_from_image(sheet)
	_cache[key] = texture
	return texture


# As peças pelo nome, já como imagens RGBA8 (as que faltam ficam de fora).
static func _images(kit: String, names: Array) -> Array[Image]:
	var found: Array[Image] = []
	for value: Variant in names:
		var texture: Texture2D = RoomKit.texture(kit, str(value))
		if texture == null:
			continue
		var image: Image = texture.get_image()
		if image == null:
			continue
		if image.is_compressed():
			image.decompress()
		image.convert(Image.FORMAT_RGBA8)
		found.append(image)
	return found


static func _largest(images: Array[Image]) -> Vector2i:
	var largest: Vector2i = Vector2i.ZERO
	for image: Image in images:
		largest = Vector2i(maxi(largest.x, image.get_width()), maxi(largest.y, image.get_height()))
	return largest
