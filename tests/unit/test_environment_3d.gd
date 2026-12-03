extends GutTest
## O ambiente em arte 3D (prova 3, visto do Diretor de Arte em 01/12/2026), sem janela:
##   (a) as peças de assets/art/environment/n1_3d/ têm o MESMO tamanho das de hoje (não mudam a conta de cenário),
##       cada uma tem o mapa de normais em meia resolução, e só o mostrador é peça nova;
##   (b) a chave "art_3d" do kit: ligada, a peça 3D vale; desligada, volta a arte de hoje (e o mostrador some);
##   (c) a peça que não está na pasta 3D vem da pasta do kit, a arte de hoje;
##   (d) a sala da arena (kind "mostrador") recebe o mostrador 3D e a casa dos pesos não;
##   (e) o relevo continua desligado nos dados (o chefe liga só depois da medida do QA Lead).
## Nada de arte do jogo é gravada: o teste só lê arquivos e mexe nos dados em memória (devolvidos no fim).

const KIT: String = "n1"
const DIR_3D: String = "res://assets/art/environment/n1_3d/"
const TODAY_DIRS: Array[String] = ["res://assets/art/environment/n1/", "res://assets/art/environment/"]
const DIAL: String = "mostrador_iv"
const ARENA_ID: String = "mostrador_iv"
const HOUSE_ID: String = "casa_pesos_1"
const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"

var _kit: Dictionary = {}
var _art_3d_was: Variant = null


class FakeInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


func before_each() -> void:
	_kit = (GameData._read(GameData.KITS_PATH)["kits"] as Dictionary)[KIT]
	_art_3d_was = (_kit["art_3d"] as Dictionary)["enabled"]


func after_each() -> void:
	(_kit["art_3d"] as Dictionary)["enabled"] = _art_3d_was
	RoomKit.forget_normals()


func _set_3d(on: bool) -> void:
	(_kit["art_3d"] as Dictionary)["enabled"] = on


func _colors_in_3d() -> Array[String]:
	var found: Array[String] = []
	for file: String in DirAccess.get_files_at(DIR_3D):
		var plain: String = file.trim_suffix(".import")
		if plain.ends_with(".png") and not RoomKit.is_normal_name(plain) and not found.has(plain):
			found.append(plain)
	return found


func _today_path_of(file: String) -> String:
	for dir: String in TODAY_DIRS:
		if ResourceLoader.exists(dir + file):
			return dir + file
	return ""


func _room(room_id: String) -> CombatRoom:
	var room: CombatRoom = (load(ROOM_SCENE) as PackedScene).instantiate()
	room.hero_input_source = FakeInput.new()
	room.room_id = room_id
	add_child_autofree(room)
	room.set_process(false)
	room.world.set_process(false)
	return room


func test_as_pecas_3d_tem_o_tamanho_de_hoje_e_o_mapa_de_normais_em_meia_resolucao() -> void:
	var colors: Array[String] = _colors_in_3d()
	assert_gt(colors.size(), 0, "Regra: a pasta n1_3d tem pelo menos o mostrador da arena.")
	for file: String in colors:
		var piece: Texture2D = load(DIR_3D + file) as Texture2D
		assert_not_null(piece, "%s carrega" % file)
		if piece == null:
			continue
		var today: String = _today_path_of(file)
		if today == "":
			assert_true(file.begins_with("env_%s_%s_" % [KIT, DIAL]), "Regra: só o mostrador é peça nova (%s)." % file)
		else:
			var old: Texture2D = load(today) as Texture2D
			assert_eq(piece.get_size(), old.get_size(), "Regra: %s tem o tamanho da peça de hoje." % file)
		var normal: Texture2D = load(RoomKit.normal_path(DIR_3D + file)) as Texture2D
		assert_not_null(normal, "Regra: %s tem o mapa de normais ao lado." % file)
		if normal != null:
			# Meia resolução, com 1 px de folga por eixo (o lado ímpar arredonda para cima ou para baixo: 239 -> 119 ou 120).
			var half: Vector2 = piece.get_size() / 2.0
			assert_lte(absf(normal.get_width() - half.x), 1.0, "Regra: o mapa de %s é de meia resolução (largura)." % file)
			assert_lte(absf(normal.get_height() - half.y), 1.0, "Regra: o mapa de %s é de meia resolução (altura)." % file)


func test_ligada_a_peca_3d_vale_e_desligada_volta_a_arte_de_hoje() -> void:
	_set_3d(true)
	var on: Texture2D = RoomKit.texture(KIT, DIAL)
	assert_not_null(on, "Regra: com art_3d ligado o mostrador existe.")
	if on != null:
		assert_true(on.resource_path.begins_with(DIR_3D), "Regra: vem da pasta 3D.")
	_set_3d(false)
	assert_null(RoomKit.texture(KIT, DIAL), "Regra: desligado, o mostrador some (a arena fica como era).")
	for file: String in _colors_in_3d():
		var today: String = _today_path_of(file)
		if today == "":
			continue
		var piece_name: String = RoomKit.piece_name(file.get_basename().split("_")[1], load(today) as Texture2D)
		var found: Texture2D = RoomKit.texture(KIT, piece_name)
		if found != null:
			assert_false(found.resource_path.begins_with(DIR_3D), "Regra: desligado, %s volta à arte de hoje." % file)


func test_a_peca_que_nao_esta_na_pasta_3d_vem_da_pasta_do_kit() -> void:
	_set_3d(true)
	var patch: Texture2D = RoomKit.texture(KIT, "piso_madeira_tile")
	assert_not_null(patch, "Regra: a peça do kit existe.")
	if patch != null:
		assert_false(patch.resource_path.begins_with(DIR_3D), "Regra: a peça fora da pasta 3D é a de hoje.")


func test_o_kit_sem_pasta_3d_nao_muda() -> void:
	assert_eq(GameData.kit_links("torre01").get("art_3d_dir"), "", "Regra: o kit base não tem pasta 3D.")
	_set_3d(true)
	assert_eq(GameData.kit_links(KIT).get("art_3d_dir"), "n1_3d/", "Regra: o n1 lê a pasta dos dados.")
	_set_3d(false)
	assert_eq(GameData.kit_links(KIT).get("art_3d_dir"), "", "Regra: desligado vira texto vazio.")


func test_a_arena_recebe_o_mostrador_3d_e_a_casa_dos_pesos_nao() -> void:
	_set_3d(true)
	var arena: CombatRoom = _room(ARENA_ID)
	var dial: Node = arena.find_child("MostradorIV3D", true, false)
	assert_not_null(dial, "Regra: a arena tem o mostrador 3D.")
	if dial != null:
		var polygon: Polygon2D = dial as Polygon2D
		assert_eq(polygon.texture_repeat, CanvasItem.TEXTURE_REPEAT_DISABLED, "Regra: o mostrador não repete.")
		assert_eq(polygon.polygon.size(), 4, "Regra: um quadrado no chão.")
	var house: CombatRoom = _room(HOUSE_ID)
	assert_null(house.find_child("MostradorIV3D", true, false), "Regra: a casa dos pesos não tem o mostrador.")


func test_sem_a_peca_a_arena_fica_como_era() -> void:
	_set_3d(false)
	var arena: CombatRoom = _room(ARENA_ID)
	assert_null(arena.find_child("MostradorIV3D", true, false), "Regra: com a arte 3D desligada não sai mostrador.")


func test_o_relevo_segue_desligado_nos_dados() -> void:
	var relief: Dictionary = (GameData._read(GameData.KITS_PATH)["kits"] as Dictionary)["torre01"]["relief"]
	assert_false(bool(relief["enabled"]), "Regra: o relevo entra desligado até o QA Lead medir o custo (decisão do chefe, 01/12).")


func test_piece_paths_acha_o_arquivo_sem_carregar_e_segue_a_chave() -> void:
	_set_3d(true)
	var paths: Array[String] = RoomKit.piece_paths(KIT, DIAL)
	assert_eq(paths.size(), 1, "Regra: uma peça só para o mostrador.")
	if paths.size() == 1:
		assert_true(paths[0].begins_with(DIR_3D), "Regra: o caminho é o da pasta 3D.")
		assert_eq(paths[0], RoomKit.texture(KIT, DIAL).resource_path, "Regra: o mesmo arquivo que texture() carrega.")
	_set_3d(false)
	assert_eq(RoomKit.piece_paths(KIT, DIAL).size(), 0, "Regra: desligada a arte 3D, não há peça para pedir.")
	assert_gt(RoomKit.piece_paths(KIT, "piso_madeira_tile").size(), 0, "Regra: peça de hoje segue achada.")


func test_a_torre_com_o_vigia_pede_o_mostrador_em_segundo_plano_antes_da_arena() -> void:
	_set_3d(true)
	var run: TowerRun = TowerRun.new()
	run.tower_name = "vigia"
	run.hero_input_source = FakeInput.new()
	add_child_autofree(run)
	run.set_process(false)
	run.start(5)
	run.room.room_cleared.emit(run.room._stats())
	var wanted: String = RoomKit.piece_paths(KIT, DIAL)[0]
	assert_true(run._requested.has(wanted), "Regra: no andar 6 a torre já pede o mostrador da arena do andar 7 (corte do jam).")
	var first: TowerRun = TowerRun.new()
	first.hero_input_source = FakeInput.new()
	add_child_autofree(first)
	first.set_process(false)
	first.start(0)
	first.room.room_cleared.emit(first.room._stats())
	assert_false(first._requested.has(wanted), "Regra: nos outros andares o mostrador não é pedido.")


func _scenery(room_id: String) -> RoomScenery:
	var cfg: Dictionary = GameData.room(room_id)
	var scenery: RoomScenery = RoomScenery.new()
	scenery.setup(cfg, GameData.vec2(cfg, "size_u"), 1)
	autofree(scenery)
	return scenery


func test_com_o_relevo_desligado_a_arte_3d_nao_cria_material_nem_carrega_mapa() -> void:
	var relief: Dictionary = (GameData._read(GameData.KITS_PATH)["kits"] as Dictionary)["torre01"]["relief"]
	assert_false(bool(relief["enabled"]), "Regra: o relevo vem desligado.")
	_set_3d(true)
	RoomKit.forget_normals()
	var scenery: RoomScenery = _scenery(HOUSE_ID)
	assert_false(scenery.relief_enabled(), "Regra: sem relevo, nenhum objeto de relevo.")
	assert_null(scenery.relief(), "Regra: nem material novo.")
	assert_true(RoomKit._normals.is_empty(), "Regra: com o relevo desligado nenhum mapa de normais é carregado (as peças 3D só levam o mapa no pacote).")


func test_com_o_relevo_ligado_o_piso_3d_ganha_material_com_o_mapa_de_verdade() -> void:
	var relief: Dictionary = (GameData._read(GameData.KITS_PATH)["kits"] as Dictionary)["torre01"]["relief"]
	var was: bool = bool(relief["enabled"])
	relief["enabled"] = true
	_set_3d(true)
	RoomKit.forget_normals()
	var scenery: RoomScenery = _scenery(HOUSE_ID)
	var made: int = scenery.relief().material_count() if scenery.relief() != null else -1
	relief["enabled"] = was
	assert_gt(made, 0, "Regra: ligado o relevo, o piso 3D (que tem mapa) ganha material.")
