extends Node
## Sonda do relevo de luz do cenário (Programador Líder, 01/12/2026; pedido do chefe 6ffde6c2).
## Abre o jogo de verdade (Main) na sala 1 e tira as fotos da mesma cena, com o relevo desligado (padrão do jogo)
## ou ligado (--relevo), para comparar. Os mapas de normais vêm de uma pasta de PNGs fora da arte oficial
## (--normais=<pasta>, padrão a da prova 1 do Artista Técnico): a sonda os entrega ao RoomKit com
## RoomKit.set_normal e liga "relief.enabled" do kit só nesta execução. Nada em assets/ muda.
##
## Sempre sem janela na tela (production/TIME.md, "Rodar sem aparecer na tela"):
##   python tools/run_hidden.py --timeout 150 -- --windowed --resolution 1280x720 \
##       --rendering-driver opengl3 res://tests/playtest/relevo_cenario_probe.tscn -- --sem-titulo --seed=3 \
##       --relevo --shots=res://production/qa/evidence/relevo-cenario/rodada-1
## Argumentos depois do segundo "--": --shots=<pasta nova>, --relevo, --luz-heroi (liga relief.hero_light),
## --normais=<pasta com *_n_*.png>, --so-chao (só o chão ganha relevo), --forte (ganho e tetos exagerados, só
## para ver o efeito), --sem-titulo e --seed=N (os da Main).

const MAIN_SCENE: String = "res://scenes/main.tscn"
const DEFAULT_NORMALS: String = "res://production/qa/ambiente-3d/prova1/pecas/"
# Cada mapa: arquivo -> como achar a cor ("piece" no kit n1, ou "shared" pelo começo do nome).
const MAPS: Array[Dictionary] = [
	{"file": "env_torre01_piso_laje_tile_n_1024.png", "piece": "piso_laje_tile", "floor": true},
	{"file": "env_torre01_piso_b_tile_n_1024.png", "piece": "piso_b_tile", "floor": true},
	{"file": "env_torre01_piso_c_tile_n_1024.png", "piece": "piso_c_tile", "floor": true},
	{"file": "env_n1_parede_vigas_tile_n_1152x1152.png", "piece": "parede_vigas_tile", "floor": false},
	{"file": "env_torre01_parede_portao_elevador_n_416x398.png", "piece": "parede_portao_elevador", "floor": false},
	{"file": "env_pilar_torre01_n_192x448.png", "shared": "env_pilar_torre01", "floor": false},
	{"file": "env_n1_peso_grande_n_224x239.png", "shared": "env_n1_peso_grande", "floor": false},
	{"file": "env_n1_monte_corda_n_192x153.png", "shared": "env_n1_monte_corda", "floor": false},
]

var _shots: String = "res://production/qa/evidence/relevo-cenario/sonda"
var _normals_dir: String = DEFAULT_NORMALS
var _relief: bool = false
var _hero_light: bool = false
var _only_floor: bool = false
var _strong: bool = false
var _diag: bool = false
var _measure: bool = false
var _main: Node = null
var _count: int = 0


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		elif argument.begins_with("--normais="):
			_normals_dir = argument.trim_prefix("--normais=")
		elif argument == "--relevo":
			_relief = true
		elif argument == "--luz-heroi":
			_hero_light = true
		elif argument == "--so-chao":
			_only_floor = true
		elif argument == "--forte":
			_strong = true
		elif argument == "--diag":
			_diag = true
		elif argument == "--medir":
			_measure = true
	if ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	if _relief:
		_turn_on()
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	get_tree().create_timer(100.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


# Liga o relevo nos dados (só nesta execução) e entrega os mapas ao RoomKit.
func _turn_on() -> void:
	var all: Dictionary = GameData._read(GameData.KITS_PATH)
	var relief: Dictionary = (all["kits"]["torre01"] as Dictionary)["relief"]
	relief["enabled"] = true
	(relief["hero_light"] as Dictionary)["enabled"] = _hero_light
	if _strong:
		# Só para ver o efeito: ganho e tetos exagerados (o jogo usa os dados do kit).
		for section: String in ["floor", "wall", "prop"]:
			var block: Dictionary = relief[section]
			block["gain"] = 12.0
			block["light_max"] = 0.6
			block["dark_max"] = 0.5
	var given: int = 0
	for map: Dictionary in MAPS:
		if _only_floor and not bool(map["floor"]):
			continue
		var color: Texture2D = null
		if map.has("piece"):
			color = RoomKit.texture("n1", str(map["piece"]))
		else:
			color = RoomKit.shared(str(map["shared"]), "n1")
		var image: Image = Image.load_from_file(ProjectSettings.globalize_path(_normals_dir + str(map["file"])))
		if color == null or image == null:
			print("[sonda] FALTOU %s (cor %s, imagem %s)" % [map["file"], color != null, image != null])
			continue
		RoomKit.set_normal(color.resource_path, ImageTexture.create_from_image(image))
		given += 1
	print("[sonda] relevo ligado: %d mapas (luz do herói: %s, só o chão: %s)" % [given, _hero_light, _only_floor])


func _play() -> void:
	var run: TowerRun = _main.get(&"run")
	await _wait(5.0)
	var hero: Hero = run.room.hero
	# A câmera olha um pouco para o cursor; numa área de trabalho escondida o cursor muda de uma rodada para a
	# outra, e as fotos comparadas saíam com enquadramentos diferentes. Sem olhar, o enquadramento é o mesmo.
	var camera_cfg: Dictionary = run.room.world._camera_cfg
	camera_cfg["look_max_u"] = 0.0
	camera_cfg["look_pad_u"] = 0.0
	await _wait(2.0)
	_shot("01-sala-1")
	if _diag:
		_print_diag(run)
	if _measure:
		await _measure_cost()
	# O herói perto do primeiro pilar da sala, para ver a luz sobre o pilar e o chão.
	var pillars: Array = run.room.world.pillars
	if not pillars.is_empty():
		var pillar: Pillar = pillars[0]
		hero.ground_pos = pillar.ground_pos + Vector2(2.2, 1.2)
		await _wait(3.0)
		_shot("02-heroi-perto-do-pilar")
	hero.ground_pos = Vector2(6.0, 24.0)
	await _wait(3.0)
	_shot("03-heroi-no-canto")
	# O herói ao lado de cada lanterna da sala (de frente para o centro): é onde o relevo aparece, porque a luz
	# só chega até radius_u x reach_scale da lanterna.
	var scenery: RoomScenery = run.room.world._kit_scenery
	var center: Vector2 = GameData.vec2(run.room._room_cfg, "size_u") * 0.5
	var lamp: int = 0
	for source: Dictionary in scenery.light_sources():
		lamp += 1
		var at: Vector2 = source["at"]
		hero.ground_pos = at + (center - at).normalized() * 2.8
		await _wait(3.0)
		_shot("%02d-heroi-na-lanterna-%d" % [3 + lamp, lamp])
	_finish("fotos: %d" % _count, 0)


# Escreve o que o relevo recebeu: por objeto em pé, o pé, o material e os números que o shader lê.
func _print_diag(run: TowerRun) -> void:
	var world: CombatWorld = run.room.world
	var scenery: RoomScenery = world._kit_scenery
	print("[diag] scenery global_position=", scenery.global_position, " relief=", scenery.relief_enabled())
	if scenery.relief_enabled():
		print("[diag] luzes=", scenery.relief().light_count(), " materiais=", scenery.relief().material_count())
	for prop: SceneryProp in world._props:
		var material: ShaderMaterial = prop.material as ShaderMaterial
		if material == null:
			print("[diag] ", prop.name, " sem material de relevo")
			continue
		var near: float = 9999.0
		for source: Dictionary in scenery.light_sources():
			near = minf(near, prop.ground_pos.distance_to(source["at"]))
		print("[diag] ", prop.name, " chao=", prop.ground_pos, " a_lanterna_U=", snappedf(near, 0.1), " pos=", prop.position, " global=", prop.global_position,
				" count=", material.get_shader_parameter("relief_count"),
				" pos0=", (material.get_shader_parameter("relief_pos") as PackedVector4Array)[0],
				" col0=", (material.get_shader_parameter("relief_col") as PackedVector4Array)[0],
				" limits=", material.get_shader_parameter("relief_limits"),
				" normal=", (material.get_shader_parameter("normal_tex") as Texture2D).get_size())


# Custo do quadro com a sala parada: chamadas de desenho e tempo de render (CPU e GPU) médios de 180 quadros.
func _measure_cost() -> void:
	var rid: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	await _wait(1.0)
	var cpu: float = 0.0
	var gpu: float = 0.0
	var calls: float = 0.0
	var frames: int = 180
	for index: int in frames:
		await get_tree().process_frame
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	print("[medida] relevo=%s quadros=%d chamadas_de_desenho=%.1f render_cpu_ms=%.3f render_gpu_ms=%.3f" % [
			_relief, frames, calls / frames, cpu / frames, gpu / frames])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _shot(label: String) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
	_count += 1
	print("[sonda] foto %s (%dx%d)" % [label, image.get_width(), image.get_height()])


func _finish(message: String, code: int) -> void:
	print("[sonda] %s" % message)
	get_tree().quit(code)
