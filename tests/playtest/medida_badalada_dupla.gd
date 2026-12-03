extends SceneTree
## Medida (não é teste): com o empurrão de verdade (2,5 U) e a IA ligada, quantos dos inimigos que a Badalada
## acerta o eco da carta Badalada Dupla (N1, 0,8 s depois, no mesmo centro, raio 2,4 U) acerta de novo?
## Criada pelo Programador Líder em 01/12/2026 para a dúvida (a) do Programador de Ferramentas e Testes.
## Sem janela. Rodar, na raiz do projeto:
##   godot --headless --path . -s res://tests/playtest/medida_badalada_dupla.gd
## Imprime uma tabela por tipo de inimigo; sai com 0.

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const TEST_ROOM: Dictionary = {
	"size_u": [30, 20],
	"hero_start": [15, 10],
	"attack_tokens": {"melee": 6, "ranged": 6},
	"token_rest": 0.0,
	"waves": [],
}
const STEP: float = 1.0 / 60.0
const TRIALS: int = 12
const RINGS: Array[float] = [1.0, 1.5, 2.0, 2.3]
const TYPES: Array[StringName] = [&"corda_curta", &"tique", &"atirador_ponteiros"]


class FakeInput extends HeroInputSource:
	var next: HeroInput = HeroInput.new()

	func read(_hero: Hero) -> HeroInput:
		var current: HeroInput = next
		next = HeroInput.new()
		next.move = current.move
		next.aim = current.aim
		next.attack_held = current.attack_held
		return current


var _room: CombatRoom = null
var _input: FakeInput = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	print("tipo | acertados pela 1ª Badalada | também no eco (0,8 s depois) | fração | distância média ao centro no eco")
	for id: StringName in TYPES:
		var first: int = 0
		var echo: int = 0
		var distance_sum: float = 0.0
		var distance_n: int = 0
		for trial: int in TRIALS:
			var result: Dictionary = _trial(id, trial)
			first += int(result["first"])
			echo += int(result["echo"])
			distance_sum += float(result["distance_sum"])
			distance_n += int(result["distance_n"])
		print("%-20s | %3d | %3d | %5.1f%% | %.2f U" % [id, first, echo, 100.0 * float(echo) / float(maxi(first, 1)),
				distance_sum / float(maxi(distance_n, 1))])
	quit(0)


func _trial(id: StringName, trial: int) -> Dictionary:
	if _room != null and is_instance_valid(_room):
		_room.free()
	_input = FakeInput.new()
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.hero_input_source = _input
	_room.room_override = GameData.merged(TEST_ROOM, {})
	root.add_child(_room)
	_room.set_process(false)
	_room.world.set_process(false)
	var hero: Hero = _room.hero
	hero.max_health = 100000.0
	hero.health = 100000.0
	var deck: CardDeck = CardDeck.new()
	deck.take(&"eco_especial")
	deck.bind(hero)
	_input.next.aim = Vector2.RIGHT
	var cfg: Dictionary = GameData.merged(GameData.load_json(GameData.ENEMIES_PATH)["enemies"][String(id)],
			{"max_health": 100000.0})
	var enemies: Array[Enemy] = []
	var count: int = 0
	for ring: float in RINGS:
		for k: int in 3:
			var angle: float = TAU * (float(count) / 12.0 + float(trial) * 0.037)
			count += 1
			var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
			enemy.setup(id, cfg, 0.0)
			_room.world.add_enemy(enemy, hero.ground_pos + Vector2.from_angle(angle) * ring)
			enemies.append(enemy)
	var health: Array[float] = []
	for enemy: Enemy in enemies:
		health.append(enemy.health)
	var hit_first: Dictionary = {}
	var hit_echo: Dictionary = {}
	var distance_sum: float = 0.0
	var distance_n: int = 0
	var origin: Vector2 = Vector2.INF
	var pressed: bool = false
	var sim_end: float = 0.0
	while _room.world.sim_time < 2.4:
		if not pressed and _room.world.sim_time >= 0.3:
			_input.next.special_pressed = true
			pressed = true
			sim_end = _room.world.sim_time + 1.6
		_room.world.step(STEP)
		var strike: Variant = hero.get(&"_strike")
		if origin == Vector2.INF and hero.state == Hero.State.SPECIAL and hero.is_strike_active() and strike != null:
			origin = (strike as Strike).origin
		for i: int in enemies.size():
			var enemy: Enemy = enemies[i]
			var lost: float = health[i] - enemy.health
			health[i] = enemy.health
			if lost < 0.5:
				continue
			if lost > 30.0 and not hit_first.has(i):
				hit_first[i] = true
			elif lost > 15.0 and lost < 30.0 and hit_first.has(i) and not hit_echo.has(i):
				hit_echo[i] = true
				if origin != Vector2.INF:
					distance_sum += enemy.ground_pos.distance_to(origin)
					distance_n += 1
		if pressed and _room.world.sim_time >= sim_end:
			break
	return {"first": hit_first.size(), "echo": hit_echo.size(), "distance_sum": distance_sum, "distance_n": distance_n}
