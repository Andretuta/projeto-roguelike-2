extends GutTest
## O relevo de luz do cenário (01/12/2026, Programador Líder; pedido do chefe 6ffde6c2), sem janela:
##   (a) RoomKit: mapa "_n_<tamanho>" não vira variação de cor, mas a peça pedida com "_n" o acha;
##       normal_for acha o par da cor e aceita mapa posto à mão;
##   (b) SceneryRelief nasce nulo com o relevo desligado (o padrão dos dados) e só dá material à peça que tem mapa;
##   (c) as luzes entram empacotadas no quadro de cada superfície (chão, parede gx, parede gy, em pé), o alcance é
##       medido no chão, só as mais fortes entram (max_lights) e a luz-chave segue o quadro;
##   (d) a luz do herói só vale se ligada nos dados;
##   (e) RoomScenery de verdade: desligado = nada muda; ligado + mapa posto à mão = o chão ganha material.

const ROOM_ID: String = "casa_pesos_1"
const COLOR_PATH: String = "res://tests/fake_peca_64x64.png"
const WHITE_LIGHT: Color = Color(1.0, 1.0, 1.0)

var _kit_relief: Dictionary = {}
var _was_enabled: bool = false
var _art_3d: Dictionary = {}
var _art_3d_was: bool = false


func before_each() -> void:
	RoomKit.forget_normals()
	_kit_relief = ((GameData._read(GameData.KITS_PATH)["kits"] as Dictionary)["torre01"] as Dictionary)["relief"]
	_was_enabled = bool(_kit_relief["enabled"])
	# A arte 3D do n1 (n1_3d/) já traz mapas de normais; os testes de "sem mapa" ligam e desligam a chave por conta.
	_art_3d = ((GameData._read(GameData.KITS_PATH)["kits"] as Dictionary)["n1"] as Dictionary)["art_3d"]
	_art_3d_was = bool(_art_3d["enabled"])


func after_each() -> void:
	# Os dados lidos ficam guardados na memória: devolve o que o teste mexeu.
	_kit_relief["enabled"] = _was_enabled
	_art_3d["enabled"] = _art_3d_was
	RoomKit.forget_normals()


# Uma textura de cor de mentira com o caminho dado, e o par de normais dela posto à mão.
func _color_with_normal(path: String = COLOR_PATH) -> Texture2D:
	var color: ImageTexture = ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8))
	color.take_over_path(path)
	autofree(color)
	var normal: ImageTexture = ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8))
	RoomKit.set_normal(path, normal)
	return color


func _plain_color(path: String) -> Texture2D:
	var color: ImageTexture = ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8))
	color.take_over_path(path)
	autofree(color)
	return color


# O bloco "relief" do kit com o que o teste quer mudar, ligado.
func _cfg(extra: Dictionary = {}) -> Dictionary:
	var cfg: Dictionary = (_kit_relief as Dictionary).duplicate(true)
	cfg["enabled"] = true
	for key: Variant in extra.keys():
		cfg[key] = extra[key]
	return cfg


func _relief(extra: Dictionary = {}) -> SceneryRelief:
	return SceneryRelief.from_kit({"relief": _cfg(extra)})


func _light(at: Vector2, power: float) -> Dictionary:
	return {"at": at, "height_px": 300.0, "radius_u": 5.0, "power": power, "color": WHITE_LIGHT}


func _param(material: ShaderMaterial, name: String) -> Variant:
	return material.get_shader_parameter(name)


# --- (a) RoomKit -----------------------------------------------------------------------------------------

func test_normal_file_names_are_recognized() -> void:
	assert_true(RoomKit.is_normal_name("env_torre01_piso_b_tile_n_1024.png"))
	assert_true(RoomKit.is_normal_name("env_n1_parede_vigas_tile_n_1152x1152.png"))
	assert_true(RoomKit.is_normal_name("env_pilar_torre01_n_192x448_ph.png"))
	assert_false(RoomKit.is_normal_name("env_torre01_piso_b_tile_1024.png"))
	assert_false(RoomKit.is_normal_name("env_n1_peso_grande_224x239.png"))
	assert_false(RoomKit.is_normal_name("env_torre01_piso_n_tile_1024.png"), "'_n_' sem tamanho logo depois é cor")


func test_normal_path_puts_n_before_the_size() -> void:
	assert_eq(RoomKit.normal_path("res://assets/art/environment/env_n1_peso_grande_224x239.png"),
			"res://assets/art/environment/env_n1_peso_grande_n_224x239.png")
	assert_eq(RoomKit.normal_path("res://assets/art/environment/env_torre01_piso_b_tile_1024.png"),
			"res://assets/art/environment/env_torre01_piso_b_tile_n_1024.png")
	assert_eq(RoomKit.normal_path("res://x/sem_tamanho.png"), "", "sem trecho de tamanho não há par")


func test_color_search_skips_normals_but_the_explicit_n_piece_finds_them() -> void:
	var colors: Array[Texture2D] = RoomKit.textures("torre01", "mec_engrenagem_g_coroa")
	assert_gt(colors.size(), 0, "a coroa de cor existe")
	for color: Texture2D in colors:
		assert_false(RoomKit.is_normal_name(color.resource_path.get_file()), color.resource_path)
	var maps: Array[Texture2D] = RoomKit.textures("torre01", "mec_engrenagem_g_coroa_n")
	assert_gt(maps.size(), 0, "pedindo a peça com _n, o mapa vem (as engrenagens da parede usam isto)")
	assert_true(RoomKit.is_normal_name(maps[0].resource_path.get_file()))


func test_normal_for_finds_the_pair_of_the_color_file() -> void:
	var color: Texture2D = RoomKit.texture("torre01", "mec_engrenagem_g_coroa")
	assert_not_null(color)
	var normal: Texture2D = RoomKit.normal_for(color)
	assert_not_null(normal, "o par _n_256 está na pasta de arte")
	assert_true(RoomKit.is_normal_name(normal.resource_path.get_file()))


func test_normal_for_is_null_without_a_map_and_obeys_set_normal() -> void:
	var color: Texture2D = _plain_color(COLOR_PATH)
	assert_null(RoomKit.normal_for(color), "sem arquivo e sem mapa posto, não há")
	assert_null(RoomKit.normal_for(null))
	var normal: Texture2D = ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	RoomKit.set_normal(COLOR_PATH, normal)
	assert_eq(RoomKit.normal_for(color), normal)
	RoomKit.forget_normals()
	assert_null(RoomKit.normal_for(color), "forget_normals esquece o posto à mão")


# --- (b) desligado por padrão ----------------------------------------------------------------------------

func test_relief_is_off_in_the_shipped_data() -> void:
	assert_false(_was_enabled, "relief.enabled do kit tem que ficar falso no que vai para o jogo")
	assert_null(SceneryRelief.from_kit(GameData.scenery_kit("torre01")))
	assert_null(SceneryRelief.from_kit(GameData.scenery_kit("n1")), "o kit N1 herda o bloco desligado")


func test_from_kit_is_null_without_the_block_or_when_disabled() -> void:
	assert_null(SceneryRelief.from_kit({}))
	assert_null(SceneryRelief.from_kit({"relief": {"enabled": false}}))
	assert_not_null(SceneryRelief.from_kit({"relief": {"enabled": true}}))


func test_only_pieces_with_a_map_get_a_material() -> void:
	var relief: SceneryRelief = _relief()
	var base: ShaderMaterial = ShaderMaterial.new()
	var without: Texture2D = _plain_color("res://tests/fake_sem_mapa_64x64.png")
	assert_eq(relief.floor_material(base, without), base, "chão sem mapa segue com o material de hoje")
	assert_null(relief.wall_material(without, true))
	assert_null(relief.upright_material(without))
	assert_eq(relief.material_count(), 0)
	var with: Texture2D = _color_with_normal()
	var floor_copy: ShaderMaterial = relief.floor_material(base, with)
	assert_ne(floor_copy, base, "com mapa, o chão ganha uma cópia")
	assert_eq(_param(floor_copy, "relief_on"), 1.0)
	assert_eq(relief.floor_material(base, with), floor_copy, "a mesma cor reaproveita o material")
	assert_eq(relief.floor_materials(), [floor_copy] as Array[ShaderMaterial])
	var wall_gx: ShaderMaterial = relief.wall_material(with, true)
	var wall_gy: ShaderMaterial = relief.wall_material(with, false)
	assert_not_null(wall_gx)
	assert_ne(wall_gx, wall_gy, "cada parede tem o próprio quadro de luz")
	assert_eq(relief.wall_material(with, true), wall_gx)
	assert_eq(_param(wall_gx, "mode"), 0.0)
	var standing: ShaderMaterial = relief.upright_material(with)
	assert_eq(_param(standing, "mode"), 1.0)
	assert_eq(relief.material_count(), 4)


func test_factor_range_comes_from_the_data_caps() -> void:
	var relief: SceneryRelief = _relief({"floor": {"gain": 1.0, "light_max": 0.2, "dark_max": 0.1}})
	var range: Vector2 = relief.factor_range("floor")
	assert_almost_eq(range.x, 0.9, 0.0001)
	assert_almost_eq(range.y, 1.2, 0.0001)
	# Os tetos entregues ao shader são os mesmos.
	var material: ShaderMaterial = relief.upright_material(_color_with_normal())
	var limits: Vector4 = _param(material, "relief_limits")
	var prop: Dictionary = _cfg()["prop"]
	assert_almost_eq(limits.y, float(prop["light_max"]), 0.0001)
	assert_almost_eq(limits.z, float(prop["dark_max"]), 0.0001)
	assert_almost_eq(limits.x, float(prop["gain"]), 0.0001)


# --- (c) luzes e quadros ---------------------------------------------------------------------------------

func test_lights_are_packed_in_each_surface_frame() -> void:
	var relief: SceneryRelief = _relief({"reach_scale": 1.0})
	var color: Texture2D = _color_with_normal()
	var floor_copy: ShaderMaterial = relief.floor_material(ShaderMaterial.new(), color)
	var wall_gx: ShaderMaterial = relief.wall_material(color, true)
	var wall_gy: ShaderMaterial = relief.wall_material(color, false)
	var standing: ShaderMaterial = relief.upright_material(color)
	var at: Vector2 = Vector2(10.0, 2.0)
	relief.set_lights([_light(at, 0.5)] as Array[Dictionary], Vector2(100.0, 50.0))
	assert_eq(relief.light_count(), 1)
	# O alcance é medido no chão (5 U = 320 px) e a conta em 3D soma a altura da chama (300 px).
	var reach: float = Vector2(5.0 * Iso.UNIT_PX, 300.0).length()
	var packed_floor: Vector4 = (_param(floor_copy, "relief_pos") as PackedVector4Array)[0]
	assert_eq(Vector3(packed_floor.x, packed_floor.y, packed_floor.z), Vector3(640.0, 128.0, 300.0))
	assert_almost_eq(packed_floor.w, reach, 0.01)
	var packed_gx: Vector4 = (_param(wall_gx, "relief_pos") as PackedVector4Array)[0]
	assert_eq(Vector3(packed_gx.x, packed_gx.y, packed_gx.z), Vector3(640.0, 300.0, 128.0), "gx: ao longo = gx, dentro = gy")
	var packed_gy: Vector4 = (_param(wall_gy, "relief_pos") as PackedVector4Array)[0]
	assert_eq(Vector3(packed_gy.x, packed_gy.y, packed_gy.z), Vector3(128.0, 300.0, 640.0), "gy: ao longo = gy, dentro = gx")
	var screen: Vector2 = Iso.to_screen(at) + Vector2(100.0, 50.0)
	var packed_up: Vector4 = (_param(standing, "relief_pos") as PackedVector4Array)[0]
	assert_almost_eq(packed_up.x, screen.x, 0.01)
	assert_almost_eq(packed_up.y, 300.0, 0.01)
	assert_almost_eq(packed_up.z, screen.y * 2.0, 0.01, "em pé: a profundidade é o y da tela x 2")
	assert_eq(_param(floor_copy, "relief_count"), 1)
	var color_row: Vector4 = (_param(floor_copy, "relief_col") as PackedVector4Array)[0]
	assert_almost_eq(color_row.w, 0.5, 0.0001, "a força da luz vai no alfa")


func test_set_lights_again_updates_materials_already_made() -> void:
	var relief: SceneryRelief = _relief()
	var standing: ShaderMaterial = relief.upright_material(_color_with_normal())
	relief.set_lights([_light(Vector2(4.0, 4.0), 0.5)] as Array[Dictionary], Vector2.ZERO)
	var before: Vector4 = (_param(standing, "relief_pos") as PackedVector4Array)[0]
	relief.set_lights([_light(Vector2(4.0, 4.0), 0.5)] as Array[Dictionary], Vector2(0.0, 640.0))
	var after: Vector4 = (_param(standing, "relief_pos") as PackedVector4Array)[0]
	assert_almost_eq(after.z - before.z, 1280.0, 0.01, "a sala desceu 640 px: a profundidade anda o dobro")


func test_only_the_strongest_lights_enter_up_to_max_lights() -> void:
	var relief: SceneryRelief = _relief({"max_lights": 2})
	var floor_copy: ShaderMaterial = relief.floor_material(ShaderMaterial.new(), _color_with_normal())
	var sources: Array[Dictionary] = [_light(Vector2(1.0, 1.0), 0.2), _light(Vector2(2.0, 2.0), 0.9),
			_light(Vector2(3.0, 3.0), 0.5), _light(Vector2(4.0, 4.0), 0.1)]
	relief.set_lights(sources, Vector2.ZERO)
	assert_eq(relief.light_count(), 2)
	var colors: PackedVector4Array = _param(floor_copy, "relief_col")
	assert_almost_eq(colors[0].w, 0.9, 0.0001, "a mais forte vem primeiro")
	assert_almost_eq(colors[1].w, 0.5, 0.0001)
	var big: SceneryRelief = _relief({"max_lights": 50})
	var many: Array[Dictionary] = []
	for index: int in 12:
		many.append(_light(Vector2(float(index), 1.0), 0.3))
	big.set_lights(many, Vector2.ZERO)
	assert_eq(big.light_count(), SceneryRelief.MAX_LIGHTS, "o shader lê no máximo %d luzes" % SceneryRelief.MAX_LIGHTS)


func test_key_light_follows_each_surface_frame() -> void:
	var up: SceneryRelief = _relief({"key_light": {"enabled": true, "dir": [0.0, 0.0, 1.0], "power": 0.4}})
	assert_eq(up.key_light_for(SceneryRelief.Kind.FLOOR), Vector4(0.0, 0.0, 1.0, 0.4))
	# Luz de lado (gy negativo = atrás da parede gx): na parede entra sempre de dentro da sala.
	var side: SceneryRelief = _relief({"key_light": {"enabled": true, "dir": [0.0, -1.0, 0.0], "power": 0.3}})
	var wall: Vector4 = side.key_light_for(SceneryRelief.Kind.WALL_GX)
	assert_almost_eq(wall.z, 1.0, 0.0001, "dentro da parede gx = valor absoluto do componente gy")
	assert_almost_eq(wall.w, 0.3, 0.0001)
	# Em pé: a luz de +gx - gy vem da direita da tela.
	var diagonal: SceneryRelief = _relief({"key_light": {"enabled": true, "dir": [1.0, -1.0, 0.0], "power": 0.3}})
	var standing: Vector4 = diagonal.key_light_for(SceneryRelief.Kind.UPRIGHT)
	assert_almost_eq(standing.x, 1.0, 0.0001)
	assert_almost_eq(standing.z, 0.0, 0.0001)
	# O vetor sai sempre com comprimento 1.
	var tilted: SceneryRelief = _relief({"key_light": {"enabled": true, "dir": [-0.5, -0.3, 0.8], "power": 0.35}})
	for kind: int in SceneryRelief.Kind.values():
		var v: Vector4 = tilted.key_light_for(kind)
		assert_almost_eq(Vector3(v.x, v.y, v.z).length(), 1.0, 0.0001)


func test_key_light_is_off_when_disabled_or_without_power() -> void:
	var off: SceneryRelief = _relief({"key_light": {"enabled": false, "dir": [0.0, 0.0, 1.0], "power": 0.4}})
	assert_eq(off.key_light_for(SceneryRelief.Kind.FLOOR), Vector4.ZERO)
	var zero: SceneryRelief = _relief({"key_light": {"enabled": true, "dir": [0.0, 0.0, 1.0], "power": 0.0}})
	assert_eq(zero.key_light_for(SceneryRelief.Kind.FLOOR), Vector4.ZERO)
	var floor_copy: ShaderMaterial = off.floor_material(ShaderMaterial.new(), _color_with_normal())
	assert_eq(_param(floor_copy, "relief_key"), Vector4.ZERO, "o shader recebe força 0 e pula a conta")


func test_flicker_is_scaled_by_flicker_gain() -> void:
	var relief: SceneryRelief = _relief({"flicker_gain": 0.5})
	var standing: ShaderMaterial = relief.upright_material(_color_with_normal())
	relief.set_flicker(0.2)
	assert_almost_eq(float(_param(standing, "relief_flicker")), 0.1, 0.0001)


# --- (d) luz do herói ------------------------------------------------------------------------------------

func test_hero_light_is_off_by_default_and_follows_the_hero_when_on() -> void:
	var off: SceneryRelief = _relief()
	assert_false(off.has_hero_light(), "hero_light.enabled vem desligado nos dados")
	var standing_off: ShaderMaterial = off.upright_material(_color_with_normal())
	off.set_hero_light(Vector2(5.0, 5.0))
	assert_eq(_param(standing_off, "relief_dyn_col"), Vector4.ZERO)
	var on: SceneryRelief = _relief({"hero_light": {"enabled": true, "radius_u": 3.0, "power": 0.45, "height_px": 110, "color": "ffffff"}})
	assert_true(on.has_hero_light())
	var floor_copy: ShaderMaterial = on.floor_material(ShaderMaterial.new(), _color_with_normal())
	on.set_hero_light(Vector2(3.0, 4.0))
	var color: Vector4 = _param(floor_copy, "relief_dyn_col")
	assert_almost_eq(color.w, 0.45, 0.0001)
	var pos: Vector4 = _param(floor_copy, "relief_dyn_pos")
	assert_eq(Vector3(pos.x, pos.y, pos.z), Vector3(192.0, 256.0, 110.0))


# --- (e) RoomScenery de verdade --------------------------------------------------------------------------

func _scenery() -> RoomScenery:
	var cfg: Dictionary = GameData.room(ROOM_ID)
	var scenery: RoomScenery = RoomScenery.new()
	scenery.setup(cfg, GameData.vec2(cfg, "size_u"), 1)
	autofree(scenery)
	return scenery


func test_scenery_with_relief_off_has_no_relief_object() -> void:
	var scenery: RoomScenery = _scenery()
	assert_false(scenery.relief_enabled())
	assert_null(scenery.relief())
	scenery.set_hero_light(Vector2(5.0, 5.0))
	assert_false(scenery.relief_enabled(), "chamar a luz do herói com o relevo desligado não liga nada")
	var props: Array[SceneryProp] = scenery.make_props()
	assert_gt(props.size(), 0)
	for prop: SceneryProp in props:
		autofree(prop)
		assert_null(prop.material, "prop sem relevo segue sem material: %s" % prop.name)


func test_scenery_with_relief_on_feeds_the_room_lights_and_only_mapped_pieces() -> void:
	_kit_relief["enabled"] = true
	_art_3d["enabled"] = false  # a arte de hoje não tem mapas: é o caso "sem mapa"
	var scenery: RoomScenery = _scenery()
	assert_true(scenery.relief_enabled())
	var expected: int = mini(scenery.light_sources().size(), SceneryRelief.MAX_LIGHTS)
	assert_eq(scenery.relief().light_count(), expected, "as luzes da sala entram (as mesmas dos personagens)")
	assert_eq(scenery.relief().material_count(), 0, "sem mapa de normais nas peças, nenhum material novo")
	var floor_color: Texture2D = RoomKit.texture("n1", "piso_laje_tile")
	assert_not_null(floor_color)
	RoomKit.set_normal(floor_color.resource_path, ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8)))
	var with_map: RoomScenery = _scenery()
	assert_gt(with_map.relief().floor_materials().size(), 0, "o piso que tem mapa ganha material")
	assert_gt(with_map.relief().material_count(), 0)
