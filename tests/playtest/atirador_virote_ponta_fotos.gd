extends Node
## O virote saindo da PONTA DA BESTA do Atirador (Programador de Inimigos e Projéteis, 02/12/2026), dentro do jogo, sem janela:
##   python tools/run_hidden.py --timeout 200 -- --windowed --resolution 1920x1080 --rendering-driver opengl3 \
##       res://tests/playtest/atirador_virote_ponta_fotos.tscn -- --shots=res://production/qa/evidence/atirador-3d-no-jogo/rodada-6/depois [--antes]
## Quatro Atiradores (se, sw = espelho do se, nw = espelho do ne, ne) atiram de verdade (ranged_enemy._perform_strike) e o projétil
## voa 0, 0,02, 0,04, 0,06, 0,08, 0,12, 0,2 s (só o relógio do projétil anda; o mundo fica parado). --antes zera o desvio do desenho
## (_muzzle_px) para fotografar o ponto de saída de antes (o eixo do corpo). Grava <direção>_t<ms>.png (recorte 3x) e posicoes.json:
## o pé do Atirador, a ponta da besta lida do atlas e a posição do virote (centro e cabeça) na tela em cada instante.

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const ACTOR: String = "atirador_ponteiros"
const COLUMN: float = -6.0
const ROW_OFFSETS: Array[float] = [-12.0, -4.0, 4.0, 12.0]
const FACINGS: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0), Vector2(0.0, -1.0)]
const FACING_NAMES: Array[String] = ["se", "sw", "nw", "ne"]
const TIMES: Array[float] = [0.0, 0.02, 0.04, 0.06, 0.08, 0.12, 0.2]
const ZOOM: int = 3
const CROP_W: int = 400
const CROP_H: int = 235

var _shots: String = ""
var _before: bool = false
var _room: CombatRoom = null
var _anchor: Vector2 = Vector2.INF
var _count: int = 0
var _positions: Dictionary = {"quadros": []}


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		elif argument == "--antes":
			_before = true
	if _shots == "" or ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	var cfg: Dictionary = (GameData.room("casa_pesos_1") as Dictionary).duplicate(true)
	cfg["waves"] = []
	cfg["pillars"] = []
	_anchor = GameData.vec2(cfg, "hero_start", Vector2(16.0, 11.0))
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.room_override = cfg
	_room.hero_start_override = _anchor
	add_child(_room)
	get_tree().create_timer(170.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _spawn(row: float, facing: Vector2) -> Enemy:
	var cfg: Dictionary = (GameData.load_json("res://assets/data/combat_enemies.json")["enemies"] as Dictionary)[ACTOR]
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(StringName(ACTOR), cfg, 0.0)
	var base_s: float = _anchor.x + _anchor.y
	var base_c: float = _anchor.x - _anchor.y
	_room.world.add_enemy(enemy, Vector2((base_s + row + base_c + COLUMN) * 0.5, (base_s + row - base_c - COLUMN) * 0.5))
	enemy.facing = facing
	enemy.aim_dir = facing
	return enemy


func _play() -> void:
	_room.set_process(false)
	_room.world.set_process(false)
	_room.hero.visible = false
	await _wait(0.6)
	var ratio: float = float(get_viewport().get_texture().get_image().get_width()) / get_viewport().get_visible_rect().size.x
	_positions["ratio"] = ratio
	_positions["antes"] = _before
	var enemies: Array[Enemy] = []
	for index: int in FACINGS.size():
		enemies.append(_spawn(ROW_OFFSETS[index], FACINGS[index]))
	for enemy: Enemy in enemies:
		enemy._shake_left = 0.0
		enemy._walk_left = 0.0
		enemy._strike_clock = -1.0
		enemy._anim_clock = 0.3
		enemy._set_state(Enemy.State.MOVING)
		enemy._update_sprite(0.0)
	await _wait(0.25)
	var shots: Array[Array] = []
	for index: int in enemies.size():
		var enemy: Enemy = enemies[index]
		var before_count: int = _room.world.projectiles.size()
		var fired: Array[Projectile] = []
		enemy.projectile_fired.connect(func(p: Projectile) -> void: fired.append(p))
		enemy._perform_strike()
		enemy._set_state(Enemy.State.STRIKING)
		enemy._strike_clock = 0.01
		enemy._update_sprite(0.0)
		var projectile: Projectile = fired[0]
		if _before:
			projectile._muzzle_px = Vector2.ZERO
		shots.append([projectile, before_count])
	var elapsed: float = 0.0
	for time: float in TIMES:
		var step: float = time - elapsed
		elapsed = time
		for pair: Array in shots:
			var projectile: Projectile = pair[0]
			if step > 0.0:
				projectile.tick(step)
			projectile.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		var image: Image = get_viewport().get_texture().get_image()
		for index: int in enemies.size():
			_record(image, enemies[index], shots[index][0] as Projectile, FACING_NAMES[index], time, ratio)
	var file: FileAccess = FileAccess.open(ProjectSettings.globalize_path("%s/posicoes.json" % _shots), FileAccess.WRITE)
	file.store_string(JSON.stringify(_positions, "  "))
	file.close()
	_finish("fotos: %d" % _count, 0)


func _record(image: Image, enemy: Enemy, projectile: Projectile, name: String, time: float, ratio: float) -> void:
	var feet: Vector2 = enemy.get_global_transform_with_canvas().origin * ratio
	var sprite: ActorSprite = enemy._sprite
	var tip_table: Dictionary = GameData.actor_sprite(ACTOR).get("muzzle_px", {})
	var tip_art: Array = tip_table.get(sprite.shown_side(), [0.0, 0.0])
	var tip: Vector2 = feet + Vector2((-1.0 if sprite.flip_h else 1.0) * float(tip_art[0]), float(tip_art[1])) * ratio
	# A posição do virote na tela: o ponto de voo real (chão + altura) mais o desvio do desenho; a cabeça fica meio comprimento adiante.
	var real: Vector2 = projectile.get_global_transform_with_canvas().origin * ratio + Vector2(0.0, -84.0) * ratio
	var center: Vector2 = real + projectile.muzzle_now() * ratio
	var heading: Vector2 = Iso.ground_dir_to_screen(projectile._velocity).normalized()
	var head: Vector2 = center + heading * 30.0 * ratio
	var label: String = "%s_t%03d" % [name, int(round(time * 1000.0))]
	var rect: Rect2i = Rect2i(int(feet.x) - 80, int(feet.y) - 85 - CROP_H / 2, CROP_W, CROP_H)
	if name == "sw" or name == "nw":
		rect.position.x = int(feet.x) - CROP_W + 80
	rect = rect.intersection(Rect2i(0, 0, image.get_width(), image.get_height()))
	var piece: Image = image.get_region(rect)
	piece.resize(piece.get_width() * ZOOM, piece.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
	piece.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
	_count += 1
	(_positions["quadros"] as Array).append({"nome": name, "t": time, "lado": sprite.shown_side(), "espelho": sprite.flip_h,
			"anim": sprite.shown_animation(), "quadro": sprite.frame_index(),
			"pe": [feet.x, feet.y], "ponta_da_besta": [tip.x, tip.y], "virote_centro": [center.x, center.y], "virote_cabeca": [head.x, head.y],
			"ponto_real": [real.x, real.y], "desvio_px": [projectile.muzzle_now().x, projectile.muzzle_now().y],
			"recorte": [rect.position.x, rect.position.y, rect.size.x, rect.size.y],
			"cabeca_a_ponta_px": head.distance_to(tip) / ratio})


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _finish(message: String, code: int) -> void:
	print("[sonda] %s" % message)
	get_tree().quit(code)
