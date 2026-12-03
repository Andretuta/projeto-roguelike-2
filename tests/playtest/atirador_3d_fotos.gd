extends Node
## Prova em foto do Atirador 3D dentro do jogo (Programador de Inimigos e Projéteis, 01/12/2026).
## Uma sala só, o mundo parado, e cada estado do Atirador forçado por código: idle, andar, aviso, ataque (com o
## tiro saindo), dano e morte, de frente e de costas, com o desenho de hoje (tiras 2D, à esquerda) e o 3D (atlas, à
## direita) na MESMA sala e luz. Sempre sem janela na tela:
##   python tools/run_hidden.py --timeout 120 -- --windowed --resolution 1920x1080 --rendering-driver opengl3 \
##       res://tests/playtest/atirador_3d_fotos.tscn -- --shots=res://production/qa/evidence/atirador-3d-no-jogo/rodada-1

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const ART: String = "atirador"
# Pares (2D, 3D): mesma linha de chão (gx + gy igual), afastados na horizontal da tela.
const FRONT_2D: Vector2 = Vector2(13.0, 11.0)
const FRONT_3D: Vector2 = Vector2(16.0, 8.0)
const BACK_SHIFT: Vector2 = Vector2(2.0, 2.0)

var _shots: String = "res://production/qa/evidence/atirador-3d-no-jogo/sonda"
var _room: CombatRoom = null
var _count: int = 0
var _pairs: Array[Dictionary] = []


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	if ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.room_override = {"size_u": [30, 20], "hero_start": [15, 10], "attack_tokens": {"melee": 2, "ranged": 1},
			"token_rest": 0.0, "waves": []}
	add_child(_room)
	get_tree().create_timer(90.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _spawn(at: Vector2, facing: Vector2, use_atlas: bool) -> Enemy:
	var cfg: Dictionary = (GameData.load_json("res://assets/data/combat_enemies.json")["enemies"] as Dictionary)["atirador_ponteiros"]
	var held: Variant = ActorSprite._atlases.get(ART, null)
	if not use_atlas:
		# O desenho de hoje: a arte sem atlas, só para este boneco (o atlas já carregado dos outros fica).
		ActorSprite._atlases[ART] = {}
	elif held != null and (held as Dictionary).is_empty():
		ActorSprite._atlases.erase(ART)
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(&"atirador_ponteiros", cfg, 0.0)
	_room.world.add_enemy(enemy, at)
	enemy.facing = facing
	enemy.aim_dir = facing
	return enemy


func _play() -> void:
	_room.set_process(false)
	_room.world.set_process(false)
	_room.hero.visible = false
	_room.hero.health = _room.hero.max_health
	await _wait(0.5)
	# 3D primeiro (carrega o atlas), depois o 2D com o atlas desligado para ele.
	var list: Array[Dictionary] = []
	for back: bool in [false, true]:
		var shift: Vector2 = BACK_SHIFT if back else Vector2.ZERO
		var facing: Vector2 = Vector2(-1.0, 0.0) if back else Vector2(1.0, 0.0)
		var three: Enemy = _spawn(FRONT_3D + shift, facing, true)
		var flat: Enemy = _spawn(FRONT_2D + shift, facing, false)
		list.append({"flat": flat, "three": three, "back": back})
	_pairs = list
	print("[sonda] 2D usa atlas: %s | 3D usa atlas: %s" % [
			not ((list[0]["flat"] as Enemy)._sprite._atlas.is_empty()), not ((list[0]["three"] as Enemy)._sprite._atlas.is_empty())])
	for state: String in ["idle", "andar", "aviso", "ataque", "dano", "morte"]:
		for pair: Dictionary in _pairs:
			for who: String in ["flat", "three"]:
				_force(pair[who] as Enemy, state)
		await _wait(0.25)
		_shot("%s" % state)
	_finish("fotos: %d" % _count, 0)


# Põe o inimigo no estado pedido, no meio dele, e atualiza o desenho.
func _force(enemy: Enemy, state: String) -> void:
	enemy._shake_left = 0.0
	enemy._walk_left = 0.0
	enemy._strike_clock = -1.0
	enemy._anim_clock = 0.3
	enemy._set_state(Enemy.State.MOVING)
	match state:
		"andar":
			enemy._walk_left = 1.0
			enemy._anim_clock = 0.3
		"aviso":
			enemy._set_state(Enemy.State.TELEGRAPH)
			enemy._state_time = 0.55
		"ataque":
			enemy._set_state(Enemy.State.STRIKING)
			enemy._strike_clock = 0.07
			enemy._perform_strike()
		"dano":
			enemy._shake_left = 0.08
		"morte":
			enemy._set_state(Enemy.State.DYING)
			enemy._state_time = 0.3
	enemy._update_sprite(0.0)
	enemy.queue_redraw()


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
