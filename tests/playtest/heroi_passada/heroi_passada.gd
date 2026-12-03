extends Node
## Passada da corrida do herói 2D contra a velocidade do jogo ([2] Artista Técnico, 02/12/2026; pedido do chefe 0af262ff).
## O herói corre numa direção da tela por 1,6 s (o jogo de verdade: main.tscn, input pelo HeroInput), e a cada quadro
## desenhado a sonda anota onde o pé está na tela, que quadro da tira aparece e se está espelhado. O pé de apoio de cada
## quadro vem da tira (medida em production/qa/evidence/heroi-2d-movimento/rodada-1/botas_corrida.json): a sonda soma o
## ponto da sola ao pé do herói e mede quanto a sola anda no chão enquanto está apoiada (o deslize).
## Opções depois do "--":
##   --shots=<pasta nova, caminho do disco>   (obrigatória; grava passada_<dir>.json e, com --gif, os recortes)
##   --dir=direita|diagonal|baixo|cima_direita   (a direção da tela; padrão direita)
##   --fps=<n>        troca o fps da corrida só em memória (o bloco heroi de actor_sprites.json não muda)
##   --gif            grava um recorte 240x260 em volta do herói a cada quadro desenhado (para o GIF)
## Sempre sem janela na tela:
##   python tools/run_hidden.py --timeout 120 -- --windowed --resolution 1920x1080 --rendering-driver opengl3 \
##       res://tests/playtest/heroi_passada/heroi_passada.tscn -- --shots=<pasta> --dir=direita [--fps=20] [--gif]

const MAIN_SCENE: String = "res://scenes/main.tscn"
const RUN_SECONDS: float = 1.6
## Direção de cada nome no chão (U): direita e baixo são as da tela; diagonal é o eixo do chão (1, 0).
const DIRS: Dictionary = {
	"direita": Vector2(0.70710678, -0.70710678), "diagonal": Vector2(1.0, 0.0),
	"baixo": Vector2(0.70710678, 0.70710678), "cima_direita": Vector2(0.0, -1.0),
	# [Chefe 02/12] as que faltavam para as 8 direções da roda de vistas.
	"cima": Vector2(-0.70710678, -0.70710678), "esquerda": Vector2(-0.70710678, 0.70710678),
	"esquerda_baixo": Vector2(0.0, 1.0), "esquerda_cima": Vector2(-1.0, 0.0),
}
## --mira=canto: a mira fica parada para o canto de cima à esquerda da tela (o mouse parado num canto), em vez de
## seguir o movimento. O corpo segue o movimento por hero.gd look_dir(); a mira só vale para os golpes.
const AIM_CORNER: Vector2 = Vector2(-1.0, 0.0)
const START: Vector2 = Vector2(12.0, 18.0)

class MoveInput:
	extends HeroInputSource
	var move: Vector2 = Vector2.ZERO
	var fixed_aim: Vector2 = Vector2.ZERO
	var attack_once: bool = false
	var special_once: bool = false

	func read(_hero: Hero) -> HeroInput:
		var inp: HeroInput = HeroInput.new()
		inp.move = move
		inp.aim = fixed_aim if fixed_aim != Vector2.ZERO else move
		inp.attack_pressed = attack_once
		attack_once = false
		inp.special_pressed = special_once
		special_once = false
		return inp

var _main: Node = null
var _room: CombatRoom = null
var _shots: String = ""
var _dir: String = "direita"
var _fps: float = -1.0
var _gif: bool = false
## [Chefe 02/12 17:15] --golpe: depois da foto parado, dá o golpe 1 mirando para o mesmo rumo e grava um recorte por
## quadro da tira que aparecer (golpe_<dir>_q<N>.png), com a vista e o espelho no JSON.
var _strike: bool = false
## [Chefe 02/12 17:30] --especial: igual ao --golpe, mas dá a Badalada (especial_<dir>_q<N>.png).
var _special: bool = false
## [Artista Técnico 02/12] --corte=1|2: depois da foto parado, dá o golpe 1 (ou 1 e 2) mirando para o rumo e grava
## um recorte maior (360x330, pé em 180,230) de CADA quadro desenhado por 0,9 s (corte_<dir>_NNN.png), para ver o arco
## inteiro. O JSON guarda o tempo, a animação, o quadro e "escala_tela" (px de tela por px do mundo) para desenhar o alcance real.
var _cut: int = 0
var _input: MoveInput = MoveInput.new()
var _report: Dictionary = {}


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--dir="):
			_dir = arg.trim_prefix("--dir=")
		elif arg.begins_with("--fps="):
			_fps = float(arg.trim_prefix("--fps="))
		elif arg == "--gif":
			_gif = true
		elif arg == "--golpe":
			_strike = true
		elif arg == "--especial":
			_strike = true
			_special = true
		elif arg == "--mira=canto":
			_input.fixed_aim = AIM_CORNER
		elif arg.begins_with("--corte="):
			_cut = int(arg.trim_prefix("--corte="))
	if _shots == "" or not DIRS.has(_dir) or ShotGuard.refuses(_shots):
		print("[passada] RECUSADO: falta --shots, direção desconhecida ou a pasta já tem PNG")
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_shots)
	var block: Dictionary = GameData._read(GameData.ACTOR_SPRITES_PATH)["actors"]["heroi"]
	var run_cfg: Dictionary = block["animations"]["corrida"]
	if _fps > 0.0:
		run_cfg["fps"] = _fps
	_report["corrida"] = run_cfg.duplicate()
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	get_tree().create_timer(100.0, true, false, true).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO"))
	var first: CombatRoom = _main.get(&"room")
	if first != null:
		_on_room.call_deferred(first)
	else:
		_main.connect(&"room_started", _on_room)


func _on_room(room: CombatRoom) -> void:
	if _room != null:
		return
	_room = room
	var world: CombatWorld = room.world
	world.hold_enemies(9999.0)
	for enemy: Enemy in world.enemies:
		enemy.ground_pos = world.clamp_to_floor(Vector2(40.0, 4.0), 0.6)
	await get_tree().create_timer(4.0).timeout
	var hero: Hero = world.hero
	hero.input_source = _input
	hero.ground_pos = START
	world.camera.snap_to(hero.position)
	await get_tree().create_timer(0.5).timeout
	_report["direcao"] = _dir
	_report["chao_dir"] = [DIRS[_dir].x, DIRS[_dir].y]
	_report["mira"] = "canto" if _input.fixed_aim != Vector2.ZERO else "movimento"
	_report["driver"] = RenderingServer.get_current_rendering_driver_name()
	_report["velocidade_u_s"] = GameData.num(GameData.load_json("res://assets/data/combat_hero.json"), "move_speed", 0.0)
	var frames: Array = []
	_input.move = DIRS[_dir]
	var start_ms: int = Time.get_ticks_usec()
	var index: int = 0
	while float(Time.get_ticks_usec() - start_ms) / 1000000.0 < RUN_SECONDS:
		await RenderingServer.frame_post_draw
		var sprite: ActorSprite = hero._sprite
		var image: Image = get_viewport().get_texture().get_image()
		var ratio: float = float(image.get_width()) / get_viewport().get_visible_rect().size.x
		var feet: Vector2 = hero.get_global_transform_with_canvas().origin * ratio
		var world_px: Vector2 = Iso.to_screen(hero.ground_pos)
		frames.append({"t": float(Time.get_ticks_usec() - start_ms) / 1000000.0, "anim": sprite.shown_animation(),
				"lado": sprite.shown_side(), "quadro": sprite.frame_index(), "espelho": sprite.flip_h,
				"pe_tela": [feet.x, feet.y], "pe_mundo": [world_px.x, world_px.y], "escala": hero.scale.x * sprite.scale.x})
		if _gif:
			var rect: Rect2i = Rect2i(int(feet.x) - 120, int(feet.y) - 215, 240, 260)
			image.get_region(rect.intersection(Rect2i(Vector2i.ZERO, image.get_size()))).save_png("%s/g_%04d.png" % [_shots, index])
		index += 1
	_input.move = Vector2.ZERO
	# [Chefe 02/12] Uma foto do herói PARADO depois da corrida (a vista do parado sai do último rumo).
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	var still: Image = get_viewport().get_texture().get_image()
	var still_ratio: float = float(still.get_width()) / get_viewport().get_visible_rect().size.x
	var still_feet: Vector2 = hero.get_global_transform_with_canvas().origin * still_ratio
	var still_rect: Rect2i = Rect2i(int(still_feet.x) - 120, int(still_feet.y) - 215, 240, 260)
	still.get_region(still_rect.intersection(Rect2i(Vector2i.ZERO, still.get_size()))).save_png("%s/parado_%s.png" % [_shots, _dir])
	_report["parado"] = {"anim": hero._sprite.shown_animation(), "lado": hero._sprite.shown_side(), "espelho": hero._sprite.flip_h}
	if _strike:
		_input.fixed_aim = DIRS[_dir]
		_input.attack_once = not _special
		_input.special_once = _special
		var wanted: String = "especial" if _special else "ataque"
		var seen: Dictionary = {}
		var strike_ms: int = Time.get_ticks_usec()
		while float(Time.get_ticks_usec() - strike_ms) / 1000000.0 < 1.2:
			await RenderingServer.frame_post_draw
			var strike_sprite: ActorSprite = hero._sprite
			if not strike_sprite.animation_name().begins_with(wanted):
				if seen.is_empty():
					continue
				break
			var q: int = strike_sprite.frame_index()
			if seen.has(q):
				continue
			seen[q] = {"anim": strike_sprite.shown_animation(), "lado": strike_sprite.shown_side(), "espelho": strike_sprite.flip_h,
					"t": float(Time.get_ticks_usec() - strike_ms) / 1000000.0}
			var shot: Image = get_viewport().get_texture().get_image()
			var shot_ratio: float = float(shot.get_width()) / get_viewport().get_visible_rect().size.x
			var shot_feet: Vector2 = hero.get_global_transform_with_canvas().origin * shot_ratio
			var shot_rect: Rect2i = Rect2i(int(shot_feet.x) - 120, int(shot_feet.y) - 215, 240, 260)
			shot.get_region(shot_rect.intersection(Rect2i(Vector2i.ZERO, shot.get_size()))).save_png("%s/%s_%s_q%d.png" % [_shots, "especial" if _special else "golpe", _dir, q])
		_report["golpe"] = seen
	if _cut > 0:
		await _capture_cut(hero)
	_report["quadros"] = frames
	var file: FileAccess = FileAccess.open("%s/passada_%s.json" % [_shots, _dir], FileAccess.WRITE)
	file.store_string(JSON.stringify(_report, "  "))
	file.close()
	_finish("OK (%d quadros desenhados)" % frames.size())


func _capture_cut(hero: Hero) -> void:
	_input.fixed_aim = DIRS[_dir]
	_input.attack_once = true
	var second_pending: bool = _cut >= 2
	var rows: Array = []
	var start: int = Time.get_ticks_usec()
	var index: int = 0
	while float(Time.get_ticks_usec() - start) / 1000000.0 < 0.9:
		await RenderingServer.frame_post_draw
		var t: float = float(Time.get_ticks_usec() - start) / 1000000.0
		# o 2º toque entra na janela do combo do 1º golpe (o herói guarda o pedido)
		if second_pending and t > 0.18:
			_input.attack_once = true
			second_pending = false
		var image: Image = get_viewport().get_texture().get_image()
		var ratio: float = float(image.get_width()) / get_viewport().get_visible_rect().size.x
		var canvas: Transform2D = hero.get_global_transform_with_canvas()
		var feet: Vector2 = canvas.origin * ratio
		var rect: Rect2i = Rect2i(int(feet.x) - 180, int(feet.y) - 230, 360, 330)
		image.get_region(rect.intersection(Rect2i(Vector2i.ZERO, image.get_size()))).save_png("%s/corte_%s_%03d.png" % [_shots, _dir, index])
		var sprite: ActorSprite = hero._sprite
		rows.append({"i": index, "t": t, "anim": sprite.animation_name(), "quadro": sprite.frame_index(),
				"escala_tela": get_viewport().get_canvas_transform().x.length() * ratio})
		index += 1
	_report["corte"] = {"golpes": _cut, "mira_chao": [DIRS[_dir].x, DIRS[_dir].y], "pe_no_recorte": [180, 230],
			"linhas": rows}


func _finish(message: String) -> void:
	print("[passada] %s" % message)
	get_tree().quit(0)
