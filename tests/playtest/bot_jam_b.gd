extends SceneTree
## Robô da luta com o Vigia (production/hora-parada-e-vigia-espec.md, seção 2.4, item 6): joga a sala
## mostrador_iv sem janela, pelos comandos do herói (FakeInput), e mede quanto a luta dura e quanta
## vida o herói perde conforme a "esquiva" do robô. Meta do Game Designer: esquiva de 70% vence, esquiva
## de 30% perde, a luta dura de 80 a 120 s.
##
## Como o robô joga:
##   - fica a uns 2,6 U do corpo do Vigia, de frente para ele, com o ataque segurado quando o golpe
##     alcança; usa a Badalada quando pronta e a Hora Parada uma vez, no começo (a Corda nasce cheia);
##   - "esquiva" = a chance de reagir a cada golpe anunciado (como o --dodge do autoplay_bot): para
##     cada acerto que vem, sorteia uma vez; se reage, aperta a esquiva na hora certa (A e B: de lado,
##     um pouco antes de bater; C: para dentro, em direção ao corpo, para passar pelo anel o mais
##     rápido possível; D: para longe do círculo, quando ele trava). Só esquiva se tem carga: a
##     recarga de 0,55 s também faz o robô errar (é o que o jogador sente);
##   - sem reação, ele fica parado e apanha.
##
## Uso, na raiz do projeto (sem janela):
##   godot --headless --path . -s res://tests/playtest/bot_jam_b.gd -- --dodge=0.7 --runs=10
## Argumentos: --dodge=<0 a 1> (padrão 0.7), --runs=N (padrão 5), --seed=N (padrão 1; cada luta usa
## seed + o número da luta, no robô e no sorteio dos golpes do Vigia), --max-seconds=N (padrão 300),
## --step=N (quadros por segundo da simulação, padrão 60), --uptime=<0 a 1> (fração do tempo em que o
## robô ataca; 1 = ataca sem parar, o que dá a luta mais curta possível; uma pessoa fica perto de 0,5),
## --vida=N (vida inicial do herói; padrão lido dos dados: max_health do herói, o teto da cura das subidas),
## --vigia-vida=N (vida do Vigia só nesta medida, sem mexer nos dados; para comparar 2400, 3000 e 3600 na mesma semente),
## --d-circulos=N (círculos da Estocada D só nesta medida) e --pausas=a,b (pausa entre golpes das fases 1 e 2 só nesta medida).
## Fotos (só com render; use tools/run_hidden.py, nunca a janela): --shots=res://production/qa/evidence/<pasta-nova>
## grava, na primeira luta, o aviso de cada golpe, o anel, os círculos e a Hora Parada. A pasta tem de ser nova
## (ShotGuard recusa pasta com fotos, a não ser com --sobrescrever).

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const ROOM_ID: String = "mostrador_iv"
## Quanto antes do golpe o robô aperta a esquiva (as 0,18 s de invencibilidade cobrem o instante).
const DODGE_LEAD_S: float = 0.10
## Distância do centro do corpo do Vigia em que o robô luta.
const FIGHT_DISTANCE: float = 2.6
const ATTACK_REACH: float = 3.1

class BotInput extends HeroInputSource:
	var next: HeroInput = HeroInput.new()

	func read(_hero: Hero) -> HeroInput:
		var current: HeroInput = next
		next = HeroInput.new()
		next.move = current.move
		next.aim = current.aim
		next.attack_held = current.attack_held
		return current

	func cursor_ground_offset(_hero: Hero) -> Vector2:
		return Vector2.INF


var _dodge_skill: float = 0.7
var _runs: int = 5
var _seed: int = 1
var _max_seconds: float = 300.0
var _step: float = 1.0 / 60.0
var _uptime: float = 1.0
var _hero_health: float = -1.0
var _boss_health: float = -1.0
var _d_count: int = -1
var _pauses: Array[float] = []
var _shot_dir: String = ""
var _shots_taken: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--dodge="):
			_dodge_skill = clampf(float(argument.get_slice("=", 1)), 0.0, 1.0)
		elif argument.begins_with("--runs="):
			_runs = maxi(1, int(argument.get_slice("=", 1)))
		elif argument.begins_with("--seed="):
			_seed = int(argument.get_slice("=", 1))
		elif argument.begins_with("--max-seconds="):
			_max_seconds = float(argument.get_slice("=", 1))
		elif argument.begins_with("--shots="):
			_shot_dir = argument.get_slice("=", 1)
		elif argument.begins_with("--uptime="):
			_uptime = clampf(float(argument.get_slice("=", 1)), 0.0, 1.0)
		elif argument.begins_with("--step="):
			_step = 1.0 / maxf(float(argument.get_slice("=", 1)), 10.0)
		elif argument.begins_with("--d-circulos="):
			_d_count = maxi(1, int(argument.get_slice("=", 1)))
		elif argument.begins_with("--pausas="):
			var parts: PackedStringArray = argument.get_slice("=", 1).split(",")
			_pauses = [float(parts[0]), float(parts[1]) if parts.size() > 1 else float(parts[0])]
		elif argument.begins_with("--vigia-vida="):
			_boss_health = maxf(1.0, float(argument.get_slice("=", 1)))
		elif argument.begins_with("--vida="):
			_hero_health = maxf(1.0, float(argument.get_slice("=", 1)))
	if _hero_health <= 0.0:
		_hero_health = _default_health()
	print("bot_jam_b: esquiva %.0f%%, ataque %.0f%% do tempo, vida %.0f, %d lutas, semente %d, %.0f quadros por segundo%s" % [
			_dodge_skill * 100.0, _uptime * 100.0, _hero_health, _runs, _seed, 1.0 / _step,
			(", Vigia com %.0f de vida (medida)" % _boss_health) if _boss_health > 0.0 else ""])
	if _shot_dir != "" and ShotGuard.refuses(_shot_dir):
		print("bot_jam_b: RODADA PARADA: pasta de fotos com fotos, sem --sobrescrever")
		quit(2)
		return
	var wins: int = 0
	var total_seconds: float = 0.0
	var total_lost: float = 0.0
	var results: Array[Dictionary] = []
	for index: int in _runs:
		var result: Dictionary = await _fight(_seed + index)
		results.append(result)
		wins += 1 if bool(result["won"]) else 0
		total_seconds += float(result["seconds"])
		total_lost += float(result["lost"])
		print("  luta %d: %s em %.1f s; vida perdida %.0f; acertos tomados %s; esquivas %d (sem carga %d); Hora Parada %s" % [
				index + 1, "VENCEU" if bool(result["won"]) else "PERDEU", float(result["seconds"]), float(result["lost"]),
				str(result["hits"]), int(result["dodges"]), int(result["no_charge"]),
				"usada" if bool(result["stopped"]) else "não usada"])
	print("bot_jam_b: %d de %d vitórias; duração média %.1f s; vida perdida média %.0f" % [
			wins, _runs, total_seconds / float(_runs), total_lost / float(_runs)])
	quit(0)


# Vida padrão de chegada ao Vigia: a vida máxima do herói (combat_hero.json). A cura de cada subida
# (tower.ascent.heal) para no máximo, então o herói nunca chega com mais que isso. A vida real de chegada
# (16 a 97 nas partidas inteiras do robô de corte) depende do dano das salas de baixo: passe --vida=N com ela.
func _default_health() -> float:
	return GameData.num(GameData.load_json(GameData.HERO_PATH).get("hero", {}), "max_health", 0.0)


# Uma luta inteira com a semente dada. Devolve: won, seconds, lost, hits (por golpe), dodges, no_charge, stopped.
func _fight(fight_seed: int) -> Dictionary:
	var shoot: bool = _shot_dir != "" and _shots_taken.is_empty()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = fight_seed
	HoraParada.forget_run()
	var input: BotInput = BotInput.new()
	var room: CombatRoom = (load(ROOM_SCENE) as PackedScene).instantiate()
	room.hero_input_source = input
	room.room_id = ROOM_ID
	root.add_child(room)
	room.set_process(false)
	room.world.set_process(false)
	var hero: Hero = room.hero
	hero.max_health = _hero_health
	hero.health = _hero_health
	var world: CombatWorld = room.world
	var boss: Vigia = null
	var hits: Dictionary = {}
	var current_letter: Array[String] = [""]
	hero.damaged.connect(func(_actor: Actor, _strike: Strike) -> void:
		var key: String = current_letter[0] if current_letter[0] != "" else "?"
		hits[key] = int(hits.get(key, 0)) + 1)
	var dodges: int = 0
	var no_charge: int = 0
	var clock: float = 0.0
	var awake_at: float = -1.0
	var stopped_used: bool = false
	var plan: Dictionary = {}
	var last_attack: VigiaAttack = null
	var stop_started: float = -1.0
	var start_health: float = hero.health
	while clock < _max_seconds and hero.is_alive():
		input.next.move = Vector2.ZERO
		input.next.attack_held = false
		input.next.special_pressed = false
		input.next.dodge_pressed = false
		if boss == null:
			for enemy: Enemy in world.enemies:
				if enemy is Vigia:
					boss = enemy as Vigia
					if _boss_health > 0.0:
						boss.max_health = _boss_health
						boss.health = _boss_health
					if _d_count > 0:
						(boss._attacks["D"] as VigiaAttack).count = _d_count
					if _pauses.size() == 2:
						(boss._phases[0] as Dictionary)["pause"] = _pauses[0]
						(boss._phases[1] as Dictionary)["pause"] = _pauses[1]
						boss._pause_left = _pauses[0]
		if boss != null and not is_instance_valid(boss):
			break
		if boss != null and (not boss.is_alive()):
			break
		if boss != null and boss.state != Enemy.State.SPAWNING:
			if awake_at < 0.0:
				awake_at = clock
			current_letter[0] = boss.current_attack.letter if boss.current_attack != null else ""
			if boss.current_attack != last_attack:
				last_attack = boss.current_attack
				plan = _plan_attack(boss, rng) if last_attack != null else {}
			# Posição e golpes.
			var offset: Vector2 = boss.ground_pos - hero.ground_pos
			var distance: float = offset.length()
			var toward: Vector2 = offset / distance if distance > 0.001 else Vector2.RIGHT
			input.next.aim = toward
			if distance > FIGHT_DISTANCE + 0.2:
				input.next.move = toward
			elif distance < FIGHT_DISTANCE - 0.4:
				input.next.move = -toward
			input.next.attack_held = distance <= ATTACK_REACH and fmod(clock, 4.0) < 4.0 * _uptime
			if hero.special_cooldown_left() <= 0.0 and distance <= 3.6:
				input.next.special_pressed = true
			# A Hora Parada, uma vez, quando chega perto.
			if not stopped_used and distance <= 3.6 and world.time_stop.corda >= world.time_stop.corda_max() - 0.0001:
				world.time_stop.toggle()
				stopped_used = true
				stop_started = clock
			if stop_started >= 0.0 and world.time_stop.is_stopped() and clock - stop_started >= 2.7:
				world.time_stop.toggle()
			# As esquivas.
			var press: Vector2 = _dodge_decision(boss, hero, plan, toward)
			if press != Vector2.ZERO:
				if hero.dodge_charges() > 0:
					input.next.dodge_pressed = true
					input.next.move = press
					dodges += 1
				else:
					no_charge += 1
		world.step(_step)
		room._process(_step)
		clock += _step
		if shoot:
			await _maybe_shoot(boss, world, clock - awake_at if awake_at >= 0.0 else -1.0)
	var won: bool = boss != null and (not is_instance_valid(boss) or not boss.is_alive())
	var result: Dictionary = {
		"won": won,
		"seconds": clock - maxf(awake_at, 0.0),
		"lost": start_health - hero.health,
		"hits": hits,
		"dodges": dodges,
		"no_charge": no_charge,
		"stopped": stopped_used,
	}
	room.free()
	return result


# Fotos da primeira luta: um momento por tipo de golpe e a Hora Parada.
func _maybe_shoot(boss: Vigia, world: CombatWorld, since_awake: float) -> void:
	if boss == null or not is_instance_valid(boss) or since_awake < 0.0:
		return
	var wanted: String = ""
	if world.time_stop.is_stopped() and not _shots_taken.has("04-hora-parada"):
		wanted = "04-hora-parada"
	elif boss.current_attack != null:
		var attack: VigiaAttack = boss.current_attack
		var at: float = boss.attack_clock()
		match attack.letter:
			"A":
				if at >= attack.telegraph * 0.85 and not _shots_taken.has("02-A-varredura"):
					wanted = "02-A-varredura"
			"B":
				if at >= attack.telegraph * 0.5 and not _shots_taken.has("02-B-pendulo"):
					wanted = "02-B-pendulo"
			"C":
				if at >= attack.telegraph + 0.6 and not _shots_taken.has("03-C-badalada-anel"):
					wanted = "03-C-badalada-anel"
			"D":
				if at >= attack.telegraph + 1.0 and not _shots_taken.has("03-D-estocada"):
					wanted = "03-D-estocada"
	elif since_awake >= 0.5 and not _shots_taken.has("01-entrada"):
		wanted = "01-entrada"
	if wanted == "":
		return
	_shots_taken[wanted] = true
	await RenderingServer.frame_post_draw
	var folder: String = ProjectSettings.globalize_path(_shot_dir)
	DirAccess.make_dir_recursive_absolute(folder)
	var image: Image = root.get_viewport().get_texture().get_image()
	var error: Error = image.save_png(folder.path_join(wanted + ".png"))
	print("bot_jam_b: foto %s: %s" % [wanted, "ok" if error == OK else "falhou (%d)" % error])


# Sorteia, uma vez por golpe que vem, se o robô reage a cada acerto dele.
func _plan_attack(boss: Vigia, rng: RandomNumberGenerator) -> Dictionary:
	var attack: VigiaAttack = boss.current_attack
	var plan: Dictionary = {"react": [], "done": []}
	var count: int = 1
	match attack.shape:
		"sector":
			count = attack.hits.size()
		"circles":
			count = attack.count
	for _i: int in count:
		(plan["react"] as Array).append(rng.randf() < _dodge_skill)
		(plan["done"] as Array).append(false)
	return plan


# Devolve a direção da esquiva (ou ZERO se não é a hora). Cada acerto é tratado uma vez.
func _dodge_decision(boss: Vigia, hero: Hero, plan: Dictionary, toward_boss: Vector2) -> Vector2:
	var attack: VigiaAttack = boss.current_attack
	if attack == null or plan.is_empty():
		return Vector2.ZERO
	var clock: float = boss.attack_clock()
	var react: Array = plan["react"]
	var done: Array = plan["done"]
	match attack.shape:
		"sector":
			for k: int in attack.hits.size():
				var hit_at: float = attack.telegraph + float(attack.hits[k]["at"])
				if not done[k] and clock >= hit_at - DODGE_LEAD_S:
					done[k] = true
					if bool(react[k]):
						return (-toward_boss).orthogonal().normalized()
		"ring":
			if not done[0] and clock >= attack.telegraph:
				var distance: float = hero.ground_pos.distance_to(boss.ground_pos)
				var radius_now: float = attack.ring_radius_at(clock - attack.telegraph)
				# O anel chega ao herói: dentro do alcance de uma esquiva rumo ao corpo.
				if radius_now >= distance - 0.1 - 0.9:
					done[0] = true
					if bool(react[0]):
						return toward_boss
		"circles":
			for i: int in boss._circles.size():
				var circle: Dictionary = boss._circles[i]
				if done[i] or not bool(circle["locked"]) or bool(circle["hit"]):
					continue
				done[i] = true
				var from_circle: Vector2 = hero.ground_pos - (circle["pos"] as Vector2)
				if bool(react[i]) and from_circle.length() <= attack.radius + 0.5:
					return from_circle.normalized() if from_circle.length() > 0.01 else (-toward_boss)
	return Vector2.ZERO
