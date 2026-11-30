class_name RoomKit
extends RefCounted
## Acha as peças de arte do cenário pelo nome do arquivo, na regra de
## design/direcao-de-arte.md, seção 5: "env_<kit>_<peça>...png" em
## assets/art/environment/. Peça provisória leva "_ph" no fim do nome; quando a
## definitiva chega com o nome da spec, ela passa a valer sozinha, sem mudar o
## código. Se a peça não existe, quem pediu desenha o placeholder da engine.

const ART_DIR: String = "res://assets/art/environment/"

static var _files: PackedStringArray = PackedStringArray()
static var _listed: bool = false
static var _cache: Dictionary = {}


## A melhor textura da peça de um kit (por exemplo kit "torre01", peça
## "piso_tile"). null se não existe nenhuma.
static func texture(kit: String, piece: String) -> Texture2D:
	var all: Array[Texture2D] = textures(kit, piece)
	if all.is_empty():
		return null
	# A peça exata é a que tem o tamanho logo depois do nome ("parede_janela_256x512"),
	# não uma variação dela ("parede_janela_vao_256x512").
	for found: Texture2D in all:
		if piece_name(kit, found) == piece:
			return found
	return all[0]


## Todas as variações da peça de um kit, a definitiva primeiro. Se existe alguma
## definitiva (sem "_ph"), as provisórias ficam de fora.
static func textures(kit: String, piece: String) -> Array[Texture2D]:
	return _find("env_%s_%s" % [kit, piece])


## Textura que não é de um kit, pelo começo do nome (por exemplo
## "env_fundo_torre_longe"). null se não existe.
static func shared(prefix: String) -> Texture2D:
	var all: Array[Texture2D] = _find(prefix)
	return all[0] if not all.is_empty() else null


## Nome da peça de uma textura do kit, sem o kit, o tamanho e o "_ph": por
## exemplo "parede_tile_b" para "env_torre01_parede_tile_b_1536x256_ph.png".
static func piece_name(kit: String, piece_texture: Texture2D) -> String:
	var parts: PackedStringArray = piece_texture.resource_path.get_file().get_basename() 			.trim_prefix("env_%s_" % kit).split("_")
	var kept: PackedStringArray = PackedStringArray()
	for part: String in parts:
		if part.left(1).is_valid_int():
			break
		kept.append(part)
	return "_".join(kept)


static func _find(prefix: String) -> Array[Texture2D]:
	if _cache.has(prefix):
		var cached: Array[Texture2D] = _cache[prefix]
		return cached
	var final_names: Array[String] = []
	var draft_names: Array[String] = []
	for file: String in _list():
		if not file.begins_with(prefix):
			continue
		# "piso_tile" não pode casar com "piso_tile_b...": depois do nome da peça só
		# vêm variação, tamanho e "_ph".
		var rest: String = file.trim_prefix(prefix)
		if not (rest.begins_with("_") or rest.begins_with(".")):
			continue
		if file.get_basename().ends_with("_ph"):
			draft_names.append(file)
		else:
			final_names.append(file)
	var names: Array[String] = final_names if not final_names.is_empty() else draft_names
	names.sort()
	var found: Array[Texture2D] = []
	for file: String in names:
		var loaded: Texture2D = load(ART_DIR + file) as Texture2D
		if loaded != null:
			found.append(loaded)
	_cache[prefix] = found
	return found


# Nomes dos .png da pasta. No jogo exportado só aparecem os ".import".
static func _list() -> PackedStringArray:
	if _listed:
		return _files
	_listed = true
	var seen: Dictionary = {}
	for file: String in DirAccess.get_files_at(ART_DIR):
		var plain: String = file.trim_suffix(".import").trim_suffix(".remap")
		if plain.ends_with(".png") and not seen.has(plain):
			seen[plain] = true
			_files.append(plain)
	return _files
