extends Node
## Fotos do Vigia 2D (arte própria em tiras, 02/12/2026) dentro do jogo, ao lado do herói, na arena de verdade (mostrador_iv, piso do
## mostrador, câmera da sala). O mundo fica parado e cada estado é forçado por código (como tests/playtest/vigia_3d_fotos.gd):
## parado, andar, aviso A e B (quadro da trava, sem o pisca), golpe A (impacto e cauda), golpe B (o impacto segurado), dano, morte
## (meio e fim), e o espelho (vista sw). Cada foto sai inteira (1920x1080) e num recorte 2x do Vigia com o herói. Sempre sem janela:
##   python tools/run_hidden.py --timeout 150 -- --windowed --resolution 1920x1080 --rendering-driver opengl3 \
##       res://tests/playtest/vigia_2d_fotos.tscn -- --shots=res://production/qa/evidence/vigia-2d-no-jogo/rodada-1

const ROOM_ID: String = "mostrador_iv"
const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
## Vigia (pés) e herói na foto: frações da largura e da altura. O herói fica a 3,5 U do Vigia, de frente para ele.
const BOSS_AT: Vector2 = Vector2(0.58, 0.60)
const HERO_GAP_U: float = 3.5
const EAST: Vector2 = Vector2(1.0, 0.0)
const SOUTH: Vector2 = Vector2(0.0, 1.0)

var _shots: String = "res://production/qa/evidence/vigia-2d-no-jogo/sonda"
var _room: CombatRoom = null
var _count: int = 0
var _positions: Dictionary = {"estados": {}}
var _ground_layers: Array[Node] = []
var _hero_ground: Vector2 = Vector2.ZERO
var _hero_photo: Vector2 = Vector2.ZERO
var _photo_per_world: float = 1.0
var _image_size: Vector2 = Vector2.ZERO
var _ratio: float = 1.0
var _boss: Vigia = null


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		elif argument == "--fase2":  # [Chefe 02/12] as mesmas fotos com a rachadura da fase 2
			_phase_two = true
	if ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	var cfg: Dictionary = (GameData.room(ROOM_ID) as Dictionary).duplicate(true)
	cfg["waves"] = []
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.room_override = cfg
	add_child(_room)
	get_tree().create_timer(140.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _play() -> void:
	_room.set_process(false)
	_room.world.set_process(false)
	_room.hero.health = _room.hero.max_health
	_find_ground_layers(_room)
	_room.hero.ground_pos = Vector2(18.0, 20.0)
	_room.world.camera.snap_to(_room.hero.position)
	await _wait(0.6)
	var image: Image = get_viewport().get_texture().get_image()
	_image_size = Vector2(image.get_width(), image.get_height())
	_ratio = float(image.get_width()) / get_viewport().get_visible_rect().size.x
	_hero_ground = _room.hero.ground_pos
	_hero_photo = _screen_of(_room.hero) * _ratio
	_photo_per_world = _room.hero.get_global_transform_with_canvas().get_scale().x * _ratio
	_positions["sala"] = ROOM_ID
	_positions["foto"] = [image.get_width(), image.get_height()]
	_positions["foto_px_por_px_de_arte"] = _photo_per_world
	_spawn_boss()
	print("[sonda] Vigia: arte própria=%s escala=%.2f corpo=%.0f px; camada da cabeça=%s; tiras: idle=%d andar=%d aviso=%d ataque=%d dano=%d morte=%d" % [
			_boss._own_art, _boss.art_scale, _boss._body_height_px(), _boss.art_layer() != null,
			_boss._sprite.frame_count("idle"), _boss._sprite.frame_count("andar"), _boss._sprite.frame_count("aviso"),
			_boss._sprite.frame_count("ataque"), _boss._sprite.frame_count("dano"), _boss._sprite.frame_count("morte")])
	await _states()
	_save_positions()
	_finish("fotos: %d" % _count, 0)


func _spawn_boss() -> void:
	var cfg: Dictionary = ((GameData.load_json("res://assets/data/combat_enemies.json")["enemies"] as Dictionary)["vigia"] as Dictionary).duplicate(true)
	_boss = (load(str(cfg["scene"])) as PackedScene).instantiate()
	_boss.setup(&"vigia", cfg, 0.0)
	_room.world.add_enemy(_boss, _ground_at(Vector2(_image_size.x * BOSS_AT.x, _image_size.y * BOSS_AT.y)))
	_boss._bar.visible = false


# O ponto do chão (U) que aparece no ponto da foto dado (px da foto), com a câmera parada.
func _ground_at(photo: Vector2) -> Vector2:
	var delta_world: Vector2 = (photo - _hero_photo) / _photo_per_world
	return Iso.to_ground(Iso.to_screen(_hero_ground) + delta_world)


# O herói a HERO_GAP_U do Vigia na direção `side` (de frente para ele); o Vigia olha para ele.
func _face(side: Vector2) -> void:
	_room.hero.ground_pos = _boss.ground_pos + side * HERO_GAP_U
	_room.hero.facing = -side
	_boss.facing = side
	_boss.aim_dir = side


func _redraw_ground() -> void:
	for layer: Node in _ground_layers:
		(layer as CanvasItem).queue_redraw()


func _find_ground_layers(node: Node) -> void:
	if node is GroundLayer:
		_ground_layers.append(node)
	for child: Node in node.get_children():
		_find_ground_layers(child)


var _phase_two: bool = false


# ------------------------------------------------------------------ estados

func _reset() -> void:
	_boss.current_attack = null
	_boss.anim_suffix = ""
	_boss._circles.clear()
	_boss._shake_left = 0.0
	_boss._strike_clock = -1.0
	_boss._walk_left = 0.0
	_boss._anim_clock = 0.2
	_boss._set_state(Enemy.State.MOVING)


func _pose_idle() -> void:
	_reset()
	_boss._update_sprite(0.0)


func _pose_walk() -> void:
	_reset()
	_boss._anim_clock = 0.45
	_boss._update_sprite(0.0)
	_boss._walk_left = 0.12
	_boss._update_sprite(0.0)


# O quadro da trava do aviso do golpe, sem o pisca (a luz vermelha do pisca esconderia o desenho).
func _pose_warning(letter: String, progress: float) -> void:
	_reset()
	var side: Vector2 = _boss.facing
	_boss.begin_attack(letter)
	_boss.facing = side
	_boss.aim_dir = side
	var attack: VigiaAttack = _boss.current_attack
	var t: float = attack.telegraph * progress
	_boss._attack_clock = t
	_boss._state_time = t
	_boss._update_sprite(0.0)
	_boss._sprite.set_glow(Palette.DANGER, 0.0)


# O golpe: `part` é a fração do golpe já passada (0 = o impacto, 1 = a cauda); a cauda é o quadro depois do golpe.
func _pose_strike(letter: String, part: float, tail: float = -1.0) -> void:
	_reset()
	var side: Vector2 = _boss.facing
	_boss.begin_attack(letter)
	_boss.facing = side
	_boss.aim_dir = side
	var attack: VigiaAttack = _boss.current_attack
	var inside: float = maxf(0.01, attack.strike_total() * part)
	if tail >= 0.0:
		_boss._attack_clock = attack.telegraph + attack.strike_total() + tail
		_boss._sync_state(attack)
		_boss._strike_clock = attack.strike_total() + tail
	else:
		_boss._attack_clock = attack.telegraph + inside
		_boss._sync_state(attack)
		_boss._strike_clock = inside
	_boss._update_sprite(0.0)


func _pose_hurt(clock: float) -> void:
	_reset()
	_boss._shake_left = maxf(0.001, 0.12 - clock)
	_boss._update_sprite(0.0)
	_boss._sprite.set_flash(false)


func _pose_death(progress: float) -> void:
	_reset()
	_boss._set_state(Enemy.State.DYING)
	_boss._state_time = _boss._death_time * progress
	_boss._update_sprite(0.0)


func _states() -> void:
	if _phase_two:
		_boss.enter_phase(1)
	_face(EAST)
	await _take("parado", _pose_idle)
	await _take("andar", _pose_walk)
	await _take("aviso_a_meio", func() -> void: _pose_warning("A", 0.45))
	await _take("aviso_a_trava", func() -> void: _pose_warning("A", 0.97))
	await _take("aviso_b_trava", func() -> void: _pose_warning("B", 0.97))
	await _take("golpe_a_impacto", func() -> void: _pose_strike("A", 0.0))
	await _take("golpe_a_cauda", func() -> void: _pose_strike("A", 1.0, 0.16))
	await _take("golpe_b_impacto", func() -> void: _pose_strike("B", 0.0))
	await _take("golpe_b_meio", func() -> void: _pose_strike("B", 0.5))
	await _take("golpe_d_impacto", func() -> void: _pose_strike("D", 0.0))
	await _take("dano", func() -> void: _pose_hurt(0.06))
	await _take("morte_meio", func() -> void: _pose_death(0.4))
	await _take("morte_fim", func() -> void: _pose_death(0.99))
	_face(SOUTH)
	await _take("parado_espelho_sw", _pose_idle)
	await _take("golpe_a_impacto_espelho_sw", func() -> void: _pose_strike("A", 0.0))


func _take(label: String, pose: Callable) -> void:
	pose.call()
	_redraw_ground()
	await _wait(0.25)
	pose.call()
	_redraw_ground()
	await get_tree().process_frame
	pose.call()
	_redraw_ground()
	await get_tree().process_frame
	var sprite: ActorSprite = _boss._sprite
	var feet: Vector2 = _screen_of(_boss) * _ratio
	var hero_feet: Vector2 = _screen_of(_room.hero) * _ratio
	(_positions["estados"] as Dictionary)[label] = {
		"anim": sprite.shown_animation(), "quadro": sprite.frame_index(), "lado": sprite.shown_side(),
		"espelho": sprite.flip_h, "pe_vigia": [feet.x, feet.y], "pe_heroi": [hero_feet.x, hero_feet.y],
	}
	print("[sonda] %s: anim=%s quadro=%d lado=%s espelho=%s" % [label, sprite.shown_animation(), sprite.frame_index(),
			sprite.shown_side(), str(sprite.flip_h)])
	var image: Image = _shot(label)
	_crop_pair(label, image, feet, hero_feet)


func _shot(label: String) -> Image:
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
	_count += 1
	return image


# Recorte do Vigia com o herói, a 1x e dobrado (sem suavizar).
func _crop_pair(label: String, image: Image, a: Vector2, b: Vector2) -> void:
	var middle: Vector2 = (a + b) * 0.5
	var rect: Rect2i = Rect2i(int(middle.x) - 380, int(middle.y) - 470, 760, 540).intersection(Rect2i(0, 0, image.get_width(), image.get_height()))
	var piece: Image = image.get_region(rect)
	piece.resize(piece.get_width() * 2, piece.get_height() * 2, Image.INTERPOLATE_NEAREST)
	piece.save_png(ProjectSettings.globalize_path("%s/%s_2x.png" % [_shots, label]))
	_count += 1


func _save_positions() -> void:
	var file: FileAccess = FileAccess.open(ProjectSettings.globalize_path("%s/posicoes.json" % _shots), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_positions, "  "))
		file.close()


func _screen_of(node: Node2D) -> Vector2:
	return node.get_global_transform_with_canvas().origin


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _finish(message: String, code: int) -> void:
	print("[sonda] %s" % message)
	get_tree().quit(code)
