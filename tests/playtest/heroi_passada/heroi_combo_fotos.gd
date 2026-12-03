extends Node
## Fotos do combo (golpes 1, 2 e 3 com o botão segurado) e da esquiva do herói 2D dentro do jogo (chefe, 02/12/2026).
## Grava um recorte 280x260 (pé em 140,215) de cada quadro NOVO de tira que aparecer: <anim>_q<N>.png, e combo.json
## com a vista, o espelho e o tempo de cada um. Sempre sem janela na tela:
##   python tools/run_hidden.py --timeout 150 -- --windowed --resolution 1920x1080 --rendering-driver opengl3 \
##       res://tests/playtest/heroi_passada/heroi_combo_fotos.tscn -- --shots=<pasta nova> --dir=diagonal|cima_direita|...

const MAIN_SCENE: String = "res://scenes/main.tscn"
const DIRS: Dictionary = {
	"direita": Vector2(0.70710678, -0.70710678), "diagonal": Vector2(1.0, 0.0),
	"baixo": Vector2(0.70710678, 0.70710678), "cima_direita": Vector2(0.0, -1.0),
	"cima": Vector2(-0.70710678, -0.70710678), "esquerda": Vector2(-0.70710678, 0.70710678),
	"esquerda_baixo": Vector2(0.0, 1.0), "esquerda_cima": Vector2(-1.0, 0.0),
}
const START: Vector2 = Vector2(12.0, 18.0)

class ComboInput:
	extends HeroInputSource
	var aim: Vector2 = Vector2.ZERO
	var move: Vector2 = Vector2.ZERO
	var hold: bool = false
	var press: bool = false
	var dodge: bool = false

	func read(_hero: Hero) -> HeroInput:
		var inp: HeroInput = HeroInput.new()
		inp.aim = aim
		inp.move = move
		inp.attack_held = hold
		inp.attack_pressed = press
		inp.dodge_pressed = dodge
		press = false
		dodge = false
		return inp

var _main: Node = null
var _room: CombatRoom = null
var _shots: String = ""
var _dir: String = "diagonal"
var _input: ComboInput = ComboInput.new()
var _seen: Dictionary = {}


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--dir="):
			_dir = arg.trim_prefix("--dir=")
	if _shots == "" or not DIRS.has(_dir) or ShotGuard.refuses(_shots):
		print("[combo] RECUSADO: falta --shots, direção desconhecida ou a pasta já tem PNG")
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_shots)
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
	_input.aim = DIRS[_dir]
	await get_tree().create_timer(0.5).timeout
	_input.press = true
	_input.hold = true
	await _watch(hero, 1.7, "ataque")
	_input.hold = false
	await get_tree().create_timer(0.8).timeout
	hero.ground_pos = START
	world.camera.snap_to(hero.position)
	await get_tree().create_timer(0.3).timeout
	_input.move = DIRS[_dir]
	_input.dodge = true
	await _watch(hero, 0.8, "esquiva")
	_input.move = Vector2.ZERO
	# Levar um golpe (dano): um golpe de 1 de dano em volta do herói, depois de a esquiva acabar.
	await get_tree().create_timer(1.0).timeout
	var hit: Strike = Strike.new()
	hit.origin = hero.ground_pos
	hit.direction = -DIRS[_dir]
	hit.reach = 3.0
	hit.damage = 1.0
	var landed: bool = world.strike_hero(hit)
	await _watch(hero, 0.5, "dano")
	_seen["dano_acertou"] = landed
	var file: FileAccess = FileAccess.open("%s/combo.json" % _shots, FileAccess.WRITE)
	file.store_string(JSON.stringify({"direcao": _dir, "quadros": _seen}, "  "))
	file.close()
	_finish("OK (%d quadros de tira)" % _seen.size())


func _watch(hero: Hero, seconds: float, prefix: String) -> void:
	var start: int = Time.get_ticks_usec()
	while float(Time.get_ticks_usec() - start) / 1000000.0 < seconds:
		await RenderingServer.frame_post_draw
		var sprite: ActorSprite = hero._sprite
		var anim: String = sprite.animation_name()
		if not anim.begins_with(prefix):
			continue
		var key: String = "%s_q%d" % [anim, sprite.frame_index()]
		if _seen.has(key):
			continue
		_seen[key] = {"mostra": sprite.shown_animation(), "lado": sprite.shown_side(), "espelho": sprite.flip_h,
				"t": float(Time.get_ticks_usec() - start) / 1000000.0}
		var image: Image = get_viewport().get_texture().get_image()
		var ratio: float = float(image.get_width()) / get_viewport().get_visible_rect().size.x
		var feet: Vector2 = hero.get_global_transform_with_canvas().origin * ratio
		var rect: Rect2i = Rect2i(int(feet.x) - 140, int(feet.y) - 215, 280, 260)
		image.get_region(rect.intersection(Rect2i(Vector2i.ZERO, image.get_size()))).save_png("%s/%s.png" % [_shots, key])


func _finish(message: String) -> void:
	print("[combo] %s" % message)
	get_tree().quit(0)
