extends Node
## Herói 3D (Tripo, rodada 1) ao lado do herói atual, no jogo de verdade
## ([2] Artista Técnico, 01/12/2026). Não troca nenhum arquivo do jogo: as tiras
## novas são lidas de fora (--tiras=<pasta>) e entram só na memória, num segundo
## ActorSprite com a mesma configuração do herói (mesmo shader, mesma luz da sala
## pelas lanternas e pelo mapa de relevo _n_). Os dois correm no mesmo relógio.
##
## Rodar sempre escondido, com tempo limite, numa pasta NOVA de fotos:
##   python tools/run_hidden.py --timeout 120 -- --windowed --resolution 1280x720 \
##       --rendering-driver opengl3 res://tests/playtest/heroi3d_lado_a_lado.tscn -- \
##       --room=casa_pesos_1 --tiras=<pasta absoluta das tiras> \
##       --shots=res://production/qa/tripo-heroi/rodada1/<pasta-nova> [--lugar=centro|luz]
## Os inimigos da sala ficam parados onde estão (hold_enemies).

const MAIN_SCENE: String = "res://scenes/main.tscn"
const ART: String = "heroi3d"
const FPS: float = 12.0

var _main: Node = null
var _room: CombatRoom = null
var _shots: String = ""
var _tiras: String = ""
var _clone: ActorSprite = null
var _holder: Node2D = null
var _hero_sprite: ActorSprite = null
var _clock: float = 0.0
var _toward: Vector2 = Vector2(1.0, 0.0)
var _lights: Array[Dictionary] = []
var _report: Dictionary = {}
var _spot: String = "centro"


class ShadowHolder:
	extends Node2D
	var radius: float = 0.35

	func _draw() -> void:
		GroundDraw.contact_shadow(self, Vector2.ZERO, radius * 1.25)


func _ready() -> void:
	process_priority = 100000
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		elif argument.begins_with("--lugar="):
			_spot = argument.trim_prefix("--lugar=")
		elif argument.begins_with("--tiras="):
			_tiras = argument.trim_prefix("--tiras=")
	if _shots == "" or _tiras == "":
		print("[heroi3d] faltou --shots ou --tiras")
		get_tree().quit(2)
		return
	if _has_png(_shots):
		print("[heroi3d] RECUSADO: a pasta de fotos já tem PNG: %s" % _shots)
		get_tree().quit(2)
		return
	if not _load_strips():
		get_tree().quit(3)
		return
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	get_tree().create_timer(90.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO"))
	var first: CombatRoom = _main.get(&"room")
	if first != null:
		_on_room.call_deferred(first)
	else:
		_main.connect(&"room_started", _on_room)


# As tiras novas entram no cache do ActorSprite com o nome do jogo
# (char_heroi3d_<animação>_<dir>[_n]_256.png), sem arquivo nenhum em res://.
func _load_strips() -> bool:
	var pairs: Dictionary = {
		"corrida_se": "char_heroi_corrida_se_256.png", "corrida_ne": "char_heroi_corrida_ne_256.png",
		"corrida_se_n": "char_heroi_corrida_se_n_256.png", "corrida_ne_n": "char_heroi_corrida_ne_n_256.png"}
	for key: String in pairs:
		var file: String = _tiras.path_join(pairs[key])
		var image: Image = Image.load_from_file(file)
		if image == null or image.is_empty():
			print("[heroi3d] não abriu %s" % file)
			return false
		var texture: ImageTexture = ImageTexture.create_from_image(image)
		var path: String = "%schar_%s_%s_256.png" % [ActorSprite.ART_DIR, ART, key]
		texture.take_over_path(path)
		ActorSprite._strips[path] = texture
	# "idle" é obrigatória para o nó nascer: usa a corrida (esta rodada só tem ela)
	ActorSprite._strips["%schar_%s_idle_se_256.png" % [ActorSprite.ART_DIR, ART]] = \
			ActorSprite._strips["%schar_%s_corrida_se_256.png" % [ActorSprite.ART_DIR, ART]]
	return true


func _on_room(room: CombatRoom) -> void:
	if _room != null:
		return
	_room = room
	var world: CombatWorld = room.world
	world.hold_enemies(9999.0)
	await get_tree().create_timer(0.5).timeout
	_lights = ActorLighting.collect(world.kit_scenery())
	_report["luzes"] = _lights.size()
	var hero: Hero = world.hero
	var spot: Vector2 = world.size * Vector2(0.45, 0.5)
	# perto da luz mais forte da sala, para o relevo aparecer
	if _spot == "luz":
		var best: float = -1.0
		for source: Dictionary in _lights:
			var power: float = float(source.get("power", 0.0))
			if power > best:
				best = power
				spot = (source["at"] as Vector2) + Vector2(2.6, 2.6)
	hero.ground_pos = spot
	_hero_sprite = hero.get(&"_sprite") as ActorSprite
	var cfg: Dictionary = GameData.actor_sprite("heroi").duplicate(true)
	cfg["art"] = ART
	_clone = ActorSprite.new()
	_clone._begin(cfg, ART, 256)
	var holder: ShadowHolder = ShadowHolder.new()
	holder.radius = float(hero.get(&"body_radius"))
	holder.name = "Heroi3D"
	_holder = holder
	_holder.add_child(_clone)
	hero.get_parent().add_child(_holder)
	_report["chao_heroi"] = [spot.x, spot.y]
	_report["lugar"] = _spot
	_report["chao_3d"] = [spot.x + 1.0, spot.y - 1.0]
	await get_tree().create_timer(2.0).timeout
	print("[heroi3d] driver=%s luzes=%d" % [RenderingServer.get_current_rendering_driver_name(), _lights.size()])
	_report["driver"] = RenderingServer.get_current_rendering_driver_name()
	await _photos()
	_finish("OK")


func _process(_delta: float) -> void:
	if _clone == null or _room == null:
		return
	var hero: Hero = _room.world.hero
	var ground: Vector2 = hero.ground_pos + Vector2(1.0, -1.0)
	_holder.position = Iso.to_screen(ground) + (hero.position - Iso.to_screen(hero.ground_pos))
	_clone.play_clock("corrida", _clock, _toward)
	_clone.set_lights(_lights, ground)
	if _hero_sprite != null:
		_hero_sprite.play_clock("corrida", _clock, _toward)


func _photos() -> void:
	var hero: Hero = _room.world.hero
	_report["tela_heroi"] = _to_image(hero.position)
	_report["tela_3d"] = _to_image(_holder.position)
	for dir_name: String in ["se", "ne"]:
		_toward = Vector2(1.0, 0.0) if dir_name == "se" else Vector2(0.0, -1.0)
		for k: int in [0, 2, 4, 6]:
			_clock = (float(k) + 0.5) / FPS
			await _shoot("lado-%s-q%d" % [dir_name, k])
	_write_json(_shots.path_join("lado.json"))


func _to_image(local: Vector2) -> Array:
	var canvas: Vector2 = (_room.world.hero.get_parent() as Node2D).get_global_transform_with_canvas() * local
	var image: Vector2 = get_viewport().get_final_transform() * canvas
	return [image.x, image.y]


func _shoot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var path: String = ProjectSettings.globalize_path(_shots).path_join(shot_name + ".png")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var error: Error = get_viewport().get_texture().get_image().save_png(path)
	print("[heroi3d] foto %s: %s" % [shot_name, "ok" if error == OK else "falhou"])


func _has_png(folder: String) -> bool:
	var dir: DirAccess = DirAccess.open(ProjectSettings.globalize_path(folder))
	if dir == null:
		return false
	for file: String in dir.get_files():
		if file.ends_with(".png"):
			return true
	return false


func _write_json(path: String) -> void:
	var file: FileAccess = FileAccess.open(ProjectSettings.globalize_path(path), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_report, " "))


func _finish(reason: String) -> void:
	print("[heroi3d] fim: %s" % reason)
	get_tree().quit(0 if reason == "OK" else 1)
