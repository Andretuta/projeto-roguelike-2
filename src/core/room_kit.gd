class_name RoomKit
extends RefCounted
## Acha as peças de arte do cenário pelo nome do arquivo, na regra de
## design/direcao-de-arte.md, seção 5: "env_<kit>_<peça>...png" em
## assets/art/environment/. Peça provisória leva "_ph" no fim do nome; quando a
## definitiva chega com o nome da spec, ela passa a valer sozinha, sem mudar o
## código. Se a peça não existe, quem pediu desenha o placeholder da engine.
##
## Kit com "base" (ADR-0005, item 5): a peça é procurada no kit, depois no kit base, e
## cada procura olha primeiro a pasta do kit ("art_dir" em scenery_kits.json, dentro
## de assets/art/environment/) e depois a pasta geral. É assim que o nível 1 usa as
## peças do salão trocadas de cor, que têm o mesmo nome das originais, sem tocar nelas.
##
## Mapas de normais (relevo de luz, 01/12/2026, combinado com o [2] Artista Técnico): o mapa de uma
## peça mora na pasta da cor, com "_n" antes do trecho de tamanho da COR, mesmo que o mapa tenha meia
## resolução: "env_n1_peso_grande_224x239.png" -> "env_n1_peso_grande_n_224x239.png" (como os bonecos,
## ActorSprite). Esses arquivos NÃO são variação de cor: a busca de peças os pula (is_normal_name),
## senão o mapa entraria no jogo como piso ou parede (achado da prova 1: +20 MB). Quem os quer pede
## normal_for(cor), ou pede a peça com o nome terminado em "_n" (as engrenagens da parede, WallMachine).

const ART_DIR: String = "res://assets/art/environment/"

static var _files: Dictionary = {}
static var _cache: Dictionary = {}
static var _normal_name: RegEx = null
# Mapas de normais já achados: caminho da cor -> Texture2D (ou null, que também vale como "não tem").
static var _normals: Dictionary = {}


## A melhor textura da peça de um kit (por exemplo kit "torre01", peça
## "piso_tile"). null se não existe nenhuma.
static func texture(kit: String, piece: String) -> Texture2D:
	for owner: String in _chain(kit):
		var all: Array[Texture2D] = _find_in_kit(kit, "env_%s_%s" % [owner, piece])
		if all.is_empty():
			continue
		# A peça exata é a que tem o tamanho logo depois do nome ("parede_janela_256x512"),
		# não uma variação dela ("parede_janela_vao_256x512").
		for found: Texture2D in all:
			if piece_name(owner, found) == piece:
				return found
		return all[0]
	return null


## Todas as variações da peça de um kit, a definitiva primeiro. Se existe alguma
## definitiva (sem "_ph"), as provisórias ficam de fora.
static func textures(kit: String, piece: String) -> Array[Texture2D]:
	for owner: String in _chain(kit):
		var all: Array[Texture2D] = _find_in_kit(kit, "env_%s_%s" % [owner, piece])
		if not all.is_empty():
			return all
	var none: Array[Texture2D] = []
	return none


## Textura que não é de um kit, pelo começo do nome (por exemplo
## "env_fundo_torre_longe"). null se não existe. Com "kit", olha primeiro a pasta
## desse kit (os objetos em pé, como "env_caixote_torre01", têm o kit no nome do
## arquivo, mesmo no kit que herda).
static func shared(prefix: String, kit: String = "") -> Texture2D:
	var all: Array[Texture2D] = _find_in_kit(kit, prefix)
	return all[0] if not all.is_empty() else null


## Verdadeiro se o arquivo é um mapa de normais de peça: o nome, sem a extensão, termina em
## "_n_<tamanho>" (com "_ph" opcional no fim): "env_torre01_piso_b_tile_n_1024.png".
static func is_normal_name(file: String) -> bool:
	if _normal_name == null:
		_normal_name = RegEx.create_from_string("_n_[0-9]+(x[0-9]+)?(_ph)?$")
	return _normal_name.search(file.get_basename()) != null


## O mapa de normais da peça de cor dada, ou null se ela não tem. Procura na mesma pasta da cor pelo nome
## com "_n" antes do trecho de tamanho. set_normal() vale antes (testes e sondas).
static func normal_for(color: Texture2D) -> Texture2D:
	if color == null or color.resource_path == "":
		return null
	var key: String = color.resource_path
	if _normals.has(key):
		return _normals[key]
	var found: Texture2D = null
	var path: String = normal_path(key)
	if path != "" and ResourceLoader.exists(path):
		found = load(path) as Texture2D
	_normals[key] = found
	return found


## O caminho que o mapa de normais da cor dada teria ("" se o nome da cor não tem trecho de tamanho).
static func normal_path(color_path: String) -> String:
	var parts: PackedStringArray = color_path.get_file().get_basename().split("_")
	for index: int in parts.size():
		if parts[index].left(1).is_valid_int():
			parts.insert(index, "n")
			return color_path.get_base_dir() + "/" + "_".join(parts) + "." + color_path.get_extension()
	return ""


## Põe um mapa de normais à mão para a cor dada (testes e sondas, sem arquivo na pasta de arte).
static func set_normal(color_path: String, normal: Texture2D) -> void:
	_normals[color_path] = normal


## Esquece os mapas achados e os postos à mão.
static func forget_normals() -> void:
	_normals.clear()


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


# O kit e, na ordem, os kits de que ele herda ("base"). Sem base, só o kit.
static func _chain(kit: String) -> Array[String]:
	var chain: Array[String] = [kit]
	var current: String = kit
	while chain.size() < 4:
		var base: String = str(GameData.kit_links(current).get("base", ""))
		if base == "" or base in chain:
			break
		chain.append(base)
		current = base
	return chain


# Pasta das peças do kit; a geral se ele não tem pasta própria.
static func _art_dir(kit: String) -> String:
	if kit == "":
		return ART_DIR
	var folder: String = str(GameData.kit_links(kit).get("art_dir", ""))
	return ART_DIR + folder if folder != "" else ART_DIR


## Os caminhos dos arquivos que texture(kit, piece) carregaria, SEM carregar (para pedir a carga em segundo
## plano antes de a sala existir). Vazio se a peça não existe.
static func piece_paths(kit: String, piece: String) -> Array[String]:
	var paths: Array[String] = []
	for owner: String in _chain(kit):
		var prefix: String = "env_%s_%s" % [owner, piece]
		var dir_3d: String = _art_dir_3d(kit)
		var from: String = dir_3d
		var names: Array[String] = []
		if dir_3d != "":
			names = _matching_names(prefix, dir_3d)
		if names.is_empty():
			from = _art_dir(kit)
			names = _matching_names(prefix, from)
			if names.is_empty() and from != ART_DIR:
				from = ART_DIR
				names = _matching_names(prefix, from)
		for file: String in names:
			paths.append(from + file)
		if not paths.is_empty():
			return paths
	return paths


# A pasta das peças 3D do kit (ambiente em 3D, prova 3, 01/12/2026): "art_3d" em scenery_kits.json
# ("enabled" e "dir"). "" se o kit não tem pasta 3D ou ela está desligada.
static func _art_dir_3d(kit: String) -> String:
	if kit == "":
		return ""
	var folder: String = str(GameData.kit_links(kit).get("art_3d_dir", ""))
	return ART_DIR + folder if folder != "" else ""


# As texturas que começam com prefix para este kit: as da pasta 3D primeiro; a peça que não está lá
# volta para a pasta do kit e para a geral, a arte de hoje. Desligar "art_3d" (ou tirar o arquivo) devolve a
# arte de hoje sem mexer em código. Os mapas de normais seguem a cor (normal_for lê a pasta da cor).
static func _find_in_kit(kit: String, prefix: String) -> Array[Texture2D]:
	var dir_3d: String = _art_dir_3d(kit)
	if dir_3d != "":
		var key: String = "3d|" + dir_3d + "|" + prefix
		if not _cache.has(key):
			_cache[key] = _load_matching(prefix, dir_3d)
		var from_3d: Array[Texture2D] = _cache[key]
		if not from_3d.is_empty():
			return from_3d
	return _find(prefix, _art_dir(kit))


# As texturas que começam com prefix: as da pasta dir; se não há nenhuma lá, as da
# pasta geral.
static func _find(prefix: String, dir: String = ART_DIR) -> Array[Texture2D]:
	var key: String = dir + "|" + prefix
	if _cache.has(key):
		var cached: Array[Texture2D] = _cache[key]
		return cached
	var found: Array[Texture2D] = _load_matching(prefix, dir)
	if found.is_empty() and dir != ART_DIR:
		found = _load_matching(prefix, ART_DIR)
	_cache[key] = found
	return found


static func _load_matching(prefix: String, dir: String) -> Array[Texture2D]:
	var found: Array[Texture2D] = []
	for file: String in _matching_names(prefix, dir):
		var loaded: Texture2D = load(dir + file) as Texture2D
		if loaded != null:
			found.append(loaded)
	return found


# Os nomes de arquivo da pasta que valem para o prefixo (a definitiva primeiro; sem ela, as provisórias).
static func _matching_names(prefix: String, dir: String) -> Array[String]:
	var final_names: Array[String] = []
	var draft_names: Array[String] = []
	# Mapa de normais só quando a peça pedida é o próprio mapa (nome terminado em "_n").
	var wants_normal: bool = prefix.ends_with("_n")
	for file: String in _list(dir):
		if not file.begins_with(prefix):
			continue
		if not wants_normal and is_normal_name(file):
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
	return names


# Nomes dos .png da pasta. No jogo exportado só aparecem os ".import".
static func _list(dir: String) -> PackedStringArray:
	if _files.has(dir):
		return _files[dir]
	var names: PackedStringArray = PackedStringArray()
	var seen: Dictionary = {}
	for file: String in DirAccess.get_files_at(dir):
		var plain: String = file.trim_suffix(".import").trim_suffix(".remap")
		if plain.ends_with(".png") and not seen.has(plain):
			seen[plain] = true
			names.append(plain)
	_files[dir] = names
	return names
