class_name GameData
extends RefCounted
## Leitura dos arquivos de dados de assets/data/ (JSON).

const HERO_PATH: String = "res://assets/data/combat_hero.json"
const ENEMIES_PATH: String = "res://assets/data/combat_enemies.json"
const ROOMS_PATH: String = "res://assets/data/combat_rooms.json"
const KITS_PATH: String = "res://assets/data/scenery_kits.json"
const ACTOR_SPRITES_PATH: String = "res://assets/data/actor_sprites.json"
const AUDIO_PATH: String = "res://assets/data/audio_events.json"
const JAM_PATH: String = "res://assets/data/jam.json"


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
## Uma sala com "mold" herda tudo da sala-molde e só diz o que muda (as salas 2 a 4
## do jam saem da casa_pesos_1): dicionários juntados chave a chave, listas e
## números da sala valem no lugar. O "_comment" do molde não passa.
static func room(room_id: String) -> Dictionary:
	var all: Dictionary = _read(ROOMS_PATH)
	var rooms: Dictionary = all.get("rooms", {})
	if not rooms.has(room_id):
		push_error("GameData: sala desconhecida: %s" % room_id)
		return with_room_defaults({})
	return merged(all.get("defaults", {}), _room_with_mold(rooms, room_id, 0))


static func _room_with_mold(rooms: Dictionary, room_id: String, depth: int) -> Dictionary:
	var cfg: Dictionary = rooms[room_id]
	var mold: String = str(cfg.get("mold", ""))
	if mold == "" or mold == room_id or not rooms.has(mold) or depth >= 4:
		return cfg
	var base: Dictionary = _room_with_mold(rooms, mold, depth + 1).duplicate(true)
	base.erase("_comment")
	return merged(base, cfg)


## O kit de cenário de scenery_kits.json com a chave dada, já com os valores de
## "defaults". Kit desconhecido devolve só os "defaults". Um kit com a chave "base"
## (ADR-0005, item 5) herda tudo do kit base e só diz o que muda: os dicionários são
## juntados chave a chave, as listas e os números do kit valem no lugar.
static func scenery_kit(kit: String) -> Dictionary:
	var all: Dictionary = _read(KITS_PATH)
	var kits: Dictionary = all.get("kits", {})
	var cfg: Dictionary = kits.get(kit, {})
	var base: String = str(cfg.get("base", ""))
	if base != "" and base != kit and kits.has(base):
		return merged(scenery_kit(base), cfg)
	return merged(all.get("defaults", {}), cfg)


## De que kit um kit herda e em que pasta (dentro de assets/art/environment/) ficam as
## peças dele que têm o mesmo nome das do kit base: {"base": "torre01", "art_dir":
## "n1/"}. Chaves vazias se o kit não herda de ninguém. RoomKit usa para achar as peças.
static func kit_links(kit: String) -> Dictionary:
	var kits: Dictionary = _read(KITS_PATH).get("kits", {})
	var cfg: Dictionary = kits.get(kit, {})
	# "art_3d" (ambiente em 3D, 01/12/2026): pasta das peças 3D do kit; "" se o kit não tem ou está desligada.
	var art_3d: Dictionary = cfg.get("art_3d", {})
	var dir_3d: String = str(art_3d.get("dir", "")) if bool(art_3d.get("enabled", false)) else ""
	return {"base": str(cfg.get("base", "")), "art_dir": str(cfg.get("art_dir", "")), "art_3d_dir": dir_3d}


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


## Eventos, barramentos e música: assets/data/audio_events.json (dono: Diretor de Áudio).
static func audio() -> Dictionary:
	return load_json(AUDIO_PATH)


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


## Verdadeiro se combat_rooms.json tem a sala com esse nome.
static func has_room(room_id: String) -> bool:
	var rooms: Dictionary = _read(ROOMS_PATH).get("rooms", {})
	return rooms.has(room_id)


## Os nomes de todas as salas de combat_rooms.json.
static func room_ids() -> Array[String]:
	var ids: Array[String] = []
	var rooms: Dictionary = _read(ROOMS_PATH).get("rooms", {})
	for key: Variant in rooms.keys():
		ids.append(str(key))
	return ids


## O bloco "tower" de combat_rooms.json (cópia): ordem dos andares e números da subida.
## Com variant (ex.: "salao"), o que "tower.variants.<variant>" diz vale por cima:
## a torre do jogo é a do jam; a do salão fica para os testes (--torre=salao).
static func tower(variant: String = "") -> Dictionary:
	var all: Dictionary = _read(ROOMS_PATH)
	var cfg: Dictionary = (all.get("tower", {}) as Dictionary).duplicate(true)
	var variants: Dictionary = cfg.get("variants", {})
	cfg.erase("variants")
	if variant != "" and variants.has(variant):
		return merged(cfg, variants[variant])
	if variant != "":
		push_error("GameData: torre desconhecida: %s (há: %s)" % [variant, ", ".join(variants.keys())])
	return cfg


## Os nomes das torres além da do jogo (tower.variants).
static func tower_variants() -> Array[String]:
	var names: Array[String] = []
	var variants: Dictionary = (_read(ROOMS_PATH).get("tower", {}) as Dictionary).get("variants", {})
	for key: Variant in variants.keys():
		names.append(str(key))
	return names


## Regras do jam (assets/data/jam.json): dia de partida, misericórdia, recomeço.
static func jam() -> Dictionary:
	return load_json(JAM_PATH)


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
