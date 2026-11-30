class_name GameData
extends RefCounted
## Leitura dos arquivos de dados de assets/data/ (JSON).

const HERO_PATH: String = "res://assets/data/combat_hero.json"
const ENEMIES_PATH: String = "res://assets/data/combat_enemies.json"
const ROOMS_PATH: String = "res://assets/data/combat_rooms.json"
const KITS_PATH: String = "res://assets/data/scenery_kits.json"
const ACTOR_SPRITES_PATH: String = "res://assets/data/actor_sprites.json"


# Cada arquivo é lido e interpretado uma vez só: montar uma sala consulta os
# mesmos arquivos várias vezes, e interpretar de novo custava perto de 1 ms cada.
static var _parsed: Dictionary = {}


## Lê um arquivo JSON cujo topo é um objeto. Devolve {} e registra erro se falhar.
## Quem chama recebe uma cópia: pode mexer nela sem estragar a leitura dos outros.
static func load_json(path: String) -> Dictionary:
	return _read(path).duplicate(true)


# O conteúdo do arquivo, guardado depois da primeira leitura. Só para ler: quem
# devolve um pedaço dele para fora copia antes.
static func _read(path: String) -> Dictionary:
	if _parsed.has(path):
		var known: Dictionary = _parsed[path]
		return known
	if not FileAccess.file_exists(path):
		push_error("GameData: arquivo não encontrado: %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("GameData: JSON inválido em %s" % path)
		return {}
	var data: Dictionary = parsed
	_parsed[path] = data
	return data


## Número de um dicionário de dados, com valor padrão.
static func num(data: Dictionary, key: String, fallback: float = 0.0) -> float:
	return float(data.get(key, fallback))


## Par [x, y] de um dicionário de dados como Vector2.
static func vec2(data: Dictionary, key: String, fallback: Vector2 = Vector2.ZERO) -> Vector2:
	return pair(data.get(key, null), fallback)


## Lista [x, y] como Vector2.
static func pair(value: Variant, fallback: Vector2 = Vector2.ZERO) -> Vector2:
	if value is Array:
		var list: Array = value
		if list.size() >= 2:
			return Vector2(float(list[0]), float(list[1]))
	return fallback


## Retângulo [x, y, largura, fundo] de um dicionário de dados como Rect2.
static func rect(data: Dictionary, key: String, fallback: Rect2 = Rect2()) -> Rect2:
	var value: Variant = data.get(key, null)
	if value is Array:
		var list: Array = value
		if list.size() >= 4:
			return Rect2(float(list[0]), float(list[1]), float(list[2]), float(list[3]))
	return fallback


## A sala de combat_rooms.json com a chave dada, já com os valores de "defaults".
static func room(room_id: String) -> Dictionary:
	var all: Dictionary = _read(ROOMS_PATH)
	var rooms: Dictionary = all.get("rooms", {})
	if not rooms.has(room_id):
		push_error("GameData: sala desconhecida: %s" % room_id)
		return with_room_defaults({})
	var cfg: Dictionary = rooms[room_id]
	return merged(all.get("defaults", {}), cfg)


## O kit de cenário de scenery_kits.json com a chave dada, já com os valores de
## "defaults". Kit desconhecido devolve só os "defaults".
static func scenery_kit(kit: String) -> Dictionary:
	var all: Dictionary = _read(KITS_PATH)
	var kits: Dictionary = all.get("kits", {})
	var cfg: Dictionary = kits.get(kit, {})
	return merged(all.get("defaults", {}), cfg)


## Como a arte de um personagem entra (actor_sprites.json): quadro, pivô e
## animações. Vazio se o personagem não está lá.
static func actor_sprite(actor_id: String) -> Dictionary:
	var all: Dictionary = _read(ACTOR_SPRITES_PATH)
	var actors: Dictionary = all.get("actors", {})
	var cfg: Dictionary = actors.get(actor_id, {})
	return cfg.duplicate(true)


## Arte da cena de subida: a chave "shaft" de scenery_kits.json.
static func shaft() -> Dictionary:
	var all: Dictionary = _read(KITS_PATH)
	var cfg: Dictionary = all.get("shaft", {})
	return cfg.duplicate(true)


## Acabamento final da imagem (vinheta e ajuste de cor): a chave "screen" de
## scenery_kits.json.
static func screen_finish() -> Dictionary:
	var all: Dictionary = _read(KITS_PATH)
	var cfg: Dictionary = all.get("screen", {})
	return cfg.duplicate(true)


## Uma sala montada à mão (testes) com os valores de "defaults" por baixo.
static func with_room_defaults(cfg: Dictionary) -> Dictionary:
	var all: Dictionary = _read(ROOMS_PATH)
	return merged(all.get("defaults", {}), cfg)


## O bloco "tower" de combat_rooms.json: ordem dos andares e números da subida.
static func tower() -> Dictionary:
	var all: Dictionary = _read(ROOMS_PATH)
	var cfg: Dictionary = all.get("tower", {})
	return cfg.duplicate(true)


## Cópia de base com os valores de over por cima; dicionários dentro de
## dicionários são juntados chave a chave.
static func merged(base: Dictionary, over: Dictionary) -> Dictionary:
	var result: Dictionary = base.duplicate(true)
	for key: Variant in over:
		var value: Variant = over[key]
		if value is Dictionary and result.get(key, null) is Dictionary:
			var inner_base: Dictionary = result[key]
			var inner_over: Dictionary = value
			result[key] = merged(inner_base, inner_over)
		elif value is Dictionary or value is Array:
			result[key] = value.duplicate(true)
		else:
			result[key] = value
	return result
